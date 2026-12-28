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

/// Czech plural by the CLDR rules (plural.dart): [one] 1, [few] 2–4,
/// [other] 0 and 5 and up. CLDR "many" is for fractions ("1,5 dne"); the
/// counts here are whole numbers.
String _plural(int n,
        {required String one, required String few, required String other}) =>
    plural(AppLanguage.cs, n, one: one, few: few, other: other);

String _dny(int n) =>
    _plural(n, one: '$n den', few: '$n dny', other: '$n dní');

/// "zbývá 1 den", "zbývají 3 dny", "zbývá 5 dní".
String _zbyva(int n) => _plural(n,
    one: 'zbývá ${_dny(n)}', few: 'zbývají ${_dny(n)}', other: 'zbývá ${_dny(n)}');

/// Weekdays in the accusative ("na středu", "na neděli").
const _denAkuzativ = [
  'pondělí', 'úterý', 'středu', 'čtvrtek', 'pátek', 'sobotu', 'neděli'
];

/// Months in the genitive ("9. března").
const _mesicGenitiv = [
  'ledna', 'února', 'března', 'dubna', 'května', 'června', 'července',
  'srpna', 'září', 'října', 'listopadu', 'prosince'
];

class StringsCs extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Slunce je jen v hodinách, kdy aplikace nic neplánuje ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'V příštích dnech' : 'Po zítřku'} už asi o moc slunečněji nebude.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Bojler: nechte ho ohřívat v levných hodinách ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Bojler: nechte ho ohřívat v nejlevnějších hodinách ($window).";
  @override
  String get boilerZonderPanelen =>
      "Bojler: nechte ho ohřívat v nejlevnějších hodinách.";
  @override
  String get boilerVoetZonderPanelen =>
      "Bojler nenastavujte pod 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Start se posunul: oznámení v $tijd bylo zrušeno.";
  @override
  String get pHerinneringMislukt =>
      "Připomenutí se nepodařilo nastavit. Zkuste to znovu.";
  @override
  String get pHeroAllesGeregeld =>
      "Na dnešek je vše vyřízeno.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Připomenout zítra v $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Zítra v $tijd dostanete oznámení.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: na časovač je to zatím moc daleko – nastavte ho zítra od $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Tento čas konce už dnes minul. Vyberte pozdější čas.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "V režimu $scheme má elektřina dodaná do sítě zhruba stejnou hodnotu jako ta, kterou spotřebujete sami. Čas pak hraje roli hlavně kvůli slunci, ne kvůli penězům. Sluneční časy zůstávají.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "V režimu $scheme dostáváte za elektřinu dodanou do sítě pevnou cenu, která je vyšší než cena elektřiny ze sítě. Vlastní spotřeba pak nic neušetří, dokud režim neskončí.";
  @override
  String get terugleverenLevertNiets =>
      "Tady za elektřinu dodanou do sítě nedostanete nic. Každá kWh, kterou spotřebujete sami, ušetří plnou cenu elektřiny.";
  @override
  String get terugleverenMinder =>
      "Tady za elektřinu dodanou do sítě dostanete méně, než stojí elektřina ze sítě. Vlastní spotřeba se tedy vyplatí.";
  @override
  String get terugkoopEigen =>
      "Zde je výkupní cena za elektřinu dodanou do sítě ve vaší vlastní smlouvě s dodavatelem. Zadejte ji u svých cen ($instellingen → $stroomEnPrijs) a aplikace ukáže, co přináší vlastní spotřeba.";
  @override
  String get regelPiekNetbedrijf =>
      "Část poplatku za síť závisí na tom, kolik elektřiny odebíráte najednou. Jak se to měří, určuje váš provozovatel sítě. Mnoho velkých spotřebičů najednou ho obvykle zvyšuje.";
  @override
  String get regelPiekBlokken =>
      "Část poplatku za síť závisí na sjednaném příkonu v každém časovém bloku. Je to průměr vašich pěti nejvyšších čtvrthodin v každém bloku, měřený od října do září. Nad ním platíte příplatek za překročení. Mnoho velkých spotřebičů najednou ho zvyšuje. O změnu sjednaného příkonu můžete požádat provozovatele sítě.";
  @override
  String get piekNotitieAlgemeen =>
      "Jeden po druhém, ne najednou: tak zůstane vaše nejvyšší spotřeba nízká, a s ní i část poplatku za síť.";
  const StringsCs();

  @override
  String get zonnig => 'Slunečný den';
  @override
  String get wisselend => 'Polojasno';
  @override
  String get weinigZon => 'Málo slunce';

  @override
  String get vandaag => 'Dnes';
  @override
  String get morgen => 'Zítra';
  @override
  String get besteMoment => 'Slunce na vašich panelech';

  @override
  String get deelKnop => 'Sdílet s domácností';
  @override
  String get deelOnderwerp => 'Sluneční plán ze SunMoment';
  @override
  String get deelVoet => 'Odhad podle předpovědi počasí, ze SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Dnes' : 'Zítra'} ${sunny ? 'slunečno' : 'polojasno'}, '
      'nejlepší čas $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: zapněte hned, hotovo kolem $klaar.'
      : '$naam: spusťte v $start, hotovo kolem $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Dnes' : 'Zítra'} není dobrý čas pro velké spotřebiče.';
  @override
  String get geenVerwachting =>
      'Pro tento den zatím není předpověď. Podívejte se později.';
  @override
  String get bewaarDeWas => 'Pokud to nepočká, poběží hlavně na elektřinu ze sítě. Zvolte raději program eco: spotřebuje méně elektřiny.';

  @override
  String weekdagKort(int weekday) =>
      const ['Po', 'Út', 'St', 'Čt', 'Pá', 'So', 'Ne'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'pondělí',
        'úterý',
        'středa',
        'čtvrtek',
        'pátek',
        'sobota',
        'neděle',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Příští dny';
  @override
  String get besteLabel => 'nejlepší';
  @override
  String get weekOnzeker => 'Čím dál dopředu, tím nejistější předpověď.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Nechte praní na ${isTomorrow ? 'zítřek' : _denAkuzativ[weekday - 1]}: '
      'to bude víc slunce, kolem $venster '
      '(${onzeker ? 'zatím nejisté' : 'odhad'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'V příštích dnech' : 'Po zítřku'} už asi o moc slunečněji '
      'nebude. Pokud praní nepočká, máte nejlepší šanci '
      '${isToday ? 'dnes' : 'zítra'} kolem $venster (zčásti na vlastní sluneční '
      'energii).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Nechte praní na ${_denAkuzativ[weekday - 1]}${onzeker ? ' (zatím nejisté)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Nejlepší šance: $venster';
  @override
  String get kanaalWeek => 'Nejlepší den na praní (zima)';
  @override
  String get kanaalWeekUitleg =>
      'V neděli večer: nejlepší den na praní v týdnu, v tmavší polovině roku';
  @override
  String weekTitel(int weekday) =>
      'Nejlepší den na praní: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Nejvíc slunce kolem $venster. Zatím nejisté: ten den ráno otevřete aplikaci.';
  @override
  String get weerdata =>
      'Data o počasí: Deutscher Wetterdienst (DWD), globální model ICON, licence CC BY 4.0, převedená SunMomentem do vlastních souborů o počasí (Bunny.net). Na Androidu někdy jako záloha přes Bright Sky. Pro část míst také DMI (HARMONIE DINI) a ECMWF (IFS open data), licence CC BY 4.0, a ve Spojených státech NOAA (HRRR). Na sluneční elektřinu je přepočítává SunMoment. Typický sluneční rok podle místa: PVGIS, © Evropská unie.';
  @override
  String get opnieuw => 'Zkusit znovu';
  @override
  String get brandveilig =>
      'Kvůli bezpečnosti raději nenechávejte spotřebiče běžet, když spíte nebo nejste doma. Časovač používejte jen tehdy, když je to pro váš spotřebič bezpečné. Mějte funkční hlásič kouře.';
  @override
  String get teZonnig => 'Moc optimistická';
  @override
  String get klopte => 'Zhruba seděla';
  @override
  String get teSomber => 'Moc pesimistická';
  @override
  String get bedanktKalibratie => 'Děkujeme. Předpověď se upraví.';
  @override
  String get batterijNotitie =>
      'S domácí baterií záleží na načasování méně: přebytek už ukládá baterie.';
  @override
  String get stekkerbatterijNotitie =>
      'S baterií do zásuvky se načasování pořád vyplatí: při ohřevu vody berou pračka i myčka mnohem víc, než baterie dodá.';
  @override
  String get capaciteitNotitie =>
      'Jeden po druhém, ne najednou: tak zůstane vaše špička pro kapacitní tarif (Flandry) nízká.';
  @override
  String get piekNotitie =>
      'Jeden po druhém, ne najednou: tak zůstane vaše nejvyšší špička v měsíci nízká.';
  @override
  String verouderdeData(String tijd) =>
      'Bez připojení – předpověď naposledy aktualizována: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Zatím žádná nová předpověď – poslední aktualizace: $tijd.';
  @override
  String get taalEnWeergave => 'Jazyk a vzhled';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Jeden směr může mít nejvýš ${panelenAantal(max).replaceFirst(' ', ' ')}. Nejdřív odeberte panely z částí střechy.';
  @override
  String get taalMeertalig => 'Jazyk / Language';
  @override
  String get waarPanelen => 'Kde máte panely?';
  @override
  String get panelenOpDak => 'Na střeše';
  @override
  String get panelenDakStekker => 'Střecha + panely do zásuvky';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof na střeše + $plug do zásuvky, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Střecha';
  @override
  String get stekkerDeel => 'Panely do zásuvky';
  @override
  String deel(int n) => 'Část $n';
  @override
  String get geenAutoBoiler => 'Bez auta a bojleru';
  @override
  String get omvormerVraag => 'Výkon vašeho střídače';
  @override
  String get omvormerUitleg => 'Kolik wattů smí vaše sada dodávat? '
      'Najdete to na střídači nebo v návodu.';
  @override
  String get grpApp => 'Aplikace';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n panel', few: '$n panely', other: '$n panelů');
  @override
  String get timerBereikHint =>
      'Podívejte se, kam až číslo jde, např. 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'Ranní oznámení není naplánované: je vypnuté. Zapněte ho v '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Ranní oznámení není naplánované: telefon je v jiném časovém pásmu '
      'než vaše panely.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Aplikace se naposledy sama aktualizovala: $tijd. To je příliš dávno: '
      'Android ji na pozadí omezuje.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: časovač nastaven';
  @override
  String get alleenStekker => 'Jen panely do zásuvky';
  @override
  String get stekkerStand => 'Jak jsou upevněné?';
  @override
  String get dakRechtop => 'Svisle (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Později: $naam v $tijd';
  @override
  String get heroAllesAan => 'Vše zapnuto. Zbytek proběhne sám.';
  @override
  String get statusStraks => 'Později';
  @override
  String get statusVoorbij => 'Už minulo';
  @override
  String boilerKlok(String from, String to) =>
      'Bojler: nastavte spínací hodiny na $from⁠–⁠$to. Tento čas platí na několik příštích týdnů.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Bojler: nastavte teď spínací hodiny na $from⁠–⁠$to.'
      '${clockChanged ? ' Čas se posunul o hodinu.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Hotovo';
  @override
  String get boilerKlokSeizoen =>
      'Bojler: v těchto týdnech je málo slunce. Nechte ho ohřívat v noci.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Dnes dost slunce.' : 'Zítra dost slunce.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Dnes' : 'Zítra'} na bojler zbude trochu slunce: zbytek půjde ze sítě.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Dnes' : 'Zítra'} na bojler zbude málo slunce: bere elektřinu ze sítě.';
  @override
  String stapVan(int n, int total) => 'Krok $n z $total';
  @override
  String besparingKop(String amount) => 'Asi $amount ročně';
  @override
  String get besparingModelKort =>
      'Od roku 2027, pokud pračka, myčka a sušička běží na vlastní '
      'sluneční energii (průměrná domácnost).';
  @override
  String get besparingModelExtra =>
      'S elektrickým bojlerem nebo elektromobilem to může být '
      '40⁠–⁠370 € ročně.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Pračka, myčka a sušička mohou dohromady přesunout asi '
      '$kwh kWh ročně do slunečných hodin. Kilowatthodina, kterou '
      'spotřebujete sami, má hodnotu asi o $gap vyšší než ta, kterou '
      'pošlete do sítě.';
  @override
  String get besparingAlgemeenExtra =>
      'S elektrickým bojlerem nebo elektromobilem to může být mnohem víc.';
  @override
  String get wattPerPaneelKort => 'Watty na panel (v nabídce, např. 430)';
  @override
  String get codeGekopieerd => 'Kód zkopírován.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widget patří k plné verzi.";
  @override
  String get beurtenVolledig =>
      "Počítání spuštění patří k plné verzi.";
  @override
  String get autoBoilerVolledig =>
      "Auto a bojler patří k plné verzi.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Konec zkušební doby: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Potom už oznámení nepřijdou.";
  @override
  String get meldingenVolledig => 'Oznámení jsou součástí plné verze.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panely teď míří na sever, jak je na tomto místě obvyklé.'
      : 'Panely teď míří na jih, jak je na tomto místě obvyklé.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Večerní oznámení je teď zapnuté ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'včera v $tijd';

  @override
  String get wasmachine => 'Pračka';
  @override
  String get vaatwasser => 'Myčka';
  @override
  String get wasdroger => 'Sušička';

  @override
  String eindtijd(String tijd) => 'Nastavte čas ukončení na $tijd';
  @override
  String startOm(String tijd) => 'Zapněte v $tijd';
  @override
  String get momentVoorbij =>
      'Na celý cyklus ze slunce je už pozdě.';
  @override
  String get zetNuAan => 'Zapněte teď';
  @override
  String get geenApparaten =>
      'V části $instellingen → $grpApparaten vyberte, které spotřebiče se mají plánovat.';
  @override
  String get drogerNaThuiskomst =>
      'Sušičku plánujeme, jen když je někdo doma. Podle vašeho nastavení ale nikdo není doma, když svítí nejvíc slunce.';
  @override
  String get alleenAlsThuis =>
      'Tyto spotřebiče plánujeme, jen když je někdo doma. Podle vašeho nastavení ale nikdo není doma, když svítí nejvíc slunce.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Tak daleko dopředu váš časovač nedosáhne. Nastavte ho zítra od $tijd.'
      : 'Tak daleko dopředu váš časovač nedosáhne. Nastavte ho od $tijd.';
  @override
  String get timerMorgenochtend =>
      'Tak daleko dopředu váš časovač nedosáhne. Nastavte ho zítra ráno.';

  /// In the accusative, as it always follows "za" or "na":
  /// "za 1 hodinu", "za 3 hodiny", "za 6 hodin", "za 6,5 hodiny".
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0hodinu', few: '$h\u00A0hodiny', other: '$h\u00A0hodin');
    return h == 0 ? 'půl hodiny' : '$h,5\u00A0hodiny';
  }

  @override
  String urenKort(int h) => '$h\u00A0h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Nejlepší chvíle pro vaše spotřebiče';
  @override
  String get welkomUitleg =>
      "Aplikace vám ráno řekne, na kolik hodin nastavit časovač. Máte-li solární panely, spotřebič pak za slunečného dne poběží na vaše vlastní slunce, tedy na proud z vašich panelů. Pokud máte levné hodiny, aplikace vám je ukáže.";
  @override
  String get welkomAutoBoiler => "Funguje to i pro váš elektromobil a bojler.";
  @override
  String get besparingModel =>
      'Od roku 2027 ušetří průměrná domácnost se solárními panely odhadem '
      '10⁠–⁠70 € ročně, když pračka, myčka a sušička poběží '
      'na vlastní sluneční energii. S elektrickým bojlerem nebo '
      'elektromobilem to může být 40⁠–⁠370 € ročně.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Pračka, myčka a sušička mohou dohromady přesunout asi '
      '50⁠–⁠220 kWh ročně do slunečných hodin. Kilowatthodina, '
      'kterou spotřebujete sami, má hodnotu asi o $gap vyšší než ta, kterou '
      'pošlete do sítě. To je asi $perYear ročně. S elektrickým bojlerem '
      'nebo elektromobilem to může být mnohem víc.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '$amount €',
        Currency.chf => '$amount CHF',
        Currency.gbp => '$amount £',
        Currency.dkk => '$amount DKK',
      };

  /// Czech writes the currency after the amount: "0,80 Kč".
  @override
  String moneyIso(String iso, String amount) {
    amount = groupThousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$amount ${iso == 'CZK' ? 'Kč' : iso}';
  }

  @override
  String get besparingZonderBedrag =>
      'Pračka, myčka a sušička mohou dohromady přesunout asi '
      '50⁠–⁠220 kWh ročně do slunečných hodin. Kolik to ušetří, '
      'závisí na rozdílu mezi cenou elektřiny a tím, co dostanete za '
      'elektřinu dodanou do sítě.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'V režimu $scheme se elektřina dodaná do sítě započítává proti té, '
      'kterou ze sítě odeberete. Provoz na slunce pak na účtu ušetří málo, '
      'dokud režim neskončí.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Máte ještě starý režim ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Pro nové instalace je uzavřený. Zapněte to, pokud do něj vaše instalace stále spadá: aplikace s ním pak počítá.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Zapnuto: aplikace už nedává rady o penězích, protože s tímto režimem denní doba na účtu mnoho nemění. Sluneční hodiny zůstávají.';
  @override
  String get land => 'Země';
  @override
  String get plaats => 'Místo';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Nizozemsko',
        Country.be => 'Belgie',
        Country.de => 'Německo',
        Country.at => 'Rakousko',
        Country.ch => 'Švýcarsko',
        Country.li => 'Lichtenštejnsko',
        Country.lu => 'Lucembursko',
        Country.gb => 'Spojené království',
        Country.fr => 'Francie',
        Country.dk => 'Dánsko',
        Country.world => 'Jiná země',
      };

  @override
  String get stap1Titel => 'Kde máte panely?';
  @override
  String get stap1Uitleg => "Pro počasí a ceny elektřiny ve vašem místě. Žádná adresa, žádná GPS: stačí místo poblíž.";
  @override
  String get weerdataKort =>
      'Počasí: DWD (CC BY 4.0), na sluneční elektřinu přepočítává SunMoment.';
  @override
  String get opbrengstLink => 'Sedí odhad? Zadejte včerejší výrobu';
  @override
  String get ritmeVraag => 'Jak často chcete oznámení?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Asi 2× týdně',
        NudgeRhythm.some => 'Asi 3× týdně',
        NudgeRhythm.every => 'Každý slunečný den',
      };
  @override
  String get ritmeUitleg =>
      'Aplikace vybere nejslunečnější z příštích dnů. Jedno oznámení platí pro všechny vaše spotřebiče.';
  @override
  String get meldingSub => 'V nejslunečnějších dnech.';
  @override
  String startRond(String tijd) => 'Start kolem $tijd';
  @override
  String get thuiskomVraag => 'Kdy obvykle někdo přijde domů?';
  @override
  String get thuiskomWisselt => 'Různě';
  @override
  String get thuiskomAnderUur => 'Jiná hodina…';
  @override
  String get thuiskomUitleg =>
      'Prádlo se pak vypere ještě na slunce a bude hotové, až přijdete domů. Sušička běží jen tehdy, když je někdo doma.';
  @override
  String proefNog(int days) => 'Zkušební doba: ${_zbyva(days)}';
  @override
  String proefEindigtOm(String tijd) =>
      "Zkušební doba: končí dnes v $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Zkušební doba: končí zítra v $tijd";
  @override
  String get proefVoorbijTitel => 'Vaše zkušební doba skončila';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Koupit' : 'Koupit za $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Koupili jste už dříve? Obnovte nákup.";
  @override
  String get gekocht => 'Koupeno. Děkujeme za podporu.';
  @override
  String get koopMislukt => 'Nákup se nepovedl. Zkuste to prosím později.';
  @override
  String get koopWacht =>
      'Platba se ještě zpracovává. Může to chvíli trvat.';
  @override
  String get winkelWeg =>
      'Obchod Play teď není dostupný. Otevřete Obchod Play, zkontrolujte, že jste přihlášeni, a zkuste to znovu.';
  @override
  String get geenAankoop => "Na tomto účtu Google jsme nenašli žádný nákup. Nekupovali jste pod jiným účtem? Přepněte na něj v Obchodě Play a klepněte znovu.";
  @override
  String get huisTitel => 'Domácnost';
  @override
  String get huisUitleg =>
      'Propojte telefony ve vaší domácnosti. Týdenní karta pak započítá cykly všech na vlastní slunce a uvidíte, co už zapnul někdo jiný. Vše je šifrované, takže to nemůžeme číst.';
  @override
  String get huisStart => 'Zobrazit můj kód';
  @override
  String get huisCodeUitleg =>
      'Pošlete tento kód na druhý telefon a zadejte ho tam v $instellingen → $grpApp → $huisTitel → $huisHebCode. Nesdílejte ho s nikým jiným: kdo má kód, vidí vaše místo a nastavení a může měnit, co sdílíte.';
  @override
  String get huisCodeDelen => 'Sdílet kód';
  @override
  String get huisHebCode => 'Mám kód';
  @override
  String get huisCodeVeld => 'Kód z vaší domácnosti';
  @override
  String get huisCodeFout =>
      'Tento kód není správný. Klepněte na „$huisScan“ a namiřte fotoaparát na QR kód na druhém telefonu, nebo zkopírujte celý kód a klepněte na „$huisPlakken“.';
  @override
  String get huisCodeEigen =>
      'To je vlastní kód tohoto telefonu. Zadejte kód z druhého telefonu.';
  @override
  String get huisKoppelenMislukt =>
      'Propojení se nepodařilo. Zkontrolujte připojení k internetu a zkuste to znovu.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Ve schránce není kód domácnosti. Zkopírujte celý kód a vložte ho znovu.';
  @override
  String get huisBezigBijwerken =>
      'Probíhá aktualizace…';
  @override
  String get huisPlakken => 'Vložit';
  @override
  String get huisKoppelen => 'Propojit';
  @override
  String get huisWelGekoppeld => 'Propojeno.';
  @override
  String get huisOntkoppelen => 'Odpojit';
  @override
  String get huisOntkoppelenVraag =>
      'Odpojit? Ostatní telefony už neuvidí vaše cykly. Co už přišlo, zůstane.';
  @override
  String get huisNietGekoppeld => 'Nepropojeno';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: kód k propojení';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Zatím nepropojeno. Sdílejte kód s druhým telefonem.'
      : 'Propojeno s ${_plural(others, one: '$others dalším telefonem', few: '$others dalšími telefony', other: '$others dalšími telefony')}';
  @override
  String huisLaatst(String when) => 'Naposledy aktualizováno: $when';
  @override
  String huisBericht(String code) =>
      'Propoj svůj SunMoment s mým: $instellingen → $grpApp → $huisTitel → $huisHebCode. Tento kód nesdílej s nikým jiným.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Společně: tento týden $runs× na vlastní sluneční energii';
  @override
  String get widgetProefVoorbij => 'Zkušební doba skončila · otevřete SunMoment';
  @override
  String get volledigTitel => 'SunMoment – plná verze';
  @override
  String get eenmalig => 'Zaplatíte jednou, bez předplatného.';
  @override
  String get geenPlaatsGevonden =>
      'Místo nenalezeno. Zkuste větší město poblíž.';
  @override
  String get schattingBewolking =>
      'Náš zdroj počasí tu nemá měření slunečního svitu. Slunce odhadujeme podle oblačnosti, takže je to méně přesné.';
  @override
  String get aantalPanelen => 'Počet panelů';
  @override
  String get richting => 'Kam panely míří?';
  @override
  List<String> get compass => const [
        'S',
        'SV',
        'V',
        'JV',
        'J',
        'JZ',
        'Z',
        'SZ',
      ];
  @override
  List<String> get compassLong => const [
        'Sever',
        'Severovýchod',
        'Východ',
        'Jihovýchod',
        'Jih',
        'Jihozápad',
        'Západ',
        'Severozápad',
      ];
  @override
  String get tweedeKant => 'Kam míří druhá strana?';
  @override
  String get meerDakvlakken => 'Panely na víc stran';
  @override
  String get meerDakvlakkenUitleg =>
      'Například na východ a západ, nebo plochá a šikmá střecha.';
  @override
  String dakvlak(int n) => 'Část střechy $n';
  @override
  String get dakvlakToevoegen => 'Přidat část';
  @override
  String get dakvlakWeghalen => 'Odebrat část';
  @override
  String get weergave => 'Vzhled';
  @override
  String get themaSysteem => 'Podle telefonu';
  @override
  String get themaLicht => 'Světlý';
  @override
  String get themaDonker => 'Tmavý';
  @override
  String get verdelingVraag => 'Kolik panelů je na každé straně?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: ${panelenAantal(n1).replaceFirst(' ', ' ')} · '
      '$kant2: ${panelenAantal(n2).replaceFirst(' ', ' ')}';
  @override
  String get soortDak => 'Typ střechy';
  @override
  String get dakSchuin => 'Šikmá (${approx('35°')})';
  @override
  String get dakPlat => 'Plochá (${approx('12°')})';
  @override
  String get dakSteil => 'Strmá (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Když ji vyplníte, aplikace počítá pro vaše panely přesněji. Kolik kWh loni vyrobily? Najdete to v aplikaci střídače.';
  @override
  String get jaarOpbrengstKort => 'Loňská výroba (nepovinné)';
  @override
  String get jaarOpbrengstFout => 'Zadejte celé číslo, například 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'To je na tyto panely neobvyklé číslo. Zkontrolujte počet nul.';
  @override
  String get batterijVraag => 'Máte baterii na sluneční elektřinu?';
  @override
  String get batterijNee => 'Ne';
  @override
  String get batterijThuis => 'Domácí baterie';
  @override
  String get batterijStekker => 'Baterie do zásuvky';
  @override
  String get batterijStekkerUitleg => 'Máte obojí? Vyberte obojí.';
  @override
  String get stap3Titel => 'Které spotřebiče mají běžet na sluneční energii?';
  @override
  String get timerVraag => 'Jaký časovač má vaše pračka?';
  @override
  String get timerVraagVaatwasser => 'Jaký časovač má vaše myčka?';
  @override
  String get zelfdeTimerVaatwasser => 'Myčka má stejný časovač jako pračka';
  @override
  String get timerVraagDroger => 'Jaký časovač má vaše sušička?';
  @override
  String get zelfdeTimerDroger => 'Sušička má stejný časovač jako pračka';
  @override
  String get eigenApparaatToevoegen => 'Přidat vlastní spotřebič';
  @override
  String get eigenApparaatAanpassen => 'Vlastní spotřebič';
  @override
  String get eigenVoorbeelden => 'Rychlý výběr:';
  @override
  String get eigenNaam => 'Název';
  @override
  String get eigenNaamHint => 'Např. domácí pekárna';
  @override
  String get eigenVermogen => 'Kolik wattů? Podívejte se na štítek spotřebiče.';
  @override
  String get eigenDuur => 'Jak dlouho běží?';
  @override
  String get eigenPiekDuur => 'Jak dlouho trvá nejnáročnější část?';
  @override
  String get eigenPiekVraag => 'Kdy odebírá nejvíc?';
  @override
  String get eigenPiekGelijk => 'Zhruba stejně celou dobu';
  @override
  String get eigenPiekBegin => 'Hlavně na začátku (ohřev)';
  @override
  String get eigenTimerVraag => 'Jaký má časovač?';
  @override
  String get eigenWegVraag => 'Může běžet, když nikdo není doma?';
  @override
  String get eigenNietVoor =>
      'Ne pro topidlo, varnou desku, fritézu ani žehličku: ty nesmí běžet bez dozoru.';
  @override
  String get weghalen => 'Odebrat';
  @override
  String get wijzigingenBewaren => 'Uložit změny?';
  @override
  String get weggooien => 'Zahodit';
  @override
  String get voorbeeldEbike => 'Baterie elektrokola';
  @override
  String get voorbeeldOntvochtiger => 'Odvlhčovač';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0hodina', few: '$h\u00A0hodiny', other: '$h\u00A0hodin');
    final ms = _plural(m, one: '$m\u00A0minuta', few: '$m\u00A0minuty', other: '$m\u00A0minut');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs a $ms';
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
  String get timerKlaarOver => 'Konec za … h';
  @override
  String get timerStartOver => 'Start za … h';
  @override
  String get timerEindtijd => clockTexts('Čas ukončení (např. hotovo ve 14:00)');
  @override
  String get timerGeen => 'Bez časovače';
  @override
  String get timerBereik => 'Na kolik hodin nejvýš jde časovač nastavit?';
  @override
  String get thuisVraag =>
      'Je přes den obvykle někdo doma, kdo zapne spotřebiče?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ano: aplikace vybere pro každý spotřebič nejslunečnější čas dne. '
          'Zapnete ho sami, nebo použijete časovač. Sušička může běžet i přes '
          'den.'
      : 'Ne: pračka a myčka dostanou nastavení časovače, takže poběží na '
          'slunce, zatímco jste pryč. Sušička počká, až budete doma: je '
          'bezpečnější být u toho. Díky večernímu oznámení víte už večer '
          'předem, jak časovač nastavit.';
  @override
  String get infoStekkerTitel => 'Co jsou panely do zásuvky?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Panely do zásuvky (balkonová elektrárna) jsou pár panelů, které sami '
      'zapojíte do zásuvky. ${general ? 'Kolik wattů je povoleno, se liší podle země.' : 'Dohromady smějí dodávat nejvýš $watts wattů.'}\n\n'
      'V části „$omvormerVraag“ vyberte, kolik wattů smí vaše sada dodávat. '
      'Máte panely i na střeše? Pak to platí jen pro panely do zásuvky, '
      'ne pro střechu.';
  @override
  String get infoBatterijTitel => 'Domácí baterie, nebo baterie do zásuvky?';
  @override
  String get infoBatterij =>
      'Domácí baterie: velká baterie (často 5 až 15 kWh), kterou zapojí '
      'instalační firma. Přes den uloží velkou část vaší sluneční elektřiny.\n\n'
      'Baterie do zásuvky: menší baterie (často 1 až 3 kWh), kterou sami '
      'zapojíte do zásuvky. Většinou dodává nejvýš 800 wattů. Kolik wattů je povoleno, se liší podle země.\n\n'
      'Můžete mít obojí. Pak vyberte obojí.\n\n'
      'Co to znamená pro aplikaci? S domácí baterií záleží na načasování '
      'méně: přebytek už ukládá baterie. Jen s baterií do zásuvky se '
      'načasování pořád vyplatí: pračka při ohřevu vody bere asi '
      '2 000 wattů, mnohem víc, než baterie dodá.\n\n'
      'Výpadek proudu? Baterie napájí dům jen tehdy, když byla instalována se záložním výstupem. Zeptejte se instalační firmy.';
  @override
  String get infoThuisTitel => 'Proč tato otázka?';
  @override
  String get infoThuis =>
      'Vaše odpověď mění plán takto:\n\n'
      '• Ano: aplikace vybere pro každý spotřebič nejslunečnější čas. '
      'Zapnete ho sami, nebo použijete časovač.\n\n'
      '• Ne: pračka a myčka dostanou nastavení časovače, takže poběží na '
      'slunce, zatímco jste pryč. Sušičku aplikace plánuje jen na dobu, kdy '
      'jste doma: je bezpečnější být u toho. Díky večernímu oznámení víte '
      'už večer předem, jak časovač nastavit.\n\n'
      '• Přes den spotřebovávají solární elektřinu i vaše lednice, router a další spotřebiče. '
      'Pro pračku pak zbývá méně. '
      'Když je někdo doma, je tato spotřeba vyšší: aplikace počítá asi se 400\u00A0watty, jinak s 250\u00A0watty. '
      'Proto aplikace pak plánuje o něco opatrněji.';
  @override
  String get auto2Vraag => "Nabíjíte doma i druhý elektromobil?";
  @override
  String get auto2ThuisVraag => "Kdy je druhé auto přes den doma?";
  @override
  String get auto2Uitleg =>
      "Druhé auto dostane slunce, které zbude, když nabíjí první. Levné hodiny a oznámení zůstávají prvnímu autu.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Druhé auto: nastavte nabíjecí proud na $amps\u00A0A, od $from do $to. Asi $kwh\u00A0kWh z vaší střechy.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Druhé auto: je přece jen doma? Pak od $from do $to, $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Druhé auto: dnes po prvním autě zbude příliš málo slunce."
      : "Druhé auto: zítra po prvním autě zbude příliš málo slunce.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: nastavte nabíječku nebo aplikaci auta na $amps A (nabíjecí proud), od $from do $to. Asi $kwh kWh z vaší střechy.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Auto a bojler' : (car ? 'Elektromobil' : 'Bojler');
  @override
  String get autoNiet =>
      'Auto: dnes už nezbývá dost slunce. Nabíjejte, kdy se vám to hodí.';
  @override
  String get autoVoorbij =>
      'Auto: dnešní slunce už skončilo. Nabíjejte, kdy se vám to hodí.';
  @override
  String get boilerVoet =>
      "V zimě málo teplé vody? Přidejte druhý blok v noci. Bojler nenastavujte pod 60 °C.";
  @override
  String get autoVraag => 'Nabíjíte doma elektromobil?';
  @override
  String get autoGeen => 'Ne';
  @override
  String get auto1Fase => "Ano, jednofázově (1\u00A0fáze)";
  @override
  String get auto3Fasen => "Ano, třífázově (3\u00A0fáze)";
  @override
  String get ampVraag => "Jakým proudem (A na fázi) se vaše auto nabíjí? Zvolte nižší z hodnot auta a nabíječky.";
  @override
  String get boilerVraag =>
      'Máte bojler na spínací hodiny, nebo tepelné čerpadlo se zásobníkem teplé vody?';
  @override
  String get boilerGeen =>
      "Ne, nebo nevím";
  @override
  String get boilerElektrisch => 'Elektrický bojler';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solární bojler s elektrickou topnou vložkou';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Tepelné čerpadlo s vlastním programem teplé vody";
  @override
  String get ja => 'Ano';
  @override
  String get nee => 'Ne';
  @override
  String get meldingKnop => 'Posílat mi oznámení za slunečných dnů';
  @override
  String get zonderMelding => 'Zobrazit můj plán';
  @override
  String get verder => 'Dále';
  @override
  String get terug => 'Zpět';
  @override
  String get klaar => 'Hotovo';

  @override
  String get instellingen => 'Nastavení';
  @override
  String get meldingen => 'Oznámení';
  @override
  String get ochtendmelding => 'Ranní oznámení';
  @override
  String get tijdOchtendmelding => 'Čas ranního oznámení';
  @override
  String get tijdAvondmelding => 'Čas večerního oznámení';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Vyberte čas od 16:00. Oznámení o půlnoci zmizí; plán pak najdete v aplikaci.');
  @override
  String get avondmelding => 'Večerní oznámení: plán na zítřek';
  @override
  String get privacyBronnen => 'Soukromí a zdroje';
  @override
  String get privacyTekst =>
      'Nepotřebujete účet. Aplikace nám neposílá žádné údaje o vás, které bychom mohli číst. Číst můžeme jen zpětnou vazbu, kterou sami odešlete.\n\nPředpověď počasí si telefon vyžádá sám (data meteorologických služeb, například německé DWD). Předpověď platí pro vaše vlastní místo a aplikace ji spojí s vašimi vlastními panely, střechou a spotřebiči. V každé zemi si ji aplikace bere nejdřív z našich vlastních souborů počasí u Bunny.net (evropská firma). Aby vaše poloha zůstala soukromá, telefon si tam stáhne počasí pro velkou oblast. Z něj si telefon sám vybere předpověď pro vaše vlastní místo, čtverec asi 10 km. Nikdo tak nedostane vaši přesnou polohu, a předpověď je přesto místní. Když naše soubory počasí selžou, telefon s Androidem se zeptá Bright Sky. Aplikace přitom posílá vaši polohu zaokrouhlenou na oblast asi 10 km. Jako u každého požadavku na internetu vidí dotázaná služba počasí vaši IP adresu.\n\nNa iPhonu nebo iPadu si aplikace bere počasí jen z našich vlastních souborů počasí u Bunny.net, v každé zemi.\n\nBez propojení zůstávají všechna vaše nastavení v telefonu. Když propojíte domácnost, přenášejí se vaše vlastní cykly šifrovaně přes náš malý skript u Bunny.net; nemůžeme je číst. Když propojíte domácnost, přenášejí se šifrovaně také nastavení vašeho domu (třeba místo, střecha, spotřebiče a smlouva), aby je člen domácnosti mohl převzít jedním tlačítkem. Nemůžeme je číst. Dále se přenáší, který spotřebič jste dnes označili jako Už hotovo. To se nikdy nepočítá jako úspora.\n\nS dynamickým tarifem telefon také stahuje z Bunny.net soubor s cenami vaší cenové zóny. V Austrálii (kromě Západní Austrálie a Severního teritoria) je to soubor vašeho regionu trhu NEM. Když si v Dánsku vyberete provozovatele sítě, stáhne i jeho soubor s tarify. Vaše místo se neodesílá. Při každém požadavku, i na Androidu, vidí služba vaši IP adresu, jako u každého webu.';
  @override
  String get privacyTekstKoppelen =>
      "Když propojíte elektroměr, střídač nebo baterii, telefon je čte jen tehdy, když je aplikace otevřená: většinou přímo ve vaší vlastní wifi, u několika značek přes službu výrobce, s klíčem, který si tam sami vytvoříte. Tento klíč jde jen k tomu výrobci, ne k nám. Když propojíte i domácnost, posílá se šifrovaně i adresa zařízení (bez klíče) a jeho naměřené hodnoty.";
  @override
  String get privacyVerklaring => 'Úplné zásady ochrany soukromí';
  @override
  String get ossLicenties => 'Licence open source';
  @override
  String get weerdataLicentie => 'Licence dat o počasí (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Oznámení pro SunMoment jsou vypnutá. Zapněte je v nastavení aplikace.';

  @override
  String klaarRond(String tijd) => 'hotovo kolem $tijd, až přijdete domů';

  @override
  String get gedaan => 'Zapnuto';
  @override
  String get widgetMeerApparaten => 'Další spotřebiče';
  @override
  String mijlpaal(int n) =>
      'Milník: váš $n. cyklus na vlastní sluneční energii.';
  @override
  String zonweek(int n) => n == 0
      ? 'Tento týden zatím nic na vlastní sluneční energii'
      : 'Tento týden $n× na vlastní sluneční energii';
  @override
  String get huisVol =>
      'Tato domácnost je plná: vejde se do ní 8 telefonů. Staré telefony, které nebyly odpojeny, se počítají ještě 90 dní. Nechcete čekat? Klepněte na „$huisNieuweCode“ a pošlete nový kód ostatním.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Teď nemůžete zaplatit? Používejte SunMoment zdarma.";
  @override
  String get gratisVragenTitel =>
      "Používat SunMoment zdarma";
  @override
  String get gratisVragenUitleg =>
      "Každý si zaslouží chytře využívat vlastní slunce nebo levné hodiny, i když je zrovna peněz málo. Každou kWh vlastní solární elektřiny, kterou sami spotřebujete, nemusíte brát ze sítě. Proto můžete SunMoment používat i zdarma. Dostanete na tomto telefonu všechno a na nic se vás nebudeme ptát.";
  @override
  String get gratisVragenUitleg2 =>
      "Až na tom budete líp, můžete si ho kdykoli koupit nebo dát spropitné ($instellingen → $volledigTitel). Pomůžete tím i dalším, kteří si to zatím nemohou dovolit.";
  @override
  String get gratisVragenJa =>
      "Používat zdarma";
  @override
  String get gratisGekozen =>
      "SunMoment používáte zdarma. Jsme rádi, že jste s námi.";
  @override
  String get gratisGekozenKort =>
      "SunMoment používáte zdarma.";
  @override
  String get tochKopen =>
      "Přece jen koupit";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Můžete si teď SunMoment koupit?";
  @override
  String get gratisVraagTekst =>
      "SunMoment už nějakou dobu používáte zdarma. Můžete teď zaplatit? Jedním nákupem pomůžete aplikaci dál a také lidem, kteří si to nemohou dovolit. Pokračovat zdarma je také v pořádku; pak se nic nezmění.";
  @override
  String get gratisDoorgaan =>
      "Pokračovat zdarma";
  @override
  String get nietMeerVragen =>
      "Už se neptat";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Počasí: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Počasí: KNMI a německá meteorologická služba (DWD)";
  @override
  String get knmiBron => "Zdroj: KNMI, CC BY 4.0, upraveno";
  @override
  String bronBewerkt(String bron) =>
      "Zdroj: $bron, upraveno";
  @override
  String weerKortVan(String namen) => 'Počasí: $namen';
  @override
  String get dmiBron => "Zdroj: DMI, CC BY 4.0, upraveno";
  @override
  String get ecmwfBron =>
      'Tato služba vychází z dat a produktů European Centre for Medium-Range Weather Forecasts (ECMWF). Zdroj: www.ecmwf.int, licence CC BY 4.0, upravil SunMoment. ECMWF neodpovídá za chyby ani mezery v datech, za jejich dostupnost ani za škody vzniklé jejich použitím.';
  @override
  String get noaaBron => "Zdroj: NOAA (HRRR), upraveno";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Vyberte svou značku";
  @override
  String get koppelMerkNietInProef =>
      "Tato značka není součástí této zkoušky. Aplikace z ní nečte data. Odpojte ji tady.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment tuto značku na dálku dočasně vypnul. Aplikace teď toto zařízení nečte. Jakmile bude značka znovu zapnutá, čtení bude pokračovat samo; nemusíte nic dělat.";
  @override
  String get koppelNieuwereVersie =>
      "Tato propojení pocházejí z novější verze aplikace. Aktualizujte aplikaci, abyste je mohli změnit.";
  @override
  String get koppelModbusWaarschuwing =>
      "Přečtěte si to, než zapnete Modbus. Modbus nemá heslo. Když je zapnutý, může každé zařízení ve vaší domácí síti, i zařízení hosta nebo napadené zařízení, číst váš střídač a u mnoha modelů také měnit nastavení. Zvolte „jen čtení“, pokud to vaše zařízení umí. Neotvírejte v routeru žádný port k tomuto zařízení. Pokud Modbus už používá nabíječka nebo energetický manažer, zeptejte se nejdřív své instalační firmy. Až spojení přestanete používat, Modbus zase vypněte: odpojení v SunMoment to neudělá. Nejste si jistí? Nechte ho vypnutý; aplikace funguje i bez spojení.";
  @override
  String get koppelModbusZelfAan =>
      "Zapnu to já";
  @override
  String get koppelModbusUit =>
      "Až Modbus přestanete používat, vypněte ho ve svém zařízení.";
  @override
  String get koppelTesterMededeling =>
      "Testujete zkušební verzi. Tato značka ještě nebyla vyzkoušena na skutečném zařízení. Aplikace jen čte naměřené hodnoty a neposílá žádná nastavení. Pokud musíte na svém zařízení něco zapnout, přečtěte si nejdřív varování u toho kroku a po testu to zase vypněte, pokud to nechcete nechat. Nikdy kvůli tomuto testu nevypínejte heslo. Když se něco pokazí nebo si nejste jistí: přestaňte a napište nám e-mail. Účast je zdarma a dobrovolná; skončit můžete kdykoli.";
  @override
  String get koppelVerslagUitleg =>
      "Tlačítkem „Poslat zprávu z testu“ posíláte společnosti Gala Apps: značku, model, firmware, port a zaokrouhlené naměřené hodnoty. Žádnou IP adresu a žádné sériové číslo. Vidíme také jméno a e-mailovou adresu nebo číslo, ze kterého ji posíláte. Používáme ji ke zlepšení propojení a k záznamu, že značka funguje na skutečném zařízení. Vaši zprávu smažeme nejpozději po 12 měsících; samotnou zprávu z testu uchováme bez vašeho jména a adresy. Odeslání je dobrovolné; odesláním dáváte souhlas. Odvolání nebo smazání: napište nám e-mail.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Jak tomu říká vaše značka?";
  @override
  String get timerMerkIntro =>
      "Z návodů, které jsme četli. Klepněte na svou značku.";
  @override
  String timerMerkNaam(String naam) =>
      "V návodu se to jmenuje „$naam“.";
  @override
  String timerMerkKies(String keuze) =>
      "V aplikaci zvolte: „$keuze“.";
  @override
  String get timerMerkStapHalf =>
      "Tento spotřebič se nastavuje po půlhodinách.";
  @override
  String get timerMerkStapUur =>
      "Tento spotřebič se nastavuje po hodinách.";
  @override
  String timerMerkMax(String uren) =>
      "Nastavit jde až $uren dopředu.";
  @override
  String timerMerkMin(String uren) =>
      "Nejkratší doba je $uren.";
  @override
  String get timerMerkBron =>
      "Pochází to z návodu nebo stránky nápovědy značky. Jiný model může fungovat jinak. Pak se podívejte do návodu ke spotřebiči.";
  @override
  String get timerHulpMerkNiet =>
      "Vaše značka tu není? Každá značka tomu říká jinak. Podívejte se do návodu ke spotřebiči.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Jen když je někdo doma";
  @override
  String get thuisAlleenUit =>
      "Smí běžet s časovačem, i když nejste doma.";
  @override
  String get thuisAlleenAan =>
      "Pak tento spotřebič plánujeme jen tehdy, když je někdo doma. V den, kdy nejste doma, počká, až se vrátíte.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: zapněte těsně před odchodem. Slunce: ${approxPercent(pct)} (po návratu ${approxPercent(later)}). Jen pokud je to pro tento spotřebič bezpečné.";
  @override
  String zodraThuis(String name) =>
      "$name: zapněte hned po návratu domů. S každou další hodinou je slunce méně.";
  @override
  String get avondMaaktNietUit =>
      "Když se vrátíte domů, slunce už skoro nesvítí. Pak nezáleží na tom, v kolik něco zapnete.";
  @override
  String get eerderWegHint =>
      "Odcházíte dřív? Nechte si oznámení posílat dřív.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: dnes přes den nikdo není doma."
      : "$names: zítra přes den nikdo není doma.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Zítra je někdo doma a předpověď hlásí slunce."
      : "${const ['V pondělí', 'V úterý', 'Ve středu', 'Ve čtvrtek', 'V pátek', 'V sobotu', 'V neděli'][weekday - 1]} je někdo doma a předpověď hlásí slunce.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "V „$tegel“ je uvedeno, že ${const ['v pondělí', 'v úterý', 've středu', 've čtvrtek', 'v pátek', 'v sobotu', 'v neděli'][weekday - 1]} je přes den někdo doma.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Jste o víkendu doma? Nastavte to v „$tegel“. Pak naplánujeme sušičku i na tyto dny."
      : "Jste o víkendu doma? Nastavte to v „$tegel“. Pak na tyto dny naplánujeme i to, co čeká, až bude někdo doma.";
  @override
  String get weekendInstellen => "Nastavit víkend";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Vaše baterie do zásuvky bude plná kolem $tijd. Co zapnete potom, poběží na slunce, které by jinak šlo do sítě.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Předpoklad aplikace: vaše baterie do zásuvky ${kw == null ? '' : 'nabíjí a vybíjí až $kw kW a '}dává domu proud, když ho potřebuje. Dodává pořád stejný výkon? Pak je chvíle po jejím nabití ještě důležitější.";
  @override
  String get accuStekkerGrootteVraag =>
      "Jak velká je vaše baterie do zásuvky?";
  @override
  String get accuStekkerZonderGrootte =>
      "Bez velikosti aplikace neřekne, kdy bude plná. Velikost najdete v aplikaci nebo návodu vaší baterie.";
  @override
  String get accuStekkerHint =>
      "Vyplňte velikost a aplikace řekne, kdy bude plná.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Počítáno bez vaší baterie do zásuvky. Proto tu není žádná částka. Zadejte její velikost v části $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "S baterií do zásuvky se jako úspora počítá to, o kolik méně si dům vezme ze sítě než při cyklu v běžnou dobu (start mezi $van a $tot). Aplikace to počítá po půlhodinách, i s baterií.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Za slunečných dnů vycházejí vaše slunce a levné hodiny většinou na stejnou dobu: kolem poledne. Proto vám tento plán pomůže i s dynamickou smlouvou.";
  @override
  String voorproefGeld(String money) =>
      "Podle vašeho tarifu to má hodnotu ${approx(money)} ročně.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Podle vašeho tarifu to má od roku $year hodnotu ${approx(money)} ročně.";
  @override
  String get voorproefZonderKosten =>
      "Platíte poplatek za přetoky? Zadejte ho a aplikace ho započítá.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Ve 4 dnech z 5 vyrobily vaše panely nejvýš o ${percent(pct)} více nebo méně, než se čekalo. Vyplývá to ${_plural(dagen, one: 'z $dagen zadaného dne', few: 'z $dagen zadaných dnů', other: 'z $dagen zadaných dnů')}.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Nabíjíte doma elektromobil, nebo máte bojler? Spotřebují hodně elektřiny. Aplikace vám pak řekne i nejlevnější hodiny pro ně.'
      : boiler
      ? 'Nabíjíte doma elektromobil, nebo máte bojler? Spotřebují hodně elektřiny. Aplikace je pak naplánuje také podle vašeho slunce.'
      : 'Nabíjíte doma elektromobil? Aplikace vám pak řekne i to, kdy je nabíjení nejlevnější.';
  @override
  String get grootTijdschakelaar =>
      'Čas nastavíte jednou. Pak platí na několik příštích týdnů.';
  @override
  String kanAltijdBij(String group) =>
      'Změnit to můžete kdykoli v $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: nabíjet můžete od $from do $to, proudem $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Načítám váš den…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Potáhněte obrazovku dolů a zkuste to znovu.";
  @override
  String get verouderdOnlineVervolg =>
      "Nemusíte nic dělat: nová předpověď přijde sama. Do té doby je plán méně jistý.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Vaše nastavení nejde přečíst";
  @override
  String get instellingenOnleesbaarTekst =>
      "Aplikace teď nemůže přečíst vaše nastavení. Zkuste to znovu. Nejde to? Pak aplikaci nastavte znovu. Můžete nám také poslat hlášení.";
  @override
  String get opnieuwInstellen =>
      "Nastavit znovu";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika zatím není zahrnuta. Pro elektřinu, kterou dodáváte do sítě, tam platí jiná pravidla než na francouzské pevnině.';
  @override
  String get tariefBandUitleg =>
      'Vaši úsporu aplikace počítá s vaší cenou za levné hodiny výše, ne s touto cenou.';
  @override
  String get tariefBandLeeg =>
      'Výše vyplňte svou cenu za levné a drahé hodiny.';
  @override
  String get tariefUurUitleg =>
      'Kolik v průměru platíte za kWh, včetně daní a DPH. Tedy nejen to, co se přičítá k burzovní ceně.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Až do roku $jaar včetně jste ještě měli saldování. Cykly z té doby se započítávají jen do poplatku za přetoky."
      : "Až do roku $jaar včetně jste ještě měli saldování. Cykly z té doby se do úspory nepočítají.";
  @override
  String get koopPuntAuto => "Nabíjení auta v levných hodinách";
  @override
  String get koopPuntKlein => "Kdy vaše solární elektřina stačí na nabíjení a malé spotřebiče";
  @override
  String get proefNietGestartKort => "Bezplatná zkušební doba ještě nezačala";
  @override
  String get proefWachtGoedkeuring =>
      "Bezplatná zkušební doba ještě čeká na schválení. Je to účet dítěte? Pak ji musí nejdřív schválit rodič na svém zařízení. Nic za ni neplatíte.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Burzovní cena je ${isToday ? "dnes" : "zítra"} od $van do $tot pod nulou. Přesto je jiná doba levnější, protože poplatky za síť jsou v těchto hodinách vyšší.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Burzovní cena je teď pod nulou, do $tot. Přesto je jiná doba levnější, protože poplatky za síť jsou v těchto hodinách vyšší.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "V Německu je burzovní cena ${isToday ? "dnes" : "zítra"} $uren pod nulou.";
  @override
  String get deMeestalNl => "V Nizozemsku tomu tak pak většinou je také.";
  @override
  String get deMeestalBe => "V Belgii tomu tak pak většinou je také.";
  @override
  String get deAdviesDynamisch =>
      "S dynamickou smlouvou v tu dobu raději nedodávejte do sítě. Případně vypněte střídač v jeho aplikaci. Velké spotřebiče pouštějte v těchto hodinách.";
  @override
  String get deAdviesVast =>
      "S pevnou cenou nebo se saldováním nemusíte nic dělat. Prostě využívejte vlastní solární elektřinu.";
  @override
  String deGoedkoopst(String uren) =>
      "Podle německé ceny jsou tři nejlevnější hodiny $uren. Většinou jsou nejlevnější i pro vás.";
  @override
  String get deBron =>
      "Podle německé burzovní ceny, ne vaší vlastní ceny. Zdroj: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Zdroj: německá burzovní cena, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "V Rakousku může burzovní cena pak také klesnout pod nulu.";
  @override
  String get deKanOokCh =>
      "Ve Švýcarsku může burzovní cena pak také klesnout pod nulu.";
  @override
  String get deKanOokCz =>
      "V Česku může burzovní cena pak také klesnout pod nulu.";
  @override
  String get de51Nieuw =>
      "Novější instalace v těchto hodinách možná nedostanou žádnou platbu za elektřinu dodanou do sítě. Spotřebujte nebo uložte v tu dobu vlastní solární elektřinu.";
  @override
  String get de51Mogelijk =>
      "Byla vaše instalace uvedena do provozu 25. února 2025 nebo později? Pak v těchto hodinách možná nedostanete žádnou platbu za elektřinu dodanou do sítě. Spotřebujte nebo uložte v tu dobu vlastní solární elektřinu.";
  @override
  String get deNieuwVraag =>
      "Instalace uvedená do provozu 25. února 2025 nebo později";
  @override
  String get deNieuwUitleg =>
      "Pak v hodinách s burzovní cenou pod nulou možná nedostanete žádnou platbu za elektřinu dodanou do sítě.";
  @override
  String de60Voorstel(String watt) =>
      "Návrh: 60\u00A0% výkonu, $watt. Nové instalace bez chytrého měřiče často nesmějí dodávat víc. Změňte to, pokud je to u vás jinak.";
  @override
  String get deVanaf2027Vraag =>
      "Instalace uvedená do provozu 1. ledna 2027 nebo později";
  @override
  String get deVanaf2027Uitleg =>
      "Pak často smíte do sítě dodávat nejvýš 50\u00A0% výkonu místo 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Návrh: 50\u00A0% výkonu, $watt. Instalace spuštěné od roku 2027 často nesmějí dodávat víc, dokud nemají chytrý elektroměr s řídicí jednotkou. Změňte to, pokud je to u vás jinak.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Návrh: 50\u00A0% výkonu, $watt. Instalace od 20\u00A0kWp spuštěné od roku 2027 často nesmějí dodávat víc ani s chytrým elektroměrem. Změňte to, pokud je to u vás jinak.";
  @override
  String get netUrenTitel =>
      "Levné hodiny sítě (§ 14a, modul 3)";
  @override
  String get netUrenUitleg =>
      "Máte u provozovatele sítě časově proměnný síťový poplatek pro tepelné čerpadlo, nabíječku nebo domácí baterii? Vyberte svého provozovatele sítě. Pokud v seznamu není, zadejte levné hodiny z jeho ceníku.";
  @override
  String get netUrenOpRekening =>
      'Na vyúčtování elektřiny hledejte slovo „Netzbetreiber“. Může to být jiná firma než váš dodavatel.';
  @override
  String get netUrenZoek =>
      'Hledat podle názvu nebo místa';
  @override
  String get netUrenOmgeving =>
      'Ve vašem okolí';
  @override
  String get netUrenAlle =>
      'Všichni provozovatelé sítě';
  @override
  String netUrenVanafDag(String datum) =>
      "Od $datum závisí váš síťový poplatek na denní době. Aplikace pak plánuje do levnějších hodin.";
  @override
  String get netUrenZelf =>
      'Hodiny této firmy v aplikaci nejsou. Zadejte je z ceníku.';
  @override
  String get netUrenToevoegen =>
      "Přidat hodiny";
  @override
  String get netUrenGeen =>
      "Nevyplněno";
  @override
  String get deAdviesEigenApp =>
      "Podívejte se do své aplikace s cenami; je-li tam cena záporná, raději nedodávejte do sítě.";
  @override
  String get gbMeterOpGmt => 'Můj elektroměr zůstává celý rok na GMT';
  @override
  String get gbWintertijdUren =>
      "Některé elektroměry zůstávají celý rok na zimním čase (GMT). Vaše levné hodiny pak v létě začínají podle hodin o hodinu později. Podívejte se na vyúčtování nebo se zeptejte dodavatele.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Vaše baterie se nabíjí pomaleji, než dává slunce. Už zhruba od $tijd jde část vašeho slunce do sítě: dobrá chvíle pro vaše spotřebiče.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Teplá voda: v těchto týdnech je málo slunce. Nechte tepelné čerpadlo jet podle vlastního programu.";
  @override
  String get warmtepompBoilerVoet =>
      "Má vaše tepelné čerpadlo program, který občas ohřeje vodu víc než obvykle (proti legionele, to je bakterie)? Nechte ho zapnutý.";
  @override
  String get boilerBalkonDal =>
      "Bojler: váš balkonový panel je na bojler příliš malý. Nechte ho ohřívat v levných hodinách.";
  @override
  String get boilerBalkonEenPrijs =>
      "Bojler: váš balkonový panel je na bojler příliš malý. Čas na váš účet nemá vliv.";
  @override
  String get boilerBalkonNacht =>
      "Bojler: váš balkonový panel je na bojler příliš malý. Nechte ho ohřívat v noci.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "Je to odhad: aplikace neví, jak je vaše baterie nabitá. Zkontrolujte stav nabití a zadejte ho do aplikace ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Dnes navíc: ${approxKwh(kwh)} na velké spotřebiče.'
      : 'Zítra navíc: ${approxKwh(kwh)} na velké spotřebiče.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Pokud to nepočká: hlídejte baterii.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Zítra na čase nezáleží';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Vaše baterie zítra ze slunce skoro nic nedostane.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Je ve smlouvě uvedeno „dynamický“, nebo ukazuje aplikace vašeho dodavatele cenu za každou hodinu nebo čtvrthodinu? Pak zvolte „$contractUur“.";
  @override
  String get contractUurWel =>
      "Aplikace každý den stáhne hodinové ceny pro vaši oblast a řekne vám, kdy vaše spotřebiče běží nejlevněji.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Hodiny ve vašem telefonu jdou špatně. V nastavení telefonu zvolte automatický čas, pak budou časy v aplikaci správné.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Večerní oznámení v posledních dnech ${_plural(n, one: 'jednou', few: '${n}krát', other: '${n}krát')} nepřišlo. Často telefon aplikaci zastaví, aby šetřil baterii.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funguje, když jsou oznámení zapnutá ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (hodiny spotřebiče ještě nepřestavené? Pak $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Vysvětlení: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Toto číslo patří k vašemu dřívějšímu místu a tady se nepočítá. Až budete vědět, kolik vaše panely vyrobily tady za rok, vyplňte to.";
  @override
  String get wegVervangVraag =>
      "Tuto cestu už máte naplánovanou. Chcete ji nahradit novou?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Plán se teď nepodařilo připravit. Nejde o problém s připojením k internetu. Zkuste to znovu.";
  @override
  String get autoNietMorgen =>
      "Auto: zítra nebude dost slunce na nabíjení. Nabíjejte, kdy se vám to hodí.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Vaše baterie: zítra večer ${approxKwh(kwh)}${ochtend ? ', vystačí do rána' : tot == null ? '' : ', vystačí do ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: zítra večer z baterie, od $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Zítra platí celý den váš nízký tarif. Na čase nezáleží.';
  @override
  String get frSeizoenUren =>
      'Ve Francii se vaše levné hodiny mohou v létě a v zimě lišit. Zkontrolujte je na vyúčtování, když se mění sezóna (1. dubna a 1. listopadu).';
  @override
  String get landVraagPerioden =>
      'Je na vašem vyúčtování jiná cena za kWh pro P1, P2 a P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'dnes $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Dvoutarif";
  @override
  String get tariefTijdvakken => "Tarif podle denní doby";
  @override
  String get tariefNachtLaag => "Velmi levný noční tarif";
  @override
  String get tariefMiddag => "Levné polední hodiny";
  @override
  String get tariefNetUren => "Síťový poplatek podle denní doby";
  @override
  String get salderenNaam => "saldování";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Uplatnit kód';
  @override
  String get huisTeGroot =>
      'Je toho příliš mnoho ke sdílení. Ostatní v domácnosti teď neuvidí nové cykly z tohoto telefonu. Zkuste to později znovu.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "V $tijd jste zadali stav: asi $kwh\u00A0kWh. Od té chvíle s ním aplikace počítá.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "V $tijd ukázala vaše propojená baterie asi $kwh\u00A0kWh. Od té chvíle s tím aplikace počítá.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Nejlepší chvíle pro vaše spotřebiče: na vlastní slunce nebo v levných hodinách."
          : zon
              ? "Nejlepší chvíle pro vaše spotřebiče: na vlastní slunce."
              : "Nejlepší chvíle pro vaše spotřebiče: v levných hodinách.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag může praní dostat ${approxKwh(kwhDag)} vlastního slunce, ${isToday ? 'dnes' : 'zítra'} ${approxKwh(kwhNu)}. ${isToday ? 'Dnes' : 'Zítra'} není dobrá slunečná chvíle pro vaše spotřebiče, ten den pravděpodobně ano.";
  @override
  String get regelNaVensterZon =>
      "Už se nevejde do nejslunečnější části dne. Potom slunce pokryje ještě velkou část cyklu; kolik, je uvedeno výše.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Kdy zapnout?";
  @override
  String get inAgendaBestand =>
      "Sdílet jako soubor kalendáře";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Toto srovnání vychází trochu ve prospěch vaší vlastní smlouvy: aplikace tyto cykly naplánovala právě do jejích levných hodin.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Časy platí podle hodin doma.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Podmínky nebo zásady ochrany soukromí se změnily. Jsou k dispozici zde: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Sdílet levné hodiny (například k vytištění)";
  @override
  String get koelkastTitel =>
      "Levné hodiny na příštích 7 dní";
  @override
  String get koelkastVoet =>
      "Pevné hodiny z vaší smlouvy na elektřinu. Ze SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Hodinové ceny na dnešek chybí. Zkontrolujte internet a zkuste to znovu.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Nejdřív vyberte svou zemi.";
  @override
  String get adStekkerTelt =>
      "Počítají se i panely do zásuvky.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Pro počasí ve vašem místě. Žádná adresa, žádná GPS: stačí místo poblíž.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Zapínáte spotřebič? Klepněte pak na „$timer“ nebo „$aan“. Pak se to započítá sem.';
  @override
  String get dagenWeerLanger =>
      'Dny se už zase prodlužují.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Toto číslo patří k vašim dřívějším panelům a teď se nepočítá. Až budete vědět, kolik vaše současné panely vyrobí za rok, vyplňte to.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "I dřívější cykly se počítají s vašimi dnešními cenami. Když se ceny změní, změní se i tato částka.";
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
      'Nechte spotřebiče na ${isTomorrow ? 'zítřek' : _denAkuzativ[weekday - 1]}: '
      'to bude víc slunce, kolem $venster '
      '(${onzeker ? 'zatím nejisté' : 'odhad'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Výrazně slunečněji ${isToday ? 'v příštích dnech' : 'po zítřku'} asi '
      'nebude. Pokud to nepočká, je vaše nejlepší šance '
      '${isToday ? 'dnes' : 'zítra'} kolem $venster (zčásti vlastní sluneční '
      'energie).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Počkejte na ${_denAkuzativ[weekday - 1]}${onzeker ? ' (zatím nejisté)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Nejlepší den pro vaše spotřebiče: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Uložení se nepovedlo. Není telefon plný? Uvolněte trochu místa a zkuste to znovu.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'od $van do $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Děkujeme. Předpověď zůstává beze změny.";
  @override
  String get terugbetaaldBewaard => "Vaše nastavení a deník zůstanou.";
  @override
  String allesWissenBewaar(String knop) =>
      "Nedá se to vrátit zpět. Chcete si data ponechat? Nejdřív klepněte na „$knop“.";
  @override
  String allesWissenHuizen(String namen) =>
      "Smažou se i vaše další domy: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Tento telefon také opustí vaši domácnost. Ostatní v domácnosti si svá data ponechají.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Chcete dál dostávat oznámení? Klepněte sem nebo otevřete aplikaci. Jinak oznámení sama přestanou chodit.";
  @override
  String get laatsteVoorStilLente =>
      "Potom vám přijde nejvýš jedno, až bude na jaře slunce zpátky.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Baterie jsou nabité na ${percent(a)} a ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Běžící programy";
  @override
  String get kanaalLopendUitleg =>
      "Dokud spotřebič běží: kdy doběhne";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: hotovo kolem $tijd";
  @override
  String get snelWanneerKort =>
      "Kdy?";
  @override
  String get snelWanneerLang =>
      "Kdy zapnout pračku?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Nastavení → Baterie → Spouštění aplikací → SunMoment → vypněte „Spravovat automaticky“ a zapněte všechny přepínače.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Nastavení → Aplikace → SunMoment → Využití baterie aplikací → zvolte „Neomezeno“.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Nastavení → Baterie → Nastavení úspory energie → Správa baterie aplikací → SunMoment → zapněte „Povolit aktivitu na pozadí“.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Podržte ikonu SunMoment → Informace o aplikaci → Baterie → Optimalizace baterie → zvolte „Neoptimalizováno“.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Co můžete udělat";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Porovnejte svou cenu s nabídkou s levnějšími hodinami. S vlastními čísly.";
  @override
  String get eenPrijsTipsUitleg =>
      "Jak spotřebovat méně elektřiny. I se zdrojem.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Jen zkouška: vaše nastavení zůstane, jak je.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Aplikace tento soubor nedokáže přečíst. Vyberte soubor, který vytvořil SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Neděle: nejlepší den na praní v týdnu";
  @override
  String get weekKeuzeUitleg =>
      "Jedno oznámení v neděli večer, jen když je jeden den jasně slunečnější.";
  @override
  String get kanaalOverzicht =>
      "Přehledy";
  @override
  String get kanaalOverzichtUitleg =>
      "V neděli večer: nejlepší den na praní v týdnu. 1. dne v měsíci: váš předchozí měsíc na vlastní sluneční energii.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Včera: očekáváno $verwacht, skutečně $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Včera aplikace čekala $verwacht. Kolik vaše panely skutečně vyrobily, neví.";
  @override
  String get recordSindsBegin =>
      "Podle předpovědi nejslunečnější den od chvíle, kdy používáte aplikaci.";
  @override
  String recordSinds(String datum) =>
      "Podle předpovědi nejslunečnější den od ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Oznámení při nízké ceně";
  @override
  String get prijsMeldingUitleg =>
      "Nejvýš jedno denně, jen přes den.";
  @override
  String get prijsMeldingNegatief =>
      "Burzovní cena pod 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Vaše cena pod $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Zadejte vlastní cenu za kWh, pak si můžete zvolit i vlastní hranici.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Burzovní cena pod 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Kolik pak platíte, záleží na vaší smlouvě.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Nízká cena: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Vaše cena pak bude pod $grens za kWh, včetně vašich daní a přirážky.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefon teď nemohl uložit klíč k vašemu elektroměru. Zkuste to za chvíli znovu.";
  @override
  String get nietBewaard =>
      "Telefon to teď nemohl uložit. Zkuste to za chvíli znovu.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Vaše baterie dnes ze slunce skoro nic nedostane.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Hotovo: panely teď dávají $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontrola: platí pravidla v aplikaci pořád? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontrola: které značky pro propojení jsou dočasně vypnuté? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Pravidla tam, kde bydlíte";
  @override
  String get regelsUitleg =>
      "Tato pravidla platí pro vaše místo. U každého vidíte zdroj a kdy jsme ho ověřili.";
  @override
  String get regelsGeen =>
      "Aplikace nemá pro vaše místo vlastní pravidla. Počítá s tím, co sami vyplníte.";
  @override
  String get regelsVerouderd =>
      "Některá pravidla pro vaše místo už dlouho nikdo nezkontroloval. Vrátí se po aktualizaci aplikace.";
  @override
  String get regelBesparing =>
      "Kolik ušetří kWh z vlastního slunce";
  @override
  String get regelRegeling =>
      "Režim pro dodávku do sítě";
  @override
  String get regelOudeRegeling =>
      "Starý režim pro dodávku do sítě";
  @override
  String get regelPiek =>
      "Síťový poplatek za nejvyšší odběr";
  @override
  String get regelSpitsuren =>
      "Špičkové hodiny v síti";
  @override
  String get regelStekker =>
      "Solární panely do zásuvky";
  @override
  String get regelFeestdagen =>
      "Svátky s nízkým tarifem";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Letošní seznam ještě nevyšel. Do té doby aplikace počítá svátek jako běžný pracovní den.";
  @override
  String regelTarief(String naam) =>
      "Tarif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Ověřeno $datum";
  @override
  String get regelStatusGeldt =>
      'Platí nyní';
  @override
  String get regelStatusBesloten =>
      'Rozhodnuto, zatím neplatí';
  @override
  String regelVanaf(String datum) =>
      "Platí od $datum";
  @override
  String get regelKloptNiet =>
      "Nesouhlasí to?";
  @override
  String regelFeedback(String id) =>
      "Pravidlo $id nesouhlasí.\nCo je jinak?\nZnáte oficiální zdroj? Vložte sem odkaz:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Naměřeno vaším elektroměrem v navržených hodinách: $kwh z vašeho vlastního slunce.";
  @override
  String get gemetenAlleenOpen =>
      "Měřeno jen tehdy, když byla otevřená obrazovka Dnes. Odhad výše počítá všechny hodiny.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Už týden málo slunce. Až přijde slunečný den, uvidíte ho tady.";
  @override
  String stekkerMinderDan(int watts) =>
      "Zde musí vaše sada dodávat celkem méně než $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefon teď nemohl přečíst klíč k vašemu elektroměru. Zkuste to za chvíli znovu: propojení zůstává.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Zde se panely nesmí připojit zástrčkou do zásuvky. Pevně je smí připojit jen oprávněný elektrikář.";
  @override
  String get stekkerRegelsOnbekend =>
      "Pravidla pro balkonové sady u vás neznáme. Kolik wattů je povoleno a zda je smíte sami zapojit do zásuvky, se v každé zemi liší. Před zapojením si ověřte místní pravidla.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Má váš Shelly heslo? Pak ho aplikace zatím nemůže číst. Heslo nechte zapnuté.";
  @override
  String get koppelStapHuawei =>
      "Požádejte instalační firmu, ať zapne Modbus TCP v donglu Huawei nebo ve střídači. Aplikace jen čte.";
  @override
  String get koppelStapSungrow =>
      "Požádejte instalační firmu, ať ve vašem Sungrow WiNet-S zapne Modbus TCP, nebo použijte LAN port střídače. Sem zadejte IP adresu.";
  @override
  String get koppelStapOpenDtu =>
      "V nastavení zabezpečení OpenDTU nechte zapnuté čtení bez hesla.";
  @override
  String get koppelStapApsystems =>
      "Zapněte místní režim v aplikaci AP EasyPower. Aplikace čte přes port 8050.";
  @override
  String get koppelStapMarstek =>
      "Zapněte Open API v aplikaci Marstek. Když to nejde, zeptejte se podpory Marstek. Sem napište IP adresu baterie.";
  @override
  String get koppelStapHomey =>
      "Zapněte lokální API v nastavení Energy Dongle v aplikaci Homey. Najdete tam i IP adresu. Aplikace čte jen elektroměr bez šifrování, jako v Nizozemsku a Belgii.";
  @override
  String get koppelStapSparky =>
      "Lokální API je zapnuté od firmwaru 95 (Flint: 105). Zkontrolovat to můžete v aplikaci Chargee: Profile → My House → Local API. Aplikace čte jen elektroměr bez šifrování, jako v Nizozemsku a Belgii.";
  @override
  String get koppelStapSmartGateways =>
      "Připojte bránu ke své wifi podle návodu Smart Gateways. Zadejte sem IP adresu brány; najdete ji ve svém routeru. Aplikace čte port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Zadejte sem IP adresu svého EcoTrackeru; najdete ji ve svém routeru. Nejde se připojit? Zkontrolujte v aplikaci everHome, že je Lokaler HTTP-Server zapnutý.";
  @override
  String get aqKoppelStapAdres =>
      "Zadejte sem IP adresu tohoto zařízení; najdete ji ve svém routeru. Aplikace jen čte.";
  @override
  String get aqKoppelStapGoEController =>
      "V aplikaci go-e zapněte místní HTTP API v2 svého Controlleru. Sem zadejte IP adresu Controlleru. Aplikace čte jen síť a panely.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Zadejte IP adresu své SmartEVSE. Aplikace čte měřič, který se v menu jmenuje EV METER; když je na Disabled, není co číst.";
  @override
  String aqKoppelMenu(String pad) =>
      "V menu výrobce: $pad. V jiném jazyce se to může jmenovat jinak.";
  @override
  String get koppelStapEvcc =>
      "Zadejte sem IP adresu zařízení, na kterém běží evcc; najdete ji ve svém routeru. Aplikace čte z evcc vaši domácí baterii, vaše panely a to, co teď nabíjí vaše nabíječka, port 7070. Nic neovládá. Má-li evcc elektroměr sítě, aplikace čte i to, co měří.";
  @override
  String get koppelStapIammeter =>
      "Připojte svůj IAMMETER ke své wifi. Zadejte sem jeho IP adresu; najdete ji ve svém routeru. Aplikace čte jen výkon, bez cloudu IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "V IoTaWatt pojmenujte řadu pro přípojku Grid a řadu pro panely Solar. U Grid zapněte „Allow negative values“, aby aplikace viděla, kdy dodáváte do sítě. Má váš IoTaWatt heslo? Pak ho aplikace zatím nemůže číst. Heslo ponechte.";
  @override
  String get koppelStapEchonet =>
      "Zadejte sem IP adresu svého řídicího systému HEMS, domácí baterie nebo střídače; najdete ji ve svém routeru. Aplikace se přes ECHONET Lite ptá, co teď dělají vaše panely, domácí baterie a elektroměr. Nic neovládá.";
  @override
  String get koppelStapAmsReader =>
      "Dejte svému AMS reader pevnou adresu ve svém routeru a zadejte sem tuto IP adresu. Aplikace čte výkon přímo ze čtečky, bez cloudu. Heslo na čtečce může zůstat zapnuté.";
  @override
  String get koppelShellyKanalen =>
      "Sečíst všechny kanály";
  @override
  String get koppelShellyKanalenHulp =>
      "Váš Shelly má více kanálů. Měří dohromady celý dům? Zapněte to. Měří některý kanál jen panely nebo jeden spotřebič? Nechte to vypnuté.";
  @override
  String get koppelTekenOm =>
      "Prohodit plus a minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Nákup patří k vašemu účtu Apple. Další člen domácnosti s vlastním účtem si kupuje sám.";
  @override
  String get koopAccountGoogle =>
      "Nákup patří k vašemu účtu Google. Další člen domácnosti s vlastním účtem si kupuje sám.";
  @override
  String get geldTerugIos =>
      "Nejste spokojeni? Můžete Apple požádat o vrácení peněz: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Zkušební doba ještě nezačala · otevřete SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Propojit elektroměr nebo střídač (zkouška)';
  @override
  String get koppelProefUitleg =>
      'Novinka: aplikace jen čte, ve vaší vlastní wifi. Zpráva z testu nám pomůže.';
  @override
  String get koppelStuurVerslag =>
      'Poslat zprávu z testu';
  @override
  String get koppelVerslagVraag =>
      'Funguje to. Chcete nám pomoct? Pošlete krátkou zprávu z testu. Není v ní adresa ani sériové číslo.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (odhad)';
  @override
  String get heleDagUren => 'celý den';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Elektřina je u vás levnější v pevných hodinách. Bez aplikace spotřebič často běží právě v těch levných hodinách. Proto tu není částka. Zadejte v části $instellingen → $stroomEnPrijs ceny za kWh pro své hodiny; pak aplikace částku spočítá.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panely pod sněhem";
  @override
  String get sneeuwUitleg =>
      "Dnes aplikace nepočítá se sluncem. Tento den aplikace vynechá, když se učí, kolik vaše panely vyrobí.";
  @override
  String get sneeuwGezet =>
      "Panely pod sněhem: dnes aplikace nepočítá se sluncem.";
  @override
  String get buurDelen => "Řekněte to sousedovi s panely";
  @override
  String get buurTekst =>
      "SunMoment řekne, kdy pustit pračku a myčku na vlastní solární elektřinu.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Teď je $kw\u00A0kW navíc.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Minulý týden: ${_plural(n, one: 'jednou', few: '${n}krát', other: '${n}krát')} z vlastního slunce.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Elektroměr";
  @override
  String get koppelGroepOmvormer =>
      "Střídač";
  @override
  String get koppelGroepBatterij =>
      "Baterie";
  @override
  String get koppelBatterijViaOmvormer =>
      "Je vaše baterie připojená ke střídači (například BYD)? Pak propojte střídač. Ukáže i baterii.";
  @override
  String get koppelIpNakijken =>
      "Zkontrolujte také, zda je IP adresa správná. Najdete ji v routeru nebo v aplikaci zařízení.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Neodpovídá, přestože vaše druhé zařízení odpovídá. Je zapnuté, nebo mu router přidělil jinou IP adresu?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Pozor: podle hodin samotného zařízení je toto měření z $tijd. Dostává zařízení ještě data a jdou jeho hodiny správně?";
  @override
  String get koppelPoortDicht =>
      "Zařízení tam je, ale aplikaci nepustí dovnitř. Propojení je asi ještě vypnuté.";
  @override
  String get koppelNacht =>
      "Teď je tma. Některé střídače pak spí a neodpovídají. Zkuste to znovu přes den.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Pro elektroměr P1 s novým API (v2). Klepněte na Vyzkoušet. Pak stiskněte tlačítko na elektroměru P1, až o to aplikace požádá.";
  @override
  String get koppelDrukKnop =>
      "Teď krátce stiskněte tlačítko na elektroměru P1. Aplikace čeká.";
  @override
  String get koppelKnopTeLaat =>
      "Tlačítko nebylo stisknuto. Klepněte znovu na Vyzkoušet.";
  @override
  String get koppelCertFout =>
      "Toto zařízení nedokáže prokázat, že je to pravý elektroměr HomeWizard. Aplikace s ním nekomunikuje.";
  @override
  String get koppelSleutelWeg =>
      "Aplikace už nesmí číst váš elektroměr. Klepněte na Vyzkoušet a znovu stiskněte tlačítko.";
  @override
  String get koppelStapKostal =>
      "Požádejte instalační firmu, ať ve vašem střídači KOSTAL zapne Modbus/SunSpec (TCP). Sem zadejte IP adresu.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Více o nákupu";
  @override
  String get liveMinderZon =>
      "Vaše panely teď dávají méně, než se čekalo.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Váš střídač hlásí poruchu. Podívejte se do jeho aplikace nebo zavolejte instalační firmě.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Co by udělala domácí baterie?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "S baterií $size\u00A0kWh: asi ${oneOrRange(low, high)}\u00A0kWh denně z baterie pro vaši domácnost v příštích $n dnech.";
  @override
  String get batterijCheckGeen =>
      "V příštích dnech zbude příliš málo slunce na nabití baterie.";
  @override
  String get batterijCheckUitleg =>
      "Odhad z předpovědi počasí a spotřeby, se kterou aplikace počítá (90\u00a0% využitelné, 89\u00a0% účinnost). Není to rada ke koupi a nic o návratnosti.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Z kilometrů";
  @override
  String get autoKmVeld =>
      "Kilometry mezi dvěma nabíjeními";
  @override
  String get autoVerbruikVeld =>
      "Spotřeba vašeho auta (kWh na 100\u00A0km, je na displeji auta)";
  @override
  String get autoTweeAutos =>
      "Dvě auta na jedné nabíječce? Sečtěte, co nabíjejí.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Takhle vypadá den (příklad)";
  @override
  String get voorbeeldLabel =>
      "Příklad, ne váš domov";
  @override
  String voorbeeldDag(String from, String to) =>
      "Slunečný den. Nejlepší čas pro vaše spotřebiče je mezi $from a $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: zapněte v $at";
  @override
  String get voorbeeldUitleg =>
      "Takhle vypadá Dnes. Po nastavení aplikace počítá s vaším místem, panely a spotřebiči. Částky uvidíte až s vlastními údaji.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Chytrá zásuvka (Shelly)";
  @override
  String get stekkerUitleg =>
      "Zapněte spotřebič zásuvkou Shelly ve své wifi. Jen když stisknete tlačítko, nikdy sama. Ne pro sušičku. Nechte spotřebič běžet jen tehdy, když je to bezpečné. Funguje jen se spotřebičem, který po výpadku proudu sám pokračuje v již zvoleném programu. Nejdřív to vyzkoušejte.";
  @override
  String stekkerAdres(String name) =>
      "Adresa zásuvky pro: $name";
  @override
  String get stekkerKnop =>
      "Zapnout zásuvkou";
  @override
  String get stekkerFout =>
      "Zásuvka neodpověděla. Zapněte spotřebič sami.";
  @override
  String get stekkerWachtwoord =>
      "Heslo zásuvky (jen pokud jste nějaké nastavili)";
  @override
  String get stekkerFoutWachtwoord =>
      "Zásuvka žádá heslo, nebo je heslo špatné. Zapněte spotřebič sami.";
  @override
  String get stekkerFoutGeweigerd =>
      "Zásuvka se odmítá zapnout: chrání se sama (příliš velký výkon, přehřátí nebo chyba napětí). Spotřebič není zapnutý.";
  @override
  String stekkerTimer(int minutes) =>
      "Zásuvka je zapnutá, ale časovač v zásuvce ji sám vypne za $minutes min. Pokud váš program trvá déle, vypněte ten časovač v aplikaci Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Tato zásuvka komunikuje jen zabezpečeně (HTTPS, jako nové Shelly). To aplikace na iPhonu a iPadu zatím neumí. Zapněte spotřebič sami.";
  @override
  String get stekkerFoutAnder =>
      "Na této adrese odpovídá jiné zařízení než dřív. Nic nebylo zapnuto. Pokud je to vaše nová zásuvka, zadejte adresu znovu.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Jiný střídač SunSpec";
  @override
  String get koppelStapSma =>
      "Požádejte instalační firmu, ať ve vašem střídači SMA zapne Modbus. Potom aplikace čte bez hesla. Sem zadejte IP adresu.";
  @override
  String get koppelStapSolarEdge =>
      "Požádejte instalační firmu, ať ve vašem střídači SolarEdge zapne Modbus TCP; funguje to jen přes síťový kabel. Připojit se může vždy jen jedno zařízení. Aplikace sama zkusí porty 1502 a 502.";
  @override
  String get koppelStapSunSpec =>
      "Požádejte instalační firmu, ať zapne Modbus TCP (SunSpec). Řekněte jí, že aplikace jen čte.";
  @override
  String get koppelStapVictron =>
      "Na obrazovce Victron GX: Settings → Integrations → Modbus TCP Server → zapnout. Pokud to jde, zvolte jen čtení.";
  @override
  String get koppelStapZendure =>
      "V aplikaci Zendure přidejte HEMS a zase ho zavřete. Tím se zapne místní API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Hotovo: baterie je teď nabitá na ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Baterie bude plná kolem $tijd; spotřebiče zapněte až potom.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Propojit elektroměr nebo střídač";
  @override
  String get koppelIntro =>
      "Máte ve wifi chytrý elektroměr nebo střídač? Pak aplikace ukáže, kolik teď opravdu vyrábíte. Jen čtení, jen doma.";
  @override
  String get koppelZoeken =>
      "Hledám elektroměry, které se hlásí ve wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Hledat znovu";
  @override
  String get koppelNietsGevonden =>
      "Ve wifi se nehlásí žádný elektroměr. Většina značek to nedělá: vyberte značku níže.";
  @override
  String get koppelKiesMerk =>
      "Nebo vyberte značku";
  @override
  String get koppelIpAdres =>
      "IP adresa";
  @override
  String get koppelIpHulp =>
      "Najdete ji v aplikaci routeru nebo na malém displeji zařízení. Vypadá jako 192.168.1.23.";
  @override
  String get koppelTest =>
      "Vyzkoušet";
  @override
  String get koppelBewaar =>
      "Uložit";
  @override
  String get koppelOntkoppel =>
      "Odpojit";
  @override
  String koppelLaatstGezien(String tijd) =>
      "naposledy viděno v $tijd";
  @override
  String get koppelNogNietGezien =>
      "zatím neviděno";
  @override
  String koppelGeluktTerug(String kw) =>
      "Hotovo: elektroměr říká, že teď posíláte do sítě $kw\u00A0kW.";
  @override
  String get koppelStapHomeAssistant =>
      "V Home Assistantu vytvořte ve svém profilu → Zabezpečení dlouhodobý přístupový token a vložte ho níže. Zadejte IP adresu svého Home Assistantu (port 8123). Aplikace čte síť, panely a baterii tak, jak je zná váš energetický přehled. Nejlépe si k tomu vytvořte samostatného uživatele bez administrátorských práv.";
  @override
  String get koppelStapYouless =>
      "Zadejte IP adresu svého YouLess; najdete ji ve svém routeru. Aplikace čte výkon přímo z YouLess, bez cloudu. Má heslo? Pak ho aplikace nemůže číst, protože se nepřihlašuje. Heslo nechte zapnuté.";
  @override
  String get koppelStapEsphome =>
      "Zadejte IP adresu svého SlimmeLezeru nebo jiné čtečky P1 s ESPHome. Webový server ESPHome musí být zapnutý; u SlimmeLezeru je zapnutý od výroby. Aplikace čte jen výkon.";
  @override
  String get koppelStapPowerfox =>
      "Zadejte IP adresu svého poweropti a níže ID zařízení ze štítku. Místní připojení funguje jen s placenou službou powerfox PRO a firmwarem v2.02.07 nebo novějším.";
  @override
  String get koppelStapWattwaechter =>
      "Zadejte IP adresu svého WattWächteru. Zapnuli jste zabezpečení API? Pak níže vložte token pro čtení z Einstellungen → API-Sicherheit. Pokud neukazuje výkon, nejdřív odemkněte PIN svého elektroměru.";
  @override
  String get koppelStapSmaMeter =>
      "Zadejte IP adresu svého SMA Energy Meter nebo Sunny Home Manager. Elektroměr sám posílá svá měření do vaší sítě; váš router musí propouštět multicast.";
  @override
  String get koppelStapFritz =>
      "Zadejte IP adresu svého FRITZ!Boxu (obvykle 192.168.178.1) a uživatele FRITZ!Boxu s oprávněním Smart Home; nejlépe si k tomu vytvořte samostatného uživatele. Aplikace čte jen to, co měří váš FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Zadejte IP adresu svého zařízení Tasmota. U chytré zásuvky nechte pole Hodnota prázdné. U IR čtečky na elektroměru zadejte název ze svého skriptu, například SML.Power_curr. Pokud má webové heslo, vyplňte ho.";
  @override
  String get koppelStapGoodwe =>
      "Zapněte Modbus TCP v aplikaci SEMS+; střídač přitom musí být online. Pokud to nejde, požádejte instalační firmu. Sem zadejte IP adresu svého střídače. Aplikace jen čte.";
  @override
  String get koppelStapAnker =>
      "V aplikaci Anker zapněte Modbus TCP v nastavení pro třetí strany (Three-Party Control). Sem zadejte IP adresu své Solarbank nebo Smart Meteru. Funguje se Solarbank Max, XE a 4 E5000 Pro, ne se Solarbank 1, 2 nebo 3.";
  @override
  String get koppelStapPeblar =>
      "Na webové stránce svého Peblaru vytvořte v pokročilém nastavení token pro místní API a vložte ho níže. Sem zadejte IP adresu nabíječky. Firmware 1.6 nebo novější.";
  @override
  String get koppelStapGoE =>
      "V aplikaci go-e zapněte místní HTTP API v2. Sem zadejte IP adresu své nabíječky. Aplikace čte jen to, jestli auto nabíjí a jak rychle.";
  @override
  String get koppelStapNrgkick =>
      "V aplikaci NRGkick zapněte místní API. Sem zadejte IP adresu. Pokud jste pro API nastavili uživatelské jméno a heslo, vyplňte je.";
  @override
  String get koppelStapKebaP30 =>
      "Požádejte instalační firmu, ať zapne rozhraní UDP přepínačem DIP DSW1.3 uvnitř nabíječky. Sem zadejte IP adresu. Nepoužívejte zároveň Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "V aplikaci KEBA eMobility zapněte Modbus TCP. Sem zadejte IP adresu své nabíječky. Nepoužívejte zároveň rozhraní UDP.";
  @override
  String get koppelStapCfos =>
      "Zadejte IP adresu svého cFos Power Brain. Pokud má webová stránka heslo, vyplňte uživatele a heslo.";
  @override
  String get koppelStapWarp =>
      "Zadejte IP adresu své nabíječky WARP. Aplikace čte její vestavěný elektroměr; WARP bez elektroměru výkon neukazuje.";
  @override
  String get koppelStapSessy =>
      "Zadejte IP adresu své Sessy a uživatelské jméno a heslo, které jsou na donglu. Aplikace čte nabití a výkon baterie.";
  @override
  String get koppelStapSessyP1 =>
      "Zadejte IP adresu svého donglu Sessy P1 a uživatelské jméno a heslo, které jsou na donglu. Aplikace čte, co odebíráte ze sítě a co do ní posíláte.";
  @override
  String get koppelStapFenecon =>
      "Zadejte IP adresu svého FEMS. Rozhraní pro čtení je součástí FEMS. Změnili jste heslo hosta? Pak níže vyplňte nové.";
  @override
  String get koppelStapIndevolt =>
      "V aplikaci Indevolt zapněte místní rozhraní (HTTP). Sem zadejte IP adresu své baterie.";
  @override
  String get koppelStapEcoflow =>
      "Zapněte Modbus TCP pro svůj EcoFlow STREAM tak, jak to popisuje EcoFlow. Sem zadejte IP adresu hlavní jednotky svého systému. Aplikace jen čte.";
  @override
  String get koppelStapBluetti =>
      "Zapněte Modbus TCP na webové stránce svého BLUETTI. Sem zadejte IP adresu. Aplikace jen čte.";
  @override
  String get koppelStapBluettiMeter =>
      "Zapněte Modbus TCP na webové stránce svého BLUETTI S Meter. Sem zadejte IP adresu. Aplikace jen čte.";
  @override
  String get koppelStapHomevolt =>
      "Požádejte podporu Tibber, ať zapne místní rozhraní vašeho Homevoltu. Pak sem zadejte IP adresu a heslo webové stránky svého Homevoltu.";
  @override
  String get koppelWaaromInstallateur =>
      "Proč přes instalační firmu?";
  @override
  String get koppelWaaromZo =>
      "Proč je to potřeba?";
  @override
  String get koppelWaaromSma =>
      "Modbus je u SMA z výroby vypnutý. Zapnout ho lze jen s přihlášením instalátora, ve stejné nabídce jako nastavení sítě, která SMA navíc chrání kódem Grid Guard. Proto to dělá vaše instalační firma. Potom aplikace čte bez hesla.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec je v rozšířeném nastavení vašeho KOSTALu. To není přístupné majiteli: přihlášení jako instalátor vyžaduje servisní kód instalátora. Potom aplikace čte bez hesla.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP je z výroby vypnutý. Zapíná se v SolarEdge Go, aplikaci pro instalátory, v nabídce pro uvedení střídače do provozu. Proto o to požádáte instalační firmu.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Dobré vědět: střídač SolarEdge dovolí jen jedno spojení Modbus najednou, a jen přes síťový kabel. Pokud ho už používá domácí baterie, energetický manažer, evcc nebo jiná aplikace, připojí se jen jedno z nich: aplikace, nebo ten systém. Aplikace pak hlásí, že střídač není dostupný. V tom případě raději připojte ten systém (aplikace čte i evcc a Home Assistant) nebo samostatný elektroměr, například P1 nebo Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 pro Modbus TCP je na WiNet-S z výroby vypnutý a Sungrow radí zapínat jen to, co je potřeba. Sungrow neuvádí, zda to smí udělat sám majitel; vaše instalační firma to udělat může.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP se zapíná v aplikaci SEMS+. GoodWe neuvádí, zda to jde s běžným účtem majitele. Pokud se vám to nepodaří, může to udělat instalační firma. Aplikace jen čte.";
  @override
  String get koppelWaaromKebaP30 =>
      "Přepínač DIP je uvnitř nabíječky. Aby se k němu dalo dostat, musí se otevřít kryt, a za ním je síťové napětí. To je práce pro elektrikáře: nabíječku sami neotevírejte.";
  @override
  String get koppelWaaromHomevolt =>
      "Místní rozhraní Homevoltu je z výroby vypnuté. Zapnout ho může jen podpora Tibberu; nejdřív ověří, zda to u vaší baterie jde. Potom si sami nastavíte heslo pro webovou stránku svého Homevoltu.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox zpřístupní místní rozhraní poweropti jen s placenou službou PRO. Bez PRO aplikace váš poweropti nepřečte, ani se správným ID zařízení.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Aplikace jen čte. S tokenem samostatného uživatele bez administrátorských práv nedostane aplikace větší přístup, než potřebuje. Chcete-li skončit, smažte ten token nebo toho uživatele v Home Assistantu.";
  @override
  String get koppelGroepMeterUitleg =>
      "Řekne aplikaci, kolik právě dodáváte do sítě nebo berete ze sítě.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Řekne aplikaci, kolik vaše panely právě vyrábějí.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Řekne aplikaci, jak je vaše baterie nabitá.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Řekne aplikaci, zda se vaše auto právě nabíjí.";
  @override
  String get koppelZoekMerk =>
      "Hledat značku";
  @override
  String get koppelZoekGeen =>
      "Žádná značka nenalezena.";
  @override
  String get koppelZoekViaHub =>
      "Vaše značka tu není? Pokud používáte evcc nebo Home Assistant, propojte raději to: čtou mnoho dalších značek.";
  @override
  String get koppelGHomeWizardVraag =>
      "Máte elektroměr HomeWizard nebo Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Aplikace neumí přímo číst zařízení HomeWizard. Čtete už svůj HomeWizard ve vlastním Home Assistantu nebo evcc? Pak propojte to: aplikace tam čte váš elektroměr.";
  @override
  String get koppelGHomeWizardAndere =>
      "Nebo propojte jinou čtečku P1, kterou aplikace zná:";
  @override
  String get koppelKlaarToken =>
      "Připravte si: IP adresu a token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Připravte si: IP adresu a heslo.";
  @override
  String get koppelKlaarLogin =>
      "Připravte si: IP adresu, uživatelské jméno a heslo.";
  @override
  String get koppelKlaarApparaatId =>
      "Připravte si: IP adresu a ID zařízení ze štítku.";
  @override
  String get koppelVraagModbusAan =>
      "Zeptejte se instalační firmy, zda je Modbus TCP zapnutý.";
  @override
  String get koppelSolarEdgeBezet =>
      "Používá už spojení Modbus jiný systém? Váš SolarEdge dovolí jen jedno najednou, a jen přes síťový kabel.";
  @override
  String get koppelStapKostalKsem =>
      "Na webové stránce svého KOSTAL Smart Energy Meter zapněte u Modbus „TCP Slave“ a uložte nastavení. Pokud se vám to nepodaří, požádejte instalační firmu. Sem zadejte IP adresu svého KSEM. Aplikace jen čte. Šifrování (TLS) pro Modbus nechte vypnuté; aplikace čte na portu 502.";
  @override
  String get koppelStapNeurio =>
      "Zadejte IP adresu svého senzoru Neurio nebo Generac PWRview; najdete ji ve svém routeru. Aplikace čte senzor ve vaší vlastní síti, bez účtu.";
  @override
  String get koppelStapSolakon =>
      "Váš Solakon ONE musí být ve vaší síti a mít zapnutý Modbus TCP. Sem zadejte jeho IP adresu; najdete ji ve svém routeru. Elektrickou síť aplikace vidí jen s připojeným elektroměrem Solakon. Aplikace jen čte.";
  @override
  String get koppelStapSunEnergyXt =>
      "V aplikaci SunEnergyXT zapněte místní režim své baterie. Sem zadejte IP adresu své baterie; najdete ji v aplikaci SunEnergyXT. Aplikace jen poslouchá a baterii nic neposílá. Test může trvat až 11 sekund. Dokud je místní režim zapnutý, aplikace SunEnergyXT nemůže baterii ovládat a změny strategie přes cloud jsou zablokované. Pokud to chcete vrátit, místní režim zase vypněte.";
  @override
  String get koppelLoginFout =>
      "Zařízení nepřijímá heslo ani token. Zkontrolujte ho, zadejte ho znovu a klepněte na Vyzkoušet.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Po špatném hesle váš FRITZ!Box na chvíli blokuje přihlášení. Počkejte pár minut, zkontrolujte heslo a klepněte na Vyzkoušet.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 vidí rozptýlené světlo. Zkontrolujte, že sedí rovně a pevně na optickém portu elektroměru.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 teď nedostává z vašeho elektroměru žádné hodnoty. Je na optickém portu elektroměru? Zkuste to znovu za minutu.";
  @override
  String get koppelSolakonMeter =>
      "Připojený elektroměr Solakon nebo proudové kleště";
  @override
  String get koppelStekkerVraag =>
      "Co je za touto zásuvkou? Aplikace používá zásuvku jen pro balkonové panely, nikdy jako vaši přípojku k síti.";
  @override
  String get koppelStekkerBalkon =>
      "Balkonové panely";
  @override
  String get koppelStekkerAnders =>
      "Něco jiného";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Dobré vědět: dokud je místní režim zapnutý, nemůžete baterii ovládat aplikací SunEnergyXT. Když místní režim zase vypnete, půjde to znovu, ale tato aplikace pak baterii nepřečte.";
  @override
  String get koppelStapMennekes =>
      "Požádejte instalační firmu, ať ve vaší nabíječce zapne server Modbus TCP pro systémy energetického managementu. Sem zadejte IP adresu své nabíječky. Funguje s AMTRON 4You 500 a 4Business 700. Aplikace jen čte.";
  @override
  String get koppelWaaromMennekes =>
      "Podle krátkého návodu MENNEKES smí server Modbus TCP v nabíječce zapnout jen kvalifikovaný elektrikář. Proto o to požádejte instalační firmu.";
  @override
  String get koppelStapSolarAssistant =>
      "Místní API SolarAssistantu potřebuje místní heslo: nastavte ho v „Configuration → Configure local access“. Sem zadejte IP adresu svého SolarAssistantu a níže vložte token ze svého SolarAssistantu. Aplikace jen čte.";
  @override
  String get koppelStapSunStrong =>
      "Sem zadejte IP adresu svého PVS5 nebo PVS6; najdete ji ve svém routeru. Níže zadejte sériové číslo svého PVS; je v aplikaci SunStrong Connect nebo na štítku. Potřebný firmware 2025.06 nebo novější u PVS6, 2025.11 nebo novější u PVS5. Aplikace jen čte.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong odvozuje heslo k místnímu API vašeho PVS ze sériového čísla. Aplikace si ho ze sériového čísla spočítá sama a nikdy ho neukáže. V tomto telefonu zůstává jen toto heslo, v zabezpečeném úložišti; sériové číslo ne.";
  @override
  String get koppelStapBosch =>
      "Funguje s K 40 RF (MX400) od Bosch, Buderus a IVT, firmware 15.00.01 nebo novější. Sem zadejte IP adresu brány; najdete ji ve svém routeru. Níže zadejte Login a Pass ze štítku brány. Stiskněte na bráně současně na 1 sekundu tlačítka WLAN a Wireless (kontrolky blikají modře) a do 5 minut klepněte na Vyzkoušet. Aplikace jen čte.";
  @override
  String get koppelWaaromBosch =>
      "Bosch jednou žádá Login a Pass ze štítku a stisk tlačítek: tím ukážete, že máte k bráně přístup. Aplikace použije heslo ze štítku jen jednou, aby získala token, a neuloží ho. V tomto telefonu zůstává jen token, v zabezpečeném úložišti.";
  @override
  String get koppelKlaarSerienummer =>
      "Připravte si: IP adresu a sériové číslo svého PVS.";
  @override
  String get koppelKlaarLabel =>
      "Připravte si: IP adresu a Login a Pass ze štítku brány. Stisknete také dvě tlačítka na bráně.";
  @override
  String get koppelSerienummer =>
      "Sériové číslo";
  @override
  String get koppelLabelLogin =>
      "Login (štítek)";
  @override
  String get koppelLabelPass =>
      "Pass (štítek)";
  @override
  String get koppelDrukKnoppen =>
      "Teď na bráně stiskněte současně na 1 sekundu tlačítka WLAN a Wireless. Aplikace čeká.";
  @override
  String get koppelKnoppenTeLaat =>
      "Tlačítka nebyla stisknuta. Klepněte znovu na Vyzkoušet.";
  @override
  String get koppelCertAnders =>
      "Toto zařízení ukazuje jiný certifikát než poprvé. Proto se s ním aplikace nespojí. Vyměnili jste zařízení? Odpojte ho a propojte znovu.";
  @override
  String get koppelGroepWarmtepomp =>
      "Tepelné čerpadlo";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Řekne aplikaci, kolik teď vaše tepelné čerpadlo odebírá a jak teplý je váš bojler.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Hotovo: vaše tepelné čerpadlo teď odebírá $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Hotovo: voda ve vašem bojleru má teď $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Přes internet, s vaším vlastním klíčem";
  @override
  String get koppelGroepCloudUitleg =>
      "Pro značky, které aplikace nemůže číst ve vaší wifi, nebo když to nejde. Klíč si vytvoříte sami ve svém účtu u značky.";
  @override
  String get koppelWerktViaInternet =>
      "Funguje přes internet: aplikace čte server značky, ne zařízení ve vaší wifi.";
  @override
  String get koppelStapFoxEss =>
      "Přihlaste se do Fox ESS Cloud. Ve svém osobním centru v části správa API vytvořte klíč API. Níže zvolte server, na který se přihlašujete, a vložte klíč. Aplikace jen čte, nejvýš jednou za minutu.";
  @override
  String get koppelStapSenec =>
      "Přihlaste se na developer.senec.com svým účtem SENEC. Tam si předplaťte produkt; tak dostanete klíč předplatného. Vložte ho níže. Aplikace jen čte, nejvýš jednou za minutu.";
  @override
  String get koppelStapVictronVrm =>
      "Nefunguje propojení s vaším GX ve wifi, nebo nejste doma? Pak si ve VRM vytvořte access token a vložte ho níže. Aplikace jen čte, nejvýš jednou za minutu.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Data jdou ze serveru $merk přímo do tohoto telefonu, s vaším vlastním klíčem. Žádný náš server není mezi tím. Klíč zůstává jen v tomto telefonu, v jeho zabezpečeném úložišti. Chcete přestat? Odpojte tady, nebo smažte klíč ve svém účtu u $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Připravte si: klíč, který si sami vytvoříte ve svém účtu u $merk.";
  @override
  String get koppelCloudSleutel =>
      "Váš vlastní klíč";
  @override
  String get koppelKiesInstallatie =>
      "Ve VRM máte víc než jednu instalaci. Níže zvolte, kterou aplikace čte; hned se vyzkouší.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Klíč (už) nefunguje. Vytvořte si nový ve svém účtu u $merk, vložte ho sem a klepněte na Vyzkoušet.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw nahradí $oud. Aplikace čte jedno zařízení od každého druhu.";
  @override
  String get koppelAdresKloptNiet =>
      "Tato adresa není správná. Vypadá zhruba takto: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Váš klíč funguje, ale ve vašem účtu u $merk není žádný systém. Vytvořte klíč v účtu, ke kterému patří vaše instalace.";
  @override
  String get koppelFoxServerNakijken =>
      "Zvolili jste výše server, na který se přihlašujete?";
  @override
  String get koppelViaInternetKort =>
      "přes internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Klíč byl z tohoto telefonu smazán. Smažte ho také ve svém účtu u $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Odpojit?";
  @override
  String get koppelOntkoppelUitleg =>
      "Aplikace přestane číst a smaže klíč nebo heslo z tohoto telefonu. Později můžete znovu propojit.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Aplikace přestane číst. Později můžete znovu propojit.";
  @override
  String get koppelToonSleutel =>
      "Zobrazit text";
  @override
  String get koppelVerbergSleutel =>
      "Skrýt text";
  @override
  String get koppelOpslaanVraag =>
      "Test se povedl. Chcete toto zařízení uložit, než se vrátíte?";
  @override
  String koppelGekoppeld(String label) =>
      "Propojeno: $label. Aplikace teď ukazuje vaše skutečná měření.";
  @override
  String get koppelTestBezig =>
      "Zkouším…";
  @override
  String get koppelNietOpIphone =>
      "Tato značka zatím na iPhonu nefunguje. Aplikace ji tu nečte.";
  @override
  String get koppelIntroCloud =>
      "Propojte elektroměr, střídač, baterii, nabíječku auta nebo tepelné čerpadlo. Pak aplikace ukáže, kolik teď opravdu vyrábíte a spotřebováváte. Aplikace jen čte: většinu značek ve vaší vlastní wifi, několik přes internet s vaším vlastním klíčem.";
  @override
  String get koppelProefUitlegCloud =>
      "Novinka: aplikace jen čte, ve vaší vlastní wifi nebo přes internet s vaším vlastním klíčem. Zpráva z testu nám pomůže.";
  @override
  String get koppelSerienummerKort =>
      "Napište celé sériové číslo svého PVS, jak je na štítku.";
  @override
  String get koppelGekoppeldKort =>
      "propojeno";
  @override
  String koppelGeluktWatt(String w) =>
      "Hotovo: elektroměr teď ukazuje $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Nalezené značky: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Server značky teď neodpovídá. Máte internet? Zkuste to znovu za pár minut.";
  @override
  String get onlineApparaatCloud =>
      "Vaše propojené zařízení, přes server značky";
  @override
  String get onlineStuurtSleutel =>
      "Odesláno: váš vlastní klíč pro tuto značku. Zpět: měření vašeho zařízení.";
  @override
  String get eigenPrijsTitel =>
      "Vaše vlastní cena elektřiny";
  @override
  String get eigenPrijsNiet =>
      "S vlastním účtem Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Máte u Tibberu dynamickou smlouvu? Pak se přihlaste vlastním účtem Tibber. Aplikace pak plánuje s vaší vlastní cenou za každou čtvrthodinu, vše v ceně. Je to beta, jen v testovacích verzích.";
  @override
  String get eigenPrijsWaarom =>
      "Proč?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Ceny jdou z Tibberu přímo do tohoto telefonu. Není mezi tím žádný náš server. Vaše přihlašovací údaje zůstávají šifrované v tomto telefonu. Chcete skončit? Klepněte zde na Odpojit: aplikace pak smaže vaše přihlašovací údaje i ceny. Když zapnete šifrovanou zálohu klíčů propojení, uloží se do ní i vaše přihlašovací údaje, zašifrované vaší heslovou frází. Souhlas úplně odvoláte ve svém účtu Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Přihlásit se k Tibberu";
  @override
  String get eigenPrijsPlakUitleg =>
      "Po přihlášení se dostanete na stránku SunMoment. Zkopírujte adresu té stránky a vložte ji sem.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresa po přihlášení";
  @override
  String get eigenPrijsKoppel =>
      "Propojit";
  @override
  String get eigenPrijsGekoppeld =>
      "Propojeno. Aplikace plánuje s vaší vlastní cenou.";
  @override
  String get eigenPrijsBron =>
      "Zdroj: Tibber (vaše vlastní smlouva)";
  @override
  String get eigenPrijsOntkoppel =>
      "Odpojit";
  @override
  String get eigenPrijsOpnieuw =>
      "Přihlaste se znovu k Tibberu, abyste mohli dál používat vlastní cenu.";
  @override
  String get eigenPrijsFout =>
      "Propojení se nepodařilo. Přihlaste se znovu a vložte novou adresu.";
  @override
  String get eigenPrijsKiesHuis =>
      "Která domácnost?";
  @override
  String get eigenPrijsGeenHuis =>
      "Ve vašem účtu Tibber není žádná domácnost.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Vaše vlastní cena je ${isToday ? "dnes" : "zítra"} od $van do $tot pod nulou: za elektřinu, kterou v tu dobu spotřebujete, dostanete zaplaceno. Co stejně musí běžet, zapněte v tu dobu.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Vaše vlastní cena je teď pod nulou, do $tot: za elektřinu, kterou spotřebujete, dostanete zaplaceno. Co stejně musí běžet, zapněte teď.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Vaše ceny jsou známé do: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Vaše dnešní ceny jsou známé. Zítřejší obvykle přicházejí během odpoledne.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Vaše ceny na dnešek i zítřek jsou známé.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Z Tibberu zatím nepřišly žádné ceny. Aplikace to zkusí později znovu.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Vaše cena Tibber je v měně $munt. Tuto měnu aplikace zatím neumí, proto plánuje bez vaší vlastní ceny.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Vaše cena Tibber je v měně $munt, ale aplikace tu počítá v měně $hier. Proto plánuje bez vaší vlastní ceny.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Tohle není adresa po přihlášení. Zkopírujte adresu stránky SunMoment a vložte ji sem.";
  @override
  String get eigenPrijsGeweigerd =>
      "Tibberu jste nedali souhlas. Nic není propojeno.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber teď není dostupný. Zkuste to za chvíli znovu se stejnou adresou.";
  @override
  String get eigenPrijsPlakken =>
      "Vložit";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Odpojit?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Aplikace smaže vaše přihlašovací údaje k Tibberu a vaše ceny v tomto telefonu. Potom zase plánuje bez vaší vlastní ceny.";
  @override
  String thuisPrijsNiet(String bron) =>
      "S cenami z $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Zdroj: $bron (u vás doma)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Plánovat s cenami z $bron";
  @override
  String get thuisPrijsVoor =>
      "Aplikace pak plánuje s těmito cenami, ne s hodinovými cenami, které si stahuje sama.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Aplikace čte vaše ceny elektřiny ve vaší vlastní wifi, přímo z $bron. Zůstávají v tomto telefonu. Aplikace bere cenu tak, jak ji $bron uvádí. Nejsou v ní daně a přirážka? Pak jsou bez nich i částky v aplikaci.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Aplikace žádá $bron o ceny.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron neposkytuje žádné ceny. Nejdřív tam nastavte svou cenu elektřiny.";
  @override
  String thuisPrijsVast(String bron) =>
      "V $bron je cena celý den stejná. Kvůli ceně je tedy jedno, kdy něco zapnete.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron chce heslo. Aplikace pak ceny nemůže číst.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron teď není k zastižení. Aplikace může ceny číst jen doma, ve vaší vlastní wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Aplikace nedokáže přečíst odpověď z $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron uvádí ceny v měně $munt. S touto měnou aplikace plánovat neumí.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron uvádí ceny v měně $munt, ale aplikace tu počítá v měně $hier. Zkontrolujte, zda je měna v $bron správná.";
  @override
  String get thuisPrijsDagNiet =>
      "Ceny pro tento den ještě v tomto telefonu nejsou.";
  @override
  String get thuisPrijsOpen =>
      "Otevřete aplikaci doma, ve své vlastní wifi. Pak si je stáhne.";
  @override
  String get onlineEigenPrijs =>
      "Vaše vlastní cena elektřiny, u Tibberu";
  @override
  String get onlineStuurtEigenAccount =>
      "Odesláno: vaše vlastní přihlašovací údaje k Tibberu. Zpět: vaše vlastní ceny.";
  @override
  String get onlineViaInternet =>
      "Zařízení, které jste propojili přes internet vlastním klíčem, v tomto seznamu je.";
  @override
  String get koppelGroepLaadpaal =>
      "Nabíječka";
  @override
  String koppelGeluktLaden(String kw) =>
      "Hotovo: vaše nabíječka teď nabíjí výkonem $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Zůstává jen v tomto telefonu, v jeho zabezpečeném úložišti.";
  @override
  String get koppelApparaatId =>
      "ID zařízení";
  @override
  String get koppelWachtwoord =>
      "Heslo";
  @override
  String get koppelWachtwoordAlsAan =>
      "Heslo (jen pokud je zapnuté)";
  @override
  String get koppelGebruiker =>
      "Uživatelské jméno";
  @override
  String get koppelMeetwaarde =>
      "Hodnota";
  @override
  String get koppelMeetwaardeHulp =>
      "U chytré zásuvky prázdné. U čtečky elektroměru například SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Nejdřív vyplňte klíč nebo heslo.";
  @override
  String koppelGeluktAf(String kw) =>
      "Hotovo: elektroměr říká, že teď berete ze sítě $kw\u00A0kW.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Hotovo: střídač říká, že panely teď dávají $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Hotovo: zařízení odpovídá.";
  @override
  String get koppelStapHomeWizard =>
      "V aplikaci HomeWizard zapněte místní API pro svůj elektroměr P1.";
  @override
  String get koppelStapFronius =>
      "Máte Fronius GEN24? Otevřete webovou stránku střídače, jděte na Komunikace → Solar API a zapněte ho. Když to nejde, zeptejte se instalační firmy.";
  @override
  String get koppelApiUit =>
      "Místní API je ještě vypnuté.";
  @override
  String get koppelNietBereikbaar =>
      "Nedostupné. Jste doma ve své wifi?";
  @override
  String get koppelToestemming =>
      "Smí aplikace používat vaši domácí síť? Zapněte Místní síť v Nastavení → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Zařízení dává odpověď, kterou aplikace nezná. Vybrali jste správnou značku? Pak nám pošlete testovací zprávu níže.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Toto zařízení vyžaduje heslo. Aplikace se nepřihlašuje, takže ho zatím nemůže číst.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Toto zařízení vyžaduje heslo nebo token. Zadejte ho níže a znovu klepněte na Vyzkoušet.';
  @override
  String get amKoppelBezet =>
      'Zařízení odpovídá, ale právě ho čtou jiné aplikace. Zkuste to znovu za minutu.';
  @override
  String get amKoppelMeterPin =>
      'Váš WattWächter zatím nedostává z elektroměru hodnotu výkonu. Je na optickém portu elektroměru? Pokud stále nic nedává, nejdřív odemkněte PIN elektroměru.';
  @override
  String get amKoppelEsphomeNamen =>
      'Vaše čtečka ESPHome nemá senzory s názvy „Power Consumed“ a „Power Produced“. Aplikace čte jen tyto názvy, jak je má SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Nefunguje to s názvem? Zadejte tedy IP adresu; najdete ji ve svém routeru.';
  @override
  String get amKoppelShellyGeenEm =>
      'Tento Shelly nemá měřič energie, který aplikace čte. Aplikace čte Shelly EM, 3EM, Pro 3EM, Pro EM nebo EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Zařízení odpovídá, ale teď nedostává z elektroměru žádná data. Je správně připojené k portu elektroměru? Zkuste to znovu za minutu.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant odpovídá, ale váš energetický přehled zatím nezná síť, panely ani baterii. Nastavte je tam a znovu klepněte na Vyzkoušet.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Aplikace tuto hodnotu ve vašem zařízení Tasmota nenašla. Zařízení dává: $paden. Zadejte jednu z nich do pole Hodnota.';
  @override
  String get koppelGeenThuisAdres =>
      "Tohle není adresa ve vaší wifi. Aplikace tam nic neposílá.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Spotřebiče přes Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Pro Bosch, Siemens, Neff, Gaggenau a Constructa. Aplikace vidí, kdy vaše pračka, sušička nebo myčka skončí.";
  @override
  String get hcWaarom =>
      "Přihlásíte se na stránce Home Connect ve svém prohlížeči. Aplikace vaše heslo nikdy nevidí. Klíč zůstane v tomto telefonu. Jen když zapnete šifrovanou zálohu klíčů zařízení, uloží se do zálohy, zašifrovaný vaší heslovou frází. Aplikace něco spustí, jen když klepnete.";
  @override
  String get hcKoppel =>
      "Propojit Home Connect";
  @override
  String get hcCodeUitleg =>
      "Přihlaste se na stránce Home Connect. Chce kód? Zadejte tento kód:";
  @override
  String get hcOpenPagina =>
      "Otevřít stránku";
  @override
  String get hcKopieerCode =>
      "Zkopírovat kód";
  @override
  String get hcWachten =>
      "Čekám, až se přihlásíte…";
  @override
  String get hcVerlopen =>
      "Platnost kódu vypršela. Zkuste to znovu.";
  @override
  String get hcGeweigerd =>
      "Nedali jste souhlas. Nic není propojeno.";
  @override
  String get hcGekoppeld =>
      "Propojeno s Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect neukazuje žádnou pračku, sušičku ani myčku.";
  @override
  String get hcKiesMachine =>
      "Který spotřebič to je?";
  @override
  String get hcNietGekozen =>
      "Zatím nevybráno. Klepnutím vyberete.";
  @override
  String get hcOntkoppelVraag =>
      "Klíč Home Connect z tohoto telefonu zmizí. Vaše spotřebiče nic nepoznají. Souhlas, který jste dali, zůstává u Home Connect platný, dokud ho tam neodvoláte.";
  @override
  String hcKlaarOm(String tijd) =>
      "Hotovo v $tijd (podle vašeho spotřebiče)";
  @override
  String hcStartOm(String tijd) =>
      "Start v $tijd (podle vašeho spotřebiče)";
  @override
  String hcNaAdvies(String duur) =>
      "To je později, než doporučujeme: o $duur.";
  @override
  String hcVoorAdvies(String duur) =>
      "To je dřív, než doporučujeme: o $duur.";
  @override
  String get hcZoalsAdvies =>
      "Přesně podle doporučení.";
  @override
  String get hcGeenEindtijd =>
      "Váš spotřebič zatím nemá čas ukončení.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Nastavit čas ukončení na $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Nastavit čas startu na $tijd";
  @override
  String get hcBevestigTitel =>
      "Nastavit spotřebič?";
  @override
  String hcBevestigEind(String tijd) =>
      "Váš spotřebič spustí zvolený program později a skončí v $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Vaše myčka spustí zvolený program v $tijd.";
  @override
  String get hcInstellen =>
      "Nastavit";
  @override
  String get hcNietVerbonden =>
      "Váš spotřebič teď není připojen k Home Connect.";
  @override
  String get hcBedieningUit =>
      "Zapněte na spotřebiči dálkové ovládání.";
  @override
  String get hcStartUit =>
      "Zapněte na spotřebiči dálkový start. Zůstane zapnutý asi 24\u00A0hodin.";
  @override
  String get hcLokaalBezig =>
      "Někdo teď spotřebič ovládá tlačítky. Zkuste to za chvíli.";
  @override
  String get hcNietKlaar =>
      "Váš spotřebič není připraven ke startu. Zapněte ho a zavřete dvířka.";
  @override
  String get hcGeenProgramma =>
      "Nejdřív zvolte program na spotřebiči.";
  @override
  String get hcGelukt =>
      "Hotovo. Váš spotřebič je nastaven.";
  @override
  String hcFout(String tekst) =>
      "Home Connect hlásí: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect teď není dostupný. Zkuste to později.";
  @override
  String get hcOpnieuwKoppelen =>
      "Propojení už nefunguje. Propojte Home Connect znovu.";
  @override
  String get hcVernieuw =>
      "Načíst znovu";
  @override
  String get hcStaatWacht =>
      "Váš spotřebič teď čeká na čas spuštění.";
  @override
  String get hcStaatDraait =>
      "Váš spotřebič teď běží.";
  @override
  String get hcGeenStarttijd =>
      "Váš spotřebič zatím nehlásí žádný čas spuštění. Zkontrolujte na spotřebiči, zda je čas nastavený.";
  @override
  String get hcNietInAccount =>
      "Tento spotřebič už ve vašem účtu Home Connect není.";
  @override
  String hcVoegEerstToe(String machines) =>
      "V Home Connect: $machines. Nejdřív je v aplikaci přidejte ke svým spotřebičům.";
  @override
  String get hcOpslagSlot =>
      "Zabezpečené úložiště telefonu teď nejde přečíst. Odemkněte telefon a zkuste to znovu.";
  @override
  String get hcOntkoppelTitel =>
      "Odpojit?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: vaše pračka, sušička nebo myčka (jen testovací verze)";
  @override
  String get onlineStuurtHomeConnect =>
      "Odesláno: váš klíč Home Connect a čas, když ho nastavíte.";
  @override
  String liveOver(String kw) =>
      "Teď je $kw\u00A0kW navíc: dobrá chvíle něco zapnout.";
  @override
  String liveVanNet(String kw) =>
      "Teď berete ze sítě $kw\u00A0kW.";
  @override
  String livePanelen(String kw) =>
      "Panely teď dávají $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Vaše auto se teď nabíjí výkonem $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Vaše auta se teď nabíjejí dohromady výkonem $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "To nabíjení teď jde ze sítě, v drahé hodině.";
  @override
  String get liveWachtAlsHetKan =>
      "Vaše panely teď dávají mnohem méně, než se čekalo. Počkejte, pokud můžete.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Teď naměřeno: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Baterie je nabitá na ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Baterie plná: co teď zapnete, jde ze slunce.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafy";
  @override
  String get grafiekStroom =>
      "Elektřina";
  @override
  String get grafiekGisteren =>
      "Včera";
  @override
  String get grafiekZon =>
      "Slunce, naměřené";
  @override
  String get grafiekZonVerwacht =>
      "Slunce, očekávané";
  @override
  String get grafiekVanNet =>
      "Ze sítě";
  @override
  String get grafiekNaarNet =>
      "Do sítě";
  @override
  String get grafiekHuis =>
      "Dům";
  @override
  String get grafiekHuisUitleg =>
      "Spotřeba domu je dopočítaná: síť plus slunce plus baterie.";
  @override
  String get grafiekBesteUren =>
      "Nejlepší hodiny";
  @override
  String get grafiekPrijzen =>
      "Ceny elektřiny";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Výš znamená dráž. Částky uvidíte, až zadáte vlastní cenu za kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Pod čarou je cena pod nulou.";
  @override
  String get grafiekBatterij =>
      "Baterie";
  @override
  String get grafiekApparaten =>
      "Spotřebiče";
  @override
  String get grafiekAuto =>
      "Nabíjení auta";
  @override
  String get grafiekWarmtepomp =>
      "Tepelné čerpadlo";
  @override
  String get grafiekPerDag =>
      "Po dnech";
  @override
  String get grafiek7Dagen =>
      "7 dní";
  @override
  String get grafiek30Dagen =>
      "30 dní";
  @override
  String get grafiekAlleenOpen =>
      "Naměřeno, když byla aplikace otevřená.";
  @override
  String get grafiekGeenMeting =>
      "Naměřené grafy se objeví, jakmile propojíte elektroměr, střídač nebo baterii.";
  @override
  String get grafiekNogNiets =>
      "Zatím není co ukázat.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Slunce: nejvýš $kw v $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Ze sítě $vanNet, do sítě $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Baterie teď $nu, nejméně $laag, nejvíc $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: nejvýš $kw, dnes $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Slunce $zon, ze sítě $vanNet, do sítě $naarNet.";
  @override
  String get grafiekNu =>
      "Teď";
  @override
  String get grafiekGoedkoopsteUur =>
      "Nejlevnější hodina";
  @override
  String get grafiekDeelsGemeten =>
      "Naměřeno zčásti";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct spotřebováno doma";
  @override
  String get grafiekGemiddeldPerDag =>
      "Průměr za den";
  @override
  String get grafiekGemiddeld =>
      "Průměr";
  @override
  String get grafiekSamenVandaag =>
      "Celkem dnes";
  @override
  String get grafiekTotNu =>
      "Zatím";
  @override
  String get grafiekNietGemeten =>
      "Neměřeno";
  @override
  String get grafiekToonTabel =>
      "Zobrazit jako tabulku";
  @override
  String get grafiekVerbergTabel =>
      "Skrýt tabulku";
  @override
  String get grafiekKTijd =>
      "Čas";
  @override
  String get grafiekKDag =>
      "Den";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Naměřeno zařízením $bron v $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Dokud saldujete, čas nic neušetří."
        : "Dokud saldujete, vlastní spotřeba ušetří jen poplatek za přetoky: ${approx(kosten)} za kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Od roku $vanaf má vlastní spotřeba hodnotu o ${approx(later)} za kWh vyšší než dodávka do sítě.";
  }
  @override
  String opDag(int weekday) => const ['v pondělí', 'v úterý', 've středu', 've čtvrtek', 'v pátek', 'v sobotu', 'v neděli'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Váš telefon blokuje oznámení aplikace SunMoment.";
  @override
  String get betalingNogVerwerkt => "Platba se ještě zpracovává. Může to chvíli trvat.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Nemusíte platit znovu. Později klepněte na „$opnieuwKijken“.";
  @override
  String get opnieuwKijken => "Zkontrolovat znovu";
  @override
  String get winkelBezig => "Probíhá, chvilku…";
  @override
  String get terugbetaaldTekst => "Plná verze je vypnutá: obchod už vaši koupi nezobrazuje. Stává se to po vrácení peněz nebo když je v obchodě přihlášený jiný účet.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Dnes už na čase nezáleží.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Zítra levně: $venster.";
  @override
  String get geenWeerbericht => "Žádná předpověď";
  @override
  String get geenWeerberichtTekst => "Až to zase půjde, uvidíte svou chvíli.";
  @override
  String get meldTochThuistijd => "Přesto oznamovat, v čase doma";
  @override
  String meldingenTijdThuis(String plaats) => "Oznámení chodí podle místního času: $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Od zítřka bude v baterii málo energie. Raději perte dnes." : "Od zítřka bude v baterii málo energie.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Od zítřka: $woord až do ${const ['pondělí', 'úterý', 'středy', 'čtvrtka', 'pátku', 'soboty', 'neděle'][weekday - 1]} včetně.";
  @override
  String get zonKomtNietOp => "Slunce tu v těchto dnech nevychází.";
  @override
  String get gebruikGoedkopeUren => "Využijte levné hodiny.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Počkejte do zítřka." : "Počkejte do ${const ['pondělí', 'úterý', 'středy', 'čtvrtka', 'pátku', 'soboty', 'neděle'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Musí to být dnes? $venster." : "Musí to být zítra? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "${_dny(dagen)} zdarma, potom jednorázová platba, pokud chcete.";
  @override
  String get kiesEerstPlaats => "Nejdřív vyberte své místo.";
  @override
  String get kiesPlaatsUitLijst => "Klepněte na své místo v seznamu.";
  @override
  String get zonVoorbijVandaag => "Dnešní slunce už skončilo.";
  @override
  String get zonnigsteUrenVoorbij => "Nejslunečnější hodiny dneška už skončily.";
  @override
  String nogGratis(int days) => "Ještě ${_dny(days)} zdarma";
  @override
  String get weerKort => "Počasí: německá meteorologická služba (DWD)";
  @override
  String get prijsRedenMinstDuur => "Nejlevnější vhodná chvíle.";
  @override
  String get jaMeldHetMe => "Ano, dejte mi vědět";
  @override
  String get eenPrijsAnders =>
      "Jiná smlouva? Změňte to zde.";
  @override
  String get alElders => "Máte už SunMoment jinde?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Nejlevněji";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Máte tento tarif: $naam? Levně: $uren.";
  @override
  String get landVraagDureUren =>
      "Platíte za elektřinu víc v pevně daných hodinách?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Zítra méně slunce.";
  @override
  String get rekenhulpTitel => "Jakou hodnotu má vaše vlastní elektřina?";
  @override
  String get rekenhulpUitleg => "Zadejte, kolik stojí kWh ze sítě a kolik dostanete za kWh, kterou dodáte do sítě. Pak uvidíte, jakou hodnotu má kWh z vaší střechy.";
  @override
  String get zelfGebruikGeenWinst => "S vaším tarifem vlastní spotřeba nic neušetří. Na čase nezáleží.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Tady vám solární elektřina vynese víc, když ji pošlete do sítě. Proto aplikace plánuje vaše spotřebiče do nejlevnějších hodin, ne podle slunce.";
  @override
  String get boilerOpPrijs =>
      "Bojler: nechte ho ohřívat v nejlevnějších hodinách, ne když svítí slunce. Solární elektřina vám vynese víc, když ji pošlete do sítě.";
  @override
  String get zonGelijkPrijsTelt =>
      "Tady vám solární elektřina vynese aspoň stejně, když ji pošlete do sítě. Proto aplikace plánuje vaše spotřebiče do nejlevnějších hodin, ne podle slunce.";
  @override
  String get boilerOpPrijsGelijk =>
      "Bojler: nechte ho ohřívat v nejlevnějších hodinách, ne když svítí slunce. Solární elektřina vám vynese aspoň stejně, když ji pošlete do sítě.";
  @override
  String get zonAllesVerkocht =>
      "Veškerá vaše solární elektřina se prodává. Co doma spotřebujete, jde ze sítě. Na čase pro váš účet nezáleží.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Tady elektřina, kterou pošlete do sítě, vynese víc, než stojí elektřina ze sítě. Spotřebiče raději zapínejte, když slunce nesvítí na vaše panely, například po západu slunce${rond == null ? '' : ' (kolem $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Raději po západu slunce';
  @override
  String autoMorgenZon(String kwh) =>
      "Zítra vaše střecha dá autu asi $kwh\u00A0kWh. V noci nabijte jen to, co budete potřebovat zítra ráno.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elektrokolo", 'laptop' => "notebook", 'phone' => "telefon nebo powerbanka", 'tools' => "baterie nářadí", 'mower' => "robotická sekačka", _ => id };
  @override
  String get kleineApparatenVraag => "Co rádi nabíjíte ze sluneční energie?";
  @override
  String get kleineApparatenUitleg => "Obrazovka Dnes vám pak ukáže, kdy vaše panely dávají dost. Výkon každé nabíječky je odhad.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Od $van do $tot dávají vaše panely dost pro tato zařízení: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkonová sada";
  @override
  String get salderenKlopt => "Ano, souhlasí";
  @override
  String get salderenAnders => "U mě je to jinak";
  @override
  String get salderenToch => "Chcete přesto využívat vlastní slunce?";
  @override
  String get salderenDagzinAan => "Ukázat nejlepší chvíli";
  @override
  String get huisgenootVraag => "Nebydlíte sami? Propojte telefony v domácnosti: uvidíte navzájem, co už běží.";
  @override
  String get autoThuisVraag => "Kdy je auto přes den doma?";
  @override
  String get autoAlleenWeekend => "Jen o víkendu";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Dnes málo slunce. Lepší den: $dag." : "Zítra málo slunce. Lepší den: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Počítáno bez domácí baterie. Máte ji? Zadejte ji v části $waar.";
  @override
  String salderenZin(String plaats) =>
      "V místě $plaats máte obvykle saldování: co dodáte do sítě, se odečte od toho, co odeberete. Čas pak na účtu mnoho nemění.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Kdy se to chcete dozvědět?';
  @override
  String get wanneerOchtend => 'Ráno';
  @override
  String get wanneerAvond => 'Večer předem';
  @override
  String get wanneerMoment => 'Až bude čas';
  @override
  String get wanneerAllebei => 'Ráno a večer předem';
  @override
  String get wanneerMomentUitleg => 'Oznámení přijde, když se má spotřebič zapnout.';
  @override
  String get kanaalDag => 'Denní oznámení';
  @override
  String get kanaalDagUitleg => 'Nejlepší chvíle pro vaše spotřebiče';
  @override
  String get stilVraag => 'Aplikace se chvíli neozývala, protože jste ji neotevřeli. Byli jste pryč?';
  @override
  String get stilTerug => 'Ano, jsem zpět';
  @override
  String get stilGeen => 'Raději bez oznámení';
  @override
  String get ietsAnders => 'Něco jiného?';
  @override
  String get balkonsetTelt => 'Počítá se i balkonová sada.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Dnes málo slunce. Levně: $venster.' : 'Zítra málo slunce. Levně: $venster.';
  @override
  String get proefVoorbijGrijs => 'Zkušební doba skončila. Dnes o nic nepřicházíte: je málo slunce.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Slunce $window.';
  @override
  String redenWisselend(String window) => 'Polojasno: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Nastavíte ho později? Zvolte hodnotu, se kterou se spustí kolem $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Spusťte program kolem $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Nevíte, jaký časovač má váš spotřebič. Aplikace řekne, kdy ho spustit.';
  @override
  String regelTimerAanname(String uren) =>
      'Aplikace počítá s časovačem nejvýš na $uren dopředu.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Více';
  @override
  String get grpPlaatsPanelen => 'Místo a panely';
  @override
  String get grpMeldingenThuis => 'Oznámení a domov';
  @override
  String get tipsTitel => 'Tipy';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Tady dostanete za solární elektřinu víc, než stojí elektřina ze sítě. Vlastní spotřeba pak peníze nepřináší. Proto aplikace neukazuje částku.';
  @override
  String get maandBlokken =>
      'Tady vaše cena závisí na tom, kolik elektřiny spotřebujete za měsíc, ne na hodině.';
  @override
  String get gratisTot24Kwh =>
      'V těchto hodinách je zdarma nejvýše 24\u00A0kWh denně. Nad tento limit platíte nejnižší sazbu z ostatních hodin. Podívejte se do smlouvy.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Do roku $jaar máte ještě saldování. Do té doby čas na vašem účtu změní jen málo. Potom: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Do roku $jaar máte ještě saldování. U výkupní ceny zadejte, kolik vám dodavatel platí za kWh elektřiny, kterou dodáváte do sítě. To se počítá od roku $jaar. Nevíte? Nechte pole prázdné.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} spotřebováno";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Z toho $kwh navíc díky času";
  @override
  String waaromGebruikt(String kwh) =>
      "Tento cyklus spotřebuje $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Když spotřebič zapnete teď, poběží úplně ze slunce."
      : pct >= 50
          ? "Když spotřebič zapnete teď, poběží většinou ze slunce."
          : "Když spotřebič zapnete teď, poběží zčásti ze slunce.";
  @override
  String get faqTitel =>
      "Časté otázky";
  @override
  String get faqNietErbij =>
      "Není tu vaše otázka? Pošlete nám zprávu.";
  @override
  String get faqAlleenEngels =>
      "Tyto odpovědi jsou zatím v angličtině.";
  @override
  String get aannameThuis =>
      "Aplikace předpokládá, že je přes den někdo doma.";
  @override
  String kloptNietPad(String a, String b) =>
      "Neplatí to? Změňte to v $a → $b.";
  @override
  String get perWeekAanname =>
      "Jsou to obvyklé počty; nezadali jste je sami. Nesedí to? Klepněte na „$voorstelAanpassen“.";
  @override
  String get perWeekUitleg =>
      "Podle těchto počtů aplikace vybírá pro každý spotřebič nejslunečnější dny týdne. Dnešní plán se tím nemění. Pomlčka (–) znamená: zatím žádný počet, tedy žádný týdenní návrh pro tento spotřebič.";
  @override
  String get tijdAanpassen =>
      "Změnit čas";
  @override
  String get anderMoment =>
      "Zapnuto v jiný čas";
  @override
  String get anderMomentUitleg =>
      "Vyberte čas. Aplikace započítá slunce z té chvíle.";
  @override
  String dagMeesteZon(String venster) =>
      "Nejvíc slunce kolem $venster.";
  @override
  String get dagPlanKomt =>
      "Plán s časy přijde den předem, v záložce „$morgen“.";
  @override
  String get zonKaartWaarom =>
      "Bez panelů slunce na vašem účtu nic nezmění. Aplikace neví, jestli bude pršet.";
  @override
  String get plaatsGeenPostcode =>
      "Hledat podle PSČ nejde. Napište název své obce nebo větší obce poblíž.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: na ploché střeše, šikmo na konstrukci. $dakPlatLiggend: panely leží opravdu naplocho.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "někdo z domácnosti";
  @override
  String get terugOpDieTelefoon =>
      "Vrátit to lze jen na tom telefonu.";
  @override
  String get zelfInvullen =>
      "Ne, chci to vyplnit";
  @override
  String get proefAppleVraagt =>
      "Apple vás pak požádá o potvrzení bezplatného nákupu. Nic neplatíte.";
  @override
  String proefStartIosLater(int dagen) =>
      "Na iPhonu a iPadu spouštíte zkušební dobu sami, tlačítkem „${proefStartKnop(dagen)}“ v $instellingen → $volledigTitel. Nikdy vám nebude nic automaticky účtováno.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Napište nám přes $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Zobrazit plnou verzi";
  @override
  String get typJePlaats =>
      "Napište své místo";
  @override
  String get geenGpsRegel =>
      "Aplikace vaši polohu nepotřebuje. Stačí napsat vaše místo.";
  @override
  String get huisgenootStart =>
      "Používá už někdo z domácnosti SunMoment? Naskenujte nebo vložte kód";
  @override
  String get huisgenootStartGeen =>
      "Jste propojeni. Nastavení vaší domácnosti tu ještě není. Odpovězte na otázky zde.";
  @override
  String get huisgenootStartOffline =>
      "Není internet. Zkuste to později znovu, nebo odpovězte na otázky sami.";
  @override
  String herinnerMeOm(String tijd) =>
      "Připomenout v $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "V $tijd dostanete oznámení.";
  @override
  String get gewoneDagLabel =>
      "Předpověď počasí chybí: toto je běžný den v tomto ročním období.";
  @override
  String get verwachtingTeOud =>
      "Vaše poslední předpověď je starší než tři dny, proto se už nepoužívá.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Časovač na $uren · hotovo kolem $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Časovač na $uren · start kolem $tijd";
  @override
  String get andersMenu =>
      "Jiný čas";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Dnes žádné oznámení: je to tak správně. V den s dostatkem slunce se aplikace zase ozve."
          : "Dnes žádné oznámení: je to tak správně. Aplikace se zase ozve první den s dostatkem slunce. Podle předpovědi: $dag.";
  @override
  String get exportWeetJe =>
      "Víte, kolik elektřiny jste loni dodali do sítě? Aplikace pak počítá přesněji.";
  @override
  String get invullen =>
      "Vyplnit";
  @override
  String get welkomKlein =>
      "Bez účtu · pár krátkých otázek";
  @override
  String get instellingenBewaard =>
      "Vaše nastavení je uložené.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Kolem této doby svítí na vaše panely hodně slunce. Tento cyklus pak běží ${bijnaAlles ? 'téměř celý' : 'z velké části'} na vaši vlastní elektřinu.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Chybí mi (dejte x do závorek):\n[ ] hodinové ceny v mé zemi\n[ ] nabíjení domácí baterie ze sítě\n[ ] něco jiného:\n";
  @override
  String get huisNogEenTelefoon =>
      "Propojit další telefon";
  @override
  String get huisWatGedeeld =>
      "Co se sdílí?";
  @override
  String get huisTelefoonNaam =>
      "Jak se jmenuje tento telefon?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Tento název vidí jen vaše domácnost. Například: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Propojeno s: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Na tomto telefonu ještě zbývá";
  @override
  String get nieuweTelefoonUitleg =>
      "Pár věcí se v souboru nepřenese. Vyřiďte je tady.";
  @override
  String get nieuweTelefoonHuis =>
      "Měli jste propojenou domácnost? Pokud to jde, nejdřív odpojte starý telefon. Pak tento telefon propojte znovu.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Propojit tento telefon";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Od ${datumKort(eind)} dostanete méně za elektřinu, kterou dodáte do sítě. Tehdy vám tato aplikace pomůže nejvíc.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Dnes' : 'Zítra'} $venster je elektřina mnohem dražší než obvykle.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Dnes' : 'Zítra'} na denní době skoro nezáleží.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Mezi $van a $tot vás dodávka do sítě stojí peníze. Spotřebujte v tu dobu co nejvíc sami.";
  @override
  String get uurWilIk =>
      "Dejte nám vědět, že to chcete";
  @override
  String get contractCheckAuto =>
      "Auto se nepočítá. U vás nejspíš dělá největší rozdíl.";
  @override
  String get contractCheckGroot =>
      "Domácí baterie a tepelné čerpadlo se nepočítají. Výsledek platí jen pro pračku, myčku a sušičku.";
  @override
  String get tariefStaatOp =>
      "Najdete to na ročním vyúčtování.";
  @override
  String tariefResultaat(String gap) =>
      "Vlastní spotřeba má teď hodnotu o ${approx(gap)} na kWh vyšší než dodávka do sítě.";
  @override
  String get exportPerUur =>
      "Za elektřinu dodanou do sítě dostávám každou hodinu jinou cenu";
  @override
  String get exportPerUurUitleg =>
      "Aplikace pak počítá po hodinách s burzovní cenou. Poplatky ani přirážky vašeho dodavatele aplikace nezná: částka je odhad. Dostáváte za dodanou elektřinu pevnou cenu? Pak to nechte vypnuté.";
  @override
  String get uurTerugGeenBedrag =>
      "Za elektřinu dodanou do sítě dostáváte každou hodinu jinou cenu. Aplikace umí částku spočítat jen pro dnešek, s dnešními cenami a vaší vlastní cenou za kWh. Proto tu vidíte kWh a ne částku.";
  @override
  String somUurTerug(String gap) =>
      "Za elektřinu dodanou do sítě dostáváte každou hodinu jinou cenu. Aplikace porovnává s běžnou denní dobou: vaše vlastní cena v průměru za den minus burzovní cena ve slunečných hodinách, vážená podle toho, kolik je v nich slunce. Dnes je to $gap na kWh. Poplatek za přetoky u vašeho dodavatele aplikace nezná.";
  @override
  String get tariefKostenHoe =>
      "Jak platíte poplatek za přetoky?";
  @override
  String get tariefKostenPerKwh =>
      "Za kWh";
  @override
  String get tariefKostenVast =>
      "Pevná částka za měsíc nebo pásmo";
  @override
  String get tariefKostenVastUitleg =>
      "Pevnou částku aplikace nepočítá na jeden cyklus: jedno praní na vlastní elektřinu ze slunce ji nezmění. Když dodáte méně, můžete se ale dostat do nižšího pásma.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Zbytek (${approxKwh(kwh)}) bude ze sítě." : "Zbytek (${approxKwh(kwh)}): od $from do $to.";
  @override
  String get autoOp1FaseMeer =>
      "Na 1 fázi půjde víc energie z vaší střechy.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'dnes' : 'zítra'} zbývá málo slunce. Potřebujete přesto nabíjet? Nejvíc slunce je od $from do $to.";
  @override
  String get ampMinUitleg =>
      "Nejde nabíjecí proud snížit? Zvolte pak stejný jako výše.";
  @override
  String get autoDeelsNet =>
      "Část bude ze sítě.";
  @override
  String get autoZelf =>
      "Ano, moje nabíječka si to řídí sama";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Teplá voda: nastavte program teplé vody tepelného čerpadla na $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Zvoleno aplikací: v den s předpovědí počasí rozhoduje teplota. Od 18\u00A0°C aplikace nepočítá nic, při mrazu celý výkon, mezi tím část.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Je auto přece jen doma? Pak od $from do $to, $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Vaše baterie: dnes večer ${approxKwh(kwh)}${ochtend ? ', vystačí do rána' : tot == null ? '' : ', vystačí do ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Vaše baterie je plná kolem $tijd. Potom jde vaše slunce do sítě: to je nejlepší chvíle pro vaše spotřebiče.";
  @override
  String get accuVangtAlles =>
      "Vaše baterie se nenabije doplna a pojme všechno. Na čase pak moc nezáleží.";
  @override
  String accuNietVol(String kwh) =>
      "Vaše baterie se nenabije doplna: vaše slunce do ní dodá ${approxKwh(kwh)}. Co pustíte přes den, jde přímo ze střechy.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Auto a bojler si nejdřív vezmou ${approxKwh(kwh)} slunce. To se do baterie nedostane."
          : car
              ? "Auto si nejdřív vezme ${approxKwh(kwh)} slunce. To se do baterie nedostane."
              : "Bojler si nejdřív vezme ${approxKwh(kwh)} slunce. To se do baterie nedostane.";
  @override
  String get omvormerGrens =>
      "Váš střídač dodá nejvýše";
  @override
  String get omvormerGrensUitleg =>
      "Prázdné = bez omezení. Výkon je uvedený na střídači nebo v jeho aplikaci.";
  @override
  String omvormerVeelMeer(String panels) =>
      "To je mnohem víc než všechny vaše panely dohromady ($panels). Je číslo správně? Překlep se promítne do každé předpovědi.";
  @override
  String omvormerVeelMinder(String panels) =>
      "To je mnohem méně než všechny vaše panely dohromady ($panels). Je číslo správně? Aplikace pak ani za slunečného dne nepočítá s víc.";
  @override
  String get basisVerbruik =>
      "Váš dům spotřebuje vždy asi";
  @override
  String leegIsAanname(String v) =>
      "Prázdné = $v (zvoleno aplikací).";
  @override
  String get avondVerbruik =>
      "Váš dům večer spotřebuje asi";
  @override
  String get boilerVermogen =>
      "Výkon vašeho bojleru";
  @override
  String get ogWegVerbruik =>
      "Když jsem pryč, za den";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Mezi $van a $tot dává vaše sada ${approx(watt)} víc, než spotřebuje váš dům. Vhodná chvíle na: nabíjení nebo spotřebič do $watt.";
  @override
  String get balkonAllesZelf =>
      "Co vaše sada dnes dá, spotřebuje váš dům sám (lednička, router). Nemusíte kvůli tomu nic plánovat.";
  @override
  String get aannamesTitel =>
      "S čím aplikace počítá?";
  @override
  String get aannameEigen =>
      "Zvoleno aplikací";
  @override
  String get aannameZelf =>
      "Vyplněno";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Váš dům bez spotřebičů: $thuis, když je někdo doma, $weg, když doma nikdo není, a v noci.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Střídač: omezení není vyplněné. Aplikace počítá s výkonem vašich panelů." : "Střídač: nejvýše $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Z elektřiny vašich panelů se ${percent(pct)} ztratí v kabelech, ve střídači a nečistotou na panelech. Je to výchozí hodnota PVGIS (Evropská komise).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Bojler: $kw kW, $duur denně.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkonová sada: výkon není vyplněný. Aplikace počítá s $watt. To je hranice pro balkonové sady, ne výkon vaší vlastní sady."
          : "Balkonová sada: nejvýše $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Zde smí vaše sada dodávat celkem nejvýš $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Kolik wattů je povoleno a zda ji smíte zapojit sami, se v každé zemi liší.";
  @override
  String get stekkerRegelsKnop =>
      "Zobrazit pravidla tam, kde bydlíte";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkonová sada: výkon není vyplněný. Aplikace počítá s $watt${usual ? ', obvyklou velikostí' : ''}. Kolik wattů je povoleno, se liší podle země.";
  @override
  String get aannameBron =>
      "Číslo se zdrojem";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Přes den doma: ${overdag == null ? 'liší se podle dne' : overdag ? 'ano' : 'ne'}.${terug == null ? '' : " Zpět doma kolem $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Aplikace počítá jedno mytí v myčce jako zhruba $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Aplikace počítá jedno sušení v sušičce jako zhruba $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Odkaz se neotevřel. Adresa je teď ve vaší schránce.";
  @override
  String get controleTitel =>
      "Jak si to ověříte sami";
  @override
  String get controleOpbrengst =>
      "Denní výroba: porovnejte s aplikací střídače.";
  @override
  String get controleNet =>
      "Méně dodávky do sítě: podívejte se na stav elektroměru.";
  @override
  String get controleBesparing =>
      "Úspora: je to odhad. Změřit se nedá.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Co tady změníte, uloží se hned.';
  @override
  String get planVerandertVraag =>
      'Váš plán se změní. Pokračovat?';
  @override
  String get doorgaanKnop =>
      'Pokračovat';
  @override
  String gewijzigd(String wat) =>
      'Změněno: $wat';
  @override
  String get ongedaanGemaakt =>
      'Vráceno zpět.';
  @override
  String get paneelMinder =>
      'O jeden panel méně';
  @override
  String get paneelMeer =>
      'O jeden panel více';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: jednou týdně méně';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: jednou týdně více';
  @override
  String get anderDakVraag =>
      'Také jiná střecha?';
  @override
  String get anderDakJa =>
      'Ano, jiná střecha';
  @override
  String get zelfdePanelen =>
      'Ne, stejné panely';
  @override
  String get vorigeInstellingenTerug =>
      'Vrátit předchozí nastavení';
  @override
  String get vorigeInstellingenUitleg =>
      'Vrátí se nastavení z doby před převzetím. Jde to 24 hodin.';
  @override
  String get terugzetten =>
      'Vrátit';
  @override
  String get allesWissen =>
      'Vše smazat a začít znovu';
  @override
  String get nietAllesGewist =>
      'Nepodařilo se smazat vše. Zkuste to znovu.';
  @override
  String get allesWissenUitleg =>
      'Vaše nastavení a úspora na tomto telefonu zmizí. Váš nákup zůstane.';
  @override
  String get wissenKnop =>
      'Smazat';
  @override
  String get nlVoorlichting =>
      'nizozemská spotřebitelská poradna';
  @override
  String get woordenlijstTitel =>
      'Slovníček';
  @override
  String get paarDagenWeg =>
      'Budu pár dní pryč…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Saldování (net metering)',
            'Elektřina, kterou dodáte do sítě, se odečte od té, kterou ze sítě odeberete.'),
        ('Poplatek za přetoky',
            'Co si dodavatel účtuje za elektřinu, kterou dodáte do sítě.'),
        ('Wp a kWp',
            'Watt-peak (špičkový výkon): kolik panel dá při standardním testu za ostrého slunce (1000\u00A0W/m², 25\u00A0°C). Venku je to obvykle o něco méně, za chladného jasného dne někdy více. 1 kWp je 1000 Wp.'),
        ('Střídač',
            'Zařízení, které mění stejnosměrný proud z panelů na střídavý proud pro váš dům.'),
        ('Kapacitní tarif',
            'Platíte i za svou nejvyšší spotřebu v jednu chvíli, nejen za celek.'),
        ('Dynamický tarif',
            'Cena vaší elektřiny se mění každou hodinu nebo čtvrthodinu podle ceny na trhu.'),
        ('Výkupní cena',
            'Kolik dostanete za každou kWh, kterou dodáte do sítě.'),
        ('Cyklus',
            'Jedno spuštění spotřebiče, například jedno praní.'),
        ('Vlastní slunce',
            'Elektřina z vašich panelů, kterou hned sami spotřebujete.'),
        ('Burzovní cena',
            'Cena elektřiny na burze, bez daní a bez nákladů dodavatele.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Slunce je zpátky';
  @override
  String get meldingenUit => 'Oznámení jsou vypnutá';
  @override
  String get hulpTandwiel =>
      '„Nastavení“ tu znamená nastavení telefonu (ozubené kolečko), ne nastavení v SunMoment.';
  @override
  String get hulpLaatZien =>
      'Nedaří se? Ukažte tuto obrazovku někomu, kdo vám může pomoct.';
  @override
  String get hulpAndereTelefoons => 'Jiné telefony';
  @override
  String get testNietGezien => 'Neviděli jste ho?';
  @override
  String get watTeldeMee => 'Co se započítalo';
  @override
  String get weggehaald => 'Odebráno';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} z ${balkon ? 'vaší balkonové sady' : 'vaší střechy'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} navíc z ${balkon ? 'vaší balkonové sady' : 'vlastní střechy'} díky tomuto času";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Tento cyklus dostane ${approxKwh(kwh)} z ${balkon ? 'vaší balkonové sady' : 'vaší střechy'}: ${approxPercent(pct)} toho, co spotřebuje.";
  @override
  String waaromTijdstip(String kwh) =>
      "Rozdíl, ${approxKwh(kwh)}, je navíc díky času. Počítá se jako úspora.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Tyto cykly spotřebují ${approxKwh(kwh)} z ${withKwh(over)}, které zbývají.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Očekáváno ${isToday ? 'dnes' : 'zítra'}: ${approxKwh(kwh)} z vaší balkonové sady";
  @override
  String get batterijNietOplost =>
      "Co vaše baterie nevyřeší: když je plná, zbytek jde do sítě. V šedivý den se nenabije; pak se počítá přímé slunce. A těžký cyklus večer ji vybije ještě před nocí.";
  @override
  String get batterijNetLaden =>
      "Aplikace zatím nepočítá s nabíjením ze sítě.";
  @override
  String get batterijNetLadenStand =>
      "Nabíjí se v noci ze sítě? Pak ráno zadejte v části „$accuStandVraag“, jak je nabitá.";
  @override
  String get accuBruikbaarHulp =>
      "V aplikaci vaší baterie se tomu často říká rezerva. Rezerva ${percent(10)}? Zvolte ${percent(90)}. Je velikost už využitelná část? Zvolte ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Více o vaší baterii";
  @override
  String get onlineThuisnetwerk =>
      "Aplikace čte vaše propojená zařízení ve vaší domácí síti, dokud je aplikace otevřená. Nejde to přes internet. Proto to v tomto seznamu není.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "baterie" : "baterie ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "prázdná";
  @override
  String ogTegelLaagst(int pct) =>
      "nejníž ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "kolem $tijd";
  @override
  String ogRendement(int pct) =>
      "Z toho, co jde do baterie, se vrátí asi ${percent(pct)}. Toto číslo je od jednoho výrobce lithiových baterií (Tesla Powerwall 3, katalogový list 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Z toho, co jde do olověné baterie, se vrátí asi ${percent(pct)}. Údaj pochází ze studie pro ministerstvo energetiky USA (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Zvoleno aplikací: bez slunce dům spotřebuje večer $avondKw\u00A0kW a v noci $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Vaše tepelné čerpadlo se počítá i po západu slunce: asi $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "S domácí baterií se jako úspora počítá to, o kolik méně si dům vezme ze sítě než při cyklu v běžnou dobu (start mezi $van a $tot). Aplikace to počítá po půlhodinách, i s baterií.";
  @override
  String get geldBatterijOnbekend =>
      "Máte domácí baterii, ale aplikace nezná její velikost. Proto tu není částka. Zadejte velikost v části $instellingen → $grpPlaatsPanelen → $grpDak; pak bude aplikace počítat s vaší baterií.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Není třeba";
  @override
  String timerZetVanaf(String tijd) =>
      "Nastavte časovač od $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Teď nemusíte dělat nic. V $tijd dostanete oznámení.";
  @override
  String get landGewijzigdPrijzen =>
      "Země změněna. Vaše ceny byly smazány.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Tento překlad ještě nikdo nezkontroloval. Všimli jste si chyby? Dejte nám prosím vědět.';
  @override
  String get nogNietNagekeken => 'zatím nezkontrolováno';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Se vším všudy pak platíte průměrně $prijs za kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Se vším všudy pak dostáváte peníze: průměrně $prijs za kWh.";
  @override
  String get autoNaApparaten =>
      "Nabíjení spusťte, až ostatní spotřebiče skončí, ne současně.";
  @override
  String get uurprijsGeenBedrag =>
      "S hodinovými cenami má kWh každou hodinu jinou hodnotu. Aplikace tyto ceny pro vaše místo zatím nezná. Proto vidíte kWh, a ne částku.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Vaše cena během cyklu, se vším všudy: průměrně $prijs za kWh. V běžnou dobu ($van–$tot) toho dne: průměrně $gewoon.";
  @override
  String get tipEigenDroger =>
      "Počítáno s vaší sušičkou (viz $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "S panely aplikace plánuje podle vašeho slunce: ve slunečných hodinách je vaše vlastní elektřina nejlevnější. V šedých dnech se podívejte do aplikace svého dodavatele.";
  @override
  String get uurGeenLeverancier =>
      "Levné hodiny najdete v aplikaci svého dodavatele.";
  @override
  String get uurKiesZelf =>
      "Vybrat levné hodiny sami";
  @override
  String get salderenGestoptTitel =>
      "Saldování skončilo";
  @override
  String get salderenGestoptTekst =>
      "Solární elektřina, kterou spotřebujete doma, má teď větší cenu než elektřina, kterou dodáte do sítě. Zadejte novou výkupní cenu a poplatek za přetoky, pak bude částka správně.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dny zkušební doby, kdy pro vás aplikace měla plán: $dagen. Zatím jste neoznačili žádný cyklus. Proto se nezapočítala žádná úspora.";
  @override
  String get nooitVanzelf =>
      "Nemusíte nic dělat. Nikdy vám nebude nic automaticky účtováno.";
  @override
  String get koopGratisDal =>
      "Zdarma zůstávají: dnešní levné hodiny.";
  @override
  String koopVia(String winkel) =>
      "Platíte jen jednou, přes $winkel. Nejde o předplatné a nic se automaticky neprodlužuje.";
  @override
  String get proefWinkelWeg =>
      "App Store teď neodpovídá. Proto zkušební doba zatím nemůže začít. Zkontrolujte, zda máte internet a zda jste přihlášeni do App Storu.";
  @override
  String get herstelNogNiets =>
      "Nákup zatím nebyl nalezen. Zkuste to znovu za minutu. Zkontrolujte také, zda jste přihlášeni účtem, kterým jste nakoupili.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Které spotřebiče a jaký časovač?";
  @override
  String get toonMijnPlan =>
      "Zobrazit můj plán";
  @override
  String get timerKlaarOverUitleg =>
      "Volíte, za kolik hodin má program skončit.";
  @override
  String get timerStartOverUitleg =>
      "Volíte, za kolik hodin má program začít (odložený start).";
  @override
  String get timerEindtijdUitleg =>
      "Volíte čas na hodinách, kdy má program skončit.";
  @override
  String get timerGeenUitleg =>
      "Spotřebič zapnete sami. Aplikace řekne, v kolik.";
  @override
  String get timerHulpKnop =>
      "Jak to poznám na svém spotřebiči?";
  @override
  String get timerHulpTitel =>
      "Jak nastavím časovač?";
  @override
  List<String> get timerHulpStappen => [
        "Naplňte spotřebič a vyberte program.",
        "Opakovaně tiskněte tlačítko s malými hodinami, dokud číslo neodpovídá tomu, co říká aplikace.",
        "Stiskněte start. Spotřebič počká a spustí se sám. Potom v aplikaci klepněte na „$timerGezet“.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Jak to poznáte: nemůžete zvolit kratší dobu, než trvá program. Zvolíte 3 hodiny a za 3 hodiny je hotovo.";
  @override
  String get timerHerkenStartOver =>
      "Jak to poznáte: můžete zvolit kratší dobu, než trvá program, třeba 1 hodinu? Pak máte tento časovač. Zvolíte 3 hodiny a za 3 hodiny program začne.";
  @override
  String get timerHulpMerk =>
      "Každá značka tomu říká jinak: odložený start, odložený konec, konec za. Nejste si jistí? Podívejte se do návodu ke spotřebiči.";
  @override
  String get zoLaten =>
      "Nechat tak";
  @override
  String get geenMeldingen =>
      "Ne, žádná oznámení";
  @override
  String get meldingenLaterAan =>
      "Kdykoli je zapnete v $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Chcete o tom ráno dostat oznámení?";
  @override
  String get plaatsTypHint =>
      "Napište první písmena";
  @override
  String get plaatsNietGevonden =>
      "Není vaše obec v seznamu? Vyberte nejbližší větší místo. To stačí.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: dnes večer není třeba nic dělat. Časovač nastavte zítra ráno.';
  @override
  String get testMeldingKnop => 'Poslat zkušební oznámení';
  @override
  String testMeldingTitel(String titel) => 'Ukázka: $titel';
  @override
  String get testMeldingUitleg =>
      'Toto je zkouška: takhle vypadá ranní oznámení.';
  @override
  String get testMeldingGestuurd =>
      'Zkušební oznámení odesláno. Nevidíte ho? Podívejte se na „$hulpMelding“.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Zkušební oznámení se nepodařilo odeslat.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Doma a pryč";
  @override
  String get stilleUrenTitel =>
      "Neplánovat, když spíte";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Od $from do $to.";
  @override
  String get thuisKortIemand =>
      "Přes den někdo doma";
  @override
  String get thuisKortWeg =>
      "Přes den nikdo doma";
  @override
  String thuisKortVanaf(String tijd) =>
      "Doma od $tijd";
  @override
  String get thuisKortPerDag =>
      "Podle dne v týdnu";
  @override
  String get stilleUrenAanKort =>
      "ne během spánku";
  @override
  String wegKort(String datum) =>
      "pryč do $datum včetně";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · přetoky $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · přetoky $back · poplatek $cost";
  @override
  String warmtepompKort(String kw) =>
      "Tepelné čerpadlo: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "V Dánsku aplikace sama přičte síťový tarif vašeho provozovatele sítě za každou hodinu. Sem ho nezadávejte.";
  @override
  String get allInNettariefKies =>
      "V Dánsku aplikace přičte síťový tarif vašeho provozovatele sítě za každou hodinu. Nejdřív si vyberte provozovatele sítě v části $instellingen → $stroomEnPrijs. Do té doby neuvidíte žádné částky.";
  @override
  String get meldingOplossen =>
      "Opravit";
  @override
  String get batterijVooraf =>
      "Váš telefon omezuje spotřebu baterie této aplikace. Oznámení pak může přijít pozdě nebo vůbec. Nastavte spotřebu baterie aplikace na „Neomezeno“.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Zkušební dobu můžete začít i později, až se vrátí slunce.${zon ? ' Do té doby zůstává nejslunečnější chvíle dneška zdarma.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Ve vaší ${dagen}denní zkušební době se zatím nezapočítal žádný cyklus ani tip: bylo málo slunce.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Ve vaší ${dagen}denní zkušební době se zatím nezapočítal žádný cyklus ani tip.";
  @override
  String get thuisWisselt =>
      "Podle dne";
  @override
  String get thuisWisseltDagen =>
      "Klepněte na dny, kdy je přes den někdo doma.";
  @override
  String get thuisWisseltMeer =>
      "Vlastní čas pro každý den vyberete zde: $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Raději ne v noci?";
  @override
  String get nieuwTijden =>
      "Aplikace teď vybírá časy spuštění přesněji. Mohou se proto lišit od dosavadních.";
  @override
  String get nieuwOverdagWeg =>
      "Přes den není nikdo doma? Aplikace teď řekne, co je nejlepší udělat před odchodem a co po návratu.";
  @override
  String get nieuwAutoZon =>
      "Vaše auto teď častěji dostane čas nabíjení z vlastního slunce.";
  @override
  String get nieuwLangApparaat =>
      "Bazénové čerpadlo nebo jiný spotřebič, který běží celé hodiny, teď dostane nejslunečnější hodiny.";
  @override
  String get nieuwTimerStap =>
      "Jde váš časovač po 2 nebo 3 hodinách? Teď to můžete zadat u svých spotřebičů. Rada pak časovači odpovídá.";
  @override
  String get nieuwKoppelenZon =>
      "Novinka: propojte elektroměr, střídač nebo domácí baterii, většinou ve vlastní wifi. Pak aplikace ukáže, kolik panely teď opravdu dávají a kolik zbývá.";
  @override
  String get nieuwKoppelenAccu =>
      "Novinka: propojte střídač nebo baterii, většinou ve vlastní wifi. Pak aplikace ukáže, jak plná je baterie teď opravdu a kolik dávají panely.";
  @override
  String get nieuwKoppelenMeter =>
      "Novinka: propojte chytrý elektroměr ve vlastní wifi. Pak aplikace ukáže, kolik váš dům teď bere ze sítě. Jen čtení, jen doma.";
  @override
  String get nieuwGrafieken =>
      "Nově pod „$meerKnop“: $grafiekTitel. Tam uvidíte, co naměřila propojená zařízení, i po dnech.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nově pod „$meerKnop“: $grafiekTitel. Tam uvidíte dnešní ceny elektřiny a zítřejší, jakmile budou známé.";
  @override
  String get nieuwHuisgenoten =>
      "Domácnost teď propojíte pozvánkou, která platí 10 minut. Telefon, který už je propojený, nový telefon schválí. Pak sdílíte i propojená zařízení a to, co měří.";
  @override
  String get nieuwSleutels =>
      "Novinka: klíče zařízení můžou jít do zálohy, zašifrované heslovou frází, kterou znáte jen vy. Pak nemusíte na novém telefonu svá zařízení znovu propojovat.";
  @override
  String get nieuwJapan =>
      "Novinka v Japonsku: aplikace teď zná ceny elektřiny z JEPX pro vaši oblast. Mění se vaše cena každou hodinu? Pak zvolte „$contractUur“.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Jak velká je vaše domácí baterie?";
  @override
  String get accuWeetNiet =>
      "Nevím";
  @override
  String get accuZonderGrootte =>
      "Bez velikosti aplikace večer neodhaduje. Velikost najdete v aplikaci nebo návodu vaší baterie.";
  @override
  String get accuHint =>
      "Vyplňte velikost a aplikace odhadne večer.";
  @override
  String get accuBruikbaar =>
      "Využitelná část";
  @override
  String get accuRendement => "Účinnost nabití a vybití (z katalogového listu)";
  @override
  String get accuVermogen =>
      "Nabíjení a vybíjení, až";
  @override
  String accuStandaard(String v) =>
      "Nevíte? Nechte to tak: aplikace pak počítá s $v.";
  @override
  String get accuStandVraag =>
      "Jak je teď nabitá?";
  @override
  String accuStand(int pct, String tijd) =>
      "Stav: ${percent(pct)} (v $tijd). Aplikace počítá odtud.";
  @override
  String get accuUitlegTitel =>
      "Takto aplikace odhaduje vaši baterii";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Aplikace počítá po půlhodinách.\n\nBaterie se nabíjí jen sluncem, které dům a naplánované spotřebiče nevyužijí, a ne rychleji, než nastavíte. Bez slunce dává proud domu: večer $avondKw\u00A0kW, v noci $nachtKw\u00A0kW (zvoleno aplikací). Z toho, co do ní jde, se vrátí asi ${percent(rt)}. To číslo je od jednoho výrobce (Tesla Powerwall 3, katalogový list 2023); u vaší baterie může být jiné. Když aplikace neví, jak je nabitá, vezme včerejší odhad, jinak: prázdná o půlnoci. Všechno je odhad.";
  @override
  String accuTot(String tijd) =>
      "Vystačí asi do $tijd.";
  @override
  String get accuTotOchtend =>
      "Vystačí do rána.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: dnes večer z baterie, od $tijd";
  @override
  String accuAuto(String kwh) =>
      "Odhad: asi $kwh\u00A0kWh z vaší baterie. Co si vezme auto, už dům v noci nedostane.";
  @override
  String accuWhyStartStand(String kwh) =>
      "O půlnoci v ní bylo asi $kwh\u00A0kWh: od stavu, který jste zadali.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "O půlnoci v ní bylo asi $kwh\u00A0kWh: včerejší odhad.";
  @override
  String get accuWhyStartLeeg =>
      "Nevíme, jak byla nabitá: předpokládáme, že o půlnoci byla prázdná.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Vaše baterie: $kwh\u00A0kWh, ${percent(pct)} využitelné, nabíjení a vybíjení až $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Slunce ji dnes nabije asi $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Po západu slunce z ní dům spotřebuje asi $kwh\u00A0kWh (lednice, světlo).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: asi $kwh\u00A0kWh z vaší baterie.";
  @override
  String accuOverzicht(String kwh) =>
      "Z baterie pro vaše spotřebiče: asi $kwh\u00A0kWh vlastního slunce (odhad).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Dnes zmizí z plánu i z oznámení.';
  @override
  String get alGedaanUitleg =>
      'Nepočítá se jako úspora.';
  @override
  String get alGedaan =>
      'Už hotovo';
  @override
  String get alGedaanNietGeteld =>
      'Už hotovo. Nepočítá se jako úspora.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: dnes se nevejde. Mezi $van a $tot máte nastaveno, že se nic neplánuje.'
          : '$naam: zítra se nevejde. Mezi $van a $tot máte nastaveno, že se nic neplánuje.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: dnes není doma nikdo, kdo by spotřebič zapnul.'
          : '$naam: zítra nebude doma nikdo, kdo by spotřebič zapnul.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: dnes se přes den nevejde do levných hodin. Zapněte, kdy se vám to hodí."
          : "$naam: zítra se přes den nevejde do levných hodin. Zapněte, kdy se vám to hodí.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: dnes žádná chvíle mimo drahé hodiny.'
          : '$naam: zítra žádná chvíle mimo drahé hodiny.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Na 3 fáze dnes zbývá příliš málo slunce: je potřeba aspoň $kw.'
          : 'Na 3 fáze zítra zbude příliš málo slunce: je potřeba aspoň $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Na 1 fázi to jde od $van do $tot, pokud to nabíječka nebo auto umí.';
  @override
  String widgetKlaar(String tijd) =>
      'hotovo $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: tolik to může přinést. Kolik to přinese vám, uvidíte po pár týdnech v části „$overzichtTitel“.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Vaše zkušební doba začala';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Aplikace vám teď může opravdu pomoci. Proto dnes začíná vaše bezplatná zkušební doba na ${_dny(dagen)}. Chtěli jste aplikaci jen vyzkoušet? Vraťte nastavení ($pad) zpět do ${_plural(proberen, one: '1 dne', few: '$proberen dnů', other: '$proberen dnů')} a tato zkušební doba se nebude počítat. Tuto možnost máte jen jednou.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Mezi $van a $tot se nic neplánuje. Proto toto oznámení nepřijde: aplikace v noci nic neplánuje.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Mezi $van a $tot se nic neplánuje. Toto oznámení přijde jen pro levnou noc mimo tyto hodiny.';
  @override
  String get stilleUrenAuto => 'Neplatí pro auto: to se nabíjí potichu.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, bojler a tepelné čerpadlo';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Vaše tepelné čerpadlo dnes spotřebuje slunce samo (${approx('$kw\u00A0kW')}). Na vaše spotřebiče zbude příliš málo.'
          : 'Vaše tepelné čerpadlo zítra spotřebuje slunce samo (${approx('$kw\u00A0kW')}). Na vaše spotřebiče zbude příliš málo.')
      : 'Vaše tepelné čerpadlo přes den spotřebuje ${approx('$kw\u00A0kW')} slunce. Časy s tím počítají.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Neaktualizováno: teď se používá jiný dům.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Toto propojení patří k domu „$naam“. Aplikace sdílí cykly a nastavení jen tehdy, když se ten dům používá.";
  @override
  String get huisAlleenZon =>
      "Počítají se jen cykly na slunce. „Už hotovo“ uvidí i ostatní v domácnosti, jen dnes. „Dnes ne“ zůstává jen vaše. Vidí také, kdy jste spotřebič spustili.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Převzít nastavení z telefonu $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Převzít nastavení z telefonu: $name";
  @override
  String get huisgenootVeranderd =>
      "Někdo z domácnosti něco změnil. Převzít?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Na tomto telefonu nastaveno jinak: $wat. Převzetí nahradí i toto.';
  @override
  String get huisgenootBekijken =>
      "Zobrazit";
  @override
  String get pauzeSamenTitel =>
      "Pauza";
  @override
  String get pauzeSamenUitleg =>
      "Chvíli žádná oznámení. Jste pryč? Pak ani plán, ani widget. Poslední večer ale přijde oznámení na další den.";
  @override
  String get pauzeOokPlan =>
      "Ani plán, ani widget (jsem pryč)";
  @override
  String get huisToevoegenNog =>
      "Přidat další dům";
  @override
  String get jeGegevens =>
      "Nový telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Výpočetní pravidla jsou veřejná';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Domy";
  @override
  String get huisToevoegen =>
      "Přidat druhý dům";
  @override
  String get huisToevoegenUitleg =>
      "Třeba chalupu. Každý dům má vlastní místo, panely, spotřebiče a deník.";
  @override
  String get huisToevoegenKnop =>
      "Přidat";
  @override
  String get huisNaamDit =>
      "Název tohoto domu";
  @override
  String get huisNaamNieuw =>
      "Název nového domu";
  @override
  String get huisNaamThuis =>
      "Domov";
  @override
  String get huisNaamVakantie =>
      "Chalupa";
  @override
  String get huisNieuwStart =>
      "Nový dům začne se stejným nastavením, bez deníku. Pak v nastavení ($grpPlaatsPanelen) vyberte místo a panely toho domu.";
  @override
  String huisWisselMislukt(String name) =>
      "Přepnutí se nepovedlo. Zůstáváte v domě $name. Zkuste to prosím později.";
  @override
  String huisWisselVraag(String name) =>
      "Přepnout na $name? Aplikace se znovu spustí s nastavením a deníkem toho domu.";
  @override
  String get huisWisselen =>
      "Přepnout";
  @override
  String get huisInGebruik =>
      "Používá se";
  @override
  String get huisHernoemen =>
      "Přejmenovat";
  @override
  String get huisVerwijderen =>
      "Odebrat dům";
  @override
  String huisVerwijderVraag(String name) =>
      "Odebrat $name? Nastavení a deník toho domu se smažou. Nelze to vrátit.";
  @override
  String huisOpties(String naam) =>
      "Možnosti: $naam";
  @override
  String get huisAppBreed =>
      "Jazyk, oznámení a váš nákup platí pro všechny domy. Domácnost patří k jednomu domu. Soubor pro nový telefon obsahuje všechny domy.";
  @override
  String batterijAvond(String kwh) =>
      "Odhad: po západu slunce dá baterie na večer asi $kwh\u00A0kWh.";
  @override
  String get batterijWhyTitel =>
      "Jak odhadujeme vaši baterii";
  @override
  String get batterijWhyRendement =>
      "Ze slunce, které do ní vejde, se vrátí asi 89\u00A0%: část se ztratí při nabíjení, část při vybíjení. Ten údaj je od jednoho výrobce (Tesla Powerwall 3, katalogový list 2023). Vaše baterie se může lišit.";
  @override
  String get batterijWhyOnzeker =>
      "Je to odhad: slunce, vaše skutečná spotřeba a stav baterie mohou být jiné.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Bazénové čerpadlo";
  @override
  String get ogGeneratorKnop =>
      "Generátor";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Nechám generátor běžet $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Jak dlouho?";
  @override
  String get ogGeneratorKw =>
      "Kolik kW jde do baterie?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Ten den se počítá jako +$kwh\u00A0kWh, ve chvíli, kdy je baterie nejvíc vybitá. Jsou to vaše vlastní čísla.";
  @override
  String ogGenerator(String kwh) =>
      "Generátor: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "V %";
  @override
  String get ogInVolt =>
      "Ve voltech";
  @override
  String get ogVoltUitleg =>
      "Napětí měřte, když se baterie 6 hodin nenabíjela ani nevybíjela. Třeba brzy ráno, než na panely svítí slunce, a s co nejvíce spotřebiči vypnutými. Pod zátěží vypadá baterie vybitější, než je. Tabulka je od Trojan, pro zaplavované olověné baterie při 25\u00A0°C. U AGM nebo gelových je to odhad.";
  @override
  String get inAgenda =>
      "Přidat do kalendáře";
  @override
  String agendaTitel(String apparaat) =>
      "Zapnout: $apparaat";
  @override
  String get agendaMislukt =>
      "V tomto telefonu nebyl nalezen žádný kalendář.";
  @override
  String get csvKnop =>
      "Deník jako tabulka (CSV)";
  @override
  String get fooiUitleg =>
      "Spropitné pomáhá platit servery pro počasí, ceny elektřiny a sdílení v domácnosti a náklady na samotný vývoj, například GitHub. Díky tomu zůstává SunMoment bez reklam a bez účtu a zdarma pro ty, kdo platit nemohou. Spropitné je dobrovolné: nic navíc za ně nedostanete.";
  @override
  String fooiKnop(String prijs) =>
      "Spropitné $prijs";
  @override
  String get fooiDank =>
      "Děkuji za spropitné.";
  @override
  String get fooiMinder =>
      "O jedno méně";
  @override
  String get fooiMeer =>
      "O jedno více";
  @override
  String get fooiAantal =>
      "Počet spropitných";
  @override
  String get fooiAantalInPlay =>
      "Více než jedno? Počet zvolíte na platební obrazovce Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Vaše vlastní cena za kWh";
  @override
  String get allInUitleg =>
      "S hodinovými cenami platíte víc než burzovní cenu. Zadejte, co se k ceně za kWh přičítá, jak to stojí na vyúčtování nebo ve smlouvě: daně a poplatky a přirážku dodavatele, obojí bez DPH. Pak uvidíte, kolik peněz stojí každý cyklus. Bez těchto čísel vidíte jen levně a draho. Chcete-li cenu smazat, vyprázdněte pole.";
  @override
  String get allInBelasting =>
      "Daně a poplatky za kWh (bez DPH)";
  @override
  String get allInOpslag =>
      "Přirážka dodavatele za kWh (bez DPH)";
  @override
  String get allInBtw =>
      "DPH";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Příklad: při burzovní ceně $beurs za kWh platíte $prijs za kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag s vaší cenou";
  @override
  String get vergelijkFormule =>
      "Spočítat průměr s vaší cenou";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Průměr z hodin, které aplikace zná ($uren h), každá hodina má stejnou váhu. Roční vyúčtování je přesnější: počítá s tím, kdy jste elektřinu opravdu odebírali.";
  @override
  String get voorproefTitel =>
      "Dodávka do sítě za rok";
  @override
  String get voorproefVeld =>
      "kWh dodané do sítě loni (z ročního vyúčtování)";
  @override
  String voorproefTekst(String kwh) =>
      "Do sítě dodáváte ${approxKwh(kwh)} ročně.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Když $n× týdně využijete vlastní sluneční energii, dodáte do sítě ročně o ${approxKwh(kwh)} méně. Je to odhad.";
  @override
  String get voorproefStaffels =>
      "Někteří dodavatelé účtují poplatek za přetoky po pásmech: nad určité množství kWh platíte vyšší částku. Jak to je u vás, vám řekne váš dodavatel.";
  @override
  String balkonTitel(int watt) =>
      "Kolik by dalo $watt W na mém balkoně?";
  @override
  String get balkonUitleg =>
      "Jen zkouška: vaše nastavení se nemění. Aplikace počítá s běžnými solárními panely, každý má 430\u00A0Wp. Níže vyberte, jak silná je vaše sada.";
  @override
  String get balkonRechtop =>
      "Svisle (na zábradlí balkonu)";
  @override
  String get balkonSchuin =>
      "Šikmo (na zemi nebo na ploché střeše)";
  @override
  String balkonJaar(String kwh) =>
      "V běžném roce ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Dnes, s aktuálním počasím: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Tolik vyrobí panely. Ušetříte jen na tom, co váš dům v tu chvíli spotřebuje; zbytek jde často do sítě bez odměny.";
  @override
  String get balkonNietOpgeslagen =>
      "Je to odhad v kWh. Nic se neuložilo. Aplikace počítá s balkonem bez stínu. Když na něj padá stín, je to méně.";
  @override
  String get stroomkaartTitel =>
      "Cena po hodinách";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Cena po hodinách. Levně: $goedkoop. Draho: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "S vaší cenou: od ${approx(laag)} do ${approx(hoog)} za kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Doma podle dne v týdnu";
  @override
  String get weekroosterUitleg =>
      "Například v pondělí doma a ve středu v práci. Sušička a spotřebiče bez časovače pak počkají, až bude někdo doma.";
  @override
  String get weekroosterThuis =>
      "Doma";
  @override
  String get weekroosterWegWisselt =>
      "Pryč, čas se mění";
  @override
  String weekroosterWegTot(String tijd) =>
      "Pryč, doma od $tijd";
  @override
  String get weekroosterGelijk =>
      "Každý den stejně";
  @override
  String get huisInstellingenOvernemen =>
      "Převzít nastavení z domácnosti";
  @override
  String get huisInstellingenVraag =>
      "Převzít nastavení z vaší domácnosti?";
  @override
  String get huisInstellingenUitleg =>
      "Vaše místo, střecha, spotřebiče, časovače, smlouva a ceny, provozovatel sítě a auto budou jako na druhém telefonu. Oznámení, jazyk, „$grpThuisWeg“, nákup a propojení zůstanou vaše.";
  @override
  String get huisInstellingenKnop =>
      "Převzít";
  @override
  String get huisInstellingenKlaar =>
      "Nastavení převzato";
  @override
  String get huisInstellingenFout =>
      "To se nepovedlo. Zkuste to prosím později.";
  @override
  String get huisInstellingenDelen =>
      "Vaše domácnost dostane také vaše místo, střechu, spotřebiče, časovače, smlouvu, ceny a auto, zašifrované, aby je mohla převzít. Samo se to nikdy nestane. Uvidí také název tohoto telefonu.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Sdílet moje nastavení s domácností";
  @override
  String wegVanTot(String van, String tot) =>
      "Pryč od $van do $tot včetně";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Jste pryč do $tot včetně. Do té doby žádný plán ani oznámení.${offGrid ? " Aplikace sleduje jen baterii." : ""}";
  @override
  String get wegTerug =>
      "Jsem zpět";
  @override
  String get wegWidget =>
      "Jste pryč";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Zítra jste pryč";
  @override
  String get dakPlatLiggend =>
      'Položené naplocho (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Plochá střecha s východem a západem? Udělejte z toho dvě části';
  @override
  String get warmtepompVraag =>
      'Tepelné čerpadlo na topení';
  @override
  String warmtepompKw(String kw) =>
      'Přes den v zimě ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Odhad. V zimě tepelné čerpadlo bere proud i přes den. Ten proud jde nejdřív do čerpadla, takže pro vaše spotřebiče zbude méně slunce. Za mírnějších dnů aplikace počítá s menší spotřebou, za teplých dnů s nulovou. Kolik přes den bere, možná ukáže aplikace vašeho tepelného čerpadla. Teplou vodu sem nepočítejte. Na tu se aplikace ptá u bojleru.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Dnes v noci levněji: $venster';
  @override
  String get avondmeldingNacht =>
      'Večerní oznámení: levná noc';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Co aplikace posílá";
  @override
  String get privacyKopWeer =>
      "Počasí";
  @override
  String get privacyKopHuisgenoten =>
      "Domácnost";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Žádný účet. Aplikace nám neposílá nic, co bychom mohli přečíst.",
        "Dostaneme jen zpětnou vazbu, kterou sami odešlete.",
        "Všechna vaše nastavení zůstávají v telefonu, pokud nepropojíte domácnost. S dynamickým tarifem telefon také stahuje z Bunny.net soubor s cenami vaší cenové zóny.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Předpověď počasí si telefon vyžádá sám (data meteorologických služeb, například německé DWD). Jako u každého požadavku na internetu vidí zdroj počasí vaši IP adresu.",
        "Vaše předpověď je připravená přímo pro vaše místo. Telefon si z našich souborů počasí u Bunny.net stáhne velkou oblast a sám si v ní vybere vaše místo. Nikdo se tak nedozví, kde bydlíte. Jako u každého požadavku na internetu vidí Bunny.net vaši IP adresu, ale ne vaše místo ani vaše nastavení.",
        "Bright Sky je jen záloha: když naše vlastní soubory počasí selžou, telefon s Androidem se zeptá na počasí Bright Sky. Bright Sky pak dostane vaši polohu zaokrouhlenou na oblast asi 10 km. Ne na iPhonu a iPadu.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Jen když propojíte domácnost.",
        "Pak se váš přehled o tom, kdy jste který spotřebič zapnuli, a nastavení vašeho domu (místo, střecha, spotřebiče, smlouva) přenášejí šifrovaně přes náš malý skript u Bunny.net. Přenáší se také, které spotřebiče jste dnes označili jako Už hotovo. To se nikdy nepočítá jako úspora.",
        "Nemůžeme je číst. Člen domácnosti převezme vaše nastavení jen klepnutím na tlačítko, nikdy automaticky.",
      ];
  @override
  String get privacyAllesLezen =>
      "Číst vše";
  @override
  String get beloftesKop =>
      "Sliby, které si můžete ověřit";
  @override
  String get belofteAccount =>
      "Žádný účet";
  @override
  String get belofteAccountCheck =>
      "U nás si nezakládáte účet a nikam se k nám nepřihlašujete.";
  @override
  String get belofteTracking =>
      "Žádné sledování";
  @override
  String belofteTrackingCheck(String online) =>
      "V části „$online“ vidíte poslední požadavky aplikace a kam šly.";
  @override
  String get belofteData =>
      "Vaše data patří vám";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: všechna vaše data v jednom souboru.";
  @override
  String get belofteSom =>
      "Každá úspora má svůj výpočet";
  @override
  String get belofteSomCheck =>
      "Klepněte na (i) vedle úspory.";
  @override
  String get belofteOnafhankelijk =>
      "Nezávislá";
  @override
  String get belofteOnafhankelijkCheck =>
      "Žádné dohody s dodavateli energie. Žádné reklamy, žádné předplatné.";
  @override
  String get helpVerbeterenTitel =>
      "Pomozte zlepšit SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Pošlete pár čísel, která si můžete předem prohlédnout";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment nemá žádný sledovací software. Chcete pomoct? Pošlete tato čísla. Níže je vidíte přesně tak, jak budou v e-mailu. Nic se neodešle samo: e-mail posíláte sami a předtím z něj můžete cokoli smazat.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'cca\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Všechno je pro vás zdarma";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Nemáte solární panely a celý den platíte stejnou cenu. Není tedy co odemykat: vše v aplikaci zůstává zdarma. Pokud přibudou panely, levné hodiny nebo hodinové ceny, můžete si zde kdykoli spustit bezplatnou zkušební dobu ($dagen ${_plural(dagen, one: "den", few: "dny", other: "dní")})."
      : "Nemáte solární panely a celý den platíte stejnou cenu. Není tedy co odemykat: vše v aplikaci zůstává zdarma. Pokud přibudou panely, levné hodiny nebo hodinové ceny, začne teprve tehdy bezplatná zkušební doba ($dagen ${_plural(dagen, one: "den", few: "dny", other: "dní")}).";
  @override
  String get koopMens =>
      "Váš nákup platí předpovědi počasí a udržuje aplikaci bez reklam a bez účtu SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Celý den platíte stejnou cenu. Ušetřila by vám smlouva s levnými hodinami peníze? Zadejte ceny z nabídky, kterou jste sami našli.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Vaše cena teď: $prijs za kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Cena v levných hodinách, vše v ceně";
  @override
  String get vergelijkDuur =>
      "Cena v drahých hodinách, vše v ceně";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Nejdřív zadejte svou cenu za kWh. Pak může aplikace porovnat.";
  @override
  String get vergelijkEenAltijd =>
      "S těmito cenami je vaše cena vždy nižší.";
  @override
  String get vergelijkUrenAltijd =>
      "S těmito cenami je smlouva s levnými hodinami vždy levnější. I její cena v drahých hodinách je nižší než vaše cena.";
  @override
  String vergelijkDrempel(int procent) =>
      "Levné hodiny ušetří peníze, až když v nich spotřebujete víc než ${percent(procent)} své elektřiny.";
  @override
  String get vergelijkUurUitleg =>
      "Máte smlouvu s hodinovými cenami. Porovnejte, kolik jste průměrně platili, s jednou pevnou cenou.";
  @override
  String get vergelijkGemiddeld =>
      "Průměrně zaplaceno za kWh, vše v ceně (z vyúčtování)";
  @override
  String get vergelijkVast =>
      "Pevná cena pro srovnání, vše v ceně";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "S hodinovými cenami jste platili asi o $verschil za kWh méně než s touto pevnou cenou.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Tato pevná cena je asi o $verschil za kWh nižší, než kolik jste platili s hodinovými cenami.";
  @override
  String get vergelijkGelijk =>
      "S těmito cenami to vyjde zhruba nastejno.";
  @override
  String get vergelijkZonderPrijzen =>
      "Vyplňte obě ceny výše, pak je aplikace porovná.";
  @override
  String get vergelijkGrens =>
      "Počítá se tu jen cena za kWh. Stálé měsíční platby a slevy nejsou zahrnuty; porovnejte je sami. Aplikace nejmenuje žádné dodavatele.";
  @override
  String get prijzenVeranderdTitel =>
      "Změnily se vaše ceny?";
  @override
  String get prijzenVeranderdTekst =>
      "Ceny se mohou měnit, třeba v novém roce nebo s novou smlouvou. Podívejte se na poslední vyúčtování. Se správnými cenami sedí i částky v aplikaci.";
  @override
  String get prijzenNakijken =>
      "Zkontrolovat ceny";
  @override
  String get prijzenKloppen =>
      "Pořád platí";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Pravidla a částky pro vaši zemi naposledy zkontrolovány ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Elektřina a cena';
  @override
  String get zonnepanelenGeen =>
      'Solární panely: žádné';
  @override
  String get geenAuto =>
      'Bez auta';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases fáze, $amps\u00A0A', few: 'Auto: $phases fáze, $amps\u00A0A', other: 'Auto: $phases fází, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 auta';
  @override
  String get kwhPerBeurtVraag =>
      'Kolik elektřiny spotřebuje jeden cyklus?';
  @override
  String kwhStandaard(String v) =>
      'Nevíte? Nechte $v.';
  @override
  String get drogerSoortVraag =>
      'Jakou máte sušičku?';
  @override
  String get drogerCondens =>
      'Kondenzační nebo odvětrávací sušička';
  @override
  String get drogerWarmtepomp =>
      'Sušička s tepelným čerpadlem';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Sušička s tepelným čerpadlem spotřebuje mnohem méně elektřiny. Počítáme asi $kwh na jeden cyklus. Je to odhad: pokud znáte přesnou hodnotu, změňte ji níže.';
  @override
  String get stilleUrenUitleg =>
      'Aplikace v těchto hodinách neplánuje žádný cyklus, ani když je elektřina nejlevnější. Hodí se, když nechcete rušit sousedy.';
  @override
  String get stilleUrenVan =>
      'Od';
  @override
  String get wakkerUrenTitel =>
      'Kdy jste vzhůru?';
  @override
  String get stilleUren2Titel =>
      'Také polední klid';
  @override
  String get stilleUrenTot =>
      'Do';
  @override
  String get resetTitel =>
      'Jedno nastavení bylo obnoveno';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Při spuštění aplikace nemohla přečíst jedno nastavení. Je zase jako na začátku. Zkontrolujte v Nastavení, že je vše v pořádku.' : 'Při spuštění aplikace nemohla přečíst jedno nastavení v části „$groep“. Je zase jako na začátku. Zkontrolujte tam v Nastavení, že je vše v pořádku.';
  // r4-c
  @override
  String get crashKaartTitel => 'Něco se pokazilo';
  @override
  String get crashKaartTekst =>
      'Chcete poslat hlášení? Nejdřív uvidíte, co v něm je. Nic se neodešle samo.';
  @override
  String get crashKaartKnop => 'Zobrazit hlášení';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Dnes ne';
  @override
  String get vandaagNietAlle => 'Vše: dnes ne';
  @override
  String get alGedaanNietOpZon => 'Už hotovo (ne na slunce)';
  @override
  String get alGedaanTeltNiet => 'Už hotovo, ne na slunce. Nepočítá se jako úspora.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: dnes ne nebo už hotovo';
  @override
  String drogerMorgen(String tijd) => 'Zítra v $tijd se sušička do slunných hodin vejde.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'V zimě: v neděli večer nejlepší den týdne na praní, pokud nějaký je. A za slunečného dne oznámení ráno.';
  @override
  String get meldingAvondSub =>
      'Večer před slunečným dnem: co připravit na zítřek.';
  @override
  String meldingGemist(int n) =>
      'Ranní oznámení v posledních dnech ${_plural(n, one: 'jednou', few: '${n}krát', other: '${n}krát')} nepřišlo. Často telefon aplikaci zastaví, aby šetřil baterii.';
  @override
  String get balkUitlegKnop => 'Co znamenají proužky?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Slunce a teplota';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Dnes nejvíc slunce mezi $from a $to.'
          : 'Zítra nejvíc slunce mezi $from a $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Dnes málo slunce.' : 'Zítra málo slunce.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Až $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'až $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Věšíte prádlo ven? Slunce a teplo pomáhají. Aplikace neví, jestli bude pršet.';
  @override
  String somInJaar(int jaar, String som) => 'V roce $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Vaše data v jednom souboru';
  @override
  String get verhuisUitleg =>
      'Uložte nastavení a deník do jednoho souboru. Pošlete si ho, například e-mailem nebo do svého cloudu. Pak ho otevřete tady na novém telefonu. Soubor je také čitelná kopie vašich dat.\n\nV souboru je vaše obec, proto ho neposílejte nikomu jinému. Klíč vaší domácnosti v něm není: nový telefon propojte znovu. Nákup získáte zpět tlačítkem „$herstelKnop“ v $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Vytvořit a sdílet soubor';
  @override
  String get verhuisOpenen =>
      'Otevřít soubor';
  @override
  String get verhuisVervangVraag =>
      'Přenést data?';
  @override
  String get verhuisOverzetten =>
      'Přenést';
  @override
  String get verhuisKlaar =>
      'Hotovo: vaše data jsou teď v tomto telefonu.';
  @override
  String get verhuisFoutGeenBestand =>
      'Toto není soubor SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Tento soubor pochází z novější verze SunMoment. Nejdřív aplikaci aktualizujte.';
  @override
  String get verhuisFoutKapot =>
      'Tento soubor je poškozený. Vyberte jiný soubor ze SunMomentu, třeba starší zálohu, nebo vytvořte nový soubor.';
  @override
  String get verhuisGeenDeelscherm =>
      'Sdílení na tomto telefonu nefunguje.';
  @override
  String get verhuisHuizenOntbreken =>
      "Pozor: v tomto souboru je jen dům, který se používá.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: moje data';
  @override
  String get verhuisNotitie =>
      'Vaše nastavení a deník ze SunMoment. Otevřete SunMoment na novém telefonu a na první obrazovce klepněte na „$alElders → $verhuisStart“. Nebo později: $instellingen → $grpApp → $jeGegevens. Je v něm vaše obec: neposílejte ho nikomu jinému.';
  @override
  String get verhuisStart =>
      'Nový telefon nebo záloha? Obnovte svá data';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Stín na balkonovém panelu?'
      : 'Stín na střeše?';
  @override
  String get schaduwUitleg =>
      'Stojí před sluncem strom nebo dům? Vyberte, do kolika nebo od kolika hodin jsou panely ve stínu. V těch hodinách aplikace počítá jen se světlem z oblohy, ne se sluncem samotným. Stín se mění s ročním obdobím, je to tedy odhad.';
  @override
  String get schaduwTot =>
      'Stín asi do';
  @override
  String get schaduwVanaf =>
      'Stín asi od';
  @override
  String get schaduwGeen =>
      'Žádný';
  @override
  String ampSpoken(int amps) => '$amps ${_plural(amps, one: 'ampér', few: 'ampéry', other: 'ampérů')}';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilowatthodina', few: 'kilowatthodiny', other: 'kilowatthodin')}';
  @override
  String get autoKlaarVraag =>
      'V kolik má být auto nabité?';
  @override
  String get autoKwhVraag =>
      'Kolik obvykle nabíjíte?';
  @override
  String get autoKwhUitleg =>
      'Zhruba kolik kWh přidá běžné nabíjení do baterie. Mnoho aut a nabíječek to po nabití ukáže. Pokud nevíte, aplikace uvede celé levné období.';
  @override
  String get autoKwhWeetNiet =>
      'Nevím';
  @override
  String get autoKwhAnders =>
      "Jiné množství";
  @override
  String get autoZelfZetten =>
      'Aplikace sama nabíjení nespustí. Nastavte tento čas v aplikaci auta nebo na nabíječce.';
  @override
  String get autoTijdMaaktNietUit =>
      "Auto: ceny se hodinu od hodiny skoro neliší. Čas na váš účet (téměř) nemá vliv.";
  @override
  String get autoPrijzenNogNiet =>
      "Auto: hodinové ceny do hodiny, kdy má být auto nabité, ještě nejsou. Obvykle přicházejí odpoledne nebo večer.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Nastavení a deník v tomto telefonu nahradí data ze souboru.'
      : 'Nastavení a deník v tomto telefonu nahradí data ze souboru z ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Ostatní v domácnosti si toho všimnou: cykly z tohoto telefonu se nahradí.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Nahradí se jen dům $naam. Vaše ostatní domy zůstanou, jak jsou.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Ostatní domy ze souboru se nepřidají: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Ostatní domy ze souboru se přidají: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: nabíjejte od $from do $to. Tehdy je elektřina nejlevnější.'
          : 'Auto: nabíjejte od $from do $to ($kwh\u00A0kWh). Tehdy je elektřina nejlevnější.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: do $to je elektřina každou hodinu stejně levná. Nabíjejte, kdy se vám to hodí.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: nabíjejte od $from do $to ($kwh\u00A0kWh). Jen v levných hodinách se to nestihne.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: do $to není dost času na $kwh\u00A0kWh. Nabíjejte od $from do $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Za tu dobu se vejde zhruba $fits\u00A0kWh. Chcete víc? V části $waar posuňte čas, kdy má být auto nabité, na později.';
  // top10-c
  @override
  String get feedbackZin =>
      'Tato věta je špatně';
  @override
  String get feedbackZinUitleg =>
      'Je v aplikaci věta, která je špatně nebo zní divně? Opište ji níže a napište, jak by byla lepší. Pošle se s ní váš jazyk a názvy posledních obrazovek; vidíte je níže.';
  @override
  String get feedbackZinSjabloon =>
      'Věta v aplikaci:\n\nTakhle je to lepší:\n';
  @override
  String get maandDelenTip =>
      'Sdílet jako obrázek';
  @override
  String get deelPlaatjeUitleg =>
      'Tento obrázek sdílíte. Není na něm jméno ani místo.';
  @override
  String get deelOpPlay =>
      'SunMoment · na Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · v App Store';
  @override
  String get weerdataKortZonder =>
      'Počasí: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'V baterii bude málo energie od: ${weekdagLang(weekday)}.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'V baterii bude málo energie od: ${weekdagLang(weekday)}. Nejlepší den na praní před tím: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      '1 kWh pak stojí $at, v běžnou dobu $normal. To není levnější, takže aplikace tu nepočítá žádnou úsporu.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Zima: málo slunce';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Vaše balkonová sada dostává málo slunce zhruba do ${const ['ledna', 'února', 'března', 'dubna', 'května', 'června', 'července', 'srpna', 'září', 'října', 'listopadu', 'prosince'][maand - 1]}. Za slunečného dne tu ale nejlepší chvíli uvidíte dál.'
      : 'Vaše panely dostávají málo slunce zhruba do ${const ['ledna', 'února', 'března', 'dubna', 'května', 'června', 'července', 'srpna', 'září', 'října', 'listopadu', 'prosince'][maand - 1]}. Za slunečného dne tu ale nejlepší chvíli uvidíte dál.';
  @override
  String netTip(String van, String tot) =>
      "Dobré pro síť: mezi $van a $tot spotřebujte co nejméně elektřiny. Světlo, televize a notebook nevadí.";
  @override
  String get netTipBron =>
      'Zdroj: nizozemská vláda (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Otevře se v prohlížeči';
  @override
  String get nieuwTitel =>
      'Co je nového';
  @override
  String get nieuwTekst =>
      "Teď můžete propojit elektroměr, střídač nebo domácí baterii, většinou ve vlastní wifi. Pak uvidíte, co se právě opravdu děje, i v grafech pod „$meerKnop“.";
  @override
  String get onlineTitel =>
      'Co aplikace dělala online?';
  @override
  String get onlineUitleg =>
      'Posledních 50 případů, kdy aplikace něco stáhla z internetu nebo odeslala. Tento seznam zůstává ve vašem telefonu. Je tam „Nepodařilo se“? To je normální, pokud jste chvíli neměli internet. Aplikace to zkusí později znovu. Bunny.net a Bright Sky jsou servery, ze kterých aplikace stahuje počasí a ceny. Nejsou v tomto seznamu: nákupy, spropitné a hodnocení. Ty si telefon vyřizuje sám přes Google Play nebo App Store.';
  @override
  String get onlineLeeg =>
      'Zatím nic.';
  @override
  String get onlineWissen =>
      "Vymazat seznam";
  @override
  String get onlineVaakGelezen =>
      "Co aplikace čte online každou minutu, třeba zařízení přes internet, je tu jen posledních 10krát.";
  @override
  String get onlineWeerBestanden =>
      'Počasí (vlastní soubory počasí, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Počasí (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Ceny elektřiny (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Síťový tarif (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Odesláno: velká oblast kolem vašeho místa (zhruba velká jako jedna země). Ne místo, kde bydlíte.';
  @override
  String get onlineStuurtPlaats =>
      'Odesláno: vaše místo, zaokrouhlené asi na 10\u00A0km, a datum';
  @override
  String get onlineStuurtZone =>
      'Odesláno: vaše cenová zóna a datum';
  @override
  String get onlineStuurtNetbedrijf =>
      'Odesláno: váš provozovatel sítě';
  @override
  String get onlineStuurtNiets =>
      'Odesláno: nic o vás';
  @override
  String get onlineStuurtHuis =>
      'Odesláno: náhodný kód vaší domácnosti a tohoto telefonu (ne vaše telefonní číslo) a kontrolní číslo. Zbytek je šifrovaný.';
  @override
  String get onlineGelukt =>
      'Hotovo';
  @override
  String get onlineNietNieuw =>
      'Hotovo, nic nového';
  @override
  String get onlineMislukt =>
      'Nepodařilo se';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Poplatek za přetoky za kWh';
  @override
  String get tariefKostenVraag =>
      'Kolik platíte za každou kWh dodanou do sítě? Pokud nic, nechte pole prázdné.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'To je víc než vaše cena elektřiny. Myslíte $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Dokud máte saldování, každá kWh, kterou spotřebujete sami, ušetří poplatek za přetoky: asi $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Dokud máte saldování, načasování ušetří málo. Platíte poplatek za přetoky? Zadejte ho v části „Vaše cena elektřiny“.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'S vaším tarifem každá kWh, kterou spotřebujete sami, ušetří teď $now (poplatek za přetoky) a od roku $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'S vaším tarifem: nákup elektřiny stojí $prijs za kWh, přetok do sítě přinese $terug a stojí $kosten. Každá kWh, kterou spotřebujete sami, tedy ušetří $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Dokud máte saldování, co dodáte do sítě, se odečte od toho, co odeberete. Poplatek za přetoky ale platíte ze všeho, co dodáte. Každá kWh, kterou spotřebujete sami, tedy ušetří $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Poplatek za přetoky: částka, kterou jste sami zadali, z ročního vyúčtování nebo ceníku.';
  @override
  String get waarom =>
      'Proč?';
  @override
  String get waaromMoment =>
      'Proč tento čas?';
  @override
  String waaromVan(String naam) =>
      '$naam: proč tento čas?';
  @override
  String get zoRekenenWe =>
      'Takhle počítáme';
  @override
  String get bronnenKop =>
      'Zdroje';
  @override
  String get weerBronHint => 'Zobrazí zdroj počasí';
  @override
  String get alleBronnen =>
      'Všechny zdroje';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'V běžnou dobu (start mezi $van a $tot) je to v průměru ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Aplikace porovnává časy startu po půlhodinách a vybere ten, při kterém slunce pokryje cykly nejlépe.';
  @override
  String get regelNaWas =>
      'Sušička se spustí až po dokončení pračky.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Už se nevejde do nejslunečnější části dne. Potom slunce pokryje ještě ${approxPercent(pct)}; od ${percent(min)} ho aplikace přesto naplánuje.';
  @override
  String get regelNaElkaar =>
      'Dva spotřebiče nikdy nehřejí zároveň: další začne, až ten předchozí dohřeje.';
  @override
  String regelTimerPast(String uren) =>
      'Váš časovač dosáhne nejvýš $uren dopředu; tento čas do toho spadá.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Váš časovač dosáhne nejvýš $uren dopředu. Proto ho nastavíte od $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Uvedli jste, že přes den je někdo doma.'
      : 'Uvedli jste, že přes den nikdo doma není. Cyklus pak spustí časovač a sušička běží, jen když je někdo doma.';
  @override
  String regelThuiskomst(String tijd) =>
      'Domů přijdete kolem $tijd: cyklus bude právě hotový.';
  @override
  String get regelOffGrid =>
      'Ostrovní systém: aplikace plánuje jen to, co zvládne vaše baterie a střídač.';
  @override
  String waaromSchatting(String tijd) =>
      'Odhad z předpovědi počasí z $tijd. Čím dál dopředu, tím nejistější.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'V nejlepší dobu dají vaše panely jen o ${approxKwh(kwh)} vlastního slunce víc než v běžnou dobu. Pod $grens\u00A0kWh aplikace čas neuvádí.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag může praní dostat ${approxKwh(kwhDag)} vlastního slunce, ${isToday ? 'dnes' : 'zítra'} ${approxKwh(kwhNu)}. Aplikace řekne „nechte praní“, jen když pozdější den dá aspoň o $grens\u00A0kWh víc.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'S vaším tarifem: nákup elektřiny stojí $prijs za kWh, přetok do sítě přinese $terug. Každá kWh, kterou spotřebujete sami, tedy ušetří $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Nezadali jste vlastní tarif. Aplikace počítá s odhadem pro vaši zemi: kWh spotřebovaná sami ušetří $bereik. Bereme spodní hranici: $laag.';
  @override
  String get bronSchatting =>
      'Odhad pro vaši zemi: vlastní průzkum SunMoment cen elektřiny a výkupu přetoků (říjen–listopad 2026).';
  @override
  String get somNietGeteld =>
      'Nezapočteno: zbytek vaší spotřeby elektřiny a to, co dělá domácí baterie.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Počítají se jen cykly označené „$aan“ nebo „$timer“.';
  @override
  String somBeurten(int n, String kwh) =>
      '${_plural(n, one: '$n cyklus', few: '$n cykly', other: '$n cyklů')}: celkem ${approxKwh(kwh)} vlastního slunce navíc.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Běžná doba ($van–$tot): průměrně $prijs za kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Váš zvyk ($uren): průměrně $prijs za kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam v plánovaný čas: průměrně $prijs za kWh.';
  @override
  String get somPrijzenEigen =>
      'Ceny: ty, které jste zadali.';
  @override
  String somPrijzenVast(String bron) =>
      'Ceny: pevné ceny pro tyto hodiny ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Dnes" : "Zítra"} od $van do $tot může být cena záporná. Je to odhad, takže to není jisté. Co stejně musí běžet, zapněte v tu dobu.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Cena teď může být záporná, do $tot. Je to odhad, takže to není jisté. Co stejně musí běžet, zapněte teď.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Mezi $van a $tot může být cena záporná: dodávka do sítě vás pak může stát peníze. Spotřebujte v tu dobu co nejvíc sami.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Odhadovaná cena během cyklu: průměrně $prijs za kWh, pravděpodobně mezi $lo a $hi. V běžnou dobu ($van–$tot) toho dne: průměrně $gewoon. Odhad, ne burzovní cena.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Burzovní cena během cyklu: průměrně $prijs za kWh. V běžnou dobu ($van–$tot) toho dne: průměrně $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'S tarifem vašeho provozovatele sítě, bez daní a přirážky dodavatele.'
      : 'Bez daní, distribučních poplatků a přirážky dodavatele.';
  @override
  String regelWakker(String van, String tot) =>
      'To, co zapínáte sami, a sušičku aplikace plánuje jen mezi $van a $tot.';
  @override
  String get regelGoedkoopst =>
      'Aplikace volí nejlevnější čas, který je ještě možný.';
  @override
  String get somGoedkoopBeurt =>
      'U každého cyklu se díváme na rozdíl cen: srovnávací cena minus cena v daný okamžik. Tento rozdíl krát kWh cyklu je vaše úspora. Počítáme s vašimi cenami z doby, kdy jste cyklus označili.';
  @override
  String get somTip =>
      'Za tip: kWh ze zdroje × vaše cena.';
  @override
  String somMetUren(String som) =>
      'S vašimi levnými hodinami: $som';
  @override
  String somMetEenPrijs(String som) =>
      'S jednou cenou: $som';
  @override
  String somOpZon(String som) =>
      'Na vlastním slunci: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Levné hodiny a tipy: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Slunce: ${approxKwh(zon)}. Stálá spotřeba: ${approxKwh(vast)}. Plánované cykly: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Baterie: ${approxKwh(begin)} na začátku dne, ${approxKwh(eind)} na konci.';
  @override
  String ogSomKrap(String reserve) =>
      '„Málo energie“ znamená: baterie má na konci dne méně než ${approxKwh(reserve)}, nebo se vybije. Tolik si aplikace sama nechává jako rezervu.';
  @override
  String get taalLandWijzig => 'Změnit';
  @override
  String get beveiligingMail =>
      'Bezpečnostní problém? Napište nám e-mail.';
  @override
  String get meldingAanzetten => 'Zapnout';
  @override
  String get urenOntbreken =>
      'Vyberte ještě, které hodiny jsou levnější. Do té doby aplikace počítá s jednou cenou.';
  @override
  String urenVerlopen(String naam) =>
      'Aplikace si není jistá, zda vaše hodiny ($naam) ještě platí. Aktualizujte aplikaci, nebo zadejte vlastní levné hodiny. Do té doby aplikace počítá s jednou cenou.';
  @override
  String get urenKiezen =>
      'Vyberte levné hodiny';
  @override
  String get uurprijzenNogNiet =>
      "Hodinové ceny pro tento den tu ještě nejsou. Ceny na zítřek obvykle přicházejí odpoledne nebo večer.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Není připojení, a proto hodinové ceny pro tento den nedorazily.";
  @override
  String dektMetZon(int pct) => 'Slunce pokryje ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} slunce';
  @override
  String morgenTijd(String tijd) => 'zítra $tijd';
  @override
  String startMorgenRond(String tijd) => 'Start zítra kolem $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Váš provozovatel sítě je ve východním Dánsku (DK2), vaše místo v západním (DK1). Aplikace používá ceny vašeho provozovatele sítě.'
      : 'Váš provozovatel sítě je v západním Dánsku (DK1), vaše místo ve východním (DK2). Aplikace používá ceny vašeho provozovatele sítě.';
  @override
  String get teWeinigZonKort =>
      'Vaše panely dodají pro spotřebiče příliš málo elektřiny.';
  @override
  String get huisOnder16 =>
      'Je vám méně než 16 let? Zeptejte se nejdřív rodiče.';
  @override
  String get huisQrUitleg =>
      'Jste vedle sebe? Naskenujte tento kód druhým telefonem: Mám kód, pak Naskenovat kód.';
  @override
  String get huisQrLabel =>
      'Kód jako QR kód. Naskenujte ho druhým telefonem';
  @override
  String get huisScan =>
      'Naskenovat kód';
  @override
  String get huisScanUitleg =>
      'Namiřte fotoaparát na QR kód na druhém telefonu.';
  @override
  String get huisGeenCamera =>
      'Fotoaparát tu nefunguje. Vložte nebo napište kód.';
  @override
  String get kwhWatIs =>
      'Co je kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh je množství elektřiny. Aplikace počítá jedno praní jako zhruba $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Čím delší proužek, tím víc slunce ten den.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Vaše panely ${isToday ? 'dnes' : 'zítra'} dodají pro spotřebiče příliš málo elektřiny. Zapněte je, kdy se vám to hodí.';
  @override
  String get zonVergelijk =>
      clockTexts('Ve srovnání s běžnou dobou mezi 07:00 a 22:00: jako úspora se počítá jen elektřina z vlastního slunce navíc.');
  @override
  String get checkMeldingKlaar => 'Další oznámení je naplánované';
  @override
  String get checkMeldingGeen =>
      'Teď není naplánované žádné oznámení. To je normální, když se neblíží vhodná chvíle, nebo když to není váš den pro oznámení.';
  @override
  String get checkGeplandGeenPanelen =>
      'Ranní oznámení není naplánované. To je normální, když už dnes nepřijde levná chvíle, nebo když dnes není váš den pro oznámení.';
  @override
  String proefStartKort(int dagen) =>
      'Zkušební doba začne, když klepnete na tlačítko, a trvá $dagen dní.';
  @override
  String get plaatsVraag =>
      'Kde bydlíte?';
  @override
  String get apparatenVraag =>
      'Které spotřebiče používáte?';
  @override
  String get meldingGoedkoop =>
      'Posílat mi oznámení na levné hodiny';
  @override
  String get ogOpHetNet =>
      'Připojeno k síti';
  @override
  String get koopGeeftJe =>
      'Kupte jednou a získáte:';
  @override
  String get netbedrijfGeen =>
      'Provozovatel sítě s tímto názvem nenalezen.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Ve srovnání s vaším zvykem: s průměrnou cenou toho dne $uren.';
  @override
  String planScheeltGewoonte(String money) =>
      'Ve srovnání s vaším zvykem vám tento plán ušetří asi $money';
  @override
  String get netbedrijfVraag =>
      'Váš provozovatel sítě';
  @override
  String get netbedrijfHint =>
      'Název najdete na vyúčtování.';
  @override
  String get netbedrijfZoek =>
      'Hledat';
  @override
  String get netbedrijfNietGeladen =>
      'Seznam se nepodařilo načíst. Zkontrolujte připojení k internetu a zkuste to znovu.';
  @override
  String get contractCheckTitel =>
      'Hodí se vám vaše smlouva?';
  @override
  String get contractCheckKanNiet =>
      'Hodí se vám vaše smlouva? U této smlouvy to aplikace zatím neumí spočítat.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Cykly minulý měsíc: $beurten. S vaší smlouvou s levnými hodinami stály ${approx(eigen)}, s jednou cenou ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Cykly od $sinds: $beurten. V levných hodinách stály ${approx(eigen)}, s jednou cenou ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Cykly minulý měsíc: $beurten z $nodig. Kontrola smlouvy se ukáže od $nodig cyklů.';
  @override
  String get contractCheckPast =>
      'Pro tyto spotřebiče se vaše smlouva hodí.';
  @override
  String get contractCheckNiet =>
      'Pro tyto spotřebiče by jedna cena vyšla levněji.';
  @override
  String get contractCheckScope =>
      'Jen pro pračku, myčku a sušičku. Zbytek vaší elektřiny se nepočítá.';
  @override
  String get prijsEenVergelijk =>
      'Jedna cena celý den (pro srovnání)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Oznámení, když zlevní';
  @override
  String get nuGoedkoopUitleg =>
      'Když začnou levné hodiny a v aplikaci ještě není označeno, že váš spotřebič běží.';
  @override
  String get nuGoedkoopTitel =>
      'Teď levná elektřina';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Dobrá chvíle pro: $apparaten. Levná elektřina až do $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Vyzkoušejte SunMoment $dagen dní zdarma';
  @override
  String proefStartUitleg(int dagen) =>
      'Zkušební doba začne, když klepnete na tlačítko, a trvá $dagen dní. Potom zůstane zdarma jen dnešní nejslunečnější chvíle.';
  @override
  String get proefStartDicht =>
      'Po skončení zkušební doby bude do zakoupení uzamčeno:';
  @override
  String proefStartPrijs(String prijs) =>
      'Plná verze stojí jednorázově $prijs. Bez předplatného.';
  @override
  String proefStartKnop(int dagen) =>
      'Vyzkoušet $dagen dní zdarma';
  @override
  String proefGestart(int dagen) =>
      'Zkušební doba začala: na $dagen dní máte vše odemčené.';
  @override
  String proefUitlegVast(int dagen) =>
      'Zkušební doba trvá $dagen dní ode dne, kdy jste ji spustili.';
  @override
  String get winkelWegIos =>
      'App Store teď není dostupný. Otevřete App Store, zkontrolujte, že jste přihlášeni, a zkuste to znovu.';
  @override
  String get geenAankoopIos =>
      'Na tomto účtu Apple nebyl nalezen žádný nákup.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Naposledy se aktualizovala sama: $tijd. Občas SunMoment otevřete, pak budou oznámení sedět.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Oznámení z $tijd ještě nepřišlo.';
  @override
  String get hulpIntroIos =>
      'Takhle vám budou oznámení chodit dál:';
  @override
  List<String> get hulpStappenIos => const [
        'Občas SunMoment otevřete. Aplikace pak připraví oznámení na další dny.',
        'Zkontrolujte, že jsou oznámení zapnutá: Nastavení → Oznámení → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Zapněte Aktualizace na pozadí: Nastavení → Obecné → Aktualizace na pozadí → SunMoment. Režim nízké spotřeby je pozastaví.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Podržte prst na prázdném místě plochy. Pak přidejte widget SunMoment.';
  @override
  String get vooruitTitel =>
      'Dnes možná slunce';
  @override
  String get vooruitTekst =>
      'Předpověď počasí je stará. Otevřete SunMoment a uvidíte dnešní plán.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Ve zkušební době: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten cyklus', few: '$beurten cykly', other: '$beurten cyklů'),
        if (tips > 0) _plural(tips, one: '$tips tip', few: '$tips tipy', other: '$tips tipů'),
      ].join(' a ')}, ${approxKwh(kwh)} spotřebováno${geld == null ? '' : '. Ušetřilo vám to přibližně $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Ještě ${approx(beurten)} ${_plural(beurten, one: 'cyklus', few: 'cykly', other: 'cyklů')} a $prijs se vám vrátí.';
  @override
  String proefAlTerug(String prijs) =>
      'To je podle odhadu už víc než $prijs, které SunMoment stojí.';
  @override
  String get terugverdiendTitel =>
      'SunMoment se vám už vrátil (odhad)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Od začátku vám ušetřil ${approx(bespaard)}. SunMoment stál $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Jak to funguje: aplikace vybere nejslunečnější dny, zhruba 2 nebo 3 týdně, ${timer ? 'a řekne vám, na kolik hodin nastavit časovač' : 'a řekne vám, kdy spotřebič zapnout'}. Šedý den? Pak vám řekne, jestli se vyplatí počkat.${knop ? ' Klepněte na „${timer ? timerGezet : gedaan}“, když to uděláte; víc si pamatovat nemusíte.' : ''}'
      : 'Jak to funguje: každý den uvidíte, co můžete dnes udělat pro úsporu. Klepněte na tlačítko, když to uděláte: aplikace pak spočítá, kolik ušetříte.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Dnes levněji' : 'Zítra levněji'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Na čase nezáleží';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Baterie dnes večer ${approxPercent(pct)}' : 'Baterie zítra večer ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'U vaší ceny elektřiny na čase nezáleží. Proto aplikace neposílá oznámení.';
  @override
  String get ritmeElkeDag => 'Každý den';
  @override
  String get panelenOngeveer => 'Zhruba kolik panelů?';
  @override
  String panelenGeschat(String panelen) =>
      'Aplikace pak počítá s tímto: $panelen. Plán je pak odhad.';
  @override
  String get meerDetails => 'Další podrobnosti';
  @override
  String get meesteZon => 'nejvíc slunce';
  @override
  String get panelenVraag =>
      'Máte solární panely?';
  @override
  String get contractVraag =>
      'Jak platíte za elektřinu?';
  @override
  String get contractEen =>
      'Celý den stejná cena';
  @override
  String get contractVast =>
      'Levnější v pevných hodinách';
  @override
  String get contractUur =>
      'Každou hodinu nebo čtvrthodinu jiná cena';
  @override
  String get contractHint =>
      'Podívejte se na vyúčtování. Dvě nebo více různých cen za kWh: levnější v pevných hodinách. Jedna cena, nebo dvakrát stejná cena: celý den stejná cena.';
  @override
  String get contractDk =>
      clockTexts('Téměř každý provozovatel sítě účtuje od 17:00 do 21:00 víc. Aplikace s tím počítá.');
  @override
  String get contractUurGeen =>
      "Hodinové ceny pro vaše místo aplikace neumí ukázat. Podívejte se do aplikace svého dodavatele.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Hodinové ceny tu aplikace zatím už neukazuje: tyto ceny už nesmíme používat. Podívejte se do aplikace svého dodavatele.";
  @override
  String get welkeUren =>
      'Které hodiny jsou levnější?';
  @override
  String get eigenUren =>
      'Moje vlastní hodiny';
  @override
  String get goedkoopVan =>
      'Levně od';
  @override
  String get goedkoopTot =>
      'do';
  @override
  String get weekendGoedkoop =>
      'Levně celý víkend';
  @override
  String get extraBlok =>
      'Další levný úsek';
  @override
  String get weekendEigenUren =>
      'Jiné levné hodiny o víkendu';
  @override
  String get seizoenEigenUren =>
      'Jiné levné hodiny v létě nebo v zimě';
  @override
  String get seizoenUitleg =>
      'Vyberte měsíce s jinými hodinami. V ostatních měsících platí hodiny výše.';
  @override
  String get seizoenMaanden =>
      'Ve kterých měsících?';
  @override
  String get seizoenGeenMaand =>
      'Vyberte aspoň jeden měsíc. Bez měsíce tyto hodiny nikdy neplatí.';
  @override
  String get seizoenWeekendVoorrang =>
      'O víkendu platí to, co jste zvolili pro víkend, i v těchto měsících.';
  @override
  String get nlVoorstel =>
      'Obvykle to tak je. V některých oblastech je to jinak: podívejte se do smlouvy.';
  @override
  String get prijzenVraag =>
      'Kolik stojí kWh? Můžete nechat prázdné.';
  @override
  String get bandLaag =>
      'Zdarma nebo velmi levně';
  @override
  String get bandDal =>
      'Levné hodiny';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Část programu běží v levných hodinách ($tijd).";
  @override
  String get bandMidden =>
      'Běžné hodiny';
  @override
  String get bandPiek =>
      'Drahé hodiny';
  @override
  String get prijsPerKwh =>
      'Cena za kWh';
  @override
  String get geenGoedkoopMoment =>
      'Dnes už se nevejde žádná levná chvíle.';
  @override
  String get heleDagGoedkoop =>
      'Dnes platí celý den váš nízký tarif. Na čase nezáleží.';
  @override
  String get eenPrijs =>
      'Celý den platíte stejnou cenu. Na čase pak nezáleží.';
  @override
  String get prijsUitnodiging =>
      'Vyplňte své ceny a uvidíte, kolik to ušetří.';
  @override
  String get prijzenInvullen =>
      'Vyplnit ceny';
  @override
  String get goedkoopTitel =>
      'Levné hodiny a tipy';
  @override
  String get goedkoopUitleg =>
      clockTexts('Ve srovnání s průměrnou cenou toho dne od 07:00 do 22:00.');
  @override
  String get tipKop =>
      'Tip';
  @override
  String get tipWas30 =>
      'Perte na 30 °C místo 40 °C. Pračka pak spotřebuje jen třetinu až polovinu elektřiny.';
  @override
  String get tipWasEco =>
      'Zvolte program eco 40-60. Spotřebuje v průměru o 25\u00A0% méně elektřiny než program bavlna.';
  @override
  String get tipWasVol =>
      'Perte vždy s plným bubnem.';
  @override
  String get tipVaatEco =>
      'Nastavte myčku na eco. Ušetří to přes 25\u00A0% elektřiny.';
  @override
  String get tipVaatVol =>
      'Myčku pouštějte, až když je úplně plná. Poběží pak méně často: vždy plná místo ze tří čtvrtin plná ušetří téměř 20\u00A0% elektřiny.';
  @override
  String get tipVoorspoelen =>
      'Neoplachujte nádobí předem teplou vodou.';
  @override
  String get tipLijn =>
      'Dnes je slunečno. Pověste prádlo ven místo do sušičky.';
  @override
  String get tipWarmtepomp =>
      'Sušička s tepelným čerpadlem spotřebuje asi o 70\u00A0% méně elektřiny než běžná.';
  @override
  String get doeIk =>
      'Dělám to';
  @override
  String get nietVoorMij =>
      'Není pro mě';
  @override
  String get tipGeteld =>
      'Započteno';
  @override
  String contractHintLand(String naam) =>
      'Na vyúčtování se to jmenuje: $naam.';
  @override
  String bron(String b) =>
      'Zdroj: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} v levných hodinách';
  @override
  String tipScheelt(String x) =>
      'Ušetří ${approx(x)} pokaždé.';
  @override
  String goedkoopWeek(int n) =>
      'Tento týden $n× v levných hodinách';
  @override
  String tipsAantal(int n) =>
      'Splněné tipy: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Levně: $uren${weekend ? ', celý víkend' : ''}${zondag ? ', celou neděli' : ''}${feestdagen ? ' a o svátcích' : ''}';
  @override
  String get huisNieuweCode =>
      'Vytvořit nový kód k propojení';
  @override
  String get huisNieuweCodeVraag =>
      'Udělejte to, pokud má kód někdo, kdo by neměl vidět vaše cykly, například na starém telefonu. Tento telefon pak používá jen nový kód. Požádejte ostatní v domácnosti, ať co nejdřív zadají nový kód: do té doby může ten, kdo má starý kód, stále vidět, co sdílejí.';
  @override
  String get huisNieuweCodeKnop =>
      'Vytvořit nový kód';
  @override
  String get huisNieuweCodeGemaakt =>
      'Nový kód je vytvořen. Pošlete ho ostatním v domácnosti.';
  @override
  String get huisVerhuisd =>
      'Někdo z vaší domácnosti vytvořil nový kód. Požádejte o nový kód a zadejte ho níže.';
  @override
  String get huisOpnieuwKoppelen =>
      'Po obnovení zálohy už tento telefon není propojen. Propojte ho znovu.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Oznámení naplánováno na $tijd.',
        DayNote.sent => 'Oznámení odesláno v $tijd.',
        DayNote.heldBack => 'Oznámení z $tijd ještě nepřišlo: Android ho zadržuje.',
        DayNote.off => 'Bez oznámení: ranní oznámení je vypnuté.',
        DayNote.quiet => 'Bez oznámení: oznámení jsou pozastavená.',
        DayNote.noForecast => 'Bez oznámení: ještě nebyla předpověď počasí.',
        DayNote.trialOver => 'Bez oznámení: zkušební doba skončila.',
        DayNote.trialNotStarted => 'Bez oznámení: zkušební doba ještě nezačala.',
        DayNote.otherZone => 'Bez oznámení: telefon byl v jiném časovém pásmu.',
        DayNote.noGoodMoment => 'Bez oznámení: žádná dobrá chvíle se sluncem.',
        DayNote.rhythm => 'Bez oznámení: nebyl to jeden z vašich nejslunečnějších dnů.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Bez oznámení: stejně slunečno jako v předchozích dnech, a na ty už oznámení přišlo.',
        DayNote.notRun => 'Bez oznámení: aplikace nemohla plánovat.',
      };
  @override
  String get meldingPerDag => 'Po dnech';
  @override
  String get checkAllesGoed => 'V tomto telefonu je pro oznámení vše v pořádku.';
  @override
  String get fixMeldingen => 'Zapnout oznámení';
  @override
  String get fixBatterij => 'Otevřít nastavení baterie';
  @override
  String fixUitleg(String merk) => 'Nápověda: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} vlastní sluneční energie';
  @override
  String planScheelt(String money) => 'Tento plán vám ušetří asi $money';
  @override
  String get overzichtTitel =>
      "Vaše úspora";
  @override
  String get dezeWeek => 'Tento týden';
  @override
  String get dezeMaand => 'Tento měsíc';
  @override
  String get sindsBegin => 'Od začátku';
  @override
  String waardVanaf(String money, int year) =>
      'Až saldování skončí ($year), bude stejné množství vlastního slunce mít hodnotu ${approx(money)}. Co uděláte do té doby, spadá ještě pod saldování.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Odhad: kolik zhruba spotřebuje každý cyklus. Peníze: elektřina z vlastního slunce navíc, krát o kolik víc má její kWh hodnotu než prodaná.'
      : 'Odhad: kolik zhruba spotřebuje každý cyklus.';
  @override
  String get overzichtSamen =>
      'Týden a měsíc počítají celou domácnost. Od začátku: jen vaše cykly.';
  @override
  String get voorwaarden => 'Podmínky';
  @override
  String get koopGeldTerug =>
      "Nejste spokojeni? Do 14 dnů od nákupu můžete žádat o vrácení peněz.";
  @override
  String get ogVraag =>
      "Bez připojení k elektrické síti (dům, chata, loď, obytné auto)";
  @override
  String get ogVraagUitleg =>
      'Pro chatu, loď, obytné auto nebo dům jen s panely a baterií. Aplikace pak počítá v kWh a baterii, ne v penězích.';
  @override
  String get ogTitel =>
      'Ostrovní systém a baterie';
  @override
  String ogKort(String kwh, int pct) =>
      'Baterie $kwh\u00A0kWh, využitelné ${percent(pct)}';
  @override
  String get ogBatterijKwh =>
      'Jak velká je vaše baterie?';
  @override
  String get ogBatterijKwhHint =>
      'Volty × Ah ÷ 1000. Například 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Typ baterie';
  @override
  String get ogLithium =>
      'Lithiová (LiFePO4)';
  @override
  String get ogLood =>
      'Olověná, AGM nebo gelová';
  @override
  String ogBruikbaar(int pct) =>
      'Využíváte nejvýše ${percent(pct)} baterie';
  @override
  String get ogBruikbaarUitleg =>
      'Olověná baterie vydrží mnohem kratší dobu, když ji vybíjíte pod polovinu. Škodí jí i to, když se dlouho nenabije úplně. Občas ji proto nabijte doplna.';
  @override
  String get ogVerbruik =>
      'Spotřeba za den bez velkých spotřebičů';
  @override
  String get ogVerbruikUitleg =>
      'Lednice, světla, čerpadlo, nabíjení a samotný střídač. Ne pračka: tu plánuje aplikace.';
  @override
  String get ogSchatten =>
      'Pomozte mi odhadnout';
  @override
  String ogApparaat(int n) =>
      'Spotřebič $n';
  @override
  String get ogWatt =>
      'Watty';
  @override
  String get ogUren =>
      'Hodin denně';
  @override
  String ogSchatting(String kwh) =>
      'Celkem ${approxKwh(kwh)} za den';
  @override
  String get ogOmvormer =>
      'Kolik wattů zvládne váš střídač?';
  @override
  String get ogOmvormerUitleg =>
      'Je to na typovém štítku. Pokud nevíte, nechte prázdné.';
  @override
  String get ogWaarschuw =>
      'Upozornit mě večer předem, když bude málo elektřiny';
  @override
  String get ogKaartTitel =>
      'Vaše baterie';
  @override
  String ogNu(int pct) =>
      'Teď ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Dnes večer ${approxPercent(pct)}' : 'Zítra večer ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Dnes navíc: ${approxKwh(kwh)} na praní.' : 'Zítra navíc: ${approxKwh(kwh)} na praní.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Dnes stačí na běžnou spotřebu, na velké spotřebiče zbude málo.' : 'Zítra stačí na běžnou spotřebu, na velké spotřebiče zbude málo.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Dnes nedostatek: šetřete, nebo naplánujte generátor.' : 'Zítra nedostatek: šetřete, nebo naplánujte generátor.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Málo elektřiny od: ${weekdagLang(weekday)}. Perte raději dřív.';
  @override
  String get ogGeschat =>
      'Odhad: aplikace neví, jak je vaše baterie nabitá.';
  @override
  String get ogStandKnop =>
      'Jak je teď nabitá?';
  @override
  String get ogStandVraag =>
      'Jak je vaše baterie teď nabitá?';
  @override
  String get ogStandUitleg =>
      'Podívejte se na monitor baterie nebo střídač.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Dnes se do baterie nevejde: $names.' : 'Zítra se do baterie nevejde: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Příliš silné pro váš střídač: $names.';
  @override
  String get ogKoudeWas =>
      "Praní ve studené vodě vodu neohřívá a potřebuje mnohem méně elektřiny.";
  @override
  String get ogMeldingTitel =>
      'Zítra bude málo elektřiny';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Vaše baterie se zítra kolem $tijd nejspíš vybije. Šetřete, nebo počítejte s generátorem.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Vaše baterie se zítra nejspíš vybije. Šetřete, nebo počítejte s generátorem.' : 'Vaše baterie zítra klesne na ${approxPercent(pct)}. Šetřete.';
  @override
  String get prijsKop => 'Dynamický tarif';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Nejlevněji${nacht ? ' (v noci)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Elektřina je ${isToday ? 'dnes' : 'zítra'} $venster drahá.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Burzovní cena je ${isToday ? "dnes" : "zítra"} od $van do $tot pod nulou. Elektřina je v tu dobu nejlevnější za celý den. Co stejně musí běžet, zapněte v tu dobu.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Burzovní cena je teď pod nulou, do $tot. Elektřina je teď nejlevnější za celý den. Co stejně musí běžet, zapněte teď.";
  @override
  String get prijsBron =>
      'Burzovní ceny (dynamický tarif): Energinet (www.energidataservice.dk), CC BY 4.0. Aplikace je řadí po dnech.';
  @override
  String get schattingLabel =>
      "Odhad";
  @override
  String get schattingLabelUitleg =>
      "Odhad, ne burzovní cena. Klepněte pro vysvětlení.";
  @override
  String get schattingUitlegTitel =>
      "Takto děláme tento odhad";
  @override
  String get schattingKopEigen =>
      "Náš vlastní výpočet";
  @override
  String get schattingKopHoe =>
      "Jak počítáme";
  @override
  String get schattingKopGoed =>
      "Jak dobrý je odhad?";
  @override
  String get schattingKopBronnen =>
      "Zdroje";
  @override
  String get schattingKopNiet =>
      "Co nepoužíváme";
  @override
  String get schattingEigen =>
      "Hodinové ceny v aplikaci jsou odhad, který si SunMoment dělá sám. Není to skutečná burzovní cena a skutečná cena se může lišit. Proto u odhadu nevidíte částku, kolik vás kWh stojí.";
  @override
  String get schattingMethodeNu =>
      "Burza s elektřinou každý den zveřejňuje hodinové ceny na zítřek. Aplikace tyto ceny pro vaši zemi nemá, a tak je počítáme sami. Vycházíme z burzovních cen sousedních zemí, jak je Energinet zveřejňuje s otevřenou licencí, a upravujeme je podle předpovědí větru, slunce a spotřeby elektřiny v Německu a Dánsku.";
  @override
  String get schattingMethodeVooruit =>
      "Pro dny, které ještě nemají cenu, počítáme dopředu. Díváme se jen na skutečné ceny z posledních dnů v dané oblasti a na den a hodinu. Předpovědi počasí tu nepoužíváme. Čím dál dopředu, tím méně jisté.";
  @override
  String schattingFout(String cent) =>
      "V průměru se odhad od skutečné ceny lišil asi o $cent centu za kWh.";
  @override
  String schattingTop3(int n) =>
      "Když se podíváte na 3 nejlevnější hodiny dne, odhad jich v průměru trefil $n z 10.";
  @override
  String schattingBand(int n) =>
      "Někdy vidíte rozpětí: „pravděpodobně mezi … a …“. V $n případech z 10 byla skutečná cena v tomto rozpětí.";
  @override
  String get schattingNietTeMeten =>
      "Pro samotnou vaši zemi to změřit nemůžeme, protože skutečnou cenu nemáme. Proto měříme v podobných oblastech, kde skutečnou cenu známe. Ve vaší zemi se odhad může lišit víc.";
  @override
  String get schattingAchterafGemeten =>
      "Měříme to tak, že odhad zpětně porovnáme se skutečnou cenou.";
  @override
  String schattingGemetenOp(String waar) =>
      "Změřeno na: $waar.";
  @override
  String get schattingZekerHoog =>
      "Jistota: vysoká.";
  @override
  String get schattingZekerMiddel =>
      "Jistota: střední. Berte odhad jako směr, ne jako slib.";
  @override
  String get schattingZekerLaag =>
      "Jistota: nízká. Berte odhad jen jako hrubý směr.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Tato čísla byla aktualizována $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Odhad je naše vlastní práce, vytvořená z otevřených dat. Tato data jsme upravili. Jejich autoři odhad nevytvořili ani neschválili.";
  @override
  String get schattingNiet =>
      "Nic o vás se neposílá: aplikace stahuje jen soubor vaší cenové oblasti a ten je tam pro všechny stejný. Jako u každého požadavku server vidí vaši IP adresu (viz prohlášení o ochraně soukromí). Nepoužíváme žádná placená data z burzy s elektřinou, jen otevřená data s licencí nebo s písemným svolením.";
  @override
  String get schattingTwijfel =>
      "Nejste si jistí? Podívejte se do aplikace svého dodavatele: tam je vaše skutečná cena.";
  @override
  String get schattingWebsite =>
      "Více vysvětlení na našem webu";
  @override
  String get schattingNietBeschikbaar =>
      "Pro vaši oblast teď není odhad hodinové ceny. Aplikace pak hodinové ceny nepoužívá.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "V oblastech podobných té vaší se odhad od skutečné burzovní ceny lišil průměrně asi o $cent centu za kWh.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Které hodiny budou nejlevnější, se pár dní dopředu těžko říká. Ze 3 nejlevnějších hodin dne odhad v průměru trefil jen $n z 10, zhruba stejně často, jako když se prostě podíváte na minulý týden. Odhad hlavně říká, jestli bude den levný, nebo drahý.";
  @override
  String get schattingAchtervoegsel =>
      " (odhad)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Hodinové ceny na Novém Zélandu přicházejí až v daný den, obvykle během dopoledne.";
  @override
  String get prijsBronNz =>
      "Hodinové ceny na Novém Zélandu: předpověď Electricity Authority, CC BY 4.0. Aplikace je řadí po dnech.";
  @override
  String prijsBronPse(String dag) =>
      "Hodinové ceny v Polsku: RCE od PSE S.A. (raporty.pse.pl), staženo $dag. Aplikace data zpracovala a řadí je po dnech.";
  @override
  String get prijsOntarioRpp =>
      "Většina domácností v Ontariu platí pevný tarif podle denní doby. Zvolte to jen tehdy, když se vaše cena elektřiny každou hodinu mění s trhem.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Nejspíš levně${nacht ? ' (v noci)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Očekávaná velkoobchodní cena je ${isToday ? "dnes" : "zítra"} od $van do $tot pod nulou. Elektřina je v tu dobu nejspíš nejlevnější za celý den. Co stejně musí běžet, zapněte v tu dobu.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Očekávaná velkoobchodní cena je teď pod nulou, do $tot. Elektřina je teď nejspíš nejlevnější za celý den. Co stejně musí běžet, zapněte teď.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Očekávaná velkoobchodní cena během cyklu: průměrně $prijs za kWh. V běžnou dobu ($van–$tot) toho dne: průměrně $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Očekávaná velkoobchodní cena pod 0: $venster";
  @override
  String get prijsBronIeso =>
      "Hodinové ceny v Ontariu: IESO. © Independent Electricity System Operator; viz podmínky použití na www.ieso.ca. Aplikace je řadí po dnech.";
  @override
  String get prijsSchattingBron =>
      'Odhadované hodinové ceny: náš vlastní odhad, ne burzovní cena. Vytvořeno z burzovních cen sousedních zemí (Zdroj: Energinet, www.energidataservice.dk) a německých předpovědí (Zdroj: Bundesnetzagentur | SMARD.de), CC BY 4.0, upraveno. Skutečná cena se může lišit.';
  @override
  String get prijsBronAemo =>
      'Burzovní ceny (dynamický tarif) v Austrálii. Zdroj: AEMO. Aplikace je řadí po dnech.';
  @override
  String tariefBedoelJe(String amount) =>
      'To je za 1 kWh příliš mnoho. Myslíte $amount?';
  @override
  String get tariefTitel =>
      'Vaše cena elektřiny';
  @override
  String get tariefPrijsKort =>
      'Cena elektřiny za kWh';
  @override
  String get tariefPrijsVraag =>
      'Kolik platíte za kWh? Včetně daní, poplatků a DPH. Najdete to na vyúčtování.';
  @override
  String get tariefTerugKort =>
      'Výkupní cena za kWh';
  @override
  String get tariefTerugVraag =>
      'Kolik dostanete za každou kWh dodanou do sítě? Pokud nic, zadejte 0.';
  @override
  String get tariefSaldeerVraag =>
      'Mám saldování / můj elektroměr se točí pozpátku';
  @override
  String get tariefSaldeerUitleg =>
      'Elektřina dodaná do sítě se započítává proti té, kterou ze sítě odeberete.';
  @override
  String get tariefSaldeerTot =>
      'Do konce kterého roku?';
  @override
  String get tariefWeetNiet =>
      'Nevím';
  @override
  String get btwFout =>
      "Zadejte procento od 0 do 50, například 21 nebo 12,5.";
  @override
  String get tariefFout =>
      'Zadejte částku za kWh, s čárkou nebo tečkou.';
  @override
  String tariefSchatting(String gap) =>
      'Odhad pro vaši zemi: kWh, kterou spotřebujete sami, má asi o $gap větší hodnotu než kWh dodaná do sítě.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Dostáváte přesto platbu za elektřinu dodanou do sítě? Pak zadejte svůj vlastní tarif.';
  @override
  String get tariefUitnodiging =>
      'Zadejte cenu elektřiny a uvidíte, co to přinese.';
  @override
  String get tariefInvullen =>
      'Zadat cenu elektřiny';
  @override
  String get metJouwTarief =>
      'podle vašeho tarifu';
  @override
  String get tariefSaldeert =>
      'Dokud máte saldování, správné načasování na účtu ušetří málo.';
  @override
  String get tariefGeenVerschil =>
      'Podle vašeho tarifu nemá vlastní spotřeba větší hodnotu než dodávka do sítě. Načasování pak přinese málo.';
  @override
  String maandBespaard(String money) =>
      'Ušetřilo vám to ${approx(money)}';
  @override
  String get tariefWissen =>
      'Vymazat';
  @override
  String maandNaam(int month) => const [
        'leden', 'únor', 'březen', 'duben', 'květen', 'červen', 'červenec',
        'srpen', 'září', 'říjen', 'listopad', 'prosinec'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} na vlastní sluneční energii';
  }

  String _behemDni(int days) =>
      _plural(days, one: 'během $days dne', few: 'během $days dnů', other: 'během $days dnů');
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Společně: ' : ''}$runs× na vlastní sluneční energii, '
      '${_behemDni(days)}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Asi $kwh\u00A0kWh spotřebováno ve vhodnou dobu (odhad)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Společně tento týden' : 'Tento týden'} $runs× na vlastní '
      'sluneční energii, ${_behemDni(days)}';
  @override
  String get kaartSluiten => 'Zavřít';
  @override
  String datumKort(DateTime d) => '${d.day}. ${d.month}.';
  // a25fix7 (l10n-6): lowercase in running text ("do pá 22. 1."), as
  // CLDR; weekdagKort stays capitalised for the chips.
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dny';
  @override
  String get pauzeWeek => '1 týden';
  @override
  String get pauze2Weken => '2 týdny';
  @override
  String get pauzeDatum => 'Vybrat datum…';
  @override
  String pauzeTot(String datum) => 'Pozastaveno do $datum včetně';
  @override
  String pauzeKort(String datum) => 'pozastaveno do $datum včetně';
  @override
  String pauzeVandaag(String datum) => 'Oznámení pozastavena do $datum včetně';
  @override
  String pauzeCheck(String datum) =>
      'Vaše oznámení jsou pozastavena do $datum včetně.';
  @override
  String get pauzeWeerAan => 'Znovu zapnout';
  @override
  String get snelMorgenKort => 'Zítra';
  @override
  String get snelMorgenLang => 'Plán na zítřek';
  @override
  String get snelDelenKort => 'Sdílet';
  @override
  String get snelDelenLang => 'Sdílet plán';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Tolik slunce vaše balkonová sada neměla od ${d.day}. ${_mesicGenitiv[d.month - 1]}.'
      : 'Tolik slunce vaše střecha neměla od ${d.day}. ${_mesicGenitiv[d.month - 1]}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Tolik slunce vaše balkonová sada neměla ${_plural(maanden, one: 'za poslední měsíc', few: 'za poslední $maanden měsíce', other: 'za posledních $maanden měsíců')}.'
      : 'Tolik slunce vaše střecha neměla ${_plural(maanden, one: 'za poslední měsíc', few: 'za poslední $maanden měsíce', other: 'za posledních $maanden měsíců')}.';
  @override
  String get perWeekKop => 'Za týden';
  @override
  String get perWeekGeleerd => 'Tak často jste je zapínali.';
  @override
  String get kloptGisteren => 'Seděl včerejší odhad?';
  @override
  String get weetJePrecies => 'Znáte přesné číslo? Zadejte kWh';
  @override
  String get nietPerWeek => 'nikdy';
  @override
  String zetTimerOp(String uren) => 'Nastavte časovač na $uren';
  @override
  String klaarRondZin(String tijd) => 'Hotovo kolem $tijd.';
  @override
  String startZelfRond(String tijd) => 'Program se sám spustí kolem $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Nastavte ${_plural(n, one: 'časovač', few: 'časovače', other: 'časovače')} '
      '${vanaf == null ? 'zítra ráno' : 'zítra od $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Váš plán na ${isToday ? 'dnešek' : 'zítřek'}';
  @override
  String get kiesEerstTimer => 'Nejdřív vyberte časovač';
  @override
  String voorstelLabel(String namen) => 'navrženo: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Uloženo. Ještě ${_plural(n, one: '$n den', few: '$n dny', other: '$n dní')} a předpověď se přizpůsobí vašim panelům.';
  @override
  String get opbrengstLeert => 'Uloženo. Předpověď se přizpůsobuje vašim panelům.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Aplikace teď počítá s výrobou o ${percent(pct)} ${lager ? 'nižší' : 'vyšší'}. '
      'Naučila se to ${_plural(dagen, one: 'z $dagen zadaného dne', few: 'z $dagen zadaných dnů', other: 'z $dagen zadaných dnů')}.';
  // begin il
  @override
  String get ilTitel =>
      'Učení se ze střídače';
  @override
  String get ilUitleg =>
      'Večer aplikace přečte, kolik elektřiny vaše panely ten den vyrobily. Předpověď tak stále lépe odpovídá vaší střeše. Zařízení musí měřit všechny vaše panely.';
  @override
  String get ilWacht =>
      'Zatím není změřený žádný celý den. Otevřete aplikaci dva večery po sobě, po západu slunce a doma.';
  @override
  String ilControle(int n) =>
      'Změřené dny: $n z 5. Potom se z nich aplikace učí.';
  @override
  String ilAnders(String paneel) =>
      'Měření se hodně liší od toho, co aplikace čeká. Proto se z něj aplikace neučí. Měří zařízení všechny vaše panely? Jsou vaše údaje v části „$paneel“ správně?';
  @override
  String ilLeert(int n) =>
      'Aplikace se učí z vašich panelů. Změřené dny: $n.';
  @override
  String get ilWeg =>
      'Změřené dny jsou pryč. Co jste zadali sami, zůstává.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Aplikace teď počítá s výrobou o ${percent(pct)} ${lager ? 'nižší' : 'vyšší'}. Naučila se to z vaší změřené výroby.';
  @override
  String get ilFactorGoed =>
      'Předpověď odpovídá vaší změřené výrobě.';
  @override
  String ilMarge(int pct) =>
      'Ve 4 dnech z 5 vyrobily vaše panely nejvýš o ${percent(pct)} více nebo méně, než se čekalo.';
  @override
  String ilWaakhond(String titel) =>
      'Je zapnuté „$titel“? Pak se počítá i to, co změří sama aplikace. Co zadáte sami, má přednost.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Předpověď odpovídá tomu, co jste zadali (${_dny(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Využijte ${isToday ? 'dnešek' : 'zítřek'}: potom bude asi '
      '${switch (n) { 2 => 'dva dny', 3 => 'tři dny', _ => 'několik dní' }} '
      'mnohem méně slunce.';
  @override
  String get grijsNa => ' Pak méně slunce.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Za týden: $lijst.${geleerd ? ' Tak často jste je zapínali.' : ''}';
  @override
  String get voorstelAanpassen => 'Upravit';
  @override
  String get hoeVaakPerWeek => 'Kolikrát týdně běží jednotlivé spotřebiče?';
  @override
  String get geenVoorstel => 'Žádný návrh';
  @override
  String heroTimerNu(String namen) => 'Nastavte teď časovač: $namen';
  @override
  String heroAanNu(String namen) => 'Zapněte teď: $namen';
  @override
  String get statusTimerNu => 'Nastavit časovač';
  @override
  String get statusAanNu => 'Zapnout teď';
  @override
  String get timerGezet => 'Časovač nastaven';
  @override
  String timerGezetRond(String tijd) => 'Časovač nastaven · start kolem $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: časovač je nastavený';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Očekáváno ${isToday ? 'dnes' : 'zítra'}: ${approxKwh(kwh)} z vaší střechy';
  @override
  String get koopGratis => 'Zdarma zůstává: dnešní nejslunečnější chvíle.';
  @override
  String get koopOok => 'Jednorázovým nákupem získáte navíc:';
  @override
  List<String> get koopPunten => const [
        'Váš plán s nastavením časovače',
        'Oznámení',
        'Zítřek a příští dny',
        'Widget',
        'Auto a bojler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: zapnuto';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Zapsáno.'
          : '$apparaat: zapnuto. Zapsáno.';
  @override
  String aangezetOm(String tijd) => 'Zapnuto v $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: zapnuto';
  @override
  String get opbrengstFout => 'Zadejte číslo, například 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Včera aplikace čekala $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "To je víc, než vaše panely dají za jeden den. Je tam Wh? Pak to vydělte 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Časy platí pro místo $plaats. Dokud je telefon v jiném časovém pásmu, jsou oznámení pozastavená.';
  @override
  String zonweekBespaard(String money) => 'Ušetřeno od začátku: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Od roku $year vám to ušetří asi $money';
  @override
  String get waakhond => 'Hlídač výroby';
  @override
  String get waakhondUnknown =>
      'Zatím málo údajů. Občas zadejte denní výrobu a aplikace bude hlídat, jestli vaše panely dodávají, co mají.';
  @override
  String waakhondHealthy(int pct) =>
      'Vaše panely dodávají asi ${percent(pct)} toho, co aplikace čeká. Vypadá to v pořádku.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Vaše panely dodávají asi ${percent(pct)} toho, co aplikace čeká: o něco méně než obvykle. Sledujte to (stín, nečistota?).';
  @override
  String waakhondCheck(int pct) =>
      'Už nějakou dobu dodávají vaše panely jen asi ${percent(pct)} toho, co aplikace čeká. Zkontrolujte systém: podívejte se do aplikace střídače a zavolejte instalační firmě, dokud platí záruka.';
  @override
  String get voerOpbrengstIn => 'Zadat včerejší výrobu';
  @override
  String get opbrengstVraag =>
      'Kolik kWh ukázala aplikace střídače za včerejšek?';
  @override
  String get opbrengstVeld => 'Včerejší výroba';
  @override
  String get waakhondUitlegTitel => 'Co dělá hlídač?';
  @override
  String get waakhondUitleg =>
      'Aplikace každý den spočítá, kolik elektřiny by vaše panely měly vyrobit.\n\nObčas zadejte, co ukazuje aplikace střídače. Hlídač pak tato dvě čísla porovná. Počítají se jen dny s dostatkem slunce.\n\nJakmile zadáte aspoň 5 takových dnů, hlídač porovná průměr posledních zadaných dnů (nejvýš 20) s tím, co se čekalo. Výsledek uvidíte tady na obrazovce Dnes. Pokud je výrazně nižší, může být něco špatně: střídač, který stále vypadává, vadný panel, nečistota nebo nový stín.\n\nTo, co zadáte, aplikace používá i k úpravě předpovědi. Nejvíc se počítají poslední dny.\n\nKdyž nic nezadáte, hlídač nic nedělá.';
  @override
  String get begrepen => 'Rozumím';
  @override
  String get opslaan => 'Uložit';
  @override
  String get annuleren => 'Zrušit';
  @override
  String get opbrengstBedankt => 'Uloženo. Hlídač to sleduje.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Dnes' : 'Zítra';
    final dayLower = isToday ? 'dnes' : 'zítra';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day asi o ${percent(pct)} méně kvůli horku na balkonové sadě (odhad).'
          : '$day asi o ${percent(pct)} méně kvůli horku na střeše (odhad).',
      ExplanationKind.heavyClouds =>
        'Hustá oblačnost $dayLower: panely dodají málo.',
      ExplanationKind.mixedClouds =>
        '$day asi polojasno: slunce přichází a odchází.',
      ExplanationKind.evenGrey =>
        '$day asi rovnoměrně šedo (mlha nebo tenká vrstva oblačnosti): panely dají celý den méně.',
      ExplanationKind.clearCool =>
        'Jasno a dost chladno – ideální podmínky pro vaše panely.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: jasná obloha, ale v tomto ročním období je slunce pro vaši balkonovou sadu příliš nízko.'
          : '$day: jasná obloha, ale v tomto ročním období je slunce pro vaši střechu příliš nízko.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Dnes slunečno' : 'Polojasno'}: $window';
  @override
  String get tikVoorPlan => ' Klepnutím zobrazíte celý plán.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Zítra slunečno' : 'Zítra polojasno'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: nastavte časovač na $uren dnes večer. Zítra bude hotovo kolem $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: nastavte časovač na $uren dnes večer. Program se spustí zítra kolem $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: dnes večer nastavte čas ukončení na $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: zapněte zítra v $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: na časovač je to zatím moc daleko – nastavte ho zítra ráno.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: na časovač je to zatím moc daleko – nastavte ho od $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Dnes málo slunce' : 'Zítra málo slunce';
  @override
  String get widgetOud => 'Pro nový plán otevřete SunMoment';
  @override
  String widgetBijgewerkt(String tijd) => 'aktualizováno $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'aktualizováno ${opDag(weekday)} v $tijd';
  @override
  String get widgetPinTitel => 'Dejte si SunMoment na plochu';
  @override
  String get widgetPinUitleg => 'Dnešní plán uvidíte bez otevření aplikace.';
  @override
  String get widgetPinKnop => 'Přidat widget';
  @override
  String get nietNu => 'Teď ne';

  @override
  String get feedbackTitel => 'Zpětná vazba a pomoc';
  @override
  String get feedbackRij => 'Napište nám zprávu';
  @override
  String feedbackNaar(String email) => 'Naše e-mailová adresa: $email';
  @override
  String get feedbackUitleg =>
      'Něco nefunguje, nebo máte nápad? Zpráva odejde přes vaši vlastní poštu nebo aplikaci na zprávy. Pište klidně česky.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Něco je špatně',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Nápad',
        FeedbackKind.melding => 'Nechodí oznámení',
        FeedbackKind.anders => 'Něco jiného',
      };
  @override
  String get feedbackBericht => 'Vaše zpráva';
  @override
  String get feedbackTechInfo => 'Přiložit technické údaje';
  @override
  String get feedbackTechUitleg =>
      'Pomáhá opravit chyby. Žádné jméno ani adresa, ale vaše místo a nastavení: níže přesně vidíte, co se přiloží. Vaše poštovní aplikace ale pošle vaši e-mailovou adresu.';
  @override
  String get feedbackVersturen => 'Odeslat';
  @override
  String get feedbackKopieer => 'Kopírovat';
  @override
  String get feedbackGekopieerd => 'Zkopírováno. Vložte to do e-mailu nebo zprávy.';
  @override
  String get feedbackGeenApp =>
      'Nenašla se aplikace pro odeslání. Text je zkopírovaný; vložte ho do e-mailu nebo zprávy.';
  @override
  String get feedbackGeenAppVraag =>
      'Nenašla se žádná aplikace k odeslání. Zkopírovat text, abyste ho sami vložili do e-mailu nebo zprávy?';
  @override
  String get techInfoKop => 'Technické údaje (můžete je smazat)';
  @override
  String get beoordeel => 'Ohodnotit SunMoment';
  @override
  String get checkTitel => 'Kontrola oznámení';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Oznámení pro SunMoment jsou zapnutá'
      : 'Oznámení pro SunMoment jsou vypnutá';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategorie „$naam“ je zapnutá'
      : 'Kategorie „$naam“ je v Androidu vypnutá';
  @override
  String get checkBatterijOfStop =>
      "Úspora baterie může oznámení blokovat. Nebo jste SunMoment v nastavení telefonu vynuceně zastavili? Pak jsou naplánovaná oznámení pryč, dokud aplikaci znovu neotevřete.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Baterie: bez omezení'
      : 'Úspora baterie může oznámení blokovat';
  @override
  String checkGepland(bool ok) => ok
      ? 'Další ranní oznámení je naplánované'
      : 'Ranní oznámení není naplánované. Je to normální, když je málo slunce nebo když nejde o jeden z vašich nejslunečnějších dnů.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Aplikace se zatím sama neaktualizovala. Stane se to do jednoho dne.'
      : 'Naposledy se aktualizovala sama: $tijd';
  @override
  String get openAppInstellingen => 'Otevřít nastavení aplikace';

  @override
  String weetjesTitel(Country c) => 'Dobré vědět';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Zapínejte spotřebiče jeden po druhém', 'Pračky a myčky berou nejvíc elektřiny při ohřevu vody. Jeden po druhém se jich víc vejde do vaší sluneční elektřiny.');
  static const _weetje2 = ('Domácí baterie: nejdřív si to spočítejte', 'Baterie se často zaplatí až za mnoho let. Spočítejte si to podle své vlastní spotřeby.');
  static const _weetje3 = ('Sušičku pouštějte, jen když je někdo doma', 'Odborníci na bezpečnost radí nepouštět sušičku, když nikdo není doma. Do místnosti, kde stojí, dejte hlásič kouře.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'Saldování končí najednou 1. ledna 2027',
              'Žádné postupné ukončení nebude. Od té doby má elektřina, kterou spotřebujete sami, mnohem větší hodnotu než ta, kterou pošlete do sítě.',
            ),
            (
              'Smlouva s pevnou cenou saldování většinou nezachová',
              'Od roku 2027 platíte energetickou daň a DPH ze vší elektřiny ze sítě, i se smlouvou s pevnou cenou. Jen pokud vaše smlouva saldování výslovně slibuje, může to být jinak. Přečtěte si ji.',
            ),
            (
              'Od roku 2027: vlastní spotřeba má hodnotu asi 0,22⁠–⁠0,30 € za kWh',
              'Dodávka do sítě vynese u většiny smluv s pevnou cenou čistě skoro nic: 0 až 3 centy za kWh.',
            ),
            (
              'Panely nevypínejte',
              'Se smlouvou s pevnou cenou se to nevyplatí. Jen s dynamickým tarifem při záporných cenách to může mít smysl.',
            ),
            (
              'Domácí baterie se (zatím) většinou nevyplatí',
              'Často vydrží asi 10 let, ale návratnost může trvat 15 let i víc. Dotace neexistuje.',
            ),
            _weetje1,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'Síť je nejvytíženější od 16:00 do 21:00',
              'Vláda žádá, abyste v těchto hodinách spotřebovávali méně elektřiny. Světla, notebook, televize a vaření nevadí.',
            ),
            (
              'Panely na střeše: většinou bez povolení',
              'Panely musí mít stejný sklon jako střecha. Někdy je povolení přesto potřeba, např. když to místní plán nedovolí. Vaše obec to ví.',
            ),
            (
              'Přihlaste své solární panely',
              'Je to povinné ze zákona a dělá se to na energieleveren.nl. Provozovatel sítě tuto informaci potřebuje.',
            ),
            (
              'Přihlaste i domácí baterii',
              'Je vaše baterie připojená k síti a má výkon 0,8\u00A0kW nebo víc? Pak ji sami zaregistrujte na energieleveren.nl.',
            ),
            (
              'Solární panely na domě: DPH 0\u00A0%',
              'Ani montáž nemá DPH. Panely s více funkcemi, např. panely PVT, solární kolektory nebo panely v oknech, mají DPH 21\u00A0%.',
            ),
            (
              'DPH z dodávky do sítě: většinou nic dělat nemusíte',
              'Kdo dodává elektřinu do sítě, je oficiálně plátcem DPH. Bez DIČ a s nejvýše 15\u00A0000 watty špičkového výkonu panelů nemusíte dělat nic.',
            ),
            (
              'Květen je nejslunečnější měsíc',
              'V květnu svítí v Nizozemsku slunce v průměru 223 hodin, víc než v kterémkoli jiném měsíci.',
            ),
            (
              'V prosinci desetkrát méně slunce než v červnu',
              'Za celý den je sluneční záření v prosinci jen desetina červnového. Panely tedy v zimě vyrobí mnohem méně.',
            ),
            (
              'Nejvíc slunce je na západním pobřeží',
              'Také na západních Fríských ostrovech. Při větru od moře studená voda způsobí, že vzniká méně kupovitých mraků.',
            ),
            (
              'V létě je slunce nejsilnější kolem půl druhé',
              'Ne v poledne: v Nizozemsku je slunce v létě nejvýš kolem půl druhé. Tehdy je nejsilnější.',
            ),
            (
              'V roce 2025 měla elektřina 581 hodin zápornou cenu',
              'Šlo o burzu s elektřinou, asi 7\u00A0% roku. Příčina: víc elektřiny ze slunce a větru, než bylo třeba, za slunných a větrných dnů na jaře a v létě.',
            ),
            (
              'Myčka: zvolte program eco',
              'Trvá déle, ale spotřebuje o víc než 25\u00A0% méně elektřiny než standardní program. Pouštět ji vždy plnou místo ze tří čtvrtin ušetří ještě skoro 20\u00A0%.',
            ),
          ],
        Country.be => const [
            (
              'Dodávka do sítě vynese málo',
              'Za každou kWh dodanou do sítě dostanete jen pár centů. Elektřina ze sítě stojí snadno 25 centů i víc. Nejvíc ušetříte, když spotřebujete vlastní sluneční elektřinu.',
            ),
            (
              'Kapacitní tarif: vyhněte se velkým špičkám',
              'Provozovatel sítě každý měsíc měří čtvrthodinu, kdy odebíráte ze sítě nejvíc. Platíte podle průměru těchto měsíčních špiček za 12 měsíců, nejméně 2,5 kW. Zapínejte spotřebiče jeden po druhém, ne najednou.',
            ),
            (
              'Levné hodiny ze sítě od 11:00 do 17:00',
              'Od roku 2026 má denní/noční tarif levné hodiny každý den od 11:00 do 17:00, a také v noci. To se kryje se slunečnými hodinami.',
            ),
            (
              'Starší systémy: elektroměr, který se točí zpět, do roku 2030',
              'Systémy do 10\u00A0kW z doby před rokem 2024 si ho ponechají do konce roku 2030, i s digitálním elektroměrem. Pro ně teď načasování vynese málo. Novější nebo větší systémy ho nemají.',
            ),
            (
              'Panely do zásuvky: zůstaňte pod 800 W',
              'Pod 800 W s digitálním elektroměrem se nemusíte registrovat. Se starým elektroměrem to musíte do 30 dnů oznámit společnosti Fluvius.',
            ),
            (
              'Svou spotřebu najdete v Mijn Fluvius',
              'S digitálním elektroměrem tam po čtvrthodinách uvidíte, co ze sítě odebíráte a co do ní dodáváte.',
            ),
            (
              'Brusel: nové síťové tarify v letech 2028 a 2030',
              'Od 1. ledna 2028 závisí část síťového poplatku na výkonu, který má váš domov k dispozici, ne na tom, kdy elektřinu používáte. Od 1. ledna 2030 budou tři bloky: špička 17:00\u2060–\u206022:00, den 07:00\u2060–\u206017:00, noc 22:00\u2060–\u206007:00.',
            ),
            (
              'Výhradní noční tarif končí 1. ledna 2028',
              'Tehdy úplně skončí výhradní noční tarif pro bojler nebo akumulační topení i signál, který je zapíná. Do té doby takový bojler zapíná síť: časovač nepotřebuje.',
            ),
            _weetje2,
            (
              'Sušičku pouštějte, když jste doma',
              'Radí to hasiči. Mějte funkční hlásič kouře.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Nejslunečnější měsíc je červenec, ne červen',
              'V červnu jsou dny nejdelší, ale v červenci svítí slunce v průměru nejvíc. Tak to měří belgický meteorologický ústav (KMI) v Uccle.',
            ),
            (
              'Dynamická smlouva: cena za každou čtvrthodinu',
              'S dynamickou smlouvou se cena vaší elektřiny mění každou čtvrthodinu. Ceny na zítřek se znají den předem. Potřebujete k tomu digitální elektroměr.',
            ),
            (
              'Bojler s tepelným čerpadlem: teplá voda ze slunce',
              'Bojler s tepelným čerpadlem spotřebuje mnohem méně elektřiny než běžný elektrický bojler. Nechte ho ohřívat vodu, když panely vyrábějí, kolem poledne.',
            ),
            (
              'Dodávka do sítě se do vaší špičky nepočítá',
              'U kapacitního tarifu se počítá jen elektřina, kterou berete ze sítě. Když vaše panely dodávají do sítě hodně elektřiny, vaše špička tím nestoupne.',
            ),
            (
              'Síťové poplatky 2027: asi 498\u00A0€ ročně',
              'V roce 2027 zaplatí průměrná domácnost ve Flandrech za síťové poplatky za elektřinu asi 498\u00A0€ včetně DPH. To je o 35\u00A0€ víc než v roce 2026.',
            ),
            (
              'Digitální elektroměr pro všechny do července 2029',
              'Nejpozději 1.\u00A0července 2029 musí být ve Flandrech všechny staré elektroměry vyměněny za digitální.',
            ),
            (
              'Stroomvoorspeller ukazuje slunce a vítr u vás',
              'Tento web vlámské vlády každou hodinu odhaduje, kolik elektřiny pochází ze slunce a větru, i podle obcí. Je tam i předpověď na zítřek.',
            ),
            (
              'Tarif Impact: tři ceny denně',
              'S digitálním elektroměrem můžete u dodavatele požádat o tarif Impact. Síť pak stojí nejméně od 01:00 do 07:00 a od 11:00 do 17:00 a nejvíc od 17:00 do 22:00.',
            ),
            (
              'I o víkendu jsou drahé hodiny',
              'Od roku 2026 už víkend u denního a nočního tarifu není celý levný. I v sobotu a v neděli stojí elektřina víc od 07:00 do 11:00 a od 17:00 do 22:00.',
            ),
            (
              'Digitální elektroměr: zdarma, pro všechny do konce 2029',
              'Výměna starého elektroměru za digitální je zdarma. Do 31.\u00A0prosince 2029 by měly být všechny elektroměry ve Valonsku digitální.',
            ),
            (
              'Brusel: chytrý elektroměr na požádání, bez příplatku',
              'Každá bruselská domácnost může požádat Sibelgu o instalaci chytrého elektroměru bez příplatku. Platíte jen za nové připojení nebo další elektroměr.',
            ),
            (
              'Brusel: celý víkend levný tarif',
              'S denním a nočním elektroměrem platíte v Bruselu nízký tarif v noci, celý víkend a o státních svátcích. Vysoký tarif platí jen v pracovní dny přes den.',
            ),
          ],
        Country.de => const [
            (
              'Vlastní spotřeba se vyplatí nejvíc',
              'Nové malé systémy dostanou za každou kWh dodanou do sítě asi 7,7 centu (2026). Elektřina ze sítě stojí v průměru asi 37 centů. Každá kWh, kterou spotřebujete sami, má tedy mnohem větší hodnotu.',
            ),
            (
              'Zákon o solárních špičkách: spotřebovávejte v poledne',
              'Od 25. 2. 2025 smějí nové systémy bez chytrého elektroměru dodávat do sítě nejvýš 60\u00A0% svého špičkového výkonu. S chytrým elektroměrem se při záporných burzovních cenách neplatí nic.',
            ),
            (
              'Balkonová elektrárna: přetoky do sítě nevynesou skoro nic',
              'Balkonové systémy smějí mít střídač až 800 W a panely až 2 000 W. Zaregistrujte je v rejstříku Marktstammdatenregister. Elektřina, která jde do sítě, se skoro nikdy neplatí.',
            ),
            _weetje1,
            (
              'Domácí baterie: nejdřív si to spočítejte',
              'Baterie se nevyplatí v každé domácnosti. Záleží na ceně elektřiny, na výkupní ceně a na tom, kolik elektřiny spotřebujete večer.',
            ),
            (
              'Sušičku pouštějte, jen když je někdo doma',
              'Stiftung Warentest radí nenechávat sušičku běžet bez dozoru, například když nejste doma. Do místnosti, kde stojí, dejte hlásič kouře.',
            ),
            (
              'Nabíječka nebo tepelné čerpadlo: síť může snížit výkon',
              'Provozovatel sítě smí snížit výkon nových nabíječek, tepelných čerpadel a domácích baterií, ale nikdy je úplně nevypne. Síťový poplatek podle denní doby je jen s takovým spotřebičem a platí pro všechnu elektřinu z elektroměru.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Žádné DPH na solární panely a baterii',
              'Na solární panely na domě nebo u něj neplatíte DPH. Platí to i pro střídač, montáž a domácí baterii.',
            ),
            (
              'Nájem nebo byt: můžete žádat o balkonové panely',
              'Pronajímatel musí balkonové panely v zásadě povolit; jiný vzhled sám o sobě není důvod k odmítnutí, rozhodl Spolkový soudní dvůr. V bytě v osobním vlastnictví je musí povolit i ostatní vlastníci, ale rozhodují jak.',
            ),
            (
              'Žádná daň z příjmu ze solární elektřiny',
              'Co vydělají panely do 30\u00A0kWp na rodinném domě, je osvobozeno od daně z příjmu. Platí to i pro výkupní cenu za elektřinu dodanou do sítě.',
            ),
            (
              'Každý dodavatel musí nabízet dynamický tarif',
              'Od roku 2025 musí každý dodavatel elektřiny nabízet dynamický tarif. Potřebujete k němu chytrý elektroměr. Můžete o něj požádat sami; jednorázová platba do 100\u00A0eur se považuje za přiměřenou.',
            ),
            (
              'Burzovní cena se mění každou čtvrthodinu',
              'Od října 2025 má burza s elektřinou cenu pro každou čtvrthodinu. Nabídky na další den musí přijít do 12:00, takže odpoledne jsou ceny na zítřek známé.',
            ),
            (
              '573 hodin se zápornou cenou',
              'V roce 2025 byla burzovní cena elektřiny záporná po 573 hodin, víc než v roce 2024 (457 hodin). S dynamickým tarifem jsou takové hodiny nejlevnější dobou na praní.',
            ),
            (
              'V zimě mnohem méně slunce',
              'V červnu a červenci dopadne v průměru přes 160\u00A0kWh slunečního světla měsíčně na každý metr čtvereční, v prosinci méně než 20\u00A0kWh. Vaše panely v zimě vyrobí mnohem méně.',
            ),
            (
              'Chladné slunečné dny jsou pro panely dobré',
              'Solární panely pracují v chladu účinněji. Jasný, chladný den proto dá poměrně hodně elektřiny.',
            ),
            (
              'Krátké praní elektřinu neušetří',
              'Krátký program šetří čas, ne energii. Teplota je mnohem důležitější než délka. Na běžné prádlo zvolte program Eco.',
            ),
            (
              'Myčka: nádobí předem neoplachujte',
              'Plná myčka v programu Eco spotřebuje méně než mytí v ruce. Nádobí předem neoplachujte, hlavně ne teplou vodou.',
            ),
            (
              '2025: rekordní rok solární elektřiny',
              'V roce 2025 pocházelo 16\u00A0% elektřiny vyrobené v Německu ze solárních panelů: 70,1\u00A0miliardy kWh. Je to nejvíc za celý rok od začátku sčítání v roce 2018.',
            ),
            (
              'Sdílejte solární elektřinu s ostatními',
              'Od 1. června 2026 musí váš provozovatel sítě umožnit sdílet elektřinu z vaší elektrárny s ostatními v jeho síťové oblasti (energy sharing). Zbytek elektřiny dál kupují od dodavatele.',
            ),
          ],
        Country.at => const [
            (
              'Vlastní spotřeba se obvykle vyplatí víc',
              'Mnoho dodavatelů platí za každou kWh dodanou do sítě jen asi 2⁠–⁠6 centů (2026). OeMAG platí tržní cenu, která se stanoví každý měsíc znovu. Elektřina ze sítě stojí mnohem víc.',
            ),
            (
              'Nové elektrárny: provozovatel sítě smí omezit dodávku na 70\u00A0%',
              'U nových nebo rozšířených elektráren smí provozovatel sítě omezit dodávku do sítě na 70\u00A0% výkonu panelů. Domácnost pak dodá jen asi o 2\u00A0% méně za rok. Za slunečného poledne spotřebujte víc sami.',
            ),
            _weetje1,
            (
              'Domácí baterie: nejdřív si to spočítejte',
              'Baterie se často zaplatí až za mnoho let. Některé spolkové země dávají dotaci, například Burgenland. Spočítejte si to podle své vlastní spotřeby.',
            ),
            _weetje3,
            (
              'Léto: levnější síť od 10:00 do 16:00',
              'Od 1. dubna do 30. září je síťový poplatek za kWh každý den od 10:00 do 16:00 o 20\u00A0% nižší (2026). Stejné časové okno bude i v roce 2027. Potřebujete chytrý elektroměr, který měří spotřebu po čtvrthodinách.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Sdílejte solární elektřinu bez spolku',
              'Podle nového zákona o elektřině (ElWG) můžete solární elektřinu sdílet i přes smlouvu peer-to-peer. Spolek už zakládat nemusíte. Cenu si domluvíte sami, klidně i zdarma.',
            ),
            (
              'Energetické společenství: méně poplatků za sdílenou elektřinu',
              'Ve společenství pro obnovitelnou energii (EEG) neplatíte za sdílenou elektřinu daň z elektřiny ani příspěvek na obnovitelné zdroje. V místní nebo regionální zóně je nižší i síťový poplatek.',
            ),
            (
              'Krátká špička při zapnutí se sama nepočítá',
              'U nové ceny za vaši nejvyšší špičku se počítá průměr celé čtvrthodiny. Pár minut vysokého výkonu při zapnutí spotřebiče tu čtvrthodinu samo o sobě nezdraží.',
            ),
            (
              'Od října 2027: levnější síť v zimních nocích',
              'Od 1. října do 31. března bude síťový poplatek každou noc od 23:00 do 05:00 nižší, poprvé v říjnu 2027. Provozovatel sítě musí váš chytrý elektroměr umět odečítat každou čtvrthodinu.',
            ),
            (
              'Čtvrthodinové měření: často si ho zapnete sami',
              'Pro levnější síťový poplatek v létě potřebujete chytrý elektroměr, který měří každou čtvrthodinu. Obvykle si to můžete zapnout sami v zákaznickém portálu.',
            ),
            (
              'Dynamická smlouva se nehodí pro každého',
              'U dynamické smlouvy se cena mění každou hodinu, nebo i každou čtvrthodinu, a ceny se dozvíte až den předem. Pokud elektřinu používáte hlavně brzy ráno a večer, je podle ministerstva pevná cena nejspíš lepší.',
            ),
            (
              'Sociální tarif: 6 centů za kWh energie',
              'Pokud jste osvobozeni od poplatku ORF (ne jako student), platíte za energii jen 6 centů za kWh, nejvýše za 2\u00A0900 kWh ročně. Síť, daně a poplatky se platí navíc.',
            ),
            (
              'Tepelné čerpadlo: až 5\u00A0000\u00A0eur dotace v roce 2027',
              'Když vyměníte topení na olej, plyn, uhlí nebo elektrická akumulační kamna za tepelné čerpadlo, dostanete v roce 2027 až 5\u00A0000\u00A0eur, dokud jsou peníze. Požádejte dřív, než něco objednáte: dřívější práce se nepočítají.',
            ),
            (
              'Slunce se podle regionu hodně liší',
              'V Neusiedl am See svítí slunce v průměru asi 2 100 hodin ročně, v Krimmlu jen asi 1 360 hodin. Kolik solární elektřiny vyrobíte, tedy hodně záleží na tom, kde bydlíte.',
            ),
            (
              'Asi 11 GW solárních panelů',
              'Na konci roku 2025 mělo Rakousko asi 11 GW solárních panelů. Jen v roce 2025 přibylo asi 1,8 GW.',
            ),
            (
              'Víc elektroaut než benzinových a naftových dohromady',
              'V říjnu 2026 bylo v Rakousku registrováno 8 434 nových elektroaut. Už druhý měsíc po sobě jich bylo víc než nových benzinových a naftových aut dohromady.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panely do zásuvky: méně než 800 W',
              'Pod 800 wattů nepotřebujete smlouvu o připojení k síti. Oznamte to provozovateli sítě dva týdny předtím, než systém zapnete.',
            ),
            (
              'Od roku 2027: bude se počítat vaše nejvyšší čtvrthodina',
              'Od roku 2027 účtuje provozovatel sítě i podle vaší nejvyšší čtvrthodiny v měsíci. Kdy to začne, se liší podle oblasti sítě. Nejpozději od 1. července 2028 to platí pro všechny. Velké spotřebiče pouštějte po sobě: špička tak zůstane nízká.',
            ),
          ],
        Country.ch => const [
            (
              'Vlastní spotřeba přinese asi o 15⁠–⁠20 Rp za kWh víc než dodávka do sítě',
              'V roce 2026 stojí elektřina ze sítě asi 27,7 Rp za kWh (medián). Sluneční elektřina dodaná do sítě vynese 6⁠–⁠13 Rp, podle vaší energetické společnosti.',
            ),
            (
              'Vlastní spotřeba se vyplatí nejvíc',
              'Od 1. ledna 2027 stojí elektřina ze sítě asi 26,5 Rp za kWh (medián). Za elektřinu dodanou do sítě dostanete mnohem méně, takže vlastní spotřeba ušetří nejvíc.',
            ),
            (
              "Mnoho provozovatelů sítí: dodávka nejvýš 70\u00A0%",
              "Mnoho provozovatelů sítí (např. CKW a WWZ) dovolí novým elektrárnám a elektrárnám s novým střídačem dodávat do sítě nejvýš 70\u00A0% výkonu panelů. Od 1. ledna 2026 jim zákon dovoluje takto omezit nejvýš 3\u00A0% roční výroby. Za slunečného poledne spotřebujte víc sami.",
            ),
            (
              'Od roku 2027 se výkupní cena může řídit tržní cenou',
              'Od 1. ledna 2027 vám energetická společnost smí platit cenu v okamžiku dodávky. Za slunečných poledních hodin je ta cena často nízká. Malé systémy si ponechají zákonné minimum.',
            ),
            (
              'Zkontrolujte svůj noční a polední tarif',
              'Mnoho energetických společností ruší levný noční tarif. Některé teď místo toho zlevňují poledne. Než pustíte spotřebiče v noci, podívejte se do svého ceníku.',
            ),
            (
              'Panely do zásuvky: až 600 W',
              'Malé solární systémy do zásuvky jsou povolené do 600 wattů. Než je zapnete, oznamte to provozovateli sítě.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Sdílejte solární elektřinu se sousedy: o 40\u00A0% nižší síťový poplatek",
              "Od 1. ledna 2026 můžete se sousedy ve stejné síťové oblasti založit místní energetické společenství (LEG). Za sdílenou solární elektřinu zaplatíte o 40\u00A0% nižší síťový tarif, nebo o 20\u00A0%, pokud musí elektřina přes transformátor.",
            ),
            (
              "Malé elektrárny: nejméně 6 Rp za kWh",
              "Elektrárny pod 30 kW dostávají ze zákona za solární elektřinu dodanou do sítě nejméně 6 Rp za kWh. Je-li tržní cena nižší, provozovatel sítě doplatí rozdíl každé čtvrtletí.",
            ),
            (
              "Strmé panely dostanou bonus",
              "Mají vaše panely sklon aspoň 75 stupňů, třeba na fasádě? Pak k jednorázové podpoře přidá Pronovo bonus: 400 CHF za kW, jsou-li zabudované do fasády, a 200 CHF za kW, jsou-li na ní připevněné.",
            ),
            (
              "Jednorázová podpora od 2 kW",
              "Jednorázovou podporu od Pronovo dostanou jen elektrárny s výkonem aspoň 2 kW na pevném místě. Malý panel do zásuvky na ni nárok nemá.",
            ),
            (
              "2027: energie a síť stojí skoro stejně",
              "V roce 2027 platí běžná domácnost asi 11,35 Rp za kWh za samotnou energii a 10,94 Rp za síť (medián). Cenu ve vaší obci najdete na strompreis.elcom.admin.ch.",
            ),
            (
              "Dynamické síťové tarify jsou teď povolené",
              "Od roku 2026 smí provozovatel sítě účtovat dynamický síťový tarif, který odměňuje odběr v době, kdy je síť klidná. Je-li to jeho standardní tarif, musí nabízet i tarif bez dynamické části.",
            ),
            (
              "Pračka: asi 10\u00A0% vaší elektřiny",
              "Pračka spotřebuje v průměru asi 10\u00A0% elektřiny domácnosti. Zvolte úsporný program na 20\u2060–\u206030 stupňů: trvá déle, ale rychlý program spotřebuje mnohem víc elektřiny a vody.",
            ),
            (
              "Myčka vítězí nad mytím v ruce",
              "Moderní myčka spotřebuje na stejné nádobí poloviční množství vody a o čtvrtinu méně elektřiny než mytí v ruce. Spusťte ji, až když je plná, a nádobí předem neoplachujte.",
            ),
            (
              "Solární elektřina kryje skoro 14\u00A0% spotřeby",
              "V roce 2025 vyrobily solární panely ve Švýcarsku 7948 GWh elektřiny. To je 13,7\u00A0% veškeré elektřiny, kterou země ten rok spotřebovala.",
            ),
            (
              "V dubnu měla solární elektřina hodnotu jen 2,3 Rp",
              "V dubnu 2026 měla solární elektřina na trhu v průměru hodnotu jen 2,3 Rp za kWh (bez DPH). Elektřina ze sítě stojí víc než desetkrát tolik. Vlastní spotřeba se tak na jaře vyplatí ještě víc.",
            ),
            (
              "Podívejte se, kolik slunce má vaše střecha",
              "Na sonnendach.ch ukazuje spolková vláda pro každou střechu, kolik elektřiny a tepla může vyrobit. Existuje i verze pro fasády.",
            ),
            (
              "Auto stojí 23 hodin denně",
              "Podle EnergieSchweiz stojí osobní auto v průměru 23 hodin denně. Často je tedy čas nabít elektromobil, když svítí slunce.",
            ),
          ],
        Country.li => const [
            (
              'Zeptejte se, kolik dostanete za dodávku do sítě',
              'Porovnejte, kolik dostanete za elektřinu dodanou do sítě, s cenou elektřiny. Pokud elektřina ze sítě stojí víc, nejvíc ušetříte vlastní spotřebou.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            (
              'Od roku 2027: počítá se vaše nejvyšší čtvrthodina',
              'Od 1. ledna 2027 platíte u Liechtensteinische Kraftwerke (LKW) také za čtvrthodinu v měsíci, kdy odebíráte nejvíc elektřiny najednou: 2,10 CHF za kW. Od 17:00 do 22:00 stojí každá kWh o 2,10 Rp víc. Zapínejte spotřebiče jeden po druhém.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Přetoky: burzovní cena každé čtvrthodiny',
              'Při tržní výkupní ceně LKW dostanou přetoky burzovní cenu každé čtvrthodiny, ale nikdy méně než nulu. Za slunečných odpolední je cena často nízká: v tu dobu se nejvíc vyplatí spotřebovat elektřinu sami.',
            ),
            (
              '303 hodin s cenou pod nulou',
              'V roce 2025 byla cena na burze s elektřinou 303 hodin pod nulou. S mnoha solárními panely se to stává stále častěji. Nejnižší byla 11. května mezi 13:00 a 14:00.',
            ),
            (
              'Síť je v létě levnější',
              'V roce 2027 stojí síť u LKW od 1. dubna do 30. září 6,70 Rp za kWh. Od října do března je to 8,80 Rp za kWh (bez DPH).',
            ),
            (
              'LKWfree: od roku 2027 cena po čtvrthodinách',
              'Od roku 2027 sleduje dynamický tarif LKWfree burzovní cenu každé čtvrthodiny, plus 1,40 Rp za kWh. Ceny na zítřek vidíte den předem.',
            ),
            (
              'Jiný tarif? Jen k 1. lednu nebo 1. červenci',
              'U LKW můžete změnit tarif jen k 1. lednu nebo 1. červenci. Ohlaste to dva měsíce předem: k 1. červenci tedy nejpozději koncem dubna.',
            ),
            (
              'Solární panely: 650 CHF za kWp od státu',
              'Na stávající střeše dává stát 650 CHF za kWp, tedy 6500 CHF za 10 kWp. Obec většinou přidá až stejnou částku. Zeptejte se na své obci.',
            ),
            (
              'Dotace? Nejdřív příslib, pak začít',
              'S panely nebo tepelným čerpadlem začněte až po příslibu dotace. Když začnete dřív, ztratíte nárok na dotaci.',
            ),
            (
              'Ohřívač vody s tepelným čerpadlem: dotace 750 CHF',
              'Na ohřívač vody s tepelným čerpadlem dává stát 750 CHF. Dotaci dostane jeden ohřívač na byt.',
            ),
            (
              'Každá třetí budova vyrábí solární elektřinu',
              'Na konci roku 2025 bylo v Lichtenštejnsku 3852 solárních elektráren s celkem 87,1 MWp. Asi třetina všech budov tak vyrábí vlastní solární elektřinu.',
            ),
            (
              'Perte na 20 stupňů',
              'Ne příliš špinavé prádlo se na 20 stupňů dobře vypere, říká LKW. Ušetří to až 70\u00A0% energie oproti praní na 60 stupňů.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panely do zásuvky: až 600 W',
              'Malé solární systémy do zásuvky jsou povolené do 600 wattů. Přihlaste svůj systém u LKW. LKW vám zdarma upraví elektroměr.',
            ),
          ],
        Country.lu => const [
            (
              'Dodávat do sítě, nebo spotřebovat sami?',
              'Zjistěte, kolik dostanete za elektřinu dodanou do sítě, a porovnejte to s cenou elektřiny. Pokud elektřina ze sítě stojí víc, vlastní spotřeba se vyplatí nejvíc.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Pevná výkupní cena pro elektrárny od 2027',
              'Pokud vaše elektrárna do 10 kWp začne dodávat do sítě v roce 2027, pevná platba je 0,1293 eura za kWh. Od 10 do 30 kWp je to 0,1215 eura.',
            ),
            (
              'Klimabonus, nebo pevná výkupní cena',
              'Pokud dostanete Klimabonus na nové solární panely, vzdáváte se pevné platby za elektřinu dodanou do sítě. Přebytek ale můžete prodat za tržní cenu.',
            ),
            (
              'Klimabonus rovnou z faktury',
              'Od 1. ledna 2027 lze Klimabonus na nové solární panely, s baterií i bez ní, odečíst rovnou z faktury. Firma vám musí celou částku předat jako slevu.',
            ),
            (
              'Domácí baterie: až 2\u00A0250 eur z Klimabonusu',
              'Na domácí baterii k solárním panelům dostanete Klimabonus. Baterie musí mít aspoň 2 kWh; od 9 kWh dostanete maximum 2\u00A0250 eur.',
            ),
            (
              'Tepelné čerpadlo: vyšší Klimabonus do konce června 2027',
              'Když objednáte tepelné čerpadlo pro stávající bydlení nejpozději 30. června 2027, je Klimabonus vyšší. Faktura pak musí být vystavena nejpozději 31. prosince 2028.',
            ),
            (
              'Váš chytrý elektroměr měří každou čtvrthodinu',
              'Elektroměr Smarty od Creos ukládá vaši spotřebu elektřiny každou čtvrthodinu. Má zásuvku pro samostatný displej nebo systém chytré domácnosti.',
            ),
            (
              'Červenec: šestkrát víc slunce než prosinec',
              'Podle MeteoLux svítí slunce v červenci v průměru asi šestkrát déle než v prosinci. Vaše panely tak v zimě vyrobí mnohem méně elektřiny.',
            ),
            (
              'Slunce je největší zdroj elektřiny',
              'V roce 2025 pocházelo 34\u00A0% elektřiny vyrobené v Lucembursku ze slunce. Slunce tak poprvé předstihlo vítr.',
            ),
            (
              'Starší elektrárna? Přechod na vlastní spotřebu zdarma',
              'Dodává vaše starší elektrárna veškerou elektřinu do sítě? Bez dalších nákladů můžete přejít na vlastní spotřebu. Obraťte se kvůli tomu na svého provozovatele sítě.',
            ),
            (
              'Sušička: zvolte suché k žehlení',
              'Program suché k žehlení spotřebuje méně energie než suché do skříně. Ještě lépe: sušte prádlo venku a předtím ho dobře odstřeďte.',
            ),
            (
              'Sleva na elektřinu i v roce 2027',
              'Vláda se dohodla, že v roce 2027 bude dál platit 4 centy za kWh (s DPH) z vaší ceny elektřiny. Platí to pro domácnosti se spotřebou pod 25\u00A0000 kWh za rok.',
            ),
            (
              'Síťové poplatky: hlídejte si příkon',
              'Od 1. ledna 2025 má každá domácnost referenční výkon. Když odebíráte víc elektřiny najednou, stojí tato část navíc víc za kWh. Pro většinu domácností je rozdíl zatím malý. Pomáhá pouštět spotřebiče po sobě.',
            ),
          ],
        Country.gb => const [
            (
              'Vlastní sluneční elektřina má větší hodnotu než dodávka do sítě',
              'Každá jednotka (kWh), kterou spotřebujete sami, ušetří asi 33p při cenovém stropu na leden⁠–⁠březen 2027. Většina výkupních tarifů platí 3p až 15p za jednotku.',
            ),
            (
              'Zjistěte, kolik platí váš výkupní tarif',
              'Velcí dodavatelé vám musí za každou jednotku dodanou do sítě platit víc než 0p. Někteří platí jen asi 3p; tarify pro jejich vlastní zákazníky často platí 12p až 15p. Výkupce nemusí být váš dodavatel elektřiny.',
            ),
            (
              'Starý Feed-in Tariff? Počítá se každá spotřebovaná jednotka',
              'Se starým Feed-in Tariff a bez elektroměru na dodávku se vaše dodávka do sítě obvykle počítá jako polovina toho, co panely vyrobí. Vyšší spotřeba doma tu platbu nesnižuje.',
            ),
            (
              'Panely do zásuvky jsou povolené od 27. srpna 2026',
              'V Anglii, Skotsku a Walesu smíte na jednu domácnost používat jednu schválenou sadu do zásuvky do 800 W. Kupte si kompletní sadu. V Severním Irsku to zatím povolené není.',
            ),
            (
              'Bez DPH na elektřinu do 31. března 2027',
              'Od 1. října 2026 do 31. března 2027 se na elektřinu pro domácnosti neplatí DPH. Solární panely a baterie, které namontuje instalační firma, mají do té doby také 0\u00A0% DPH.',
            ),
            (
              'Severní Irsko: vlastní spotřeba se vyplatí nejvíc',
              'Power NI účtuje od července 2026 asi 34p za jednotku včetně DPH. Za dodávku do sítě platí 11,88p za jednotku od 1. října 2026 do 30. září 2027, vyplaceno jednou ročně.',
            ),
            (
              'Elektromobil: nabíječka může začít později',
              'Nové domácí nabíječky se ve výchozím nastavení vyhýbají nejvytíženějším hodinám v pracovní dny. To můžete změnit. Mohou také začít až o půl hodiny později, než je nastaveno. Nabíjení tedy může začít po zobrazeném čase.',
            ),
            (
              'Sušičku pouštějte, jen když je někdo doma',
              'Hasiči v Cornwallu radí nenechávat pračku ani sušičku běžet přes noc nebo bez dozoru. Londýnští hasiči radí čistit filtr sušičky po každém sušení.',
            ),
            (
              'Sušička s tepelným čerpadlem? Zkontrolujte svolávací akci',
              'Londýnští hasiči žádají, abyste přestali používat některé sušičky s tepelným čerpadlem značek Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona a Montpellier. Zkontrolujte, zda mezi nimi není i ta vaše, a pokud ano, nechte ji opravit.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: levné hodiny bývají v noci',
              'S Economy 7 máte každou noc sedm levnějších hodin, obvykle od 00:00 do 07:00. Přesné hodiny závisí na dodavateli a elektroměru. Podívejte se na vyúčtování.',
            ),
            (
              'Elektřina je nejdražší brzy večer',
              'Na velkoobchodním trhu je elektřina obvykle nejdražší ve večerní špičce a nejlevnější v noci. Ofgem uvádí jako večerní špičku 16:00 až 19:00.',
            ),
            (
              'Odměna za menší odběr ve špičce',
              'Ve službě Demand Flexibility Service od NESO, která řídí elektrizační soustavu, vás dodavatel může odměnit, když ve špičce spotřebujete méně elektřiny. Potřebujete chytrý elektroměr. Vynechání nic nestojí.',
            ),
            (
              'Jak čistá je vaše elektřina? Dny dopředu',
              'NESO předpovídá pro každý region Velké Británie, jak čistá je elektřina, víc než čtyři dny dopředu, na carbonintensity.org.uk. Spouštějte spotřebiče, když je elektřina nejčistší.',
            ),
            (
              'Odložený start: nejvýš o den dopředu',
              'Podle zákona nejde odložený start nové pračky, pračky se sušičkou nebo myčky nastavit víc než o den dopředu. Nastavte ho tedy nejdřív den před slunečnými hodinami.',
            ),
            (
              'Panely do zásuvky v Anglii: ne na dřevo',
              'Bez stavebního povolení se sada panelů do zásuvky v Anglii nesmí upevnit na dřevěnou zeď, balkon, plot ani bránu ani na dřevěný obklad. Vyberte místo, které není ze dřeva.',
            ),
            (
              'Žádná daň z příjmu z prodané solární elektřiny',
              'Z elektřiny, kterou prodáte z panelů u svého domu, neplatíte daň z příjmu. Podmínka: neplánujete vyrábět o moc víc elektřiny, než váš domov spotřebuje.',
            ),
            (
              'Shetlandy: květen je slunečnější než červen',
              'V Lerwicku na Shetlandech svítí slunce v květnu v průměru asi 192 hodin, víc než v červnu (148 hodin). V prosinci je to jen asi 21 hodin.',
            ),
            (
              'Severní Irsko: Economy 7 se posouvá s časem',
              'U Power NI je sedm levných hodin v zimním čase od 01:00 do 08:00 a v letním čase od 02:00 do 09:00. Posunou se, když se mění čas.',
            ),
            (
              'Severní Irsko: květen je nejslunečnější měsíc',
              'V Severním Irsku svítí slunce nejvíc v květnu a nejméně v prosinci. Červenec a srpen mají často méně slunce, než byste čekali, kvůli více mrakům a západnímu větru.',
            ),
          ],
        Country.fr => const [
            (
              'Vlastní sluneční elektřina má hodnotu asi 0,19 € za kWh',
              'Elektřina ze sítě stojí asi 0,20 € za kWh (tarif Bleu Base od 1. srpna 2026). Nové systémy (od 5. června 2026) dostanou za každou kWh dodanou do sítě jen 0,011 €.',
            ),
            (
              'Žádný solární bonus pro nové systémy',
              'Od 5. června 2026 už nové systémy nedostávají „prime à l’autoconsommation“ a výkupní cena klesla na 0,011 € za kWh. Starší smlouvy si svou sazbu ponechají 20 let.',
            ),
            (
              'Levné hodiny se přesouvají na odpoledne',
              'Enedis přesouvá část „heures creuses“ na odpoledne, podle ročního období. Zkontrolujte vyúčtování: vaše hodiny se možná změnily.',
            ),
            (
              'Solární sada do zásuvky: nejdřív to oznamte Enedis',
              'Sadu plug-and-play musíte oznámit společnosti Enedis pomocí bezplatné smlouvy CACSI. Elektřina, kterou pošle do sítě, se neplatí. Proto pouštějte spotřebiče, když sada vyrábí.',
            ),
            (
              'Tempo: sluneční elektřinu si šetřete na červené dny',
              'S tarifem Tempo stojí elektřina ve špičce v 22 červených dnech víc než 0,70 € za kWh. V červený den pouštějte spotřebiče na sluneční elektřinu, nebo počkejte na modrý den.',
            ),
            (
              'Sušičku pouštějte, jen když jste doma',
              'Hasič radí nepouštět sušičku, když nejste doma nebo spíte. Po každém použití vyčistěte filtr na žmolky. Každý domov potřebuje hlásič kouře.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Panely na střechu? Nejdřív na obec',
              'Na solární panely na střeše nejdřív podáte „déclaration préalable“ na mairie. Když je spis úplný, má obec 1 měsíc na odpověď. Bez odpovědi v termínu to obvykle znamená ano.',
            ),
            (
              'DPH 5,5\u00A0% na malé solární systémy',
              'Panely do 9 kW na obytném domě mají DPH 5,5\u00A0% místo 20\u00A0%. Montážník musí mít certifikaci a elektřina se musí spotřebovat na místě. Domácí baterie se do toho nepočítá.',
            ),
            (
              'Do 3 kWp: žádná daň z prodané elektřiny',
              'Peníze za elektřinu ze systému do 3 kWp jsou osvobozeny od daně z příjmu i sociálních odvodů. Platí to pro prodej všeho i jen přebytku, pokud systém neslouží k podnikání.',
            ),
            (
              'Tempo: zítřejší barva v 10:30',
              'RTE každý den v 10:30 zveřejní barvu Tempo na další den. Včas tak víte, jestli pračku pustit radši dnes, nebo zítra.',
            ),
            (
              '24. a 31. prosinec nikdy nejsou červené',
              'Od 1. listopadu 2026 už 24. a 31. prosinec nemohou být červené dny Tempo. Pořád mohou být modré nebo bílé.',
            ),
            (
              'V noci vždy aspoň 5 levných hodin',
              'I s levnými hodinami odpoledne vám v noci zůstane aspoň 5 levných hodin za sebou, mezi 23:00 a 07:00.',
            ),
            (
              'Bojler na časovači? Přenastavte ho sami',
              'Bojler připojený k elektroměru se novým levným hodinám přizpůsobí sám. Pokud máte ruční časovač, nezapomeňte ho přenastavit, až se vaše hodiny změní.',
            ),
            (
              'Regulovaná cena se mění v únoru a srpnu',
              'Tarif Bleu se mění dvakrát ročně, v únoru a v srpnu. Zkontrolujte pak, jestli přesouvání spotřeby pořád ušetří stejně.',
            ),
            (
              'V poledne stojí elektřina někdy méně než nic',
              'V roce 2025 byla velkoobchodní cena záporná 513 hodin, hlavně kolem poledne od dubna do srpna. S pevnou cenou to na účtu neuvidíte.',
            ),
            (
              'Jih má skoro dvakrát víc slunce',
              'Brest a Rouen mají asi 1 500 hodin slunce ročně, Marseille asi 2 800. Čím jižněji bydlíte, tím víc elektřiny vaše panely vyrobí.',
            ),
            (
              'EcoWatt: předpověď počasí pro elektřinu',
              'EcoWatt od RTE a ADEME ukazuje, jak vytížená je síť. Zelená: bez výstrahy. Oranžová: síť je napjatá. Červená: velmi napjatá a bez nižší spotřeby přijdou výpadky.',
            ),
            (
              'Domácí baterie: ve Francii se vyplatí zřídka',
              'Podle photovoltaique.info se baterie na vlastní solární elektřinu ve Francii vyplatí zřídka, protože je drahá. Raději pouštějte spotřebiče, když svítí slunce.',
            ),
          ],
        Country.dk => const [
            (
              'Vlastní spotřeba sluneční elektřiny se pořád vyplatí víc než prodej',
              'Přebytek se platí hodinovou tržní cenou, na jaře kolem poledne často jen asi 20 øre za kWh. Nákup elektřiny stojí mnohem víc, protože se k tomu přidávají síťové poplatky a DPH.',
            ),
            (
              'V zimě se vyhněte času 17:00⁠–⁠21:00',
              'Od 1. října do 31. března účtuje většina provozovatelů sítí nejvyšší tarif od 17:00 do 21:00. V zimě 2026\u2060–\u206027 je to u společnosti Radius asi 100 øre za kWh, oproti asi 11 øre v noci.',
            ),
            (
              'Daň z elektřiny je v letech 2026 a 2027 skoro nulová',
              'Elafgift je od 1. ledna 2026 do 31. prosince 2027 asi 1 øre za kWh. Předtím to bylo asi 90 øre. Elektřina je levnější, takže přesun spotřeby na slunce ušetří o něco méně.',
            ),
            (
              'Balkonové panely: ne do běžné zásuvky',
              'V Dánsku se solární panely nesmějí připojovat přes běžnou zástrčku a zásuvku. Balkonové panely jsou povolené, jen když je autorizovaný elektrikář připojí jako běžný systém.',
            ),
            (
              'Sušička: hlásič kouře a čistý filtr',
              'Podle Bolius může funkční hlásič kouře při požáru zachránit život: pravidelně ho zkoušejte. Filtr na žmolky v sušičce vyčistěte po každém sušení.',
            ),
            (
              'Distribuční tarif se během dne mění',
              'Podle Forbrugerrådet Tænk se distribuční tarif během dne mění, s pevnou i proměnnou cenou. V zimě bývá nejvyšší od 17:00 do 21:00. Co můžete, přesuňte do nejlevnějších hodin.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Nevypínejte mrazák v drahých hodinách',
              'Dánská energetická agentura říká: nevypínejte mrazák, abyste ušetřili pár korun. Jídlo vydrží kratší dobu a mrazák pak spotřebuje víc elektřiny, aby se znovu zchladil.',
            ),
            (
              'Dlouhý eko program spotřebuje méně',
              'Krátký program myčky často spotřebuje víc energie než dlouhý eko program, říká Sparenergi. Zvolte eko a nechte ho v klidu běžet, když svítí slunce.',
            ),
            (
              'Odložený start nestojí skoro nic',
              'Pračka, která čeká na čas startu, spotřebuje jen pár wattů, říká Sparenergi. Pozdější start se vyplatí i s pevnou cenou za kWh: přenos elektřiny je v noci levnější.',
            ),
            (
              'Nejvíc slunce u Kattegatu a na Bornholmu',
              'V Dánsku svítí slunce v průměru asi 1669 hodin ročně (1991–2020). Nejvíc slunce má oblast Kattegatu a Bornholm, nejméně střed Jutska.',
            ),
            (
              'V červnu pětkrát víc slunce než v prosinci',
              'Obvykle svítí slunce v červnu asi 227 hodin a v prosinci jen asi 43 hodin (DMI, 1991–2020). V zimě tedy panely vyrobí mnohem méně elektřiny.',
            ),
            (
              'Panely fungují i bez viditelného slunce',
              'Dánsko není zemí s nejvíce hodinami slunce. Přesto tam solární energie funguje dobře, říká Energistyrelsen: slunce nemusí být vidět, aby panely vyráběly elektřinu.',
            ),
            (
              'První mořská větrná farma na světě',
              'První mořská větrná farma na světě je dánská: Vindeby u Lollandu z roku 1991. Dnes pochází přes 40\u00A0% dánské elektřiny z větrných elektráren.',
            ),
            (
              'Asi 175\u00A0tisíc solárních elektráren',
              'K 30. září 2026 bylo v Dánsku k síti připojeno 175\u00A0455 solárních elektráren, celkem asi 5468\u00A0MW.',
            ),
            (
              'Každé čtvrté auto jezdí na elektřinu',
              'Na konci října 2026 jezdilo v Dánsku 741\u00A0200 elektromobilů: 24,9\u00A0% všech osobních aut. Téměř 9 z 10 patří domácnostem.',
            ),
            (
              'Auto ze zásuvky: nejvýš 6\u00A0A',
              'Běžná dánská zásuvka vydrží dlouhodobě jen 6\u00A0A, říká Sikkerhedsstyrelsen. Lepší: nabíjecí okruh s vlastním proudovým chráničem od autorizovaného elektrikáře (Bolius).',
            ),
            (
              'Odpočet za montáž panelů nebo tepelného čerpadla',
              'Práce na solárních panelech (i s baterií) nebo tepelném čerpadle se počítá do håndværkerfradrag: až 9200\u00A0kr. na osobu v roce 2027 (9000\u00A0kr. v roce 2026). Materiál se nepočítá a neplaťte hotově.',
            ),
            (
              'Prodej solární elektřiny: bez daně do 7000\u00A0kr.',
              'Elektřina, kterou spotřebujete sami, je osvobozena od daně. Když prodáte za víc než 7000\u00A0kr. ročně, obvykle se 60\u00A0% částky nad touto hranicí počítá jako příjem (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Vlastní sluneční elektřina se často vyplatí nejvíc',
              'Zjistěte, kolik dostanete za elektřinu dodanou do sítě a kolik platíte za elektřinu ze sítě. Stojí nákup víc? Pak spotřebovávejte vlastní elektřinu, když svítí slunce.',
            ),
            (
              'Pravidla se v každé zemi liší',
              'Saldování, výkupní ceny, panely do zásuvky a síťové tarify se liší podle země a někdy i podle regionu. Zeptejte se provozovatele sítě nebo dodavatele energie, co platí pro vás.',
            ),
            (
              'Panely do zásuvky: nejdřív si ověřte pravidla',
              'V některých zemích smíte malé panely zapojit do zásuvky. Jinde je smí připojit jen elektrikář.',
            ),
            (
              'Sušička: jen když jste doma',
              'Sušičku pouštějte jen tehdy, když jste doma a vzhůru. Po každém použití vyčistěte filtr na žmolky. Mějte funkční hlásič kouře.',
            ),
            (
              'Předpověď tu může být méně přesná',
              'Tady předpověď pochází z meteorologického modelu, ne z měření poblíž. Mrak může přijít dřív nebo později, než ukazuje model. Dívejte se i sami na oblohu.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Jižní polokoule: léto kolem prosince',
              'Bydlíte jižně od rovníku? Tam je léto kolem prosince a zima kolem června. Nejslunečnější měsíce tam připadají na přelom roku.',
            ),
            (
              'V lednu je Země nejblíž slunci',
              'Přesto je na severu tehdy zima. Roční období způsobuje sklon Země, ne její vzdálenost od slunce.',
            ),
            (
              'Pravé poledne se během roku posouvá',
              'Okamžik, kdy je slunce nejvýš, se nazývá pravé poledne. Během roku se posouvá, takže nepřipadá každý den na stejný čas na hodinách.',
            ),
            (
              'Solární panely mají rády chlad',
              'Solární články obvykle fungují nejlépe při nízkých teplotách. Slunečný a chladný den je tedy pro vaše panely dobrý.',
            ),
            (
              'Praní: většina energie ohřívá vodu',
              'Asi 90\u00A0% energie pračky jde na ohřev vody. Praní při nižší teplotě spotřebuje mnohem méně elektřiny.',
            ),
            (
              'Myčka: plná a bez předmývání',
              'Myčka spotřebuje zhruba stejně elektřiny a vody, ať je poloprázdná, nebo plná. Oplachování předem přidává vodu i energii: stačí seškrábnout zbytky.',
            ),
            (
              'Sušička s tepelným čerpadlem: mnohem méně elektřiny',
              'Sušička s tepelným čerpadlem spotřebuje asi o 70\u00A0% méně energie než běžná sušička.',
            ),
            (
              'První použitelný solární článek je z roku 1954',
              'Výzkumníci z Bell Telephone v USA vyrobili v roce 1954 první solární článek, který byl opravdu použitelný. Vaše panely na něj navazují.',
            ),
            (
              'V roce 2025 slunce předběhlo vítr',
              'V roce 2025 vyrobily solární panely ve světě poprvé víc elektřiny než větrné elektrárny: 2\u00A0778 TWh, o 30\u00A0% víc než v roce 2024.',
            ),
            (
              'Skoro všude 3 až 5 kWh denně',
              '93\u00A0% lidí žije v zemi, kde 1 kWp panelů dává v průměru 3 až 5 kWh denně. Ve slunečných zemích se výnos během roku často mění jen málo.',
            ),
            (
              'Španělsko: celý víkend je nízký tarif',
              'Ve španělském tarifu 2.0TD platí v sobotu, v neděli a o státních svátcích s pevným datem celý den nízký tarif. Ve všední dny je elektřina nejdražší od 10:00 do 14:00 a od 18:00 do 22:00 (Ceuta a Melilla: o hodinu později).',
            ),
            (
              'Ontario: velmi levná elektřina v noci',
              'S tarifem Ultra-Low Overnight v Ontariu (Kanada) stojí elektřina každou noc od 23:00 do 07:00 3,7 centu za kWh. Ve všední dny od 16:00 do 21:00 stojí 37,7 centu. Ceny v kanadských centech, stanovené OEB od 1. listopadu 2026.',
            ),
            (
              'USA: daňová úleva na solární panely skončila',
              'V USA se federální daňová úleva 30\u00A0% nevztahuje na solární panely ani domácí baterie uvedené do provozu po 31. prosinci 2025.',
            ),
            (
              'Úplné zatmění slunce 2. srpna 2027',
              '2. srpna 2027 bude slunce úplně zakryté až 6 minut a 23 sekund, mimo jiné v Maroku, Španělsku, Egyptě a Saúdské Arábii. Vaše panely pak chvíli vyrobí mnohem méně.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'Nechodí oznámení?';
  @override
  String get hulpIntro =>
      'Android omezuje aplikace, které jste delší dobu neotevřeli. '
      'Takhle vám budou oznámení chodit dál:';
  @override
  String get hulpAlleTelefoons => 'Všechny telefony';
  @override
  List<String> get hulpAlleStappen => const [
        'Občas SunMoment otevřete – pro Android tak aplikace zůstane „aktivní“.',
        'Nastavení → Aplikace → SunMoment → Baterie → zvolte „Neomezeno“, nebo vypněte „Pozastavit aktivitu při nepoužívání“.',
        'Zkontrolujte, že jsou oznámení zapnutá: Nastavení → Aplikace → SunMoment → Oznámení.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Nastavení → Baterie → Limity používání na pozadí → odeberte SunMoment z „Uspané aplikace“ a „Hluboce uspané aplikace“.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Nastavení → Aplikace → SunMoment → Spořič baterie → „Bez omezení“.',
        'Zapněte pro SunMoment „Automatické spuštění“.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Nastavení → Baterie → Pokročilé → vypněte optimalizaci pro SunMoment.',
        'Zapněte pro SunMoment „Automatické spuštění“.',
      ];
  @override
  String get hulpSlot =>
      'Pořád žádné oznámení? Pak aplikaci otevřete sami: vždy uvidíte nejnovější plán.';
  @override
  String get grpPlaats => 'Místo';
  @override
  String get grpDak => "Panely a baterie";
  @override
  String get grpApparaten => 'Spotřebiče';
  @override
  String get grpHulp => 'Pomoc a informace';
  @override
  String get gekochtKort => 'Koupeno';
  @override
  String get gratisHierKort => 'Zdarma na tomto telefonu';
  @override
  String get gratisHier =>
      'Google Play tuto aplikaci na vašem telefonu prodávat nemůže, proto je tu vše zdarma.';
  @override
  String get geenApparatenKort => 'Zatím žádné spotřebiče';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Vypnuto'
          : [
              if (ochtend != null) 'ráno $ochtend',
              if (avond != null) 'večer $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'teď';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'slunečno',
        DayVerdict.wisselend => 'polojasno',
        DayVerdict.weinigZon => 'málo slunce',
      };
  @override
  String get programmaDuurVraag =>
      'Jak dlouho trvá program, který obvykle volíte? (ukazuje displej)';
  @override
  String get programmaDuurEco =>
      'Program eco často trvá 3 až 4\u00A0hodiny.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Dnes' : 'Zítra'} už není slunečné okno pro: $names.';
  @override
  String get timerStapVraag =>
      "Po jakých krocích jde váš časovač?";
  @override
  String timerStapHint(String uur) =>
      "Nejdřív po půlhodinách a pak po celých hodinách? Zvolte „$uur“.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Nad $grens jde časovač tohoto spotřebiče po celých hodinách. U kroků zvolte „$uur“.";
  @override
  String timerMerkStapVan(String uren) =>
      "Krok časovače tohoto spotřebiče je $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Maximum se liší podle modelu.";
  @override
  String get timerLetOpKop =>
      "Dělá spotřebič něco jiného?";
  @override
  String get timerLetOpStart =>
      "Neodpočítává? Zkontrolujte, zda jsou dvířka dobře zavřená a zda jste stiskli start.";
  @override
  String get timerLetOpMeteen =>
      "Spustí se hned? Zvolená doba je kratší než program. Zvolte delší.";
  @override
  String get timerLetOpUit =>
      "Vypnuli jste ho, nebo vypadl proud? Nastavení časovače se často ztratí. Nastavte ho znovu.";
  @override
  String get timerLetOpSlot =>
      "Tlačítka nereagují? Možná je zapnutý dětský zámek. Často se vypne, když pár sekund podržíte tlačítko se zámkem.";
  @override
  String get timerLetOpWasmiddel =>
      "Má prádlo dlouho čekat? Lepší je prášek než tekutý prací prostředek.";
  @override
  String get accuVeilig =>
      "Baterii kola, koloběžky nebo skútru nabíjejte, jen když jste doma a vzhůru. Až bude plná, odpojte ji ze zásuvky.";
  @override
  String get voorbeeldAirco =>
      "Mobilní klimatizace";
  @override
  String get voorbeeldBroodbakmachine =>
      "Domácí pekárna";
  @override
  String get voorbeeldStep =>
      "E-koloběžka";
  @override
  String get voorbeeldScooter =>
      "Elektrický skútr";
  @override
  String get voorbeeldSlowcooker =>
      "Pomalý hrnec";
  @override
  String get voorbeeldWasDroog =>
      "Pračka se sušičkou";
  @override
  String get timerMerkStopUit =>
      "Chcete zrušit? Vypněte spotřebič.";
  @override
  String get timerMerkStopNul =>
      "Chcete zrušit? Tiskněte tlačítko časovače, dokud čas nezmizí.";
  @override
  String get timerMerkStopPauze =>
      "Chcete zrušit? Stiskněte nejprve start/pauza a pak nastavte čas na nulu.";
  @override
  String get timerMerkStopStart =>
      "Chcete zrušit? Podržte tlačítko start několik sekund.";
  @override
  String get timerMerkStopTimer =>
      "Chcete zrušit? Podržte tlačítko časovače několik sekund.";
  @override
  String get timerMerkStopProgramma =>
      "Chcete zrušit? Zvolte jiný program.";
  @override
  String get timerMerkStopMeteen =>
      "Když pak tlačítko časovače stisknete ještě jednou, program začne hned.";
  @override
  String get timerMerkStroomWeg =>
      "Vypadl proud, nebo byla vytažená zástrčka? Nastavení časovače je pryč. Nastavte ho znovu.";
  @override
  String get timerMerkStroomKlok =>
      "Vypadl proud? Nastavte znovu hodiny i časovač.";
  @override
  String get timerMerkStroomBlijft =>
      "Hodiny jdou dál i při výpadku proudu.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Nedávejte mezi zásuvku a tento spotřebič spínací hodiny ani jiný vypínač. Návod to zakazuje.";
  @override
  String get timerMerkTeKort =>
      "Je čas kratší než program? Pak spotřebič začne hned.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: s krokem časovače $stap se nevejde do slunečných hodin. Zapnout ručně to jde v $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Na hodinách zvolíte jen čas začátku. Převezměte ho z aplikace.";
  @override
  String get timerMerkVensterUren =>
      "Na hodinách zvolíte čas začátku a pak počet hodin. Spočítejte hodiny od začátku do konce v aplikaci.";
  @override
  String get timerMerkStopKnop =>
      "Chcete zrušit? Stiskněte tlačítko časovače ještě jednou.";
  @override
  String get timerMerkSlotOpen =>
      "Je nabíječka zamčená? Pak nabíjení nezačne. Nejdřív ji odemkněte.";
  @override
  String get timerMerkLaadklep =>
      "Připojte kabel a zamkněte auto. Pak do minuty stiskněte tlačítko v nabíjecí klapce. Teprve pak auto čeká.";
  @override
  String get timerMerkVenster =>
      "Na hodinách zvolíte čas začátku a konce. Převezměte je z aplikace.";
  @override
  String get timerLetOpSchakelklok =>
      "Nepřipojujte pračku, sušičku ani myčku ke spínacím hodinám ani k chytré zásuvce. Mnoho výrobců to zakazuje. Použijte časovač přímo na spotřebiči.";
  @override
  String timerMerkFout(String modellen) =>
      "Máte $modellen, vyrobenou od srpna do listopadu 2024? Kvůli závadě může začít hned. Výrobce ji opraví zdarma.";
  @override
  String get timerMerkStap10 =>
      "Tento spotřebič se nastavuje po deseti minutách.";
  @override
  String get timerMerkEenSchema =>
      "Má plán i vaše nabíječka? Zapněte jen jeden, jinak se auto možná nenabije.";
  @override
  String get apparaatRijstkoker =>
      "Rýžovar";
  @override
  String get apparaatAirco =>
      "Klimatizace";
  @override
  String get timerMerkAlle =>
      "Vše";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0h';
    return h == 0 ? '½\u00A0h' : '$h½\u00A0h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Zkušební doba: ${_zbyva(days)}'
      : 'Vaše zkušební doba brzy skončí';
  @override
  String get ongedaanMaken => 'Vrátit';
  @override
  String get apparatenKiezen => 'Vybrat spotřebiče';
  @override
  String get kiesMinstensEen => 'Vyberte aspoň jeden spotřebič.';
  @override
  String get apparaatWeg => 'Spotřebič odebrán.';
  @override
  String get naamNodig => 'Nejdřív vyplňte název';
  @override
  String get prijzenWissen => 'Vymazat ceny';
  @override
  String get ogBatterijPerDag => 'Baterie po dnech';
  @override
  String get nachtMagWel => 'V noci to nevadí';
  @override
  String get faqNietGevonden => 'Žádná otázka nenalezena.';
  @override
  String get faqZoeken => 'Hledat v otázkách';
  @override
  String get accuInvullen => 'Vyplnit domácí baterii';
  @override
  String get feedbackEerstBericht => 'Nejdřív napište zprávu';
  @override
  String get widgetHandmatig =>
      'Nefunguje to? Podržte prst na ploše a zvolte Widgety → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Ne dřív než $tijd: večerní oznámení je o zítřku.';
  @override
  String get huisNietBijgewerkt => 'Zatím neaktualizováno. Zkuste to později.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Žádné připojení k internetu. Domácnost se aktualizuje, jakmile bude opět připojení.';
  @override
  String get aiSyncHalf =>
      'To, co udělali ostatní z domácnosti, už dorazilo. To, co udělal tento telefon, se odešle příště.';
  @override
  String get aiWachttijdVoorbij =>
      'Čekací doba uplynula. Zkuste to teď znovu.';
  @override
  String get aiNieuweCodeLater =>
      'Ostatní telefony se to dozvědí, jakmile bude opět připojení.';
  @override
  String get huisNuBijwerken => 'Aktualizovat teď';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatická záloha';
  @override
  String get backupUitleg =>
      "Aplikace sama uloží kopii vašich dat do složky, kterou si vyberete, například Dokumenty nebo SD karta. Stane se to, když aplikaci otevřete: jednou týdně a po změně nejvýš jednou denně. Zůstanou 2 nejnovější kopie. Než otevřete soubor, aplikace tam uloží také kopii. Ta zůstane, dokud ji sami nesmažete. Nepotřebujete účet a aplikace nám nic neposílá. Je složka jen v tomto telefonu? Pak o kopii přijdete, když telefon ztratíte nebo se rozbije. Vyberte proto raději SD kartu, nebo soubory občas uložte i jinam.";
  @override
  String backupMap(String map) => 'Složka: $map';
  @override
  String backupLaatste(String datum) => 'Poslední záloha: $datum';
  @override
  String get backupNogGeen =>
      'Zatím žádná záloha.';
  @override
  String get backupNu =>
      'Zálohovat teď';
  @override
  String get backupAndereMap =>
      'Vybrat jinou složku';
  @override
  String get backupGeenToegang =>
      'Aplikace se už ke složce nedostane. Vyberte složku znovu.';
  @override
  String get backupMislukt =>
      'Poslední záloha se nepovedla. Aplikace to zkusí později znovu.';
  @override
  String get backupNietNodig =>
      "Teď se nová záloha nevytvořila. Poslední záloha je stále ve vaší složce.";
  @override
  String get backupNuNiet =>
      "Teď nebyla vytvořena žádná záloha. Zkuste to znovu později.";
  @override
  String get backupTerugzetten =>
      'Obnovit? Klepněte na „$verhuisOpenen“ a vyberte nejnovější soubor v té složce.';
  @override
  String get backupIphone =>
      'Na iPhonu nebo iPadu jsou vaše data v záloze samotného zařízení (iCloud nebo počítač), pokud ji máte zapnutou.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Dnes je přece jen někdo doma"
      : "Zítra je přece jen někdo doma";
  @override
  String nogEenWas(String van, String tot) =>
      "Máte ještě jedno praní? Zapněte ho mezi $van a $tot, i to poběží většinou ze slunce.";
  @override
  String nogTeKomen(String kwh) => "Dnes ještě přijde: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Také dobře: zapnout v $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Lepší překlad? Dejte nám vědět';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "kWh, kterou spotřebujete sami, má hodnotu asi o $bedrag vyšší než kWh, kterou dodáte do sítě.";
  @override
  String get regelWaardeSchatting =>
      "Je to opatrný odhad. Spočítali jsme ho sami podle zdroje níže.";
  @override
  String regelTotEnMet(String datum) =>
      "Platí do $datum včetně";
  @override
  String get regelAlleenOnderzoek =>
      "Oficiální zdroj jsme nenašli. Vychází to z našeho vlastního průzkumu.";
  @override
  String get regelSalderenUitleg =>
      "Elektřinu, kterou dodáte do sítě, můžete odečíst od elektřiny, kterou ze sítě odeberete.";
  @override
  String get regelIedereenSaldeert =>
      "Zde mají saldování všichni se solárními panely.";
  @override
  String get regelPiekKwartier =>
      "Část poplatku za síť závisí na čtvrthodině s nejvyšší spotřebou v měsíci. Mnoho velkých spotřebičů najednou ho zvyšuje.";
  @override
  String get regelPiekVermogen =>
      "Odebíráte najednou víc než váš referenční výkon? Pak ta část navíc stojí víc za kWh. Pro většinu domácností to zatím znamená jen malý rozdíl.";
  @override
  String regelStekkerTot(int watts) =>
      "Sada solárních panelů do zásuvky smí dodávat celkem nejvýše $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Jen pro ty, kdo ještě mají starý režim: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Konec saldování";
  @override
  String get regelFeitSalderen =>
      "Saldování už neexistuje. Platíte daň z energie a DPH ze vší elektřiny, kterou odeberete ze sítě. Elektřina dodaná do sítě ji už nesnižuje.";
  @override
  String get regelFeitMinimumTitel =>
      "Nejnižší platba za dodanou elektřinu";
  @override
  String get regelFeitMinimum =>
      "Máte jednoho dodavatele pro odběr i dodávku do sítě a běžnou domácí přípojku? Pak za dodanou elektřinu dostanete aspoň polovinu ceny, kterou jste si za elektřinu sjednali (bez energetické daně a DPH). Toto pravidlo platí v letech 2027, 2028 a 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Poplatek za přetoky";
  @override
  String get regelFeitKosten =>
      "Účtuje si váš dodavatel poplatky za elektřinu, kterou dodáte do sítě? Od roku 2027 jsou na faktuře uvedeny za kWh. Jak je dodavatel počítá, najdete ve smlouvě.";
  @override
  String get regelFeitBatterijTitel =>
      "Dvojí daň z energie u domácí baterie";
  @override
  String get regelFeitBatterij =>
      "Máte domácí baterii? Od roku 2027 může váš dodavatel zabránit tomu, abyste platili daň z energie dvakrát za elektřinu, kterou uložíte a pak dodáte zpět do sítě. Nemusí to dělat. Zeptejte se svého dodavatele.";
  @override
  String get regelFeitTijdTitel =>
      "Tarif s cenou podle hodiny";
  @override
  String get regelFeitTijd =>
      "Velcí dodavatelé vám musí nabídnout tarif, jehož cena se mění podle denní doby, pokud máte chytrý elektroměr. Zeptejte se na něj svého dodavatele.";
  @override
  String get regelFeitOverschotTitel =>
      "Přetoky zúčtované každý měsíc";
  @override
  String get regelFeitOverschot =>
      "Při zjednodušené kompenzaci se elektřina dodaná do sítě zúčtuje každý měsíc a nikdy nemá vyšší hodnotu než elektřina odebraná ze sítě v tom měsíci. Co zbude, propadá.";
  @override
  String get regelFeitNegatiefTitel =>
      "Žádná platba při záporných cenách";
  @override
  String get regelFeitNegatief =>
      "Novější solární panely nemusí dostat žádnou platbu za elektřinu dodanou do sítě, dokud je burzovní cena pod nulou. V tu dobu využijte vlastní solární elektřinu, například pro pračku.";
  @override
  String get regelFeitExportgrensTitel =>
      "Nejvýš 60\u00A0% do sítě";
  @override
  String get regelFeitExportgrens =>
      "Dokud nemáte chytrý elektroměr, mohou mít panely spuštěné před rokem 2027 s výkupní cenou dodávku do sítě omezenou na 60\u00A0% výkonu. Co je nad tím, propadá: v poledne za slunečných dnů ho využijte sami, například pro auto, bojler nebo domácí baterii.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panely od roku 2027: do sítě nejvýš 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Panely spuštěné v roce 2027 nebo později mohou mít dodávku do sítě omezenou na 50\u00A0% výkonu, dokud nemají chytrý elektroměr s řídicí jednotkou. Od 20\u00A0kWp může omezení platit i potom. Do 2\u00A0kWp toto omezení neplatí. Zbytek využijte v poledne za slunečných dnů sami.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Síťový poplatek podle hodiny";
  @override
  String get regelFeitNettariefTijd =>
      "S tepelným čerpadlem, nabíječkou nebo domácí baterií, které smí provozovatel sítě řídit (§ 14a), a s chytrým elektroměrem si můžete zvolit síťový poplatek, který se mění podle denní doby. Provozovatel sítě stanoví hodiny každý rok.";
  @override
  String get regelFeitExportVastTitel =>
      "Devět let o něco víc za přetoky";
  @override
  String get regelFeitExportVast =>
      "Zákazníci PG&E a SCE, kteří požádají o připojení nových panelů do konce roku 2027, dostávají devět let o něco vyšší kredit za elektřinu dodanou do sítě.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problém s dodavatelem?";
  @override
  String regelFeitHulp(String naam) =>
      "Nejdřív podejte reklamaci u firmy. Nevyřešilo se to? $naam vám zdarma pomůže.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Příspěvek na domácí baterii klesá";
  @override
  String get regelFeitAccusubsidie =>
      "Státní příspěvek na domácí baterii klesá po krocích. Rozhoduje den, kdy se baterie nainstaluje, ne den objednávky.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Žádná daň z dodané elektřiny";
  @override
  String get regelFeitBelastingvrij =>
      "Z toho, co dostanete za elektřinu dodanou z domu do sítě, neplatíte daň z příjmů, a to do ročního limitu.";
  @override
  String get regelFeitKortingWegTitel =>
      "Konec slevy na dani za dodanou elektřinu";
  @override
  String get regelFeitKortingWeg =>
      "Za elektřinu dodanou do sítě od roku 2026 už slevu na dani nedostanete. Proto se vyplatí spotřebovat vlastní solární elektřinu víc než dřív.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Pevná cena končí po 10 letech";
  @override
  String get regelFeitTienJaarPrijs =>
      "Za svou solární elektřinu dostáváte 10 let pevnou cenu. Potom si vyberte nového odběratele, nebo víc spotřebujte sami. Bez nové smlouvy za ni nedostanete nic.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Starý režim trvá 10 let";
  @override
  String get regelFeitTienJaarOud =>
      "Máte ještě starý režim, kdy se dodaná elektřina odečítá od spotřeby? Končí 10 let po spuštění vašich panelů. Zjistěte si to datum. Potom je lepší spotřebovat solární elektřinu doma.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Příspěvek na solární panely";
  @override
  String get regelFeitSubsidiePanelen =>
      "Na solární panely na svém domě můžete dostat státní příspěvek. Požádejte na oficiálním webu PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Teď bez DPH na panely a baterie";
  @override
  String get regelFeitGeenBtw =>
      "Necháváte si nainstalovat solární panely nebo domácí baterii? Teď neplatíte DPH. Potom to bude 5\u00A0%. Když je koupíte bez instalace, DPH platíte.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Něco navíc za dodávku ve špičce";
  @override
  String get regelFeitPiekVergoeding =>
      "Provozovatelé sítí musí platit za elektřinu, kterou domácnosti dodají ve špičce. Zeptejte se dodavatele, které hodiny to jsou a kolik dostanete.";
  @override
  String get regelFeitUurprijsTitel =>
      "Volba hodinových cen";
  @override
  String get regelFeitUurprijs =>
      "Dostáváte za dodanou elektřinu ještě měsíční cenu? Můžete dodavatele požádat o hodinové ceny. Pak vám může vyplatit větší část zbylého kreditu. K měsíční ceně se už vrátit nedá.";
  @override
  String get regelFeitAftrekTitel =>
      "Odpočet z daně za panely z roku 2026";
  @override
  String get regelFeitAftrek =>
      "Nechali jste si doma v roce 2026 nainstalovat panely a zaplatili je? Část můžete odečíst z daně z příjmů. Uveďte to v přiznání za rok 2026 a účty si schovejte.";
  @override
  String get regelFeitDelenTitel =>
      "Sdílení solární elektřiny";
  @override
  String get regelFeitDelen =>
      "Solární elektřinu, kterou nespotřebujete, můžete přes síť sdílet s jinými adresami, třeba s rodinou nebo sousedy. Nejdřív je nutná registrace. Pravidla najdete ve zdroji.";
  @override
  String get regelFeitVerlooptTitel =>
      "Váš kredit propadne";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Kredit za dodanou elektřinu platí $maanden měsíců. Potom už se z účtu neodečítá. Využijte ho včas.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Kredit pro jiný dům";
  @override
  String get regelFeitAnderHuis =>
      "Zbývá vám kredit za dodanou elektřinu? Můžete ho použít i pro jiný dům na vaše jméno u stejného provozovatele sítě nebo dodavatele. Zeptejte se na to.";
  @override
  String get regelFeitPerMaandTitel =>
      "Započítává se po měsících";
  @override
  String get regelFeitPerMaand =>
      "Dodaná elektřina se započítává jen proti elektřině, kterou odeberete ze sítě ve stejném měsíci. Ve slunečných měsících proto co nejvíc spotřebujte sami.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Zaregistrujte své panely";
  @override
  String get regelFeitAanmelden =>
      "Solární panely připojené k síti musíte zaregistrovat u společnosti Eskom nebo u své obce. Máte elektřinu přímo od Eskomu? Pak je registrace systémů do 50 kVA zatím zdarma.";
  @override
  String get regelFeitContractTitel =>
      "Chcete za elektřinu peníze? Uzavřete smlouvu";
  @override
  String get regelFeitContract =>
      "Peníze za dodanou elektřinu dostanete, jen když máte smlouvu s odběratelem. Bez smlouvy jde vaše elektřina do sítě zadarmo.";
  @override
  String get regelFeitHelftTitel =>
      "Prodejte až polovinu";
  @override
  String get regelFeitHelft =>
      "Běžně můžete do sítě prodat až polovinu elektřiny ze své střechy. Jako domácnost kvůli tomu nemusíte zakládat firmu.";
  @override
  String get regelFeitKortingOverTitel =>
      "Zbyla vám sleva na dani z dřívějška?";
  @override
  String get regelFeitKortingOver =>
      "Na panely nainstalované po roce 2025 už federální sleva na dani není. Zbyla vám část dřívější slevy? Můžete ji převést do dalšího přiznání.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Starý režim končí v pevný den";
  @override
  String get regelFeitOudeDatum =>
      "Máte ještě starý režim, kdy se dodaná elektřina odečítá od spotřeby? Končí pro všechny v den, který je tu uvedený. Potom je lepší spotřebovat solární elektřinu doma.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nové solární panely? Zaregistrujte je";
  @override
  String regelFeitMeldNa(String naam) =>
      "Zaregistrujte nové solární panely: $naam. Když to uděláte do čtyř týdnů od spuštění, stihnete to včas.";
  @override
  String get regelNetbeheerderDno =>
      "u svého regionálního provozovatele sítě (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Nejdřív ohlásit, potom zapnout";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Ohlaste solární panely dřív, než začnou vyrábět elektřinu: $naam. Často to udělá montážní firma. Zeptejte se na to.";
  @override
  String get regelFeitNulBtwTitel =>
      "Bez DPH na solární panely doma";
  @override
  String get regelFeitNulBtw =>
      "Necháváte si na dům nainstalovat solární panely? Za panely a montáž neplatíte DPH.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Malý systém? Bez daně z příjmů";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Prodáváte elektřinu ze solárních panelů na vlastním domě? U malého systému z toho neplatíte daň z příjmů. Ve zdroji najdete, do jaké velikosti to platí.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Výkupní cena platí 20 let";
  @override
  String get regelFeitTwintigJaar =>
      "Zákonná platba za dodanou elektřinu trvá 20 let. Zjistěte si, kdy skončí ta vaše. Pak si včas vyberete něco nového.";
  @override
  String get regelFeitUurMarktTitel =>
      "Platba se řídí cenou v danou chvíli";
  @override
  String get regelFeitUurMarkt =>
      "Nemáte s provozovatelem sítě jinou dohodu? Pak se platba za dodanou elektřinu řídí tržní cenou v danou chvíli. Ve slunečných hodinách může být nízká. Malým systémům zůstává minimální platba.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Omezení panelů na dálku v nouzi";
  @override
  String get regelFeitOpAfstand =>
      "Nové solární panely musí jít na dálku omezit nebo vypnout. Stává se to jen při nouzi v elektrické síti, jako poslední možnost. Někdy to platí až od určité velikosti.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solární elektřina při výpadku proudu";
  @override
  String get regelFeitStopcontact =>
      "Vypadl proud? Mnoho solárních systémů má nouzový režim s vlastní zásuvkou. Už teď si zjistěte, kde ta zásuvka je a jak se nouzový režim zapíná.";
  @override
  String get regelFeitSteunTitel =>
      "Podpora solárních panelů doma";
  @override
  String regelFeitSteun(String naam) =>
      "Na solární panely na vašem domě existuje podpora: $naam. Ve zdroji si ověřte, jestli ji můžete dostat. Udělejte to, než něco objednáte.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Jednoduché zobrazení';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Ukazuje velkým písmem jen to, co máte teď udělat.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Větší kontrast';
  @override
  String get meerContrastUitleg =>
      'Tmavší text a zřetelnější okraje, i když o to telefon nežádá.';
  @override
  String get planAlleTijden =>
      'Všechny časy a odškrtnutí';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Čas spuštění, tlačítko a proč', few: '$n spotřebiče · časy spuštění, tlačítka a proč', other: '$n spotřebičů · časy spuštění, tlačítka a proč');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day}. ${const [
        'ledna', 'února', 'března', 'dubna', 'května', 'června',
        'července', 'srpna', 'září', 'října', 'listopadu', 'prosince'
      ][d.month - 1]}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Zatím jste nevybrali, jak za elektřinu platíte. Proto aplikace zatím neukazuje čas. Podívejte se na vyúčtování: jsou-li na něm dvě různé ceny za kWh, máte levnější hodiny.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Je to správně? Na baterii bývá uvedeno Ah. $ah\u00A0Ah při $volt\u00A0V je $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Hasiči v Cornwallu nedoporučují nechávat pračku nebo sušičku běžet přes noc. Raději ne v noci?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: nabíjejte od $from do $to proudem $amps\u00A0A na fázi. Pomalé nabíjení udrží vaši nejvyšší měsíční špičku nízkou.';
  @override
  String get ampMinVraag =>
      "Jaký je nejnižší nabíjecí proud vašeho auta?";
  @override
  String get autoTraagVerlies =>
      'Pomalé nabíjení ztrácí v nabíječce auta o něco víc elektřiny.';
  @override
  String get frTempoNoot =>
      'Tempo: aplikace zatím nezná barvu dne. Počítá každý den jako modrý. V červené dny stojí drahé hodiny mnohem víc.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Nejdřív vyberte odpověď.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panely: $dak, $wp na panel'
      '${hoek == null ? '' : ', sklon $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Časy se změnily.'
      '${clockChanged ? ' Čas se posunul o hodinu.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Nalezená místa: $n';
  @override
  String plaatsGekozen(String naam) => 'Vybráno: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Stěhovali jste se v rámci tohoto místa?';
  @override
  String get helpGetallenFout =>
      'Aplikace teď nemůže načíst čísla. Zkuste to znovu. Nejde to? Pak nám pošlete obyčejnou zprávu.';
  @override
  String get checkGetallenFout => 'Aplikace teď nemůže načíst čísla. Zkuste to znovu.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Časy podle místního času: $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Pro ceny elektřiny a levné hodiny ve vašem místě a pro počasí. Žádná adresa, žádná GPS: stačí místo poblíž.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Slunečné dny: každý den mezi $van a $tot. Ozveme se, až se to změní.';
  @override
  String get nieuweTelefoonBackup =>
      'Automatická záloha je na tomto telefonu vypnutá.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "Na ${_dny(dagen)} máte vše odemčené. Potom zůstává zdarma dnešní nejslunečnější chvíle; za zbytek zaplatíte jednou, pokud chcete.";
  @override
  String get welkomAuto =>
      "Funguje to i pro váš elektromobil.";
  @override
  String get boilerKlokSeizoenDal =>
      "Bojler: v těchto týdnech je málo slunce. Nechte ho ohřívat v levných hodinách.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Bojler: v těchto týdnech je málo slunce. Čas na váš účet nemá vliv.";
  @override
  String get boilerVoetDal =>
      "V zimě málo teplé vody? Přidejte druhý blok v levných hodinách. Bojler nenastavujte pod 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "V zimě málo teplé vody? Přidejte druhý blok. Bojler nenastavujte pod 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Také jiný balkon?";
  @override
  String get anderBalkonJa =>
      "Ano, jiné místo";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Vaše nové místo: $name. Visí vaše balkonová sada teď jinak? Pak aplikace smaže stín, výkon vašeho střídače a loňskou výrobu. Zmizí i to, co se aplikace naučila o vaší balkonové sadě. Váš deník a vaše úspora zůstanou."
      : "Vaše nové místo: $name. Jiná střecha nebo jiné panely? Pak aplikace smaže stín, výkon vašeho střídače a loňskou výrobu. Zmizí i to, co se aplikace naučila o vašich panelech. Váš deník a vaše úspora zůstanou.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'pod $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Máte zálohu? Pak ji obnovte.';
  @override
  String get onleesbaarBackupKnop => 'Obnovit zálohu';
  @override
  String allesWissenBackupMap(String map) =>
      'Vaše zálohy ve složce „$map“ zůstanou. Můžete je smazat sami.';
  @override
  String get toegankelijkheid => 'Přístupnost';
  @override
  String huisVerhuisdDoor(String naam) =>
      'Telefon „$naam“ vytvořil nový kód. Požádejte o nový kód a zadejte ho níže.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Někdo z vaší domácnosti vytvořil nový kód. Požádejte o nový kód a zadejte ho.'
      : 'Telefon „$naam“ vytvořil nový kód. Požádejte o nový kód a zadejte ho.';
  @override
  String get huisNieuweCodeTitel => 'Nový kód k propojení';
  @override
  String get huisCodeInvullen => 'Zadat kód';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Už nezobrazovat';
  @override
  String get tegelLabel => 'Kdy zapnout?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'U spotřebiče';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: zapne se kolem $aan, hotovo kolem $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Na toto roční období je to příznivý den.';
  @override
  String get maandZonMinder =>
      'Slunce bylo méně než obvykle v tomto ročním období. Bylo to počasím, ne vámi.';
  @override
  String get maandZonMeer =>
      'Slunce bylo více než obvykle v tomto ročním období.';
  @override
  String get maandZonGewoon =>
      'Slunce bylo zhruba tolik jako obvykle v tomto ročním období.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Na čase skoro nezáleží: zapnout mezi $van a $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: na čase skoro nezáleží, zapnout mezi $van a $tot";
  @override
  String get heelGoedMoment => "Velmi dobrá chvíle";
  @override
  String get goedMoment => "Dobrá chvíle";
  @override
  String get prijsVastZonSchatting =>
      "Ceny na zítřek jsou už dané. Kolik bude slunce, je zatím odhad.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Poslední záloha: ${datumEind(datum)} Zkontrolováno: soubor jde přečíst.';
  @override
  String get backupNietLeesbaar =>
      'Novou zálohu se nepodařilo správně načíst zpět. Vaše předchozí zálohy zůstávají. Aplikace to zkusí později znovu.';
  @override
  String verhuisInhoud(int beurten) =>
      'Záznamy v deníku tohoto souboru: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Vše, co aplikace zkontrolovala';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Předpověď zatím nebyla stažena.'
      : 'Předpověď naposledy stažena: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Aplikace předpokládá:';
  @override
  String aannameChipHoek(int hoek) =>
      'sklon $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt na panel';
  @override
  String get aannameChipsKlopt =>
      'Souhlasí';
  @override
  String get aannameChipsHint =>
      'Klepnutím to změníte v Nastavení.';
  @override
  String get snelVragen =>
      'Teď, nebo později?';
  @override
  String get snelVragenUitleg =>
      'Kolik slunce dostanete, když spustíte v jinou dobu.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Spustíte v $tijd, jak je naplánováno? Pak ${approxPercent(pct)} proudu pochází z vašeho vlastního slunce.';
  @override
  String snelNu(int pct) =>
      'Spustíte teď? Pak je to ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Raději později? Pak spusťte nejpozději v $tijd. Je to skoro stejně dobré.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Musí to být do $duur? Pak spusťte v $tijd. Pak ${approxPercent(pct)} pochází z vašeho vlastního slunce.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nová předpověď: start je teď v $nu (předtím $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Zatmění Slunce $venster: Měsíc tu zakryje až asi ${percent(procent)} Slunce. Vaše panely pak dodají méně elektřiny.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Zvláštní hodiny dnes';
  @override
  String get specialTitel =>
      'Zvláštní hodiny, jen dnes';
  @override
  String get specialUitleg =>
      'Poslal vám dodavatel nebo provozovatel sítě zprávu o dnešku? Zadejte sem hodiny. Aplikace dnes plánuje kolem nich. Zítra zmizí.';
  @override
  String get specialLieverNiet =>
      'V tu dobu raději nepoužívat elektřinu';
  @override
  String get specialJuist =>
      'Právě v tu dobu používat elektřinu (zdarma nebo hodně levně)';
  @override
  String get specialVan =>
      'Od kolika hodin?';
  @override
  String get specialTot =>
      'Do kolika hodin?';
  @override
  String get specialFout =>
      'Konec musí být po začátku.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Uvedli jste, že dnes od $from do $to raději nechcete používat elektřinu. Aplikace v tu dobu nic neplánuje.'
      : 'Uvedli jste, že elektřina je dnes od $from do $to zdarma nebo hodně levná. Aplikace vybere tyto hodiny, když to jde.';
  @override
  String get prijsVanafKnop =>
      'Nová cena od data';
  @override
  String get prijsVanafUitleg =>
      'Například nová smlouva od 1. ledna. Den může být i v minulosti. Do toho dne aplikace počítá s vaší současnou cenou, potom s novou. Co jste ušetřili v dřívějších letech, se dál počítá se starou cenou. Ale to, co jste v tom roce ušetřili před tím dnem, se pak počítá s novou cenou.';
  @override
  String get prijsVanafDag =>
      'Od';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Od $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Aplikace se drží $min minut od začátku a konce levných hodin, pokud se program ještě vejde. Hodiny ve vašem elektroměru se mohou trochu lišit. Těch $min minut je vlastní volba aplikace.';
  @override
  String margeRandPastNiet(int min) =>
      'S odstupem $min minut od začátku nebo konce levných hodin se tento program nevejde. Proto je blízko okraje. Dodržte tedy tento čas přesně.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Stojí před sluncem strom nebo dům? Vyberte, do kolika nebo od kolika hodin jsou panely ve stínu. V těch hodinách aplikace počítá jen se světlem z oblohy, ne se sluncem samotným. Aplikace si pamatuje den, kdy to vyberete. V jiných měsících je slunce jinde; pak aplikace čas sama přepočítá. Strom, který shazuje listí, se tímto pravidlem neřídí.";
  @override
  String get terugleverGrens =>
      "Váš střídač smí do sítě dodat nejvýše";
  @override
  String get terugleverGrensUitleg =>
      "Prázdné = bez omezení. Ví to váš provozovatel sítě nebo instalační firma. Aplikace to používá jen pro čas nabíjení baterie.";
  @override
  String accuLaadPas(String tijd) =>
      "Nechte baterii dnes nabíjet až zhruba od $tijd. Pak bude mít ještě místo, až budete mít víc solární elektřiny, než smíte dodat do sítě. Ne každá aplikace baterie umí nastavit čas začátku.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Nechte baterii zítra nabíjet až zhruba od $tijd. Pak bude mít ještě místo, až budete mít víc solární elektřiny, než smíte dodat do sítě. Ne každá aplikace baterie umí nastavit čas začátku.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Pokud slunce přijde podle očekávání, ponecháte si tak zhruba $kwh\u00A0kWh slunce, které by jinak přišlo nazmar nad vaším limitem dodávky do sítě $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment zatím nesmí používat fotoaparát. Povolte fotoaparát v nastavení telefonu. Nebo vložte či napište kód.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "V Německu a Lucembursku platíte také síťový poplatek za kWh (Netzentgelt). Je na vašem vyúčtování. Přičtěte ho k „$allInBelasting“.";
  @override
  String get allInEnerginet =>
      "Síťový a systémový tarif společnosti Energinet aplikace nepřičítá. Jsou zvlášť na vašem vyúčtování. Přičtěte je k „$allInBelasting“.";
  @override
  String get contractNorgespris =>
      "Máte Norgespris? Pak zvolte „$contractEen“. S Norgespris je cena elektřiny každou hodinu stejná.";
  @override
  String get tariefPrijzenGelijk =>
      "Vaše ceny jsou stejné. Na čase pak pro váš účet nezáleží. Zvolte raději „$contractEen“.";
  @override
  String get blokGelijk =>
      'Začátek a konec jsou stejné. Zvolte jiný čas konce.';
  @override
  String get alNetUrenAlEr =>
      "Tyto hodiny už v seznamu jsou.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Zaokrouhleno na celé čtvrthodiny: $uren.";
  @override
  String get blokHalf =>
      'Vyberte čas začátku i konce. Jinak se tento blok nepočítá.';
  @override
  String get prijsAndereOok =>
      'Vyplňte i druhou cenu.';
  @override
  String contractLiepKop(String datum) =>
      "Vaše smlouva platila do $datum. Platí ještě vaše levné hodiny a cena?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "S hodinovými cenami, které aplikace teď zná, byste platili asi o $verschil za kWh méně než s touto pevnou cenou. Jeden nebo dva dny o celém roce mnoho neřeknou.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "S hodinovými cenami, které aplikace teď zná, by tato pevná cena byla asi o $verschil za kWh nižší. Jeden nebo dva dny o celém roce mnoho neřeknou.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Nastavíte to později? Správné nastavení pak uvidíte v aplikaci.';
  @override
  String get gisterenAlGezet => 'Nastavili jste časovač už včera večer? Nechte ho tak.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Nastavíte to později? Zvolte nastavení, se kterým bude hotovo kolem $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: ať se zítra spustí kolem $tijd.';
  @override
  String get prijsVanafKosten =>
      'Mění se i poplatek za přetoky? Ten den ho upravte sami.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Čas na účtu mnoho nemění';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Vaše tepelné čerpadlo spotřebuje slunce samo. Na vaše spotřebiče zbude příliš málo.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "žádné";
  @override
  String stroomkaartGoedkoop(String tijden) => "Levně: $tijden";
  @override
  String get stroomkaartTikHint => "Klepněte na hodinu a uvidíte víc.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Zdarma zůstávají: dnešní levné hodiny a zítřejší, jakmile budou známy ceny.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag může jeden cyklus spotřebiče dostat ${approxKwh(kwhDag)} vlastního slunce, ${isToday ? 'dnes' : 'zítra'} ${approxKwh(kwhNu)}. Aplikace řekne „nechte spotřebiče“, jen když pozdější den dá aspoň o $grens\u00A0kWh víc.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag může jeden cyklus spotřebiče dostat ${approxKwh(kwhDag)} vlastního slunce, ${isToday ? 'dnes' : 'zítra'} ${approxKwh(kwhNu)}. ${isToday ? 'Dnes' : 'Zítra'} není dobrá slunečná chvíle pro vaše spotřebiče, ten den pravděpodobně ano.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Stejné panely? Pak aplikace smaže stín a to, co se naučila o vašich panelech. Vaše panely${batterij ? ' a baterie' : ''} zůstanou.";
  @override
  String get verhuisKoppelVraag =>
      "Berete si propojená zařízení s sebou?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Propojeno: $namen.\n\nPokud si je berete s sebou, propojení ponechte. Zůstanou na místě? Pak je aplikace přestane číst a smaže jejich klíče a hesla z tohoto telefonu. Berete si jen některá? Teď je ponechte a zbytek odpojte v části „$plek“.";
  @override
  String get verhuisKoppelHoud => "Ponechat propojení";
  @override
  String get verhuisKoppelWeg => "Smazat propojení";
  @override
  String verhuisOokGewist(String namen) => 'Smaže se také: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Při volbě „$ja“ se smaže také: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Zadejte číslo od $van do $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Smažou se i vaše vlastní ceny elektřiny a odpovědi o smlouvě.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Tento časovač nesahá dál, než trvá program. Aplikace pak dá čas, kdy spotřebič zapnout ručně.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Je aplikace nastavená znovu? Pak vyberte „$bestand“. Jsou v něm vaše dřívější data.";
  @override
  String get backupTelefoonKwijt =>
      "Je složka v tomto telefonu? Pak kopie zmizí, když telefon ztratíte nebo se rozbije. Občas proto uložte soubor i jinam.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Aplikace nejdřív uloží kopii vašich současných dat do složky se zálohami. Ta kopie má v názvu „voor-overzetten“.";
  @override
  String get verhuisKopieMislukt =>
      "Kopii se nepodařilo vytvořit. Nic se nezměnilo. Chcete data přesto přenést? Nejdřív vypněte automatickou zálohu.";
  @override
  String get backupVoorOverzetten =>
      "Chcete se vrátit do stavu před přenesením souboru? Vyberte soubor, který má v názvu „voor-overzetten“.";
  @override
  String get backupGemaakt => "Záloha je hotová.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Máte digitální elektroměr a vaše sada dodává méně než $watts\u00A0W? Pak ji nemusíte hlásit. Ve všech ostatních případech ji nahlaste provozovateli distribuční soustavy.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Oficiální limit jsme tu nenašli. Aplikace počítá se sadami do $watts\u00A0W.";
  @override
  String get regelStekkerMelden =>
      "Nahlaste svou sadu provozovateli distribuční soustavy.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Pod $watts\u00A0W a s digitálním elektroměrem sadu hlásit nemusíte. Od $watts\u00A0W nebo se starým elektroměrem ji nahlaste provozovateli distribuční soustavy.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Podívejte se také, jestli je nízký tarif opravdu levnější. U mnoha dodavatelů stojí stejně.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Síťový poplatek nad referenčním výkonem";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Přestěhovali jste se. Teď můžete mít jiného provozovatele sítě.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Jde o to, jak se nabíjí vaše auto, ne o přípojku domu. Nevíte? Zvolte 1 fázi.";
  @override
  String get ampUitleg =>
      "Najdete to v aplikaci nebo na typovém štítku nabíječky. Pokud auto nabíjí menším proudem, zvolte to, co zvládne auto.";
  @override
  String autoGemeten(String kw) =>
      "Naměřeno vaší nabíječkou: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Převzít";
  @override
  String get autoZelfUitleg =>
      "Aplikace pak pro vaše auto neukáže časy nabíjení.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Nastavte pak nabíjecí proud na $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Aplikace zatím počítá s 1 fází a nabíjecím proudem $amps\u00A0A. Máte 3 fáze nebo jiný proud? Pak to změňte v $where."
      : "Aplikace zatím počítá s 1 fází a nabíjecím proudem $amps\u00A0A. Nabíjíte jiným proudem? Změňte to zde: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Lednice: kWh za rok (na energetickém štítku)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Je to správně? Na baterii bývá uvedeno Ah. $ah\u00A0Ah je ${withKwh(kwh12)} při 12\u00A0V, ${withKwh(kwh24)} při 24\u00A0V nebo ${withKwh(kwh48)} při 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Jste na cestě? Pak v $instellingen → $grpPlaatsPanelen → $grpPlaats zvolte, kde teď jste. Zkontrolujte také, zda směr vašich panelů stále sedí.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} za den";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Stálá spotřeba za den, bez velkých spotřebičů: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Klesne vaše baterie pod ${percent(pct)} využitelné části? Pak aplikace hlásí, že je ten den málo elektřiny. To je vaše rezerva pro případ, že předpověď počasí nevyjde.";
  @override
  String get aannameOgStart =>
      "Aplikace neví, jak plná je vaše baterie? Pak počítá, jako by využitelná část byla z poloviny plná.";
  @override
  String aannameOgWeg(String kwh) =>
      "Jste pryč? Pak aplikace počítá s ${withKwh(kwh)} za den. Když nic nevyplníte, je to čtvrtina vaší stálé spotřeby.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Cena v levných hodinách je vyšší než v drahých hodinách. Je to správně?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Tip se počítá, jakmile klepnete na „$doeIk“.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Nemáte solární panely a aplikace neumí ukázat vaše hodinové ceny. Dokud to tak je, zůstává vše v aplikaci zdarma.";
  @override
  String get gratisVoorJouProefAl =>
      "Nemáte solární panely a celý den platíte stejnou cenu. Pak není co odemykat: vše v aplikaci zůstává zdarma. Pokud přibudou panely, levné hodiny nebo hodinové ceny, nová bezplatná zkušební doba nezačne. Platí vaše dřívější zkušební doba.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Tento soubor je příliš velký. Soubor ze SunMoment je mnohem menší. Vyberte soubor, který vytvořil starý telefon.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Místa: GeoNames (CC BY 4.0). Průběh odběru spotřebičů: REFIT, University of Strathclyde (CC BY 4.0). Sluneční rok pro místo: PVGIS, © Evropská unie. Aplikace tato data upravila.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Prázdné = bez limitu. Váš provozovatel sítě nebo instalační firma ho zná. Aplikace pak raději dá náročné spotřebiče do hodin, kdy vaše panely dávají víc, než je tento limit.";
  @override
  String get eigenGrens =>
      "Maximální příkon vaší přípojky";
  @override
  String get eigenGrensUitleg =>
      "Prázdné = bez limitu. Například váš hlavní jistič nebo výkon ve smlouvě. Aplikace varuje, když váš plán dohromady limit překročí. Jen auto pak dostane jiný čas nebo nižší nabíjecí proud, ostatní zůstane. V kW: 3 × 25\u00A0A je asi 17 kW, 1 × 40\u00A0A asi 9 kW.";
  @override
  String get eigenGrensIt =>
      "V Itálii má většina domácností 3\u00A0kW; elektroměr dovolí aspoň o 10\u00A0% víc, tedy asi 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Jeden po druhém, ne najednou: pomůže vám to zůstat pod limitem $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Kolem $tijd váš plán odebírá dohromady asi $kw. To je víc než váš limit $grens. Jeden spotřebič spusťte později.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Najednou: $lijst. Aplikace k tomu přičítá odhad spotřeby zbytku domácnosti.";
  @override
  String get eigenGrensDeAuto => "auto";
  @override
  String get eigenGrensDeBoiler => "bojler";
  @override
  String eigenGrensAuto(String pad) =>
      "Nabíjí se v tu dobu auto? Zvolte nižší nabíjecí proud ($pad) nebo nabíjejte později.";
  @override
  String get klaarVoor =>
      "Hotovo do";
  @override
  String get klaarVoorUitleg =>
      "Musí být hotovo včas? Aplikace pak vybere nejlepší chvíli, která skončí dřív.";
  @override
  String get klaarVoorGeen =>
      "Žádný pevný čas";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (čas konce $tijd): asi o $kwh méně vlastního slunce než v nejlepší chvíli.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (čas konce $tijd): dnes na to slunce nestačí.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Zítra slunce vaši baterii nenabije doplna. Chcete ji v noci nabít v levných hodinách ($van–$tot)? Pak stačí asi $lo až $hi\u00A0kWh. Jen odhad: aplikace není propojená s vaší baterií, nezná skutečný stav a nic neřídí.";
  @override
  String get accuNetDynamisch =>
      "S cenami, které se mění každou hodinu, aplikace neradí, zda v noci nabíjet baterii ze sítě: potřebuje pevné levné hodiny.";
  @override
  String get accuNetNiet =>
      "Zítra slunce vaši baterii nabije doplna. Nabíjení ze sítě v noci pak není potřeba. Jen odhad: aplikace není propojená s vaší baterií, nezná skutečný stav a nic neřídí.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Zítra slunce vaši baterii nenabije doplna. Chcete ji v noci nabít v levných hodinách ($van–$tot)? Pak stačí asi $lo až $hi\u00A0kWh. Odhad podle současného stavu vaší propojené baterie. Aplikace nic neřídí.";
  @override
  String get accuNetNietGemeten =>
      "Zítra slunce vaši baterii nabije doplna. Nabíjení ze sítě v noci pak není potřeba. Odhad podle současného stavu vaší propojené baterie. Aplikace nic neřídí.";
  @override
  String get accuZonderPanelen =>
      "Bez panelů se vaše baterie nabíjí jen ze sítě.";
  @override
  String accuNetPct(String lo, String hi) =>
      "To je zhruba $lo až $hi\u00A0% vaší baterie.";
  @override
  String get accuNetPiek =>
      "Nabíjejte pomalu, rozloženě do těchto hodin, ne plným výkonem: nabíjení tak nevytvoří novou měsíční špičku.";
  @override
  String get accuNetGrens =>
      "Nabíjejte pomalu, rozloženě do těch hodin, ne na plný výkon: váš dům se tak i s autem a dalšími spotřebiči snáz vejde pod vaši vlastní hranici.";
  @override
  String get vergelijkMetPanelen =>
      "S panely se tento výpočet týká jen elektřiny, kterou odebíráte ze sítě.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Tady se elektřina započítává po časových pásmech: solární elektřina dodaná přes den obvykle platí méně, když elektřinu odebíráte večer. Vlastní spotřeba přes den se tedy vyplatí.";
  @override
  String get regelPiekPerDag =>
      "Část poplatku za síť závisí na čtvrthodině s nejvyšší spotřebou každého dne. Tyto denní špičky se sčítají za celé vyúčtování. Mnoho velkých spotřebičů najednou ho zvyšuje.";
  @override
  String get regelPiekAfschakelen =>
      "Máte sjednaný příkon. Když najednou odebíráte víc, elektroměr vypne proud a musíte ho znovu zapnout. Mnoho velkých spotřebičů najednou to může způsobit.";
  @override
  String get piekNotitieAfschakelen =>
      "Jeden po druhém, ne najednou: tak zůstanete pod sjednaným příkonem a elektroměr proud nevypne.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Smlouva platí do";
  @override
  String get contractTotUitleg =>
      "Vyplníte datum konce? Zhruba šest týdnů předtím uvidíte jednu klidnou kartu, abyste si smlouvu prošli.";
  @override
  String get nietIngevuld =>
      "Nevyplněno";
  @override
  String contractEindeKop(String datum) =>
      "Vaše smlouva platí do $datum. Dobrá chvíle si v klidu projít:";
  @override
  String get contractKijkUren =>
      "jestli má levnější hodiny, a které";
  @override
  String get contractKijkTerug =>
      "kolik stojí nebo vynáší elektřina dodaná do sítě";
  @override
  String get contractKijkSoort =>
      "pevná cena, nebo cena po hodinách";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Porovnat přetoky";
  @override
  String get terugVergelijkUitleg =>
      "Kolik by vám přetoky vynesly s jinou nabídkou? Zadejte částky z nabídky, kterou jste sami našli.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Vaše výkupní cena teď: $vergoeding za kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Váš poplatek za přetoky teď: $kosten za kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Váš poplatek za přetoky za rok (pevná částka nebo pásmo)";
  @override
  String get terugVergelijkVergoeding =>
      "Výkupní cena nabídky za kWh";
  @override
  String get terugVergelijkKosten =>
      "Poplatek za přetoky v nabídce za kWh (žádný: nechte prázdné)";
  @override
  String get terugVergelijkVast =>
      "Poplatek za přetoky v nabídce za rok, pevná částka nebo pásmo (žádný: nechte prázdné)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Když dodáte do sítě stejně jako loni (${withKwh(kwh)}), tato nabídka vám ročně vynese o ${approx(bedrag)} víc. Je to odhad.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Když dodáte do sítě stejně jako loni (${withKwh(kwh)}), vaše vlastní smlouva vám ročně vynese o ${approx(bedrag)} víc. Je to odhad.";
  @override
  String get terugVergelijkNodig =>
      "Zadejte výkupní cenu nabídky a kWh dodané do sítě loni. Pak je aplikace porovná.";
  @override
  String get terugVergelijkEigenNodig =>
      "Nejdřív zadejte svou výkupní cenu. Pak může aplikace porovnat.";
  @override
  String get terugVergelijkGrens =>
      "Takhle počítáme: vaše kWh z loňska krát výkupní cena minus poplatek za kWh, minus poplatek za rok. Jiné náklady a slevy nejsou zahrnuty.";
  @override
  String get terugVergelijkUurprijs =>
      "Za elektřinu dodanou do sítě dostáváte hodinovou cenu. Proto aplikace nemůže porovnat dodávku do sítě s pevnou výkupní cenou.";
  @override
  String get slimStekkerKopieer =>
      "Kopírovat časy pro chytrou zásuvku";
  @override
  String get slimStekkerUitleg =>
      "Obyčejný text pro aplikaci zásuvky nebo auta. Nic se nepropojuje ani neodesílá.";
  @override
  String slimStekkerAuto(String venster) =>
      "Nabíjet auto: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Zkopírováno. Vložte to do aplikace zásuvky nebo auta.";
  @override
  String get machineNotitie =>
      "Poznámka u spotřebiče";
  @override
  String get machineNotitieUitleg =>
      "Jeden řádek, který uvidíte u spotřebiče, například: zvolit program Eco 40.";
  @override
  String get systeemTitel =>
      "Váš systém";
  @override
  String get systeemUitleg =>
      "Na později: kdo ho instaloval a do kdy platí záruka. Vše může zůstat prázdné. Je to součástí vaší zálohy.";
  @override
  String get systeemInstallateur =>
      "Instalační firma";
  @override
  String get systeemGeplaatst =>
      "Instalováno";
  @override
  String get systeemGarantie =>
      "Záruka do";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Stav: ${percent(pct)} ($moment). Aplikace počítá odtud.";
  @override
  String get boilerOpwarmUren =>
      'Doba ohřevu (ze studené vody)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Zdroj: MeteoSwiss (ICON-CH), CC BY 4.0, upraveno";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generátor: ${isToday ? 'dnes' : 'zítra'} není potřeba. Slunce baterii stejně nabije doplna.";
  @override
  String ogWeerVoor(String plaats) =>
      "Počasí platí pro místo $plaats. Jste jinde? Vyberte místo ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Víc než $max? Zvolte $max. V části $pad přidáte zbytek jako druhou část střechy.";
  @override
  String get aannamePanelenGeschat =>
      "Počet panelů je odhad: při nastavení jste ho ještě neznali.";
  @override
  String get accuStandHuisUitleg =>
      "Podívejte se do aplikace baterie nebo střídače. Zadejte procento, které tam je.";
  @override
  String get allInZonderNettarief =>
      "K tomu se ještě připočítá distribuční poplatek vašeho provozovatele sítě. Aplikace ho započítává.";
  @override
  String frAchtUren(String duur) =>
      "Ve Francii má elektroměr s levnými hodinami 8 levných hodin denně. Zadali jste $duur. Nechybí nějaký blok, třeba odpoledne?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× na vlastní sluneční energii';
  @override
  String get hetHelePlan =>
      "Celý plán";
  @override
  String get gebruiktAanname =>
      "To je běžný cyklus: aplikace počítá s touto spotřebou.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: pro aplikaci trvá program $duur.";
  @override
  String get timerAndersKop =>
      "Nesedí to úplně?";
  @override
  String timerAndersUitleg(String geen) =>
      "Umí váš spotřebič nastavit jen čas startu, třeba start v 10:00? Zvolte pak „$geen“ a čas nastavte sami. Aplikace pak plánuje jen na dny, kdy je někdo doma. Nejde časovač nastavit tak krátce, jak říká aplikace? Pak spotřebič zapněte sami v tu chvíli.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Vaše zásuvková baterie se nenabije doplna: vaše slunce do ní dodá ${approxKwh(kwh)}. Co pustíte přes den, jde přímo z panelů.";
  @override
  String kaartSluitenVan(String titel) =>
      "Zavřít: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Počítáno jako $bedrag za kWh.";
  @override
  String get ogGeneratorOok =>
      "Nabíjíte z přípojky na břehu nebo za jízdy? Zadejte sem tyto hodiny a kW.";
  @override
  String get ecoDuurtLanger =>
      "Trvá ale déle.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (čas konce $tijd): je to dražší než v nejlevnější chvíli.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (čas konce $tijd): to se nevejde. Bez tohoto času konce by se chvíle našla.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Neaktualizováno: dům tohoto propojení byl smazán, takže aplikace už nic nesdílí. Chcete znovu sdílet? Klepněte na „$huisOntkoppelen“. Pak požádejte druhého o kód a klepněte na „$huisHebCode“.';
  @override
  String get huisCodeLabel =>
      'Kód k propojení. Použijte Kopírovat nebo Sdílet.';
  @override
  String get uitnodigingUitleg =>
      'Pošlete tento kód do nového telefonu nebo ho nechte naskenovat QR kód. Ten telefon pak ukáže číslo; klepněte zde na stejné číslo. Teprve potom je propojen.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Platí do $tijd, pro jeden telefon.';
  @override
  String get uitnodigingGeldig =>
      'Kód funguje jednou, 10 minut.';
  @override
  String get uitnodigingMaken =>
      'Vytváření pozvánky…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Žádné spojení se serverem pro propojení. Zkuste to znovu.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam se chce propojit. Jaké číslo je na tom telefonu?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Telefon se chce propojit. Jaké číslo je na tom telefonu?';
  @override
  String get uitnodigingWeigerKnop =>
      'Neznám, odmítnout';
  @override
  String get uitnodigingGeweigerd =>
      'Odmítnuto. Nic nebylo sdíleno.';
  @override
  String get uitnodigingKlaar =>
      'Propojeno. Nyní sdílíte údaje domácnosti.';
  @override
  String get uitnodigingMislukt =>
      'Propojení se nezdařilo. Nic nebylo sdíleno; vytvořte nový kód.';
  @override
  String get uitnodigingFoutGetal =>
      'To číslo nebylo správné. Nic nebylo sdíleno; vytvořte nový kód.';
  @override
  String get uitnodigingTeVeel =>
      'Tento kód použily dva telefony. Pro jistotu byl zastaven; nic nebylo sdíleno.';
  @override
  String get uitnodigingVerlopen =>
      'Platnost tohoto kódu vypršela. Nic nebylo sdíleno.';
  @override
  String get uitnodigingNieuw =>
      'Vytvořit nový kód';
  @override
  String get uitnodigingGetalTitel =>
      'Klepněte na toto číslo v telefonu, který už je propojen';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Klepněte na číslo $getal v telefonu, který už je propojen.';
  @override
  String get uitnodigingWachten =>
      'Čeká se na druhý telefon…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Čeká se na: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Tento kód už nefunguje. Požádejte o nový.';
  @override
  String get hOntkoppeld =>
      'Odpojeno. Tento telefon už nic nesdílí.';
  @override
  String get hOntkoppeldLater =>
      'Odpojeno. Server se aktualizuje, jakmile bude opět připojení.';
  @override
  String get hTeVaakGeprobeerd =>
      'Z této sítě bylo za poslední hodinu příliš mnoho pokusů o propojení. Zkuste to znovu za hodinu.';
  @override
  String hTeVaakOver(int m) =>
      'Z této sítě bylo za poslední hodinu příliš mnoho pokusů o propojení. Zkuste to znovu za ${_plural(m, one: '1 minutu', few: '$m minuty', other: '$m minut')}.';
  @override
  String get hScanGeenCode =>
      'Tento QR kód není kód pro propojení. Namiřte fotoaparát na QR kód na druhém telefonu.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Stále nečitelné. Obnovte zálohu nebo aplikaci nastavte znovu.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Vzít s sebou i klíče zařízení (zašifrované)";
  @override
  String get backupSleutelsUitleg =>
      "Pak nemusíte na novém telefonu svá zařízení znovu propojovat. Klíče jdou do vašeho souboru zašifrované, s heslovou frází, kterou znáte jen vy.";
  @override
  String get backupSleutelsKies =>
      "Zvolte heslovou frázi";
  @override
  String get backupSleutelsWaarschuwing =>
      "Použijte aspoň 10 znaků. Bez této heslové fráze klíče nevrátíte. S tím vám nemůžeme pomoct. Zapište si ji na bezpečné místo.";
  @override
  String get backupSleutelsVeld =>
      "Heslová fráze";
  @override
  String get backupSleutelsNogEens =>
      "Heslová fráze ještě jednou";
  @override
  String get backupSleutelsTeKort =>
      "Použijte aspoň 10 znaků.";
  @override
  String get backupSleutelsNietGelijk =>
      "Obě heslové fráze nejsou stejné.";
  @override
  String get backupSleutelsAan =>
      "Zapnout";
  @override
  String get backupSleutelsTerugVraag =>
      "Vrátit klíče zařízení?";
  @override
  String get backupSleutelsTerugUitleg =>
      "V tomto souboru jsou vaše klíče zařízení, zašifrované. Zadejte heslovou frázi, abyste je vrátili. Přeskočíte to? Pak svá zařízení propojíte znovu.";
  @override
  String get backupSleutelsFout =>
      "Tato heslová fráze nesedí. Zkuste to znovu.";
  @override
  String get backupSleutelsOverslaan =>
      "Přeskočit";
  @override
  String get backupSleutelsKlaar =>
      "Vaše klíče zařízení jsou zpět.";
  @override
  String get backupSleutelsMislukt =>
      "Vrácení se nepovedlo. Propojte svá zařízení znovu.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Přihlaste se znovu k těmto propojením: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "Klíče zařízení se tentokrát nepodařilo vložit do souboru. Zkuste to později.";
  @override
  String get backupMetSleutels =>
      "S klíči zařízení, zašifrovanými.";
  @override
  String get backupZonderSleutels =>
      "Bez klíčů zařízení. Vytvořte novou zálohu.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Použijte více různých znaků.";
  @override
  String get backupSleutelsToon =>
      "Zobrazit heslovou frázi";
  @override
  String get backupSleutelsVerberg =>
      "Skrýt heslovou frázi";
  @override
  String get backupSleutelsOokHier =>
      "Brát je s sebou i na tomto telefonu";
  @override
  String backupSleutelsDatum(String datum) =>
      "Tento soubor je z ${datumEind(datum)} Použijte heslovou frázi, kterou jste měli tehdy.";
  @override
  String get backupSleutelsInloggen =>
      "Některá propojení vás přesto mohou požádat o nové přihlášení.";
  @override
  String get backupSleutelsUitMelding =>
      "Nové zálohy už klíče zařízení neobsahují. Starší soubory ano, zašifrované.";
  @override
  String get backupSleutelsVoorstel =>
      "V polích níže už je pro vás připravená silná heslová fráze: pět náhodných anglických slov. Zapište si ji nebo ji uložte do správce hesel. Můžete zadat i vlastní.";
  @override
  String get backupSleutelsAndere =>
      "Jiná heslová fráze";
  @override
  String get backupSleutelsGekopieerd =>
      "Heslová fráze zkopírována. Uložte ji na bezpečné místo.";
  @override
  String get backupSleutelsTeZwak =>
      "Tuto heslovou frázi je příliš snadné uhodnout. Prodlužte ji slovy, která k sobě nepatří, nebo použijte navrženou.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Seznam zrušených pravidel vypršel $datum. Aplikace ho dál používá, ale novější se nepodařilo získat.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Přihlásit se znovu";
  @override
  String get verhuisSleutelsInBestand =>
      "V tomto souboru jsou vaše klíče zařízení, zašifrované. Mějte heslovou frázi po ruce.";
  @override
  String get nieuweTelefoonSleutels =>
      "Vrátit klíče zařízení";
  @override
  String get huisMetingenDelenAan =>
      "Sdílet moje měření s domácností";
  @override
  String get uitnodigingGastMislukt =>
      "Tento telefon nemohl propojení uložit. Požádejte o nový kód.";
  @override
  String get uitnodigingWachtOvername =>
      "Čeká se, až to druhý telefon převezme…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Druhý telefon to nepřevzal. Vytvořte nový kód.";
  @override
  String get uitnodigingGeenGetal =>
      "Nevidíte na novém telefonu číslo? Pak klepněte na „$uitnodigingWeigerKnop“.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Žádné spojení. Zkoušíme to dál.";
  @override
  String get huisUitlegPrijs =>
      "Propojte telefony ve vaší domácnosti. Pak uvidíte, co už zapnul někdo jiný. Vše je šifrované, takže to nemůžeme číst.";
  @override
  String get huisAlleenZonPrijs =>
      "Ostatní v domácnosti vidí, co jste dnes nebo včera spustili a kdy, i „$alGedaan“. Co ušetříte, se počítá jen ve vašem telefonu. „$vandaagNiet“ zůstává jen vaše.";
  @override
  String get uitnodigingNieuweApp =>
      "Ještě nemáte SunMoment v telefonu? Nainstalujte aplikaci, na první obrazovce klepněte na „$alElders“ a vložte kód.";
  @override
  String get uitnodigingEerstApp =>
      "Druhý telefon ještě nemá SunMoment? Nejdřív tam aplikaci nainstalujte. Kód funguje jen 10 minut.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Celkem asi $totaal\u00A0kWp ($wp na panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Odpojení se nepodařilo. Zkuste to znovu.";
  @override
  String get iOostEnWest =>
      "Východ a západ";
  @override
  String iRichtingGeschat(String richting) =>
      "Dokud to nevíte, aplikace počítá s nejslunnější stranou: $richting.";
  @override
  String get iKwpWeetIk =>
      "Znám celkový výkon (kWp)";
  @override
  String get iKwpVeld =>
      "Celkový výkon";
  @override
  String get iKwpUitleg =>
      "Najdete ho v nabídce nebo v aplikaci střídače. Aplikace dopočítá počet panelů.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: pokud je to nutné, nejlépe v $tijd";
  @override
  String get lVoorDeZon =>
      "Před slunečnými hodinami, aby slunce zbylo na sušičku.";
  @override
  String get bwZonEnPrijs =>
      "Zvoleno podle slunce i ceny elektřiny.";
  @override
  String get sJaarBedragFout =>
      "Zadejte částku za rok, s čárkou nebo tečkou.";
  @override
  String get sGetalGroterDanNul =>
      "Zadejte číslo větší než 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Bez slunce dům spotřebuje večer $avondKw\u00A0kW (vaše vlastní číslo) a v noci $nachtKw\u00A0kW (zvoleno aplikací).${warmtepompKw == null ? '' : " Vaše tepelné čerpadlo se počítá i po západu slunce: asi $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Podle vašeho zadání se z toho, co do ní vejde, vrátí ${percent(pct)}. S tím aplikace počítá.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Baterie $nu při posledním měření ($tijd), nejméně $laag, nejvíc $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Naměřeno, když byla aplikace otevřená, tady nebo v telefonu někoho z domácnosti.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Zapnuto v $aan · hotovo kolem $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Zapnuto v $aan · hotovo';
  @override
  String get akAllesKlaar =>
      'Vše je hotovo.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment je nezávislá aplikace od Gala Apps. Uvedení výrobci aplikaci nevytvořili, nevyzkoušeli ani neschválili a neposkytují k ní pomoc. Názvy značek patří jejich vlastníkům a jsou zde jen proto, aby bylo jasné, které zařízení můžete číst.";
  @override
  String get koppelAlleenEigen =>
      "Propojte jen zařízení, které je vaše nebo které smíte spravovat. Patří-li pronajímateli nebo někomu jinému, nejdřív se zeptejte. Nikdy neobcházejte heslo ani jiné zabezpečení.";
  @override
  String get koppelGevorderden =>
      "Pro pokročilé";
  @override
  String get koppelGevorderdenUitleg =>
      "Tato zařízení se čtou přes Modbus nebo jiné rozhraní bez hesla. Zapínáte ho vy nebo vaše instalační firma. Nejdřív si přečtěte varování.";
  @override
  String get koppelOpenWaarschuwing =>
      "Přečtěte si to, než toto rozhraní zapnete. Nemá heslo. Když je zapnuté, může každé zařízení ve vaší domácí síti, i zařízení hosta nebo napadené zařízení, číst vaše zařízení a někdy ho i ovládat. Neotvírejte v routeru žádný port k tomuto zařízení. Až spojení přestanete používat, rozhraní zase vypněte: odpojení v SunMoment to neudělá. Nejste si jistí? Nechte ho vypnuté; aplikace funguje i bez spojení.";
  @override
  String get koppelOpenUit =>
      "Až rozhraní přestanete používat, vypněte ho ve svém zařízení.";
  @override
  String get koppelNieuwLabel =>
      "Propojení je nové a zatím málo vyzkoušené. Test hned ukáže, zda u vás funguje.";
  @override
  String get koppelNieuwUitleg =>
      "Toto spojení vzniklo podle dokumentace výrobce, ale zatím ho nepotvrdila zpráva z testu na skutečném zařízení; test níže hned ukáže, zda u vás funguje.";
  @override
  String get koppelGarantieAlgemeen =>
      "Aplikace jen čte naměřené hodnoty a neposílá do vašeho zařízení žádná nastavení. Za záruku odpovídá výrobce; v případě pochybností se podívejte do svých záručních podmínek.";
  @override
  String get koppelGarantieMaker =>
      "Aplikace jen čte; v případě pochybností se podívejte do svých záručních podmínek.";
  @override
  String get koppelGarantieBosch =>
      "Aplikace jednou vytvoří ve vaší bráně přístupový klíč a jiná nastavení neposílá. Odpojení tento klíč z brány neodstraní. V případě pochybností se podívejte do svých záručních podmínek.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL píše, že jakékoli nesprávné použití ukončuje záruku.";
  @override
  String get koppelGarantieAnker =>
      "Anker píše, že nesprávné použití může ovlivnit záruku nebo poškodit zařízení.";
  @override
  String get koppelGarantieVictron =>
      "Victron poskytuje Modbus TCP tak, jak je, zdarma a bez záruky.";
  @override
  String get koppelGarantieFritz =>
      "AVM na toto rozhraní neposkytuje žádnou záruku a může ho bez ohlášení změnit.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong píše, že toto rozhraní používáte na vlastní riziko a že SunStrong za to nepřebírá žádnou odpovědnost.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber píše, že pro vlastní integrace, jako je tato, nezaručuje stabilitu, podporu ani kompatibilitu.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU píše, že toto rozhraní používáte na vlastní riziko a že se může změnit.";
  @override
  String get vKoppelDruk =>
      "Zařízení odpovídá, ale teď nedává žádná data. Možná se právě spouští. Zkuste to znovu za minutu.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Server $merk žádá aplikaci, aby počkala. Zkuste to znovu za čtvrt hodiny.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Server $merk teď hlásí chybu. S tím sami nic neuděláte. Zkuste to znovu později.";
  @override
  String get vKoppelKaartOnbekend =>
      "Zařízení dává odpověď, kterou aplikace nezná. Klepnutím sem ho vyzkoušíte znovu.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Tohle není hlavní jednotka vašeho systému EcoFlow. Zadejte IP adresu hlavní jednotky.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Váš FRITZ!Box odpovídá, ale teď nevidí žádné FRITZ!Smart Energy 250. Je zapnuté a přihlášené k vašemu FRITZ!Boxu?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Zařízení odpovídá, ale teď nemá čerstvé měření. Podívejte se v aplikaci zařízení, jestli ještě měří.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Započítané dny: $n z $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Vaše panely dodávají asi ${percent(pct)} toho, co aplikace čeká. To je nápadně hodně. Souhlasí počet panelů a výkon jednoho panelu?";
  @override
  String get vWaakhondGrens =>
      "Máte zadaný limit pro dodávku do sítě. Ve slunečných dnech může tento limit vaše panely brzdit. Nižší výroba je pak normální.";
  @override
  String get vCsvLeeg =>
      "Ve vašem deníku zatím nejsou žádná spuštění. Zatím tedy není co sdílet.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Po měsících';
  @override
  String get perMaandTelefoon =>
      'Toto jsou cykly z tohoto telefonu.';
  @override
  String perMaandEerder(String sinds) =>
      'U starších cyklů už aplikace nezná měsíc. Počítají se v části „$sinds“.';
  @override
  String eersteBeurt(String maand) =>
      'První cyklus: $maand';
  @override
  String get balkonOvernemen =>
      'Mám tuto sadu';
  @override
  String get balkonOvernemenUitleg =>
      'Aplikace pak naplánuje vaše spotřebiče podle slunce na této sadě.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum se posouvají hodiny o hodinu. Pak se sem podívejte znovu: čas může být jiný.';
  @override
  String meldTijdTip(String tijd) =>
      'Spotřebiče obvykle zapínáte kolem $tijd. Oznámení může přijít těsně předtím.';
  @override
  String meldTijdZet(String tijd) =>
      'Nastavit oznámení na $tijd';
  @override
  String get nachtMeten =>
      'Spočítat podle elektroměru';
  @override
  String get nachtMetenUitleg =>
      'Odečtěte elektroměr, když jdete spát a když vstanete, i s číslicemi za čárkou. V těch hodinách nezapínejte pračku ani myčku a nenabíjejte auto. Ukazuje dvě hodnoty? Sečtěte je.';
  @override
  String get nachtStandAvond =>
      'Stav před spaním';
  @override
  String get nachtStandOchtend =>
      'Stav ráno';
  @override
  String get nachtUren =>
      'Hodin mezi tím';
  @override
  String nachtUitkomst(String watt) =>
      'Vaše domácnost pak spotřebuje asi $watt.';
  @override
  String get nachtKanNiet =>
      'To nemůže být správně. Zkontrolujte hodnoty a hodiny.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Proto se spustí kolem $echt, a ne v nejlepší chvíli, kolem $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Když časovač nastavíte v $tijd, spustí se v nejlepší chvíli.";
  @override
  String aiMorgenAan(String tijd) =>
      'Zapněte zítra v $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Dnes není vhodná doba pro: $namen.' : 'Zítra není vhodná doba pro: $namen.'} Mezi $van a $tot máte nastaveno, že se nic neplánuje.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: dnes z baterie, od $tijd" : "$name: zítra z baterie, od $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Teď je $kw\u00A0kW navíc, dost pro: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Hodinové ceny jsou tu předpověď (poslední aktualizace: $tijd). Novější teď není, takže ceny mohou být jiné.";
  @override
  String backupLogBestand(String bestand) =>
      "Chybí vám starší záznamy? Pak vyberte „$bestand“. Je z doby, než se deník poškodil.";
  @override
  String get logBeschadigd =>
      "Část vašeho deníku byla poškozená a nešla přečíst. Proto tu mohou chybět starší záznamy. Od teď aplikace počítá dál jako obvykle.";
  @override
  String get opbrengstTitelDag =>
      "Zadat výrobu svých panelů";
  @override
  String get opbrengstVraagDag =>
      "Kolik kWh ukazuje aplikace střídače pro tento den?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Aplikace ten den čekala $verwacht. To je velký rozdíl. Je číslo i den správně? Pak klepněte ještě jednou na „$knop“.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Aplikace teď čeká o ${percent(pct)} méně. Je to kvůli vašim odpovědím na „$vraag“."
      : "Aplikace teď čeká o ${percent(pct)} více. Je to kvůli vašim odpovědím na „$vraag“.";
  @override
  String get tipLijnLijst =>
      "Za teplého slunečného dne pověste prádlo ven místo do sušičky.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "V naměřených hodinách aplikace čekala $kwh slunce.";
  @override
  String csvBereik(int dagen) =>
      "V souboru jsou vaše cykly za posledních $dagen dní.";
  @override
  String bespaardBekend(String bedrag) =>
      "Ušetřeno v cyklech se známou cenou: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Pevné hodiny bez proudu';
  @override
  String get stroomuitvalHint =>
      'Vypínají vám proud podle rozpisu? Zadejte hodiny.';
  @override
  String get stroomuitvalUitleg =>
      'Vypínají vám proud podle rozpisu? Zadejte ty hodiny tady. Aplikace pak v nich nic neplánuje, ani čtvrt hodiny předtím a potom. Změní se rozpis? Upravte ho tady, protože aplikace si ho sama nestahuje.';
  @override
  String get stroomuitvalDagen =>
      'Ve které dny?';
  @override
  String get stroomuitvalNacht =>
      'Trvá to přes půlnoc? Pak vyberte den, kdy to začíná.';
  @override
  String get stroomuitvalGeenDag =>
      'Vyberte aspoň jeden den.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: před spuštěním vypadne proud. Nastavení časovače se tím může ztratit. Raději ho nastavte až po $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Podle rozpisu v slunečných hodinách nejde proud ($uren). Proto na ně aplikace nic neplánuje.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Dnes není vhodná doba pro: $namen. Aplikace nic neplánuje ve vašich hodinách bez proudu ($uren).'
          : 'Zítra není vhodná doba pro: $namen. Aplikace nic neplánuje ve vašich hodinách bez proudu ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Podle rozpisu bez proudu: $uren.';
}
