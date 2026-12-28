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

/// Polski. Informal "ty" (lowercase, as in Android and most Polish apps),
/// imperatives in the second person singular.
class StringsPl extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Słońce jest tylko w godzinach, w których aplikacja nic nie planuje ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Raczej nie będzie wyraźnie słoneczniej ${isToday ? 'w najbliższych dniach' : 'w kolejnych dniach'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Bojler: niech grzeje w tanich godzinach ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Bojler: niech grzeje w najtańszych godzinach ($window).";
  @override
  String get boilerZonderPanelen =>
      "Bojler: niech grzeje w najtańszych godzinach.";
  @override
  String get boilerVoetZonderPanelen =>
      "Nie ustawiaj bojlera poniżej 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Start się przesunął: powiadomienie o $tijd zostało anulowane.";
  @override
  String get pHerinneringMislukt =>
      "Nie udało się ustawić przypomnienia. Spróbuj ponownie.";
  @override
  String get pHeroAllesGeregeld =>
      "Na dziś wszystko załatwione.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Przypomnij mi jutro o $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Jutro o $tijd dostaniesz powiadomienie.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: timer nie sięga tak daleko – ustaw go jutro od $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Ta godzina końca już dziś minęła. Wybierz późniejszą godzinę.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "W systemie $scheme prąd oddany do sieci jest wart mniej więcej tyle, co prąd zużyty na miejscu. Pora liczy się wtedy głównie ze względu na słońce, nie na pieniądze. Godziny słońca zostają.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "W systemie $scheme za prąd oddany do sieci dostajesz stałą stawkę wyższą niż cena prądu z sieci. Zużycie go na miejscu nie daje więc oszczędności, dopóki ten system trwa.";
  @override
  String get terugleverenLevertNiets =>
      "Tutaj nic nie dostajesz za prąd oddany do sieci. Każda kWh zużyta na miejscu oszczędza pełną cenę prądu.";
  @override
  String get terugleverenMinder =>
      "Tutaj za prąd oddany do sieci dostajesz mniej, niż kosztuje prąd z sieci. Zużycie go na miejscu się więc opłaca.";
  @override
  String get terugkoopEigen =>
      "Tutaj zapłata za energię oddaną do sieci jest w twojej własnej umowie ze sprzedawcą. Wpisz ją przy swoich cenach ($instellingen → $stroomEnPrijs), a aplikacja pokaże, ile daje zużywanie własnej energii.";
  @override
  String get regelPiekNetbedrijf =>
      "Część opłaty sieciowej zależy od tego, ile prądu zużywasz naraz. Sposób pomiaru wybiera twój operator sieci. Wiele dużych urządzeń naraz zwykle ją podnosi.";
  @override
  String get regelPiekBlokken =>
      "Część opłaty sieciowej zależy od uzgodnionej mocy w każdym bloku czasowym. To średnia z twoich pięciu najwyższych kwadransów w każdym bloku, mierzona od października do września. Powyżej niej płacisz dodatkowo za nadwyżkę. Wiele dużych urządzeń naraz ją podnosi. Możesz poprosić operatora sieci o zmianę uzgodnionej mocy.";
  @override
  String get piekNotitieAlgemeen =>
      "Po kolei, nie naraz: tak twoje najwyższe zużycie zostaje niskie, a z nim część opłaty sieciowej.";
  const StringsPl();

  @override
  String get zonnig => 'Słoneczny dzień';
  @override
  String get wisselend => 'Częściowo słonecznie';
  @override
  String get weinigZon => 'Mało słońca';

  @override
  String get vandaag => 'Dziś';
  @override
  String get morgen => 'Jutro';
  @override
  String get besteMoment => 'Słońce na twoich panelach';

  @override
  String get deelKnop => 'Wyślij domownikom';
  @override
  String get deelOnderwerp => 'Plan słoneczny z SunMoment';
  @override
  String get deelVoet => 'Szacunek SunMoment na podstawie prognozy pogody.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Dziś' : 'Jutro'} ${sunny ? 'słonecznie' : 'częściowo słonecznie'}, '
      'najlepsza pora $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: włącz teraz, gotowe około $klaar.'
      : '$naam: start $start, gotowe około $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Dziś' : 'Jutro'} nie ma dobrej pory na duże urządzenia.';
  @override
  String get geenVerwachting =>
      'Nie ma jeszcze prognozy na ten dzień. Sprawdź później.';
  @override
  String get bewaarDeWas => 'Jeśli nie może czekać: głównie prąd z sieci. Jeśli możesz, wybierz program eco: zużywa mniej prądu.';

  @override
  String weekdagKort(int weekday) =>
      const ['Pn', 'Wt', 'Śr', 'Cz', 'Pt', 'So', 'Nd'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'poniedziałek',
        'wtorek',
        'środa',
        'czwartek',
        'piątek',
        'sobota',
        'niedziela',
      ][weekday - 1];

  /// The weekday after "do" (genitive): "do środy".
  String _weekdagDo(int weekday) => const [
        'poniedziałku',
        'wtorku',
        'środy',
        'czwartku',
        'piątku',
        'soboty',
        'niedzieli',
      ][weekday - 1];

  @override
  String get komendeDagen => 'Najbliższe dni';
  @override
  String get besteLabel => 'najlepszy';
  @override
  String get weekOnzeker => 'Im dalej, tym mniej pewnie.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Zaczekaj z praniem do ${isTomorrow ? 'jutra' : _weekdagDo(weekday)}: '
      'wtedy więcej słońca, około $venster '
      '(${onzeker ? 'jeszcze niepewne' : 'szacunek'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Raczej nie będzie wyraźnie słoneczniej '
      '${isToday ? 'w najbliższych dniach' : 'w kolejnych dniach'}. Jeśli pranie '
      'nie może czekać, ${isToday ? 'dziś' : 'jutro'} około $venster masz '
      'najlepszą szansę (częściowo na własnym prądzie).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Zaczekaj z praniem do ${_weekdagDo(weekday)}${onzeker ? ' (jeszcze niepewne)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Najlepsza szansa: $venster';
  @override
  String get kanaalWeek => 'Najlepszy dzień na pranie (zima)';
  @override
  String get kanaalWeekUitleg =>
      'Niedziela wieczorem: najlepszy dzień na pranie w tygodniu, w ciemniejszej połowie roku';
  @override
  String weekTitel(int weekday) =>
      'Najlepszy dzień na pranie: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Najwięcej słońca około $venster. Jeszcze niepewne: sprawdź tego dnia rano.';
  @override
  String get weerdata =>
      'Dane pogodowe: Deutscher Wetterdienst (DWD), globalny model ICON, licencja CC BY 4.0, zamienione przez SunMoment na własne pliki pogodowe (Bunny.net). Na Androidzie czasem jako zapas przez Bright Sky. Dla części miejsc także DMI (HARMONIE DINI) i ECMWF (IFS open data), licencja CC BY 4.0, a w Stanach Zjednoczonych NOAA (HRRR). Przeliczone na prąd słoneczny przez SunMoment. Typowy rok słoneczny dla danego miejsca: PVGIS, © Unia Europejska.';
  @override
  String get opnieuw => 'Spróbuj ponownie';
  @override
  String get brandveilig =>
      'Dla bezpieczeństwa lepiej nie uruchamiaj urządzeń, gdy śpisz lub nie ma cię w domu. Używaj timera tylko wtedy, gdy jest to bezpieczne dla twojego urządzenia. Zadbaj o działający czujnik dymu.';
  @override
  String get teZonnig => 'Zbyt optymistyczna';
  @override
  String get klopte => 'Mniej więcej tak';
  @override
  String get teSomber => 'Zbyt pesymistyczna';
  @override
  String get bedanktKalibratie => 'Dziękujemy. Prognoza się dostosuje.';
  @override
  String get batterijNotitie =>
      'Z magazynem energii pora ma mniejsze znaczenie: magazyn i tak gromadzi nadwyżkę.';
  @override
  String get stekkerbatterijNotitie =>
      'Z magazynem na wtyczkę pora nadal ma znaczenie: przy grzaniu wody pralka i zmywarka pobierają dużo więcej, niż daje magazyn.';
  @override
  String get capaciteitNotitie =>
      'Jedno po drugim, nie naraz: tak twoja moc szczytowa, od której we Flandrii zależy opłata, zostaje niska.';
  @override
  String get piekNotitie =>
      'Po kolei, nie naraz: tak twój najwyższy szczyt w miesiącu zostaje niski.';
  @override
  String verouderdeData(String tijd) =>
      'Brak połączenia – ostatnia prognoza: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Nie ma jeszcze nowej prognozy – ostatnia prognoza: $tijd.';
  @override
  String get taalEnWeergave => 'Język i wygląd';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Jeden kierunek może mieć najwyżej $max ${_plural(max, one: 'panel', few: 'panele', many: 'paneli')}. Najpierw usuń panele z części dachu.';
  @override
  String get taalMeertalig => 'Język · Language';
  @override
  String get waarPanelen => 'Gdzie są twoje panele?';
  @override
  String get panelenOpDak => 'Na dachu';
  @override
  String get panelenDakStekker => 'Dach + panele balkonowe';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof na dachu + $plug ${_plural(plug, one: 'balkonowy', few: 'balkonowe', many: 'balkonowych')}, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Dach';
  @override
  String get stekkerDeel => 'Panele balkonowe';
  @override
  String deel(int n) => 'Część $n';
  @override
  String get geenAutoBoiler => 'Bez auta i bojlera';
  @override
  String get omvormerVraag => 'Moc twojego mikrofalownika';
  @override
  String get omvormerUitleg => 'Ile watów może oddawać twój zestaw? '
      'Znajdziesz to na mikrofalowniku lub w instrukcji.';
  @override
  String get grpApp => 'Aplikacja';
  @override
  String panelenAantal(int n) => '$n ${_plural(n, one: 'panel', few: 'panele', many: 'paneli')}';
  @override
  String get timerBereikHint => 'Sprawdź, do ilu godzin da się ustawić, np. 24\u00A0godz.';
  @override
  String get checkGeplandUit =>
      'Brak zaplanowanego porannego powiadomienia: jest wyłączone. Włącz je w '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Brak zaplanowanego porannego powiadomienia: telefon jest w innej strefie '
      'czasowej niż twoje panele.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Ostatnia aktualizacja w tle: $tijd. To za dawno: '
      'Android wstrzymuje aplikację.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer ustawiony';
  @override
  String get alleenStekker => 'Tylko panele balkonowe';
  @override
  String get stekkerStand => 'Jak są zamontowane?';
  @override
  String get dakRechtop => 'Pionowo (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Później: $naam o $tijd';
  @override
  String get heroAllesAan => 'Wszystko włączone. Reszta zrobi się sama.';
  @override
  String get statusStraks => 'Później';
  @override
  String get statusVoorbij => 'Minęło';
  @override
  String boilerKlok(String from, String to) =>
      'Bojler: ustaw programator czasowy na $from⁠–⁠$to. Ta pora pasuje na najbliższe tygodnie.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Bojler: ustaw teraz programator czasowy na $from⁠–⁠$to.'
      '${clockChanged ? ' Zegary zostały przestawione o godzinę.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Gotowe';
  @override
  String get boilerKlokSeizoen =>
      'Bojler: w tych tygodniach za mało słońca. Niech grzeje w nocy.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Dziś wystarczy słońca.' : 'Jutro wystarczy słońca.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Dziś' : 'Jutro'} dla bojlera zostaje trochę słońca: reszta z sieci.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Dziś' : 'Jutro'} dla bojlera zostaje mało słońca: bierze prąd z sieci.';
  @override
  String stapVan(int n, int total) => 'Krok $n z $total';
  @override
  String besparingKop(String amount) => 'Około $amount rocznie';
  @override
  String get besparingModelKort =>
      'Od 2027 r., jeśli pralka, zmywarka i suszarka pracują na prądzie '
      'z własnych paneli (przeciętne gospodarstwo domowe).';
  @override
  String get besparingModelExtra =>
      'Z elektrycznym bojlerem lub autem elektrycznym może to być '
      '40⁠–⁠370 € rocznie.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Pralka, zmywarka i suszarka mogą razem przesunąć około '
      '$kwh kWh rocznie na słoneczne godziny. Kilowatogodzina zużyta '
      'samemu jest warta około $gap więcej niż oddana do sieci.';
  @override
  String get besparingAlgemeenExtra =>
      'Z elektrycznym bojlerem lub autem elektrycznym może to być dużo więcej.';
  @override
  String get wattPerPaneelKort => 'Moc panelu w W (z oferty, np. 430)';
  @override
  String get codeGekopieerd => 'Kod skopiowany.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widżet należy do pełnej wersji.";
  @override
  String get beurtenVolledig =>
      "Liczenie uruchomień należy do pełnej wersji.";
  @override
  String get autoBoilerVolledig =>
      "Auto i bojler należą do pełnej wersji.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Koniec okresu próbnego: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Potem powiadomienia już nie przychodzą.";
  @override
  String get meldingenVolledig => 'Powiadomienia są w pełnej wersji.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panele są teraz skierowane na północ, jak zwykle w tym miejscu.'
      : 'Panele są teraz skierowane na południe, jak zwykle w tym miejscu.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Wieczorne powiadomienie jest teraz włączone ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'wczoraj o $tijd';

  @override
  String get wasmachine => 'Pralka';
  @override
  String get vaatwasser => 'Zmywarka';
  @override
  String get wasdroger => 'Suszarka';

  @override
  String eindtijd(String tijd) => 'Ustaw godzinę zakończenia na $tijd';
  @override
  String startOm(String tijd) => 'Włącz o $tijd';
  @override
  String get momentVoorbij =>
      'Za późno na pełny cykl na prądzie ze słońca.';
  @override
  String get zetNuAan => 'Włącz teraz';
  @override
  String get geenApparaten =>
      'Wybierz tutaj: $instellingen → $grpApparaten, które urządzenia planować.';
  @override
  String get drogerNaThuiskomst =>
      'Suszarkę planujemy tylko wtedy, gdy ktoś jest w domu, a według twoich ustawień w najbardziej słonecznej części dnia nikogo nie ma.';
  @override
  String get alleenAlsThuis =>
      'Te urządzenia planujemy tylko wtedy, gdy ktoś jest w domu, a według twoich ustawień w najbardziej słonecznej części dnia nikogo nie ma.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Twój timer jeszcze tak daleko nie sięga. Ustaw go jutro, od $tijd.'
      : 'Twój timer jeszcze tak daleko nie sięga. Ustaw go od $tijd.';
  @override
  String get timerMorgenochtend =>
      'Twój timer jeszcze tak daleko nie sięga. Ustaw go jutro rano.';

  /// After "za" and "na" (accusative): "za 1 godzinę", "za 2 godziny",
  /// "za 5 godzin", "za 6,5 godziny".
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m != 0 && h == 0) return 'pół godziny';
    if (m != 0) return '$h,5\u00A0godziny';
    return '$h\u00A0${_plural(h, one: 'godzinę', few: 'godziny', many: 'godzin')}';
  }

  @override
  String urenKort(int h) => '$h\u00A0godz.';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Najlepszy moment dla twoich urządzeń';
  @override
  String get welkomUitleg =>
      "Rano aplikacja mówi ci, na ile godzin ustawić timer. Jeśli masz panele słoneczne, w słoneczny dzień urządzenie działa wtedy na twoim własnym słońcu: prądzie z twoich własnych paneli. Jeśli masz tanie godziny, aplikacja je pokaże.";
  @override
  String get welkomAutoBoiler => "To działa też dla twojego auta elektrycznego i bojlera.";
  @override
  String get besparingModel =>
      'Od 2027 r. przeciętne gospodarstwo domowe z panelami słonecznymi '
      'oszczędza szacunkowo 10⁠–⁠70 € rocznie, gdy pralka, '
      'zmywarka i suszarka pracują na prądzie z własnych paneli. Z elektrycznym '
      'bojlerem lub autem elektrycznym może to być 40⁠–⁠370 € rocznie.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Pralka, zmywarka i suszarka mogą razem przesunąć około '
      '50⁠–⁠220 kWh rocznie na słoneczne godziny. Kilowatogodzina '
      'zużyta samemu jest warta około $gap więcej niż oddana do sieci. To około '
      '$perYear rocznie. Z elektrycznym bojlerem lub autem elektrycznym może to '
      'być dużo więcej.';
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
    if (iso == 'PLN') return '$amount zł';
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$amount $iso';
  }

  @override
  String get besparingZonderBedrag =>
      'Pralka, zmywarka i suszarka mogą razem przesunąć około '
      '50⁠–⁠220 kWh rocznie na słoneczne godziny. Ile to daje, '
      'zależy od różnicy między ceną prądu a tym, ile dostajesz za prąd '
      'oddany do sieci.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'W starym systemie rozliczeń ($scheme) prąd oddany do sieci rozlicza się z prądem pobranym '
      'z sieci. Praca na prądzie ze słońca oszczędza więc niewiele na rachunku, dopóki '
      'ten system obowiązuje.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Czy nadal masz stary system rozliczeń ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Nowe instalacje nie mogą już do niego dołączyć. Włącz, jeśli twoja instalacja nadal z niego korzysta: wtedy aplikacja go uwzględnia.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Włączone: aplikacja nie daje już porad finansowych, bo przy tym systemie pora dnia niewiele zmienia na rachunku. Godziny słońca zostają.';
  @override
  String get land => 'Kraj';
  @override
  String get plaats => 'Miejscowość';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Holandia',
        Country.be => 'Belgia',
        Country.de => 'Niemcy',
        Country.at => 'Austria',
        Country.ch => 'Szwajcaria',
        Country.li => 'Liechtenstein',
        Country.lu => 'Luksemburg',
        Country.gb => 'Wielka Brytania',
        Country.fr => 'Francja',
        Country.dk => 'Dania',
        Country.world => 'Inny kraj',
      };

  @override
  String get stap1Titel => 'Gdzie są twoje panele?';
  @override
  String get stap1Uitleg => "Do pogody i cen prądu w twojej okolicy. Bez adresu, bez GPS: wystarczy miejscowość w pobliżu.";
  @override
  String get weerdataKort =>
      'Pogoda: DWD (CC BY 4.0), przeliczona na prąd słoneczny przez SunMoment.';
  @override
  String get opbrengstLink =>
      'Czy szacunek się zgadza? Wpisz wczorajszą produkcję';
  @override
  String get ritmeVraag => 'Jak często chcesz dostawać powiadomienie?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Około 2 razy w tygodniu',
        NudgeRhythm.some => 'Około 3 razy w tygodniu',
        NudgeRhythm.every => 'Każdego słonecznego dnia',
      };
  @override
  String get ritmeUitleg =>
      'Aplikacja wybiera najbardziej słoneczne z najbliższych dni. Jedno powiadomienie obejmuje wszystkie twoje urządzenia.';
  @override
  String get meldingSub => 'W najbardziej słoneczne dni.';
  @override
  String startRond(String tijd) => 'Start około $tijd';
  @override
  String get thuiskomVraag => 'Kiedy zwykle ktoś wraca do domu?';
  @override
  String get thuiskomWisselt => 'To się zmienia';
  @override
  String get thuiskomAnderUur => 'Inna godzina…';
  @override
  String get thuiskomUitleg =>
      'Wtedy pranie będzie gotowe, gdy wrócisz, a i tak zrobi się na prądzie ze słońca. Suszarka pracuje tylko wtedy, gdy ktoś jest w domu.';
  @override
  String proefNog(int days) =>
      'Bezpłatny okres próbny: jeszcze $days ${_plural(days, one: 'dzień', few: 'dni', many: 'dni')}';
  @override
  String proefEindigtOm(String tijd) =>
      "Bezpłatny okres próbny: kończy się dziś o $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Bezpłatny okres próbny: kończy się jutro o $tijd";
  @override
  String get proefVoorbijTitel => 'Twój bezpłatny okres próbny się skończył';
  @override
  String koopKnop(String? price) => price == null ? 'Kup' : 'Kup za $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Już kupione? Przywróć zakup.";
  @override
  String get gekocht => 'Kupione. Dziękujemy za wsparcie.';
  @override
  String get koopMislukt => 'Zakup się nie udał. Spróbuj ponownie później.';
  @override
  String get koopWacht =>
      'Płatność jest jeszcze przetwarzana. To może chwilę potrwać.';
  @override
  String get winkelWeg =>
      'Sklep Play jest teraz niedostępny. Otwórz Sklep Play, sprawdź, czy jest tam zalogowane twoje konto, i spróbuj ponownie.';
  @override
  String get geenAankoop => "Nie znaleziono zakupu na tym koncie Google. Zakup na innym koncie? Wybierz to konto w Sklepie Play i dotknij jeszcze raz.";
  @override
  String get huisTitel => 'Domownicy';
  @override
  String get huisUitleg =>
      'Połącz telefony w domu. Wtedy karta tygodnia liczy cykle wszystkich na własnym słońcu, a ty widzisz, co ktoś już włączył. Wszystko jest zaszyfrowane; nie możemy tego odczytać.';
  @override
  String get huisStart => 'Pokaż mój kod';
  @override
  String get huisCodeUitleg =>
      'Wyślij ten kod na drugi telefon i wpisz go tam: otwórz $instellingen, potem $grpApp, potem $huisTitel, potem $huisHebCode. Nie udostępniaj go nikomu innemu: każdy, kto ma kod, widzi twoją miejscowość i ustawienia i może zmieniać to, co udostępniacie.';
  @override
  String get huisCodeDelen => 'Udostępnij kod';
  @override
  String get huisHebCode => 'Mam kod';
  @override
  String get huisCodeVeld => 'Kod od domownika';
  @override
  String get huisCodeFout =>
      'Ten kod jest nieprawidłowy. Dotknij „$huisScan” i skieruj aparat na kod QR na drugim telefonie albo skopiuj cały kod i dotknij „$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'To jest kod tego telefonu. Wpisz kod z drugiego telefonu.';
  @override
  String get huisKoppelenMislukt =>
      'Nie udało się połączyć. Sprawdź połączenie z internetem i spróbuj ponownie.';
  @override
  String get huisGeenCodeOpKlembord =>
      'W schowku nie ma kodu do połączenia. Skopiuj cały kod i wklej go ponownie.';
  @override
  String get huisBezigBijwerken =>
      'Aktualizowanie…';
  @override
  String get huisPlakken => 'Wklej';
  @override
  String get huisKoppelen => 'Połącz';
  @override
  String get huisWelGekoppeld => 'Połączono.';
  @override
  String get huisOntkoppelen => 'Rozłącz';
  @override
  String get huisOntkoppelenVraag =>
      'Rozłączyć? Inne telefony nie będą już widzieć twoich cykli. To, co już dotarło, zostaje.';
  @override
  String get huisNietGekoppeld => 'Nie połączono';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: kod do połączenia';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Jeszcze nie połączono. Udostępnij kod na drugi telefon.'
      : 'Połączono z $others ${_plural(others, one: 'innym telefonem', few: 'innymi telefonami', many: 'innymi telefonami')}';
  @override
  String huisLaatst(String when) => 'Ostatnia aktualizacja: $when';
  @override
  String huisBericht(String code) =>
      'Połącz swój SunMoment z moim: $instellingen, potem $grpApp, potem $huisTitel, potem $huisHebCode. Nie udostępniaj tego kodu nikomu innemu.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Razem: ${_plural(runs, one: 'raz', few: '$runs razy', many: '$runs razy')} na prądzie z własnych paneli w tym tygodniu';
  @override
  String get widgetProefVoorbij => 'Koniec okresu próbnego · otwórz SunMoment';
  @override
  String get volledigTitel => 'SunMoment – pełna wersja';
  @override
  String get eenmalig => 'Płacisz raz, bez abonamentu.';
  @override
  String get geenPlaatsGevonden =>
      'Nie znaleziono miejscowości. Spróbuj większej miejscowości w pobliżu.';
  @override
  String get schattingBewolking =>
      'Nasze źródło pogody nie ma tu pomiarów nasłonecznienia. Szacujemy słońce na podstawie zachmurzenia, więc jest to mniej dokładne.';
  @override
  String get aantalPanelen => 'Liczba paneli';
  @override
  String get richting => 'W którą stronę są skierowane panele?';
  @override
  List<String> get compass => const [
        // Chips are narrow: the diagonals short, read aloud in full.
        'Pn',
        'Pn-W',
        'Wsch',
        'Pd-W',
        'Pd',
        'Pd-Z',
        'Zach',
        'Pn-Z',
      ];
  @override
  List<String> get compassLong => const [
        'Północ',
        'Północny wschód',
        'Wschód',
        'Południowy wschód',
        'Południe',
        'Południowy zachód',
        'Zachód',
        'Północny zachód',
      ];
  @override
  String get tweedeKant => 'W którą stronę są skierowane panele po drugiej stronie?';
  @override
  String get meerDakvlakken => 'Panele w więcej niż jednym kierunku';
  @override
  String get meerDakvlakkenUitleg =>
      'Na przykład wschód i zachód albo dach płaski i skośny.';
  @override
  String dakvlak(int n) => 'Część dachu $n';
  @override
  String get dakvlakToevoegen => 'Dodaj część';
  @override
  String get dakvlakWeghalen => 'Usuń część';
  @override
  String get weergave => 'Wygląd';
  @override
  String get themaSysteem => 'Jak w telefonie';
  @override
  String get themaLicht => 'Jasny';
  @override
  String get themaDonker => 'Ciemny';
  @override
  String get verdelingVraag => 'Ile paneli jest po każdej stronie?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'panel', few: 'panele', many: 'paneli')} · '
      '$kant2: $n2 ${_plural(n2, one: 'panel', few: 'panele', many: 'paneli')}';
  @override
  String get soortDak => 'Rodzaj dachu';
  @override
  String get dakSchuin => 'Skośny (${approx('35°')})';
  @override
  String get dakPlat => 'Płaski (${approx('12°')})';
  @override
  String get dakSteil => 'Stromy (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Jeśli to wpiszesz, aplikacja będzie liczyć dokładniej dla twoich paneli. Ile kWh wyprodukowały w zeszłym roku? Znajdziesz to w aplikacji falownika.';
  @override
  String get jaarOpbrengstKort => 'Produkcja z zeszłego roku (opcjonalnie)';
  @override
  String get jaarOpbrengstFout => 'Wpisz liczbę całkowitą, na przykład 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'To nietypowa liczba dla tych paneli. Sprawdź liczbę zer.';
  @override
  String get batterijVraag => 'Czy masz magazyn energii na prąd ze słońca?';
  @override
  String get batterijNee => 'Nie';
  @override
  String get batterijThuis => 'Domowy magazyn energii';
  @override
  String get batterijStekker => 'Magazyn na wtyczkę';
  @override
  String get batterijStekkerUitleg => 'Masz oba? Wybierz oba.';
  @override
  String get stap3Titel => 'Które urządzenia mają pracować na prądzie ze słońca?';
  @override
  String get timerVraag => 'Jaki timer ma twoja pralka?';
  @override
  String get timerVraagVaatwasser => 'Jaki timer ma twoja zmywarka?';
  @override
  String get zelfdeTimerVaatwasser => 'Zmywarka ma taki sam timer jak pralka';
  @override
  String get timerVraagDroger => 'Jaki timer ma twoja suszarka?';
  @override
  String get zelfdeTimerDroger => 'Suszarka ma taki sam timer jak pralka';
  @override
  String get eigenApparaatToevoegen => 'Dodaj własne urządzenie';
  @override
  String get eigenApparaatAanpassen => 'Twoje urządzenie';
  @override
  String get eigenVoorbeelden => 'Szybki wybór:';
  @override
  String get eigenNaam => 'Nazwa';
  @override
  String get eigenNaamHint => 'Np. automat do chleba';
  @override
  String get eigenVermogen => 'Ile watów? Sprawdź na tabliczce znamionowej urządzenia.';
  @override
  String get eigenDuur => 'Jak długo pracuje?';
  @override
  String get eigenPiekDuur => 'Jak długo trwa najbardziej energochłonna część?';
  @override
  String get eigenPiekVraag => 'Kiedy pobiera najwięcej prądu?';
  @override
  String get eigenPiekGelijk => 'Mniej więcej tyle samo przez cały czas';
  @override
  String get eigenPiekBegin => 'Głównie na początku (nagrzewanie)';
  @override
  String get eigenTimerVraag => 'Jaki ma timer?';
  @override
  String get eigenWegVraag => 'Czy może pracować, gdy nikogo nie ma w domu?';
  @override
  String get eigenNietVoor =>
      'Nie dla grzejnika, płyty kuchennej, frytkownicy ani żelazka: nie powinny być włączone bez nadzoru.';
  @override
  String get weghalen => 'Usuń';
  @override
  String get wijzigingenBewaren => 'Zachować zmiany?';
  @override
  String get weggooien => 'Odrzuć';
  @override
  String get voorbeeldEbike => 'Akumulator e-roweru';
  @override
  String get voorbeeldOntvochtiger => 'Osuszacz powietrza';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0godzina', few: '$h\u00A0godziny', many: '$h\u00A0godzin');
    final ms = _plural(m, one: '$m\u00A0minuta', few: '$m\u00A0minuty', many: '$m\u00A0minut');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs i $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h godz.' : '$h godz. $m min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Gotowe za … godz.';
  @override
  String get timerStartOver => 'Start za … godz.';
  @override
  String get timerEindtijd => clockTexts('Godzina zakończenia (np. gotowe o 14:00)');
  @override
  String get timerGeen => 'Brak timera';
  @override
  String get timerBereik => 'Na ile godzin najdłużej da się ustawić timer?';
  @override
  String get thuisVraag =>
      'Czy w ciągu dnia zwykle ktoś jest w domu, żeby włączyć urządzenia?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Tak: aplikacja wybiera najbardziej słoneczną porę dla każdego '
          'urządzenia. Włączasz je samodzielnie lub używasz timera. Suszarka też może '
          'pracować w ciągu dnia.'
      : 'Nie: pralka i zmywarka dostają ustawienie timera, więc pracują na '
          'słońcu, gdy cię nie ma. Suszarka czeka, aż będziesz w domu: '
          'bezpieczniej jest być na miejscu, gdy pracuje. Dzięki wieczornemu '
          'powiadomieniu już wieczorem wiesz, jak ustawić timer.';
  @override
  String get infoStekkerTitel => 'Co to są panele balkonowe?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Panele balkonowe (elektrownia na wtyczkę) to kilka paneli, które '
      'samodzielnie podłączasz do gniazdka. ${general ? 'Ile watów wolno, zależy od kraju.' : 'Razem mogą oddawać najwyżej $watts\u00A0W.'}\n\n'
      'W pytaniu „$omvormerVraag” wybierz, ile watów może oddawać twój zestaw. '
      'Masz też panele na dachu? Wtedy dotyczy to tylko paneli balkonowych, '
      'nie dachu.';
  @override
  String get infoBatterijTitel => 'Domowy magazyn czy magazyn na wtyczkę?';
  @override
  String get infoBatterij =>
      'Domowy magazyn energii: duży akumulator (często 5 do 15\u00A0kWh), który '
      'podłącza instalator. W ciągu dnia gromadzi dużą część twojego prądu ze słońca.\n\n'
      'Magazyn na wtyczkę: mniejszy akumulator (często 1 do 3\u00A0kWh), który '
      'podłączasz samodzielnie do gniazdka. Zwykle oddaje najwyżej 800\u00A0W. Ile watów wolno, zależy od kraju.\n\n'
      'Możesz mieć oba. Wtedy wybierz oba.\n\n'
      'Co to znaczy dla aplikacji? Z domowym magazynem pora ma mniejsze '
      'znaczenie: magazyn i tak gromadzi nadwyżkę. Z samym magazynem na '
      'wtyczkę pora nadal ma znaczenie: pralka przy grzaniu wody pobiera '
      'około 2000\u00A0W, dużo więcej, niż daje magazyn.\n\n'
      'Brak prądu? Magazyn energii zasila dom tylko wtedy, gdy zainstalowano go z wyjściem zasilania awaryjnego. Zapytaj instalatora.';
  @override
  String get infoThuisTitel => 'Dlaczego to pytanie?';
  @override
  String get infoThuis =>
      'Twoja odpowiedź zmienia plan tak:\n\n'
      '• Tak: aplikacja wybiera najbardziej słoneczną porę dla każdego '
      'urządzenia. Włączasz je samodzielnie lub używasz timera.\n\n'
      '• Nie: pralka i zmywarka dostają ustawienie timera, więc pracują na '
      'słońcu, gdy cię nie ma. Suszarkę aplikacja planuje tylko wtedy, gdy '
      'jesteś w domu: tak jest bezpieczniej. Dzięki wieczornemu powiadomieniu '
      'już wieczorem wiesz, jak ustawić timer.\n\n'
      '• W ciągu dnia twoja lodówka, router i inne urządzenia też zużywają prąd ze słońca. '
      'Zostaje go wtedy mniej dla pralki. '
      'Gdy ktoś jest w domu, to zużycie jest wyższe: aplikacja liczy około 400\u00A0watów, inaczej 250\u00A0watów. '
      'Dlatego aplikacja planuje wtedy trochę ostrożniej.';
  @override
  String get auto2Vraag => "Czy ładujesz w domu także drugie auto elektryczne?";
  @override
  String get auto2ThuisVraag => "Kiedy drugie auto stoi w dzień pod domem?";
  @override
  String get auto2Uitleg =>
      "Drugie auto dostaje słońce, które zostaje, gdy ładuje się pierwsze. Tanie godziny i powiadomienie dotyczą pierwszego auta.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Drugie auto: ustaw prąd ładowania na $amps\u00A0A, od $from do $to. Około $kwh\u00A0kWh z twojego dachu.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Drugie auto: jednak stoi w domu? Wtedy od $from do $to, $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Drugie auto: dziś po pierwszym aucie zostaje za mało słońca."
      : "Drugie auto: jutro po pierwszym aucie zostanie za mało słońca.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: ustaw w ładowarce lub aplikacji auta $amps A (prąd ładowania), od $from do $to. Około $kwh kWh z twojego dachu.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Auto i bojler' : (car ? 'Auto elektryczne' : 'Bojler');
  @override
  String get autoNiet =>
      'Auto: dziś zostało za mało słońca. Ładuj, kiedy ci pasuje.';
  @override
  String get autoVoorbij =>
      'Auto: dzisiejsze słońce już minęło. Ładuj, kiedy ci pasuje.';
  @override
  String get boilerVoet =>
      "Zimą za mało ciepłej wody? Dodaj drugi blok w nocy. Nie ustawiaj bojlera poniżej 60\u00A0°C.";
  @override
  String get autoVraag => 'Czy ładujesz w domu auto elektryczne?';
  @override
  String get autoGeen => 'Nie';
  @override
  String get auto1Fase => "Tak, jednofazowo (1\u00A0faza)";
  @override
  String get auto3Fasen => "Tak, trójfazowo (3\u00A0fazy)";
  @override
  String get ampVraag =>
      "Iloma amperami na fazę ładuje się twoje auto? Wybierz niższą wartość z auta i ładowarki.";
  @override
  String get boilerVraag =>
      'Czy masz bojler z programatorem czasowym albo pompę ciepła z zasobnikiem ciepłej wody?';
  @override
  String get boilerGeen =>
      "Nie albo nie wiem";
  @override
  String get boilerElektrisch => 'Bojler elektryczny';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Bojler solarny z grzałką elektryczną';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Pompa ciepła do ciepłej wody użytkowej z własnym programem czasowym";
  @override
  String get ja => 'Tak';
  @override
  String get nee => 'Nie';
  @override
  String get meldingKnop => 'Powiadamiaj mnie w słoneczne dni';
  @override
  String get zonderMelding => 'Pokaż mój plan';
  @override
  String get verder => 'Dalej';
  @override
  String get terug => 'Wstecz';
  @override
  String get klaar => 'Gotowe';

  @override
  String get instellingen => 'Ustawienia';
  @override
  String get meldingen => 'Powiadomienia';
  @override
  String get ochtendmelding => 'Powiadomienie poranne';
  @override
  String get tijdOchtendmelding => 'Godzina porannego powiadomienia';
  @override
  String get tijdAvondmelding => 'Godzina wieczornego powiadomienia';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Wybierz godzinę od 16:00. Powiadomienie znika o północy; plan jest potem w aplikacji.');
  @override
  String get avondmelding => 'Powiadomienie wieczorne: plan na jutro';
  @override
  String get privacyBronnen => 'Prywatność i źródła';
  @override
  String get privacyTekst =>
      'Nie potrzebujesz konta, a aplikacja nie wysyła nam niczego, co moglibyśmy przeczytać. Dociera do nas tylko wiadomość z opinią, którą wyślesz samodzielnie.\n\nPo prognozę pogody twój telefon zwraca się sam (dane służb meteorologicznych, np. niemieckiej DWD). Prognoza dotyczy twojego miejsca, a aplikacja łączy ją z twoimi panelami, dachem i urządzeniami. W każdym kraju aplikacja najpierw pyta nasze własne pliki pogodowe w Bunny.net (europejska firma). Aby twoja lokalizacja pozostała prywatna, telefon pobiera tam pogodę dla dużego regionu. Z niej telefon sam wybiera prognozę dla twojego miejsca, kwadratu około 10 km. Dzięki temu nikt nie wie, gdzie mieszkasz, a prognoza i tak jest lokalna. Jeśli nasze pliki pogodowe zawiodą, telefon z Androidem pyta Bright Sky. Aplikacja wysyła wtedy twoją lokalizację, zaokrągloną do obszaru około 10 km. Jak przy każdym zapytaniu w internecie, pytana usługa pogodowa widzi twój adres IP.\n\nNa iPhonie lub iPadzie aplikacja pobiera pogodę tylko z naszych własnych plików pogodowych w Bunny.net, w każdym kraju.\n\nBez połączenia wszystkie twoje ustawienia zostają w telefonie. Jeśli połączysz domowników, twoje cykle przechodzą zaszyfrowane przez nasz mały skrypt w Bunny.net; nie możemy ich odczytać. Jeśli połączysz domowników, przesyłane są też zaszyfrowane ustawienia twojego domu (np. miejscowość, dach, urządzenia i umowa), żeby domownik mógł je przejąć jednym przyciskiem. Nie możemy ich odczytać. Przechodzi też informacja, które urządzenie oznaczono dziś jako Już zrobione. To nigdy nie liczy się jako oszczędność.\n\nPrzy umowie dynamicznej telefon pobiera też z Bunny.net plik cen twojej strefy cenowej. W Australii (poza Australią Zachodnią i Terytorium Północnym) jest to plik twojego regionu NEM. Gdy w Danii wybierzesz operatora sieci, pobiera też jego plik taryf. Twoja miejscowość nie jest wysyłana. Przy każdym zapytaniu, także na Androidzie, usługa widzi twój adres IP, jak przy każdej stronie internetowej.';
  @override
  String get privacyTekstKoppelen =>
      "Jeśli połączysz licznik, falownik lub baterię, twój telefon odczytuje je tylko wtedy, gdy aplikacja jest otwarta: zwykle bezpośrednio w twojej sieci Wi-Fi, w przypadku kilku marek przez usługę producenta, z kluczem, który samodzielnie tam tworzysz. Ten klucz trafia tylko do tego producenta, nie do nas. Jeśli połączysz też domowników, adres urządzenia (bez klucza) i jego pomiary są przesyłane zaszyfrowane.";
  @override
  String get privacyVerklaring => 'Pełna polityka prywatności';
  @override
  String get ossLicenties => 'Licencje open source';
  @override
  String get weerdataLicentie => 'Licencja danych pogodowych (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Powiadomienia SunMoment są wyłączone. Włącz je w ustawieniach aplikacji.';

  @override
  String klaarRond(String tijd) => 'gotowe około $tijd, gdy wracasz do domu';

  @override
  String get gedaan => 'Włączone';
  @override
  String get widgetMeerApparaten => 'Więcej urządzeń';
  @override
  String mijlpaal(int n) =>
      'Kamień milowy: już $n. raz na prądzie z własnych paneli.';
  @override
  String zonweek(int n) => n == 0
      ? 'W tym tygodniu jeszcze nic na prądzie z własnych paneli'
      : 'W tym tygodniu ${_plural(n, one: 'raz', few: '$n razy', many: '$n razy')} na prądzie z własnych paneli';
  @override
  String get huisVol =>
      'W tym domu nie ma już miejsca: można połączyć najwyżej 8 telefonów. Stare telefony, których nie odłączono, liczą się jeszcze przez 90 dni. Nie chcesz czekać? Dotknij „$huisNieuweCode” i wyślij nowy kod domownikom.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Nie możesz teraz zapłacić? Używaj SunMoment za darmo.";
  @override
  String get gratisVragenTitel =>
      "Używaj SunMoment za darmo";
  @override
  String get gratisVragenUitleg =>
      "Każdy zasługuje na to, by mądrze korzystać z własnego słońca lub tanich godzin, nawet gdy przez jakiś czas brakuje pieniędzy. Każdej kWh własnego prądu ze słońca, którą zużyjesz na miejscu, nie musisz brać z sieci. Dlatego możesz też używać SunMoment za darmo. Dostajesz wszystko na tym telefonie i nie musisz niczego wyjaśniać.";
  @override
  String get gratisVragenUitleg2 =>
      "Gdy twoja sytuacja się poprawi, zawsze możesz kupić aplikację albo dać napiwek ($instellingen → $volledigTitel). Tak pomagasz też innym, których na to nie stać.";
  @override
  String get gratisVragenJa =>
      "Używaj za darmo";
  @override
  String get gratisGekozen =>
      "Używasz SunMoment za darmo. Miło, że jesteś z nami.";
  @override
  String get gratisGekozenKort =>
      "Używasz SunMoment za darmo.";
  @override
  String get tochKopen =>
      "Kup mimo to";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Czy możesz teraz kupić SunMoment?";
  @override
  String get gratisVraagTekst =>
      "Od jakiegoś czasu używasz SunMoment za darmo. Czy możesz teraz zapłacić? Jednym zakupem pomagasz rozwijać aplikację i pomagasz innym, których na to nie stać. Możesz też dalej korzystać za darmo; wtedy nic się nie zmienia.";
  @override
  String get gratisDoorgaan =>
      "Dalej za darmo";
  @override
  String get nietMeerVragen =>
      "Nie pytaj więcej";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Pogoda: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Pogoda: KNMI i niemiecka służba meteorologiczna (DWD)";
  @override
  String get knmiBron => "Źródło: KNMI, CC BY 4.0, zmodyfikowane";
  @override
  String bronBewerkt(String bron) =>
      "Źródło: $bron, zmodyfikowane";
  @override
  String weerKortVan(String namen) => 'Pogoda: $namen';
  @override
  String get dmiBron => "Źródło: DMI, CC BY 4.0, zmodyfikowane";
  @override
  String get ecmwfBron =>
      'Ta usługa opiera się na danych i produktach European Centre for Medium-Range Weather Forecasts (ECMWF). Źródło: www.ecmwf.int, licencja CC BY 4.0, zmodyfikowane przez SunMoment. ECMWF nie odpowiada za błędy ani braki w danych, ich dostępność ani za szkody wynikające z ich użycia.';
  @override
  String get noaaBron => "Źródło: NOAA (HRRR), zmodyfikowane";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Wybierz swoją markę";
  @override
  String get koppelMerkNietInProef =>
      "Ta marka nie należy do tego testu. Aplikacja jej nie odczytuje. Rozłącz ją tutaj.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment tymczasowo wyłączył tę markę zdalnie. Aplikacja nie odczytuje teraz tego urządzenia. Gdy marka zostanie znów włączona, odczyt wróci sam; nie musisz nic robić.";
  @override
  String get koppelNieuwereVersie =>
      "Te połączenia pochodzą z nowszej wersji aplikacji. Zaktualizuj aplikację, aby je zmienić.";
  @override
  String get koppelModbusWaarschuwing =>
      "Przeczytaj to, zanim włączysz Modbus. Modbus nie ma hasła. Gdy jest włączony, każde urządzenie w twojej sieci domowej, także urządzenie gościa lub zainfekowane, może odczytać twój falownik, a w wielu modelach także zmienić ustawienia. Wybierz „tylko odczyt”, jeśli twoje urządzenie to ma. Nie otwieraj w routerze żadnego portu do tego urządzenia. Jeśli ładowarka lub system zarządzania energią już używa Modbus, najpierw zapytaj instalatora. Wyłącz Modbus, gdy już nie korzystasz z połączenia: rozłączenie w SunMoment tego nie robi. Masz wątpliwości? Zostaw go wyłączonego; aplikacja działa też bez połączenia.";
  @override
  String get koppelModbusZelfAan =>
      "Włączę to samodzielnie";
  @override
  String get koppelModbusUit =>
      "Wyłącz Modbus w swoim urządzeniu, gdy już go nie używasz.";
  @override
  String get koppelTesterMededeling =>
      "To wersja testowa tej funkcji. Ta marka nie była jeszcze sprawdzona na prawdziwym urządzeniu. Aplikacja tylko odczytuje pomiary i nie wysyła żadnych ustawień. Jeśli musisz coś włączyć w swoim urządzeniu, najpierw przeczytaj ostrzeżenie przy tym kroku i po teście wyłącz to z powrotem, jeśli nie chcesz tego zostawić. Nigdy nie wyłączaj hasła na potrzeby tego testu. Jeśli coś pójdzie nie tak albo masz wątpliwości: przerwij i napisz do nas maila. Udział jest bezpłatny i dobrowolny; możesz przerwać w każdej chwili.";
  @override
  String get koppelVerslagUitleg =>
      "Przyciskiem „Wyślij raport z testu” wysyłasz do Gala Apps: markę, model, wersję oprogramowania, port i zaokrąglone pomiary. Bez adresu IP i bez numeru seryjnego. Widzimy też nazwę nadawcy oraz adres e-mail lub numer, z którego wysyłasz raport. Używamy tych danych, aby ulepszać łączenie i aby zapisać, że marka działa na prawdziwym urządzeniu. Twoją wiadomość usuwamy najpóźniej po 12 miesiącach; raport przechowujemy bez twojego imienia i nazwiska oraz adresu. Wysłanie jest dobrowolne; wysyłając raport, wyrażasz zgodę. Chcesz wycofać zgodę lub usunąć dane? Napisz do nas maila.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Jak nazywa to twoja marka?";
  @override
  String get timerMerkIntro =>
      "Z instrukcji, które przeczytaliśmy. Dotknij swojej marki.";
  @override
  String timerMerkNaam(String naam) =>
      "W instrukcji nazywa się to „$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Wybierz w aplikacji: „$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "To urządzenie ustawia się co pół godziny.";
  @override
  String get timerMerkStapUur =>
      "To urządzenie ustawia się co godzinę.";
  @override
  String timerMerkMax(String uren) =>
      "Możesz ustawić do $uren naprzód.";
  @override
  String timerMerkMin(String uren) =>
      "Najkrótszy czas to $uren.";
  @override
  String get timerMerkBron =>
      "To pochodzi z instrukcji lub strony pomocy marki. Inny model może działać inaczej. Wtedy zajrzyj do instrukcji urządzenia.";
  @override
  String get timerHulpMerkNiet =>
      "Nie ma twojej marki? Każda marka nazywa to inaczej. Zajrzyj do instrukcji urządzenia.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Tylko gdy ktoś jest w domu";
  @override
  String get thuisAlleenUit =>
      "Może działać z timerem, gdy nie ma cię w domu.";
  @override
  String get thuisAlleenAan =>
      "Wtedy planujemy to urządzenie tylko, gdy ktoś jest w domu. W dniu, gdy cię nie ma, czeka, aż wrócisz.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: włącz tuż przed wyjściem. Słońce: ${approxPercent(pct)} (po powrocie ${approxPercent(later)}). Tylko jeśli to bezpieczne dla tego urządzenia.";
  @override
  String zodraThuis(String name) =>
      "$name: włącz od razu po powrocie do domu. Z każdą godziną jest mniej słońca.";
  @override
  String get avondMaaktNietUit =>
      "Gdy wracasz do domu, słońca już prawie nie ma. Wtedy nie ma znaczenia, o której coś włączysz.";
  @override
  String get eerderWegHint =>
      "Wychodzisz wcześniej? Ustaw wcześniejszą godzinę powiadomienia.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: dziś w ciągu dnia nikogo nie ma w domu."
      : "$names: jutro w ciągu dnia nikogo nie ma w domu.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Jutro ktoś jest w domu i prognoza zapowiada słońce."
      : "${const ['W poniedziałek', 'We wtorek', 'W środę', 'W czwartek', 'W piątek', 'W sobotę', 'W niedzielę'][weekday - 1]} ktoś jest w domu i prognoza zapowiada słońce.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "W „$tegel” jest zapisane, że ${const ['w poniedziałki', 'we wtorki', 'w środy', 'w czwartki', 'w piątki', 'w soboty', 'w niedziele'][weekday - 1]} w ciągu dnia ktoś jest w domu.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Jesteś w domu w weekend? Ustaw to w „$tegel”. Wtedy zaplanujemy suszarkę także na te dni."
      : "Jesteś w domu w weekend? Ustaw to w „$tegel”. Wtedy na te dni zaplanujemy też to, co czeka, aż ktoś będzie w domu.";
  @override
  String get weekendInstellen => "Ustaw weekend";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Twój magazyn na wtyczkę będzie pełny około $tijd. To, co włączysz potem, działa na prądzie ze słońca, który inaczej poszedłby do sieci.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Wybrane przez aplikację: twój magazyn na wtyczkę ${kw == null ? '' : 'ładuje się i oddaje do $kw kW oraz '}daje domowi prąd, gdy jest potrzebny. Oddaje zawsze tyle samo? Wtedy chwila po jego naładowaniu jest jeszcze ważniejsza.";
  @override
  String get accuStekkerGrootteVraag =>
      "Jak duży jest twój magazyn na wtyczkę?";
  @override
  String get accuStekkerZonderGrootte =>
      "Bez pojemności aplikacja nie powie, kiedy będzie pełny. Pojemność znajdziesz w aplikacji lub instrukcji magazynu.";
  @override
  String get accuStekkerHint =>
      "Wpisz pojemność, a aplikacja powie, kiedy będzie pełny.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Liczone bez twojego magazynu na wtyczkę. Dlatego nie ma tu kwoty. Wpisz jego pojemność w: $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Z magazynem na wtyczkę jako oszczędność liczy się to, o ile mniej dom bierze z sieci niż przy cyklu o zwykłej porze (start między $van a $tot). Aplikacja liczy to w odcinkach półgodzinnych, razem z magazynem.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "W słoneczne dni twoje słońce i tanie godziny zwykle wskazują ten sam czas: około południa. Wtedy ten plan pomaga ci też przy umowie dynamicznej.";
  @override
  String voorproefGeld(String money) =>
      "Według twojej taryfy jest to warte ${approx(money)} rocznie.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Według twojej taryfy od $year roku jest to warte ${approx(money)} rocznie.";
  @override
  String get voorproefZonderKosten =>
      "Płacisz opłatę za oddaną kWh? Wpisz ją, a aplikacja ją uwzględni.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'W 4 na 5 dni twoje panele dały najwyżej o ${percent(pct)} więcej lub mniej, niż przewidywano. Widać to po $dagen ${_plural(dagen, one: 'wpisanym dniu', few: 'wpisanych dniach', many: 'wpisanych dniach')}.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Czy ładujesz w domu auto elektryczne albo masz bojler? Zużywają dużo prądu. Wtedy aplikacja poda też najtańsze godziny dla nich.'
      : boiler
      ? 'Czy ładujesz w domu auto elektryczne albo masz bojler? Zużywają dużo prądu. Wtedy aplikacja planuje je też według twojego słońca.'
      : 'Czy ładujesz w domu auto elektryczne? Wtedy aplikacja powie też, kiedy ładowanie jest najtańsze.';
  @override
  String get grootTijdschakelaar =>
      'Godzinę ustawiasz raz. Pasuje na najbliższe tygodnie.';
  @override
  String kanAltijdBij(String group) =>
      'Zawsze możesz to zmienić tutaj: $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: ładować można od $from do $to, prądem $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Wczytuję twój dzień…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Przeciągnij ekran w dół, aby spróbować ponownie.";
  @override
  String get verouderdOnlineVervolg =>
      "Nie musisz nic robić: nowa prognoza przyjdzie sama. Do tego czasu plan jest mniej pewny.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Nie da się odczytać twoich ustawień";
  @override
  String get instellingenOnleesbaarTekst =>
      "Aplikacja nie może teraz odczytać twoich ustawień. Spróbuj ponownie. Nie działa? Wtedy skonfiguruj aplikację od nowa. Możesz też wysłać nam raport.";
  @override
  String get opnieuwInstellen =>
      "Skonfiguruj od nowa";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsyka nie jest jeszcze obsługiwana. Dla prądu oddawanego do sieci obowiązują tam inne zasady niż we Francji kontynentalnej.';
  @override
  String get tariefBandUitleg =>
      'Aplikacja liczy twoją oszczędność z twoją ceną za tanie godziny powyżej, a nie z tą ceną.';
  @override
  String get tariefBandLeeg =>
      'Wpisz powyżej swoją cenę za tanie i drogie godziny.';
  @override
  String get tariefUurUitleg =>
      'Ile średnio płacisz za kWh, z podatkami i VAT. Czyli nie tylko to, co dochodzi do ceny giełdowej.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Do $jaar roku włącznie obowiązywał cię jeszcze system opustów. Cykle z tamtego okresu liczą się tylko dla opłaty za oddawanie."
      : "Do $jaar roku włącznie obowiązywał cię jeszcze system opustów. Cykle z tamtego okresu nie liczą się w pieniądzach.";
  @override
  String get koopPuntAuto => "Ładowanie auta w tanich godzinach";
  @override
  String get koopPuntKlein => "Kiedy twój prąd ze słońca wystarcza do ładowania i małych urządzeń";
  @override
  String get proefNietGestartKort => "Okres próbny jeszcze się nie zaczął";
  @override
  String get proefWachtGoedkeuring =>
      "Bezpłatny okres próbny wciąż czeka na zatwierdzenie. Czy to konto dziecka? Wtedy rodzic musi najpierw go zatwierdzić na swoim urządzeniu. Nic za niego nie płacisz.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Cena giełdowa jest ujemna ${isToday ? "dziś" : "jutro"} od $van do $tot. Mimo to inna pora jest tańsza, bo w tych godzinach opłaty sieciowe są wyższe.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Cena giełdowa jest teraz ujemna, do $tot. Mimo to inna pora jest tańsza, bo w tych godzinach opłaty sieciowe są wyższe.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "W Niemczech cena giełdowa jest ujemna ${isToday ? "dziś" : "jutro"} $uren.";
  @override
  String get deMeestalNl => "W Holandii zwykle jest wtedy tak samo.";
  @override
  String get deMeestalBe => "W Belgii zwykle jest wtedy tak samo.";
  @override
  String get deAdviesDynamisch =>
      "Przy umowie dynamicznej lepiej wtedy nie oddawać prądu do sieci. W razie potrzeby wyłącz falownik w jego aplikacji. Włączaj duże urządzenia w tych godzinach.";
  @override
  String get deAdviesVast =>
      "Przy stałej cenie lub w systemie opustów nie musisz nic robić. Po prostu korzystaj z własnej energii słonecznej.";
  @override
  String deGoedkoopst(String uren) =>
      "Według ceny niemieckiej trzy najtańsze godziny to $uren. Zwykle są one najtańsze także u ciebie.";
  @override
  String get deBron =>
      "Na podstawie niemieckiej ceny giełdowej, nie twojej ceny. Źródło: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Źródło: niemiecka cena giełdowa, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "W Austrii cena giełdowa może wtedy też być ujemna.";
  @override
  String get deKanOokCh =>
      "W Szwajcarii cena giełdowa może wtedy też być ujemna.";
  @override
  String get deKanOokCz =>
      "W Czechach cena giełdowa może wtedy też być ujemna.";
  @override
  String get de51Nieuw =>
      "Nowsze instalacje mogą w tych godzinach nie dostać zapłaty za energię oddaną do sieci. Zużyj wtedy lub zmagazynuj własną energię słoneczną.";
  @override
  String get de51Mogelijk =>
      "Czy twoja instalacja ruszyła 25 lutego 2025 lub później? Wtedy w tych godzinach możesz nie dostać zapłaty za energię oddaną do sieci. Zużyj wtedy lub zmagazynuj własną energię słoneczną.";
  @override
  String get deNieuwVraag =>
      "Instalacja uruchomiona 25 lutego 2025 lub później";
  @override
  String get deNieuwUitleg =>
      "Wtedy w godzinach z ujemną ceną giełdową możesz nie dostać zapłaty za energię oddaną do sieci.";
  @override
  String de60Voorstel(String watt) =>
      "Propozycja: 60% mocy, $watt. Nowe instalacje bez inteligentnego licznika często nie mogą oddawać więcej. Zmień to, jeśli u ciebie jest inaczej.";
  @override
  String get deVanaf2027Vraag =>
      "Instalacja uruchomiona 1 stycznia 2027 lub później";
  @override
  String get deVanaf2027Uitleg =>
      "Wtedy często można oddawać do sieci najwyżej 50% mocy zamiast 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Propozycja: 50% mocy, $watt. Instalacje uruchomione od 2027 roku często nie mogą oddawać więcej, dopóki nie ma inteligentnego licznika z modułem sterującym. Zmień to, jeśli u ciebie jest inaczej.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Propozycja: 50% mocy, $watt. Instalacje od 20\u00A0kWp uruchomione od 2027 roku często nie mogą oddawać więcej, nawet z inteligentnym licznikiem. Zmień to, jeśli u ciebie jest inaczej.";
  @override
  String get netUrenTitel =>
      "Tanie godziny sieciowe (§ 14a, moduł 3)";
  @override
  String get netUrenUitleg =>
      "Masz u operatora sieci opłatę sieciową zmienną w czasie dla pompy ciepła, ładowarki lub magazynu energii? Wybierz swojego operatora sieci. Jeśli nie ma go na liście, wpisz tanie godziny z jego cennika.";
  @override
  String get netUrenOpRekening =>
      'Na rachunku za prąd szukaj słowa „Netzbetreiber”. To może być inna firma niż twój sprzedawca prądu.';
  @override
  String get netUrenZoek =>
      'Szukaj według nazwy lub miejscowości';
  @override
  String get netUrenOmgeving =>
      'W twojej okolicy';
  @override
  String get netUrenAlle =>
      'Wszyscy operatorzy sieci';
  @override
  String netUrenVanafDag(String datum) =>
      "Od $datum opłata sieciowa zależy od pory dnia. Aplikacja planuje wtedy w tańszych godzinach.";
  @override
  String get netUrenZelf =>
      'Aplikacja nie ma godzin tej firmy. Wpisz je z cennika.';
  @override
  String get netUrenToevoegen =>
      "Dodaj godziny";
  @override
  String get netUrenGeen =>
      "Nie wpisano";
  @override
  String get deAdviesEigenApp =>
      "Sprawdź swoją aplikację z cenami; jeśli cena jest tam ujemna, lepiej nie oddawać prądu do sieci.";
  @override
  String get gbMeterOpGmt => 'Mój licznik przez cały rok pozostaje na czasie GMT';
  @override
  String get gbWintertijdUren =>
      "Niektóre liczniki przez cały rok zostają przy czasie zimowym (GMT). Wtedy latem twoje tanie godziny zaczynają się na zegarze godzinę później. Sprawdź na rachunku albo zapytaj sprzedawcę.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Twój magazyn energii ładuje się wolniej, niż daje słońce. Już od około $tijd część twojego słońca idzie do sieci: to dobry moment dla twoich urządzeń.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Ciepła woda: w tych tygodniach za mało słońca. Niech pompa ciepła działa według własnego programu.";
  @override
  String get warmtepompBoilerVoet =>
      "Twoja pompa ciepła ma program, który czasem mocniej podgrzewa wodę (przeciw legionelli, to bakteria)? Zostaw go włączony.";
  @override
  String get boilerBalkonDal =>
      "Bojler: twój panel balkonowy jest za mały na bojler. Niech grzeje w tanich godzinach.";
  @override
  String get boilerBalkonEenPrijs =>
      "Bojler: twój panel balkonowy jest za mały na bojler. Pora nie zmienia twojego rachunku.";
  @override
  String get boilerBalkonNacht =>
      "Bojler: twój panel balkonowy jest za mały na bojler. Niech grzeje w nocy.";
  @override
  String get uurEenheid => 'godz.';
  @override
  String get ogMeldingSchatting =>
      "To szacunek: aplikacja nie wie, jak naładowany jest twój akumulator. Sprawdź, jak jest naładowany, i wpisz to w aplikacji ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Dziś w zapasie: ${approxKwh(kwh)} na duże urządzenia.'
      : 'Jutro w zapasie: ${approxKwh(kwh)} na duże urządzenia.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Jeśli nie może czekać: pilnuj akumulatora.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Jutro godzina nie ma znaczenia';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Jutro twój magazyn energii prawie nie naładuje się ze słońca.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Czy w umowie jest słowo „dynamiczna” albo czy aplikacja sprzedawcy pokazuje cenę za każdą godzinę lub kwadrans? Wybierz wtedy „$contractUur”.";
  @override
  String get contractUurWel =>
      "Aplikacja codziennie pobiera ceny godzinowe dla twojego obszaru i mówi, kiedy twoje urządzenia pracują najtaniej.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Zegar w twoim telefonie jest źle ustawiony. W ustawieniach telefonu włącz czas automatyczny, a godziny w aplikacji będą się zgadzać.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'W ostatnich dniach wieczorne powiadomienie nie dotarło $n ${_plural(n, one: 'raz', few: 'razy', many: 'razy')}. Telefon często wstrzymuje aplikację, aby oszczędzać baterię.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Działa, gdy powiadomienia są włączone ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (zegar urządzenia jeszcze nieprzestawiony? Wtedy $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Wyjaśnienie: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Ta liczba dotyczy twojego poprzedniego miejsca i tutaj się nie liczy. Gdy będziesz wiedzieć, ile twoje panele wyprodukowały tutaj w ciągu roku, wpisz to.";
  @override
  String get wegVervangVraag =>
      "Ten wyjazd masz już zaplanowany. Czy chcesz zastąpić go nowym?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Nie udało się teraz przygotować planu. To nie wina połączenia z internetem. Spróbuj ponownie.";
  @override
  String get autoNietMorgen =>
      "Auto: jutro będzie za mało słońca do ładowania. Ładuj, kiedy ci pasuje.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Twój magazyn energii: jutro wieczorem ${approxKwh(kwh)}${ochtend ? ', wystarczy do rana' : tot == null ? '' : ', wystarczy do ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: jutro wieczorem z magazynu, od $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Jutro przez cały dzień obowiązuje twoja niższa taryfa. Godzina nie ma znaczenia.';
  @override
  String get frSeizoenUren =>
      'We Francji twoje tanie godziny mogą się różnić latem i zimą. Sprawdź je na rachunku, gdy zmienia się sezon (1 kwietnia i 1 listopada).';
  @override
  String get landVraagPerioden =>
      'Czy na twoim rachunku jest inna cena za kWh dla P1, P2 i P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'dziś $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Taryfa dwustrefowa";
  @override
  String get tariefTijdvakken => "Taryfa wielostrefowa";
  @override
  String get tariefNachtLaag => "Bardzo tania taryfa nocna";
  @override
  String get tariefMiddag => "Tanie godziny w południe";
  @override
  String get tariefNetUren => "Opłata dystrybucyjna zależna od pory dnia";
  @override
  String get salderenNaam => "system opustów";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Zrealizuj kod';
  @override
  String get huisTeGroot =>
      'Jest za dużo do udostępnienia. Domownicy na razie nie widzą nowych cykli z tego telefonu. Spróbuj ponownie później.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "O $tijd podano poziom: około $kwh\u00A0kWh. Od tej chwili aplikacja liczy z nim.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "O $tijd twój połączony magazyn energii pokazywał około $kwh\u00A0kWh. Od tej chwili aplikacja liczy z tym.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Najlepszy moment dla twoich urządzeń: na własnym słońcu lub w tanich godzinach."
          : zon
              ? "Najlepszy moment dla twoich urządzeń: na własnym słońcu."
              : "Najlepszy moment dla twoich urządzeń: w tanich godzinach.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag pranie może dostać ${approxKwh(kwhDag)} własnego słońca, ${isToday ? 'dziś' : 'jutro'} ${approxKwh(kwhNu)}. ${isToday ? 'Dziś' : 'Jutro'} nie ma dobrego słonecznego momentu dla twoich urządzeń, tamtego dnia prawdopodobnie tak.";
  @override
  String get regelNaVensterZon =>
      "Nie mieści się już w najbardziej słonecznej części dnia. Potem słońce pokrywa jeszcze dużą część cyklu; ile, podano wyżej.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Kiedy włączyć?";
  @override
  String get inAgendaBestand =>
      "Udostępnij jako plik kalendarza";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'To porównanie wypada nieco na korzyść twojej umowy: aplikacja ustawiła te cykle właśnie w jej tanich godzinach.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Godziny są podane według czasu w domu.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Regulamin lub polityka prywatności się zmieniły. Są dostępne tutaj: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Udostępnij tanie godziny (np. do wydruku)";
  @override
  String get koelkastTitel =>
      "Tanie godziny na najbliższe 7 dni";
  @override
  String get koelkastVoet =>
      "Stałe godziny z twojej umowy na prąd. Przez SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Brakuje cen godzinowych na dziś. Sprawdź internet i spróbuj ponownie.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Najpierw wybierz kraj.";
  @override
  String get adStekkerTelt =>
      "Panele podłączane do gniazdka też się liczą.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Do pogody w twojej okolicy. Bez adresu, bez GPS: wystarczy miejscowość w pobliżu.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Włączasz urządzenie? Dotknij „$timer” lub „$aan”, a zostanie tu policzone.';
  @override
  String get dagenWeerLanger =>
      'Dni już znowu się wydłużają.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Ta liczba dotyczy twoich wcześniejszych paneli i teraz się nie liczy. Gdy będziesz wiedzieć, ile obecne panele produkują w ciągu roku, wpisz to.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Wcześniejsze cykle też liczą się według twoich obecnych cen. Gdy ceny się zmienią, zmieni się też ta kwota.";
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
      'Zaczekaj z urządzeniami do ${isTomorrow ? 'jutra' : _weekdagDo(weekday)}: '
      'wtedy więcej słońca, około $venster '
      '(${onzeker ? 'jeszcze niepewne' : 'szacunek'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Raczej nie będzie wyraźnie słoneczniej '
      '${isToday ? 'w najbliższych dniach' : 'w kolejnych dniach'}. Jeśli to '
      'nie może czekać, ${isToday ? 'dziś' : 'jutro'} około $venster masz '
      'najlepszą szansę (częściowo na własnym prądzie).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Zaczekaj do ${_weekdagDo(weekday)}${onzeker ? ' (jeszcze niepewne)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Najlepszy dzień dla twoich urządzeń: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Nie udało się zapisać. Czy pamięć telefonu jest pełna? Zwolnij trochę miejsca i spróbuj ponownie.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'od $van do $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Dziękujemy. Prognoza zostaje bez zmian.";
  @override
  String get terugbetaaldBewaard => "Twoje ustawienia i dziennik zostają.";
  @override
  String allesWissenBewaar(String knop) =>
      "Tego nie da się cofnąć. Chcesz zachować swoje dane? Najpierw dotknij „$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Usunięte zostaną też twoje inne domy: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Ten telefon opuści też twój dom. Pozostali domownicy zachowają swoje dane.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Chcesz dalej dostawać powiadomienia? Dotknij tutaj lub otwórz aplikację. W przeciwnym razie powiadomienia same się zatrzymają.";
  @override
  String get laatsteVoorStilLente =>
      "Potem przyjdzie najwyżej jedno, gdy wiosną wróci słońce.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Baterie są naładowane w ${percent(a)} i ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Pracujące urządzenia";
  @override
  String get kanaalLopendUitleg =>
      "Kiedy urządzenie skończy, gdy pracuje";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: gotowe około $tijd";
  @override
  String get snelWanneerKort =>
      "Kiedy?";
  @override
  String get snelWanneerLang =>
      "Kiedy włączyć pralkę?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Ustawienia → Bateria → Uruchamianie aplikacji → SunMoment → wyłącz „Zarządzaj automatycznie” i włącz wszystkie przełączniki.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Ustawienia → Aplikacje → SunMoment → Wykorzystanie baterii przez aplikację → wybierz „Bez ograniczeń”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Ustawienia → Bateria → Ustawienia oszczędzania energii → Zarządzanie baterią aplikacji → SunMoment → włącz „Zezwalaj na aktywność w tle”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Przytrzymaj ikonę SunMoment → Informacje o aplikacji → Bateria → Optymalizacja baterii → wybierz „Bez optymalizacji”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Co możesz zrobić";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Porównaj swoją cenę z ofertą z tańszymi godzinami. Na własnych liczbach.";
  @override
  String get eenPrijsTipsUitleg =>
      "Jak zużywać mniej prądu. Ze źródłem.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Tylko próba: twoje ustawienia się nie zmienią.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Aplikacja nie może odczytać tego pliku. Wybierz plik utworzony przez SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Niedziela: najlepszy dzień na pranie w tygodniu";
  @override
  String get weekKeuzeUitleg =>
      "Jedno powiadomienie w niedzielę wieczorem, tylko gdy jeden dzień jest wyraźnie bardziej słoneczny.";
  @override
  String get kanaalOverzicht =>
      "Podsumowania";
  @override
  String get kanaalOverzichtUitleg =>
      "W niedzielę wieczorem: najlepszy dzień na pranie w tygodniu. 1. dnia miesiąca: twój poprzedni miesiąc z prądem z własnych paneli.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Wczoraj: prognoza $verwacht, w rzeczywistości $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Wczoraj aplikacja przewidywała $verwacht. Nie wie, ile naprawdę dały twoje panele.";
  @override
  String get recordSindsBegin =>
      "Według prognozy najbardziej słoneczny dzień od początku korzystania z aplikacji.";
  @override
  String recordSinds(String datum) =>
      "Według prognozy najbardziej słoneczny dzień od ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Powiadomienie przy niskiej cenie";
  @override
  String get prijsMeldingUitleg =>
      "Najwyżej jedno dziennie, tylko w ciągu dnia.";
  @override
  String get prijsMeldingNegatief =>
      "Cena giełdowa poniżej 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Twoja cena poniżej $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Wpisz swoją cenę za kWh, a wtedy wybierzesz też własny próg.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Cena giełdowa poniżej zera: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Ile wtedy płacisz, zależy od twojej umowy.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Niska cena: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Twoja cena jest wtedy poniżej $grens za kWh, z twoimi podatkami i marżą.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefon nie mógł teraz zapisać klucza do licznika. Spróbuj ponownie za chwilę.";
  @override
  String get nietBewaard =>
      "Twój telefon nie mógł teraz tego zapisać. Spróbuj ponownie za chwilę.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Twój magazyn energii prawie nie dostanie dziś słońca.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Gotowe: panele dają teraz $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontrola: czy zasady w aplikacji są nadal aktualne? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Sprawdzenie: które marki do połączenia są tymczasowo wyłączone? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Zasady tam, gdzie mieszkasz";
  @override
  String get regelsUitleg =>
      "Te zasady obowiązują w twoim miejscu. Przy każdej widzisz źródło i datę, kiedy ją sprawdziliśmy.";
  @override
  String get regelsGeen =>
      "Aplikacja nie ma własnych zasad dla twojego miejsca. Liczy na podstawie tego, co wpiszesz.";
  @override
  String get regelsVerouderd =>
      "Kilka zasad dla twojego miejsca dawno nie było sprawdzanych. Wrócą po aktualizacji aplikacji.";
  @override
  String get regelBesparing =>
      "Ile oszczędza kWh z własnego słońca";
  @override
  String get regelRegeling =>
      "Zasady oddawania energii do sieci";
  @override
  String get regelOudeRegeling =>
      "Stare zasady oddawania energii do sieci";
  @override
  String get regelPiek =>
      "Opłata dystrybucyjna zależna od mocy szczytowej";
  @override
  String get regelSpitsuren =>
      "Godziny szczytu w sieci";
  @override
  String get regelStekker =>
      "Panele balkonowe";
  @override
  String get regelFeestdagen =>
      "Święta z tańszą taryfą";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Tegorocznej listy jeszcze nie ma. Do tego czasu aplikacja liczy święto jak zwykły dzień roboczy.";
  @override
  String regelTarief(String naam) =>
      "Taryfa $naam";
  @override
  String regelNagekeken(String datum) =>
      "Sprawdzono $datum";
  @override
  String get regelStatusGeldt =>
      'Obowiązuje teraz';
  @override
  String get regelStatusBesloten =>
      'Postanowione, jeszcze nie obowiązuje';
  @override
  String regelVanaf(String datum) =>
      "Obowiązuje od $datum";
  @override
  String get regelKloptNiet =>
      "Coś się nie zgadza?";
  @override
  String regelFeedback(String id) =>
      "Zasada $id się nie zgadza.\nCo jest inaczej?\nZnasz oficjalne źródło? Wklej tutaj link:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Zmierzone przez twój licznik w proponowanych godzinach: $kwh z twojego własnego słońca.";
  @override
  String get gemetenAlleenOpen =>
      "Mierzone tylko wtedy, gdy ekran Dziś był otwarty. Szacunek powyżej liczy wszystkie godziny.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Od tygodnia mało słońca. Gdy przyjdzie słoneczny dzień, zobaczysz go tutaj.";
  @override
  String stekkerMinderDan(int watts) =>
      "Tutaj twój zestaw musi oddawać łącznie mniej niż $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefon nie mógł teraz odczytać klucza do licznika. Spróbuj ponownie za chwilę: połączenie zostaje bez zmian.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Tutaj panele nie mogą być podłączane wtyczką do gniazdka. Tylko uprawniony elektryk może podłączyć je na stałe.";
  @override
  String get stekkerRegelsOnbekend =>
      "Nie znamy zasad dotyczących zestawów balkonowych w twoim kraju. Ile watów wolno i czy możesz samodzielnie podłączyć zestaw do gniazdka, zależy od kraju. Sprawdź lokalne przepisy przed podłączeniem.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Czy twój Shelly ma hasło? W takim razie aplikacja nie może go na razie odczytać. Zostaw hasło włączone.";
  @override
  String get koppelStapHuawei =>
      "Poproś instalatora o włączenie Modbus TCP w donglu lub falowniku Huawei. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapSungrow =>
      "Poproś instalatora o włączenie Modbus TCP w twoim Sungrow WiNet-S albo użyj portu LAN falownika. Wpisz tutaj adres IP.";
  @override
  String get koppelStapOpenDtu =>
      "Pozostaw włączony odczyt bez hasła w ustawieniach bezpieczeństwa OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Włącz tryb lokalny w aplikacji AP EasyPower. Aplikacja czyta przez port 8050.";
  @override
  String get koppelStapMarstek =>
      "Włącz Open API w aplikacji Marstek. Jeśli to nie działa, zapytaj wsparcie Marstek. Wpisz tutaj adres IP baterii.";
  @override
  String get koppelStapHomey =>
      "Włącz lokalne API w ustawieniach Energy Dongle w aplikacji Homey. Tam znajdziesz też adres IP. Aplikacja odczytuje tylko licznik bez szyfrowania, jak w Holandii i Belgii.";
  @override
  String get koppelStapSparky =>
      "Lokalne API jest włączone od oprogramowania 95 (Flint: 105). Możesz to sprawdzić w aplikacji Chargee: Profile → My House → Local API. Aplikacja odczytuje tylko licznik bez szyfrowania, jak w Holandii i Belgii.";
  @override
  String get koppelStapSmartGateways =>
      "Połącz bramkę ze swoim wifi tak, jak podaje instrukcja Smart Gateways. Wpisz tutaj adres IP bramki; znajdziesz go w swoim routerze. Aplikacja odczytuje port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Wpisz tutaj adres IP swojego EcoTrackera; znajdziesz go w swoim routerze. Brak połączenia? Sprawdź w aplikacji everHome, czy Lokaler HTTP-Server jest włączony.";
  @override
  String get aqKoppelStapAdres =>
      "Wpisz tu adres IP tego urządzenia; znajdziesz go w swoim routerze. Aplikacja tylko odczytuje.";
  @override
  String get aqKoppelStapGoEController =>
      "W aplikacji go-e włącz lokalne HTTP API v2 swojego Controllera. Wpisz tu adres IP Controllera. Aplikacja odczytuje tylko sieć i panele.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Wpisz adres IP swojej SmartEVSE. Aplikacja odczytuje licznik, który w menu nazywa się EV METER; gdy jest ustawiony na Disabled, nie ma mocy do odczytania.";
  @override
  String aqKoppelMenu(String pad) =>
      "W menu producenta: $pad. W innym języku nazwa może być inna.";
  @override
  String get koppelStapEvcc =>
      "Wpisz tutaj adres IP urządzenia, na którym działa evcc; znajdziesz go w routerze. Aplikacja odczytuje z evcc twój magazyn energii, panele i to, co teraz ładuje twoja ładowarka, port 7070. Niczym nie steruje. Jeśli evcc ma licznik sieciowy, aplikacja odczytuje też to, co on mierzy.";
  @override
  String get koppelStapIammeter =>
      "Połącz swój IAMMETER ze swoim wifi. Wpisz tutaj jego adres IP; znajdziesz go w routerze. Aplikacja odczytuje tylko moc, bez chmury IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "W IoTaWatt nazwij serię przyłącza Grid, a serię paneli Solar. Włącz dla Grid „Allow negative values”, aby aplikacja widziała, kiedy oddajesz energię do sieci. Czy twój IoTaWatt ma hasło? Wtedy aplikacja na razie nie może go odczytać. Zostaw hasło.";
  @override
  String get koppelStapEchonet =>
      "Wpisz tutaj adres IP swojego sterownika HEMS, magazynu energii lub falownika; znajdziesz go w routerze. Aplikacja pyta przez ECHONET Lite, co teraz robią twoje panele, magazyn energii i licznik. Niczym nie steruje.";
  @override
  String get koppelStapAmsReader =>
      "Nadaj swojemu AMS reader stały adres w routerze i wpisz tutaj ten adres IP. Aplikacja odczytuje moc bezpośrednio z czytnika, bez chmury. Hasło na czytniku może pozostać włączone.";
  @override
  String get koppelShellyKanalen =>
      "Zsumuj wszystkie kanały";
  @override
  String get koppelShellyKanalenHulp =>
      "Twój Shelly ma kilka kanałów. Czy razem mierzą cały dom? Włącz tę opcję. Czy któryś kanał mierzy tylko panele albo jedno urządzenie? Zostaw ją wyłączoną.";
  @override
  String get koppelTekenOm =>
      "Zamień plus i minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Zakup jest przypisany do twojego konta Apple. Domownik z własnym kontem musi kupić aplikację sam.";
  @override
  String get koopAccountGoogle =>
      "Zakup jest przypisany do twojego konta Google. Domownik z własnym kontem musi kupić aplikację sam.";
  @override
  String get geldTerugIos =>
      "Aplikacja nie spełnia twoich oczekiwań? Możesz poprosić Apple o zwrot pieniędzy: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Okres próbny jeszcze się nie zaczął · otwórz SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Połącz licznik lub falownik (test)';
  @override
  String get koppelProefUitleg =>
      'Nowość: aplikacja tylko odczytuje, w twojej własnej sieci Wi-Fi. Raport z testu nam pomaga.';
  @override
  String get koppelStuurVerslag =>
      'Wyślij raport z testu';
  @override
  String get koppelVerslagVraag =>
      'Działa. Chcesz nam pomóc? Wyślij krótki raport z testu. Nie ma w nim adresu ani numeru seryjnego.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (szacunkowo)';
  @override
  String get heleDagUren => 'cały dzień';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Twój prąd jest tańszy w stałych godzinach. Bez aplikacji urządzenie często i tak działa w tańszych godzinach. Dlatego nie ma tu kwoty. Wpisz w sekcji $instellingen → $stroomEnPrijs ceny za kWh dla swoich godzin; wtedy aplikacja policzy kwotę.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panele pod śniegiem";
  @override
  String get sneeuwUitleg =>
      "Dziś aplikacja nie liczy na słońce. Aplikacja pomija ten dzień, gdy uczy się, ile dają twoje panele.";
  @override
  String get sneeuwGezet =>
      "Panele pod śniegiem: dziś aplikacja nie liczy na słońce.";
  @override
  String get buurDelen => "Powiedz sąsiadowi z panelami";
  @override
  String get buurTekst =>
      "SunMoment podpowiada, kiedy najlepiej włączyć pralkę i zmywarkę na własnym prądzie ze słońca.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Teraz $kw\u00A0kW nadwyżki.";
  @override
  String vorigeWeekOpZon(int n) =>
      "W zeszłym tygodniu: ${_plural(n, one: 'raz', few: '$n razy', many: '$n razy')} na prądzie z własnych paneli.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Licznik";
  @override
  String get koppelGroepOmvormer =>
      "Falownik";
  @override
  String get koppelGroepBatterij =>
      "Bateria";
  @override
  String get koppelBatterijViaOmvormer =>
      "Twoja bateria jest podłączona do falownika (na przykład BYD)? Połącz wtedy falownik. Pokazuje on też baterię.";
  @override
  String get koppelIpNakijken =>
      "Sprawdź też, czy adres IP jest dobry. Znajdziesz go w routerze lub w aplikacji urządzenia.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Nie odpowiada, choć twoje drugie urządzenie odpowiada. Czy jest włączone, czy router dał mu inny adres IP?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Uwaga: według zegara samego urządzenia ten pomiar jest z godziny $tijd. Czy urządzenie nadal dostaje dane i czy jego zegar chodzi dobrze?";
  @override
  String get koppelPoortDicht =>
      "Urządzenie jest, ale nie wpuszcza aplikacji. Połączenie jest pewnie jeszcze wyłączone.";
  @override
  String get koppelNacht =>
      "Jest teraz ciemno. Niektóre falowniki wtedy śpią i nie odpowiadają. Spróbuj ponownie w ciągu dnia.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Dla licznika P1 z nowym API (v2). Dotknij „Testuj”. Potem naciśnij przycisk na liczniku P1, gdy aplikacja o to poprosi.";
  @override
  String get koppelDrukKnop =>
      "Naciśnij teraz krótko przycisk na liczniku P1. Aplikacja czeka.";
  @override
  String get koppelKnopTeLaat =>
      "Przycisk nie został naciśnięty. Dotknij „Testuj” jeszcze raz.";
  @override
  String get koppelCertFout =>
      "To urządzenie nie może udowodnić, że jest prawdziwym licznikiem HomeWizard. Aplikacja z nim nie rozmawia.";
  @override
  String get koppelSleutelWeg =>
      "Aplikacja nie może już odczytywać licznika. Dotknij „Testuj” i naciśnij przycisk ponownie.";
  @override
  String get koppelStapKostal =>
      "Poproś instalatora o włączenie Modbus/SunSpec (TCP) w twoim falowniku KOSTAL. Wpisz tutaj adres IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Więcej o zakupie";
  @override
  String get liveMinderZon =>
      "Twoje panele dają teraz mniej, niż przewidywano.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Twój falownik zgłasza awarię. Sprawdź w jego aplikacji albo zadzwoń do instalatora.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Co dałby magazyn energii w domu?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Z magazynem $size\u00A0kWh: około ${oneOrRange(low, high)}\u00A0kWh dziennie z magazynu dla twojego domu w ciągu najbliższych $n dni.";
  @override
  String get batterijCheckGeen =>
      "W najbliższych dniach zostanie za mało słońca, by naładować magazyn.";
  @override
  String get batterijCheckUitleg =>
      "Szacunek z prognozy pogody i zużycia, z którym liczy aplikacja (90% użytkowej pojemności, 89% sprawności). To nie porada zakupowa i nic o okresie zwrotu.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Z kilometrów";
  @override
  String get autoKmVeld =>
      "Kilometry między dwoma ładowaniami";
  @override
  String get autoVerbruikVeld =>
      "Zużycie twojego auta (kWh na 100\u00A0km, widać na ekranie auta)";
  @override
  String get autoTweeAutos =>
      "Dwa auta na jednej ładowarce? Zsumuj, ile ładują razem.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Tak wygląda dzień (przykład)";
  @override
  String get voorbeeldLabel =>
      "Przykład, nie twój dom";
  @override
  String voorbeeldDag(String from, String to) =>
      "Słoneczny dzień. Najlepsza pora dla twoich urządzeń to $from–$to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: włącz o $at";
  @override
  String get voorbeeldUitleg =>
      "Tak wygląda ekran Dziś. Po konfiguracji aplikacja liczy z twoją miejscowością, panelami i urządzeniami. Kwoty zobaczysz dopiero z własnymi danymi.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Inteligentne gniazdko (Shelly)";
  @override
  String get stekkerUitleg =>
      "Włącz urządzenie gniazdkiem Shelly we własnym wifi. Tylko gdy naciśniesz przycisk, nigdy samo. Nie dla suszarki. Uruchamiaj urządzenie tylko wtedy, gdy to bezpieczne. Działa tylko z urządzeniem, które po przerwie w zasilaniu samo kontynuuje wybrany już program. Najpierw to sprawdź.";
  @override
  String stekkerAdres(String name) =>
      "Adres gniazdka dla: $name";
  @override
  String get stekkerKnop =>
      "Włącz gniazdkiem";
  @override
  String get stekkerFout =>
      "Gniazdko nie odpowiedziało. Włącz urządzenie ręcznie.";
  @override
  String get stekkerWachtwoord =>
      "Hasło gniazdka (tylko jeśli zostało ustawione)";
  @override
  String get stekkerFoutWachtwoord =>
      "Gniazdko prosi o hasło albo hasło jest błędne. Włącz urządzenie ręcznie.";
  @override
  String get stekkerFoutGeweigerd =>
      "Gniazdko nie chce się włączyć: zabezpieczyło się (za duża moc, przegrzanie lub błąd napięcia). Urządzenie nie jest włączone.";
  @override
  String stekkerTimer(int minutes) =>
      "Gniazdko jest włączone, ale timer w gniazdku sam je wyłączy za $minutes min. Jeśli twój program trwa dłużej, wyłącz ten timer w aplikacji Shelly.";
  @override
  String get stekkerFoutHttps =>
      "To gniazdko komunikuje się tylko w sposób bezpieczny (HTTPS, jak nowe Shelly). Aplikacja nie potrafi tego jeszcze na iPhonie i iPadzie. Włącz urządzenie ręcznie.";
  @override
  String get stekkerFoutAnder =>
      "Pod tym adresem odpowiada inne urządzenie niż wcześniej. Nic nie zostało włączone. Jeśli to twoje nowe gniazdko, wpisz adres ponownie.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Inny falownik SunSpec";
  @override
  String get koppelStapSma =>
      "Poproś instalatora o włączenie Modbus w twoim falowniku SMA. Potem aplikacja odczytuje bez hasła. Wpisz tutaj adres IP.";
  @override
  String get koppelStapSolarEdge =>
      "Poproś instalatora o włączenie Modbus TCP w twoim falowniku SolarEdge; działa to tylko przez kabel sieciowy. Naraz może się połączyć tylko jedno urządzenie. Aplikacja sama sprawdzi porty 1502 i 502.";
  @override
  String get koppelStapSunSpec =>
      "Poproś instalatora o włączenie Modbus TCP (SunSpec). Powiedz, że aplikacja tylko odczytuje dane.";
  @override
  String get koppelStapVictron =>
      "Na ekranie Victron GX: Settings → Integrations → Modbus TCP Server → włączone. Wybierz tylko odczyt, jeśli możesz to wybrać.";
  @override
  String get koppelStapZendure =>
      "W aplikacji Zendure dodaj HEMS i zamknij je z powrotem. Wtedy włącza się lokalne API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Gotowe: bateria jest teraz naładowana w ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Bateria będzie pełna około $tijd; włącz urządzenia po tej godzinie.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Połącz licznik lub falownik";
  @override
  String get koppelIntro =>
      "Masz w wifi inteligentny licznik albo falownik? Wtedy aplikacja pokaże, ile naprawdę teraz wytwarzasz. Tylko odczyt, tylko w domu.";
  @override
  String get koppelZoeken =>
      "Szukam liczników, które zgłaszają się w wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Szukaj ponownie";
  @override
  String get koppelNietsGevonden =>
      "Żaden licznik nie zgłosił się w wifi. Większość marek tego nie robi: wybierz markę poniżej.";
  @override
  String get koppelKiesMerk =>
      "Albo wybierz markę";
  @override
  String get koppelIpAdres =>
      "Adres IP";
  @override
  String get koppelIpHulp =>
      "Znajdziesz go w aplikacji routera albo na małym ekranie urządzenia. Wygląda tak: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testuj";
  @override
  String get koppelBewaar =>
      "Zapisz";
  @override
  String get koppelOntkoppel =>
      "Rozłącz";
  @override
  String koppelLaatstGezien(String tijd) =>
      "ostatnio widziano o $tijd";
  @override
  String get koppelNogNietGezien =>
      "jeszcze nie widziano";
  @override
  String koppelGeluktTerug(String kw) =>
      "Gotowe: licznik mówi, że teraz oddajesz do sieci $kw\u00A0kW.";
  @override
  String get koppelStapHomeAssistant =>
      "W Home Assistant utwórz w swoim profilu → Bezpieczeństwo token dostępu długoterminowego i wklej go poniżej. Wpisz adres IP swojego Home Assistant (port 8123). Aplikacja odczytuje sieć, panele i baterię tak, jak zna je twój panel Energia. Najlepiej utwórz do tego osobnego użytkownika bez uprawnień administratora.";
  @override
  String get koppelStapYouless =>
      "Wpisz adres IP swojego YouLess; znajdziesz go w routerze. Aplikacja odczytuje moc bezpośrednio z YouLess, bez chmury. Czy ma hasło? Wtedy aplikacja nie może go odczytać, bo się nie loguje. Zostaw hasło włączone.";
  @override
  String get koppelStapEsphome =>
      "Wpisz adres IP swojego SlimmeLezer lub innego czytnika P1 z ESPHome. Serwer WWW ESPHome musi być włączony; w SlimmeLezer jest włączony domyślnie. Aplikacja odczytuje tylko moc.";
  @override
  String get koppelStapPowerfox =>
      "Wpisz adres IP swojego poweropti, a poniżej identyfikator urządzenia z etykiety. Połączenie lokalne działa tylko z płatną usługą powerfox PRO i oprogramowaniem v2.02.07 lub nowszym.";
  @override
  String get koppelStapWattwaechter =>
      "Wpisz adres IP swojego WattWächter. Masz włączone zabezpieczenie API? Wtedy wklej poniżej token do odczytu z Einstellungen → API-Sicherheit. Jeśli nie pokazuje mocy, najpierw odblokuj PIN licznika.";
  @override
  String get koppelStapSmaMeter =>
      "Wpisz adres IP swojego SMA Energy Meter lub Sunny Home Manager. Licznik sam wysyła swoje pomiary do twojej sieci; router musi przepuszczać multicast.";
  @override
  String get koppelStapFritz =>
      "Wpisz adres IP swojego FRITZ!Box (zwykle 192.168.178.1) i użytkownika FRITZ!Box z uprawnieniem Smart Home; najlepiej utwórz do tego osobnego użytkownika. Aplikacja odczytuje tylko to, co mierzy twój FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Wpisz adres IP swojego urządzenia Tasmota. Przy gniazdku zostaw pole Wartość puste. Przy czytniku IR na liczniku wpisz nazwę ze swojego skryptu, na przykład SML.Power_curr. Jeśli jest hasło do strony WWW, wpisz je.";
  @override
  String get koppelStapGoodwe =>
      "Włącz Modbus TCP w aplikacji SEMS+; falownik musi być wtedy połączony z internetem. Jeśli to się nie uda, poproś instalatora. Wpisz tutaj adres IP swojego falownika. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapAnker =>
      "W aplikacji Anker włącz Modbus TCP w ustawieniach dla stron trzecich (Three-Party Control). Wpisz tutaj adres IP swojego Solarbank lub Smart Meter. Działa z Solarbank Max, XE i 4 E5000 Pro, nie z Solarbank 1, 2 ani 3.";
  @override
  String get koppelStapPeblar =>
      "Na stronie internetowej swojego Peblar utwórz w ustawieniach zaawansowanych token do lokalnego API i wklej go poniżej. Wpisz tutaj adres IP ładowarki. Oprogramowanie 1.6 lub nowsze.";
  @override
  String get koppelStapGoE =>
      "W aplikacji go-e włącz lokalne HTTP API v2. Wpisz tutaj adres IP swojej ładowarki. Aplikacja odczytuje tylko, czy auto się ładuje i jak szybko.";
  @override
  String get koppelStapNrgkick =>
      "W aplikacji NRGkick włącz lokalne API. Wpisz tutaj adres IP. Jeśli ustawiono nazwę użytkownika i hasło do API, wpisz je.";
  @override
  String get koppelStapKebaP30 =>
      "Poproś instalatora o włączenie interfejsu UDP przełącznikiem DIP DSW1.3 wewnątrz ładowarki. Wpisz tutaj adres IP. Nie używaj jednocześnie Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "W aplikacji KEBA eMobility włącz Modbus TCP. Wpisz tutaj adres IP swojej ładowarki. Nie używaj jednocześnie interfejsu UDP.";
  @override
  String get koppelStapCfos =>
      "Wpisz adres IP swojego cFos Power Brain. Jeśli strona internetowa ma hasło, wpisz użytkownika i hasło.";
  @override
  String get koppelStapWarp =>
      "Wpisz adres IP swojej ładowarki WARP. Aplikacja odczytuje jej wbudowany licznik; WARP bez licznika nie podaje mocy.";
  @override
  String get koppelStapSessy =>
      "Wpisz adres IP swojego Sessy oraz nazwę użytkownika i hasło nadrukowane na donglu. Aplikacja odczytuje naładowanie i moc baterii.";
  @override
  String get koppelStapSessyP1 =>
      "Wpisz adres IP swojego dongla Sessy P1 oraz nazwę użytkownika i hasło nadrukowane na donglu. Aplikacja odczytuje, ile pobierasz z sieci i ile do niej oddajesz.";
  @override
  String get koppelStapFenecon =>
      "Wpisz adres IP swojego FEMS. Interfejs do odczytu jest częścią FEMS. Zmieniono hasło gościa? Wtedy wpisz nowe poniżej.";
  @override
  String get koppelStapIndevolt =>
      "W aplikacji Indevolt włącz interfejs lokalny (HTTP). Wpisz tutaj adres IP swojej baterii.";
  @override
  String get koppelStapEcoflow =>
      "Włącz Modbus TCP w swoim EcoFlow STREAM, tak jak opisuje to EcoFlow. Wpisz tutaj adres IP jednostki głównej swojego systemu. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapBluetti =>
      "Włącz Modbus TCP na stronie internetowej swojego BLUETTI. Wpisz tutaj adres IP. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapBluettiMeter =>
      "Włącz Modbus TCP na stronie internetowej swojego BLUETTI S Meter. Wpisz tutaj adres IP. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapHomevolt =>
      "Poproś wsparcie Tibber o włączenie lokalnego interfejsu twojego Homevolt. Potem wpisz tutaj adres IP i hasło do strony internetowej swojego Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Dlaczego przez instalatora?";
  @override
  String get koppelWaaromZo =>
      "Dlaczego to potrzebne?";
  @override
  String get koppelWaaromSma =>
      "W SMA Modbus jest fabrycznie wyłączony. Włączyć go można tylko z logowaniem instalatora, w tym samym menu co ustawienia sieci, które SMA dodatkowo chroni kodem Grid Guard. Dlatego robi to twój instalator. Potem aplikacja czyta bez hasła.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec jest w ustawieniach zaawansowanych twojego KOSTAL-a. Nie są one dostępne dla właściciela: logowanie jako instalator wymaga kodu serwisowego instalatora. Potem aplikacja czyta bez hasła.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP jest fabrycznie wyłączony. Włącza się go w SolarEdge Go, aplikacji dla instalatorów, w menu uruchamiania falownika. Dlatego prosisz o to instalatora.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Dobrze wiedzieć: falownik SolarEdge pozwala tylko na jedno połączenie Modbus naraz, i tylko przez kabel sieciowy. Jeśli używa go już domowy magazyn energii, system zarządzania energią, evcc albo inna aplikacja, połączyć się może tylko jedno z nich: aplikacja albo ten system. Aplikacja powie wtedy, że nie może połączyć się z falownikiem. W takim razie połącz raczej ten system (aplikacja czyta też evcc i Home Assistant) albo osobny licznik, na przykład P1 lub Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 dla Modbus TCP jest na WiNet-S fabrycznie wyłączony, a Sungrow radzi włączać tylko to, co potrzebne. Sungrow nie mówi, czy właściciel może to zrobić sam; twój instalator może.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP włącza się w aplikacji SEMS+. GoodWe nie mówi, czy da się to zrobić zwykłym kontem właściciela. Jeśli ci się nie uda, zrobi to twój instalator. Aplikacja tylko czyta.";
  @override
  String get koppelWaaromKebaP30 =>
      "Przełącznik DIP jest wewnątrz ładowarki. Żeby się do niego dostać, trzeba zdjąć obudowę, a pod nią jest napięcie sieciowe. To praca dla elektryka: nie otwieraj ładowarki samodzielnie.";
  @override
  String get koppelWaaromHomevolt =>
      "Lokalny interfejs Homevolta jest fabrycznie wyłączony. Włączyć go może tylko pomoc techniczna Tibbera; najpierw sprawdza, czy da się to zrobić dla twojej baterii. Potem samodzielnie ustawiasz hasło do strony internetowej swojego Homevolta.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox udostępnia lokalny interfejs poweropti tylko z płatną usługą PRO. Bez PRO aplikacja nie odczyta twojego poweropti, nawet z właściwym ID urządzenia.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Aplikacja tylko czyta. Z tokenem osobnego użytkownika bez uprawnień administratora aplikacja nie dostaje większego dostępu, niż potrzebuje. Jeśli chcesz przestać, usuń ten token lub tego użytkownika w Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Mówi aplikacji, ile teraz oddajesz do sieci albo z niej pobierasz.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Mówi aplikacji, ile teraz produkują twoje panele.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Mówi aplikacji, jak bardzo naładowana jest twoja bateria.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Mówi aplikacji, czy twoje auto się teraz ładuje.";
  @override
  String get koppelZoekMerk =>
      "Szukaj swojej marki";
  @override
  String get koppelZoekGeen =>
      "Nie znaleziono marki.";
  @override
  String get koppelZoekViaHub =>
      "Nie ma twojej marki? Jeśli używasz evcc albo Home Assistant, połącz raczej to: odczytują wiele innych marek.";
  @override
  String get koppelGHomeWizardVraag =>
      "Masz licznik HomeWizard albo Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Aplikacja nie może bezpośrednio odczytywać urządzeń HomeWizard. Odczytujesz już swój HomeWizard we własnym Home Assistant albo evcc? Połącz więc to: aplikacja odczyta tam twój licznik.";
  @override
  String get koppelGHomeWizardAndere =>
      "Albo połącz inny czytnik P1, który aplikacja zna:";
  @override
  String get koppelKlaarToken =>
      "Przygotuj: adres IP i token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Przygotuj: adres IP i hasło.";
  @override
  String get koppelKlaarLogin =>
      "Przygotuj: adres IP, nazwę użytkownika i hasło.";
  @override
  String get koppelKlaarApparaatId =>
      "Przygotuj: adres IP i ID urządzenia z etykiety.";
  @override
  String get koppelVraagModbusAan =>
      "Zapytaj instalatora, czy Modbus TCP jest włączony.";
  @override
  String get koppelSolarEdgeBezet =>
      "Czy inny system już używa połączenia Modbus? Twój SolarEdge pozwala tylko na jedno naraz, i tylko przez kabel sieciowy.";
  @override
  String get koppelStapKostalKsem =>
      "Na stronie internetowej swojego KOSTAL Smart Energy Meter włącz dla Modbus „TCP Slave” i zapisz ustawienia. Jeśli ci się nie uda, zapytaj swojego instalatora. Wpisz tutaj adres IP swojego KSEM. Aplikacja tylko odczytuje. Zostaw szyfrowanie (TLS) dla Modbus wyłączone; aplikacja odczytuje przez port 502.";
  @override
  String get koppelStapNeurio =>
      "Wpisz adres IP swojego czujnika Neurio lub Generac PWRview; znajdziesz go w routerze. Aplikacja odczytuje czujnik w twojej własnej sieci, bez konta.";
  @override
  String get koppelStapSolakon =>
      "Twój Solakon ONE musi być w twojej sieci, z włączonym Modbus TCP. Wpisz tutaj jego adres IP; znajdziesz go w routerze. Sieć energetyczną aplikacja widzi tylko wtedy, gdy podłączony jest licznik Solakon. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapSunEnergyXt =>
      "W aplikacji SunEnergyXT włącz tryb lokalny swojej baterii. Wpisz tutaj adres IP swojej baterii; znajdziesz go w aplikacji SunEnergyXT. Aplikacja tylko słucha i niczego nie wysyła do baterii. Test może potrwać do 11 sekund. Dopóki tryb lokalny jest włączony, aplikacja SunEnergyXT nie może sterować baterią, a zmiany strategii przez chmurę są zablokowane. Aby to cofnąć, wyłącz z powrotem tryb lokalny.";
  @override
  String get koppelLoginFout =>
      "Urządzenie nie przyjmuje hasła ani tokenu. Sprawdź je, wpisz ponownie i dotknij Testuj.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Po błędnym haśle twój FRITZ!Box przez jakiś czas blokuje logowanie. Odczekaj kilka minut, sprawdź hasło i dotknij Testuj.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 widzi światło rozproszone. Sprawdź, czy siedzi prosto i pewnie na porcie optycznym licznika.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 nie dostaje teraz wartości z twojego licznika. Czy jest na porcie optycznym licznika? Spróbuj ponownie za minutę.";
  @override
  String get koppelSolakonMeter =>
      "Podłączony licznik Solakon lub cęgi prądowe";
  @override
  String get koppelStekkerVraag =>
      "Co jest podłączone do tego gniazdka? Aplikacja używa gniazdka tylko dla paneli balkonowych, nigdy jako twojego przyłącza do sieci.";
  @override
  String get koppelStekkerBalkon =>
      "Panele balkonowe";
  @override
  String get koppelStekkerAnders =>
      "Coś innego";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Dobrze wiedzieć: dopóki tryb lokalny jest włączony, nie możesz już sterować baterią w aplikacji SunEnergyXT. Gdy znów wyłączysz tryb lokalny, sterowanie wróci, ale wtedy ta aplikacja nie odczyta już baterii.";
  @override
  String get koppelStapMennekes =>
      "Poproś instalatora o włączenie w twojej ładowarce serwera Modbus TCP dla systemów zarządzania energią. Wpisz tutaj adres IP swojej ładowarki. Działa z AMTRON 4You 500 i 4Business 700. Aplikacja tylko odczytuje.";
  @override
  String get koppelWaaromMennekes =>
      "Według skróconej instrukcji MENNEKES serwer Modbus TCP w ładowarce może włączyć tylko wykwalifikowany elektryk. Dlatego poproś o to swojego instalatora.";
  @override
  String get koppelStapSolarAssistant =>
      "Lokalne API SolarAssistant wymaga lokalnego hasła: ustaw je w „Configuration → Configure local access”. Wpisz tutaj adres IP swojego SolarAssistant i wklej poniżej token ze swojego SolarAssistant. Aplikacja tylko odczytuje.";
  @override
  String get koppelStapSunStrong =>
      "Wpisz tutaj adres IP swojego PVS5 lub PVS6; znajdziesz go w routerze. Wpisz poniżej numer seryjny swojego PVS; jest w aplikacji SunStrong Connect lub na etykiecie. Potrzebne oprogramowanie 2025.06 lub nowsze w PVS6, 2025.11 lub nowsze w PVS5. Aplikacja tylko odczytuje.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong tworzy hasło do lokalnego API twojego PVS z jego numeru seryjnego. Aplikacja sama oblicza je z numeru seryjnego i nigdy go nie pokazuje. Na tym telefonie zostaje tylko to hasło, w bezpiecznym magazynie; numer seryjny nie.";
  @override
  String get koppelStapBosch =>
      "Działa z K 40 RF (MX400) firm Bosch, Buderus i IVT, oprogramowanie 15.00.01 lub nowsze. Wpisz tutaj adres IP bramki; znajdziesz go w routerze. Wpisz poniżej Login i Pass z etykiety bramki. Naciśnij jednocześnie na 1 sekundę przyciski WLAN i Wireless na bramce (diody migają na niebiesko) i w ciągu 5 minut dotknij „Testuj”. Aplikacja tylko odczytuje.";
  @override
  String get koppelWaaromBosch =>
      "Bosch prosi jeden raz o Login i Pass z etykiety oraz naciśnięcie przycisków: tak pokazujesz, że masz dostęp do bramki. Aplikacja używa hasła z etykiety jeden raz, żeby dostać token, i go nie zapisuje. Na tym telefonie zostaje tylko token, w bezpiecznym magazynie.";
  @override
  String get koppelKlaarSerienummer =>
      "Przygotuj: adres IP i numer seryjny swojego PVS.";
  @override
  String get koppelKlaarLabel =>
      "Przygotuj: adres IP oraz Login i Pass z etykiety bramki. Naciśniesz też dwa przyciski na bramce.";
  @override
  String get koppelSerienummer =>
      "Numer seryjny";
  @override
  String get koppelLabelLogin =>
      "Login (etykieta)";
  @override
  String get koppelLabelPass =>
      "Pass (etykieta)";
  @override
  String get koppelDrukKnoppen =>
      "Naciśnij teraz jednocześnie na 1 sekundę przyciski WLAN i Wireless na bramce. Aplikacja czeka.";
  @override
  String get koppelKnoppenTeLaat =>
      "Przyciski nie zostały naciśnięte. Dotknij „Testuj” jeszcze raz.";
  @override
  String get koppelCertAnders =>
      "To urządzenie pokazuje inny certyfikat niż za pierwszym razem. Dlatego aplikacja się z nim nie łączy. Urządzenie zostało wymienione? Odłącz je i połącz ponownie.";
  @override
  String get koppelGroepWarmtepomp =>
      "Pompa ciepła";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Mówi aplikacji, ile teraz pobiera twoja pompa ciepła i jak ciepły jest twój bojler.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Gotowe: twoja pompa ciepła pobiera teraz $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Gotowe: woda w twoim bojlerze ma teraz $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Przez internet, z twoim własnym kluczem";
  @override
  String get koppelGroepCloudUitleg =>
      "Dla marek, których aplikacja nie może odczytać w twoim wifi, albo gdy to nie działa. Klucz tworzysz samodzielnie na swoim koncie u marki.";
  @override
  String get koppelWerktViaInternet =>
      "Działa przez internet: aplikacja odczytuje serwer marki, nie urządzenie w twoim wifi.";
  @override
  String get koppelStapFoxEss =>
      "Zaloguj się do Fox ESS Cloud. W swoim centrum osobistym, w zarządzaniu API, wygeneruj klucz API. Wybierz poniżej serwer, na który się logujesz, i wklej klucz. Aplikacja tylko odczytuje, najwyżej raz na minutę.";
  @override
  String get koppelStapSenec =>
      "Zaloguj się na developer.senec.com swoim kontem SENEC. Zasubskrybuj tam produkt; tak dostaniesz klucz subskrypcji. Wklej go poniżej. Aplikacja tylko odczytuje, najwyżej raz na minutę.";
  @override
  String get koppelStapVictronVrm =>
      "Połączenie z twoim GX w wifi nie działa albo nie jesteś w domu? Utwórz wtedy access token w VRM i wklej go poniżej. Aplikacja tylko odczytuje, najwyżej raz na minutę.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Dane idą z serwera $merk prosto do tego telefonu, z twoim własnym kluczem. Nie ma po drodze żadnego naszego serwera. Klucz zostaje tylko na tym telefonie, w jego bezpiecznym magazynie. Chcesz przestać? Rozłącz tutaj albo usuń klucz na swoim koncie u $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Przygotuj: klucz, który samodzielnie tworzysz na swoim koncie u $merk.";
  @override
  String get koppelCloudSleutel =>
      "Twój własny klucz";
  @override
  String get koppelKiesInstallatie =>
      "Masz w VRM więcej niż jedną instalację. Wybierz poniżej, którą aplikacja ma odczytywać; zostanie od razu przetestowana.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Klucz (już) nie działa. Utwórz nowy na swoim koncie u $merk, wklej go tutaj i dotknij Testuj.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw zastąpi $oud. Aplikacja odczytuje jedno urządzenie każdego rodzaju.";
  @override
  String get koppelAdresKloptNiet =>
      "Ten adres jest niepoprawny. Wygląda mniej więcej tak: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Twój klucz działa, ale na twoim koncie u $merk nie ma żadnej instalacji. Utwórz klucz na koncie, do którego należy twoja instalacja.";
  @override
  String get koppelFoxServerNakijken =>
      "Czy powyżej wybrano serwer, na który się logujesz?";
  @override
  String get koppelViaInternetKort =>
      "przez internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Klucz został usunięty z tego telefonu. Usuń go też na swoim koncie u $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Rozłączyć?";
  @override
  String get koppelOntkoppelUitleg =>
      "Aplikacja przestaje odczytywać i usuwa klucz lub hasło z tego telefonu. Możesz połączyć ponownie później.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Aplikacja przestaje odczytywać. Możesz połączyć ponownie później.";
  @override
  String get koppelToonSleutel =>
      "Pokaż tekst";
  @override
  String get koppelVerbergSleutel =>
      "Ukryj tekst";
  @override
  String get koppelOpslaanVraag =>
      "Test się udał. Czy chcesz zapisać to urządzenie, zanim wrócisz?";
  @override
  String koppelGekoppeld(String label) =>
      "Połączono: $label. Aplikacja pokazuje teraz twoje prawdziwe pomiary.";
  @override
  String get koppelTestBezig =>
      "Testuję…";
  @override
  String get koppelNietOpIphone =>
      "Ta marka nie działa jeszcze na iPhonie. Aplikacja jej tu nie odczytuje.";
  @override
  String get koppelIntroCloud =>
      "Połącz licznik, falownik, baterię, ładowarkę auta albo pompę ciepła. Wtedy aplikacja pokaże, ile naprawdę teraz wytwarzasz i zużywasz. Aplikacja tylko odczytuje: większość marek w twoim własnym wifi, kilka przez internet z twoim własnym kluczem.";
  @override
  String get koppelProefUitlegCloud =>
      "Nowość: aplikacja tylko odczytuje, w twojej własnej sieci Wi-Fi albo przez internet z twoim własnym kluczem. Raport z testu nam pomaga.";
  @override
  String get koppelSerienummerKort =>
      "Wpisz cały numer seryjny swojego PVS, tak jak na etykiecie.";
  @override
  String get koppelGekoppeldKort =>
      "połączono";
  @override
  String koppelGeluktWatt(String w) =>
      "Gotowe: licznik pokazuje teraz $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Znalezione marki: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Serwer marki teraz nie odpowiada. Masz internet? Spróbuj ponownie za kilka minut.";
  @override
  String get onlineApparaatCloud =>
      "Twoje połączone urządzenie, przez serwer marki";
  @override
  String get onlineStuurtSleutel =>
      "Wysłano: twój własny klucz do tej marki. Z powrotem: pomiary twojego urządzenia.";
  @override
  String get eigenPrijsTitel =>
      "Twoja własna cena prądu";
  @override
  String get eigenPrijsNiet =>
      "Z własnym kontem Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Masz umowę dynamiczną w Tibber? Zaloguj się wtedy własnym kontem Tibber. Aplikacja planuje wtedy według twojej własnej ceny za każdy kwadrans, wszystko wliczone. To wersja beta, tylko w wersjach testowych.";
  @override
  String get eigenPrijsWaarom =>
      "Dlaczego?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Ceny trafiają z Tibber prosto na ten telefon. Nie ma po drodze żadnego naszego serwera. Twoje dane logowania pozostają zaszyfrowane na tym telefonie. Chcesz przestać? Dotknij tutaj Odłącz: aplikacja usunie wtedy twoje dane logowania i ceny. Gdy włączysz szyfrowaną kopię zapasową kluczy połączeń, twoje dane logowania trafią do kopii, zaszyfrowane twoim hasłem. Zgodę całkowicie wycofasz na swoim koncie Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Zaloguj się w Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Po zalogowaniu trafisz na stronę SunMoment. Skopiuj adres tej strony i wklej go tutaj.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adres po zalogowaniu";
  @override
  String get eigenPrijsKoppel =>
      "Połącz";
  @override
  String get eigenPrijsGekoppeld =>
      "Połączono. Aplikacja planuje według twojej własnej ceny.";
  @override
  String get eigenPrijsBron =>
      "Źródło: Tibber (twoja własna umowa)";
  @override
  String get eigenPrijsOntkoppel =>
      "Odłącz";
  @override
  String get eigenPrijsOpnieuw =>
      "Zaloguj się ponownie w Tibber, aby dalej korzystać z własnej ceny.";
  @override
  String get eigenPrijsFout =>
      "Połączenie się nie udało. Zaloguj się ponownie i wklej nowy adres.";
  @override
  String get eigenPrijsKiesHuis =>
      "Który dom?";
  @override
  String get eigenPrijsGeenHuis =>
      "Na twoim koncie Tibber nie ma żadnego domu.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Twoja własna cena jest ujemna ${isToday ? "dziś" : "jutro"} od $van do $tot: dostajesz wtedy pieniądze za zużyty prąd. To, co i tak musi pracować, włącz właśnie wtedy.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Twoja własna cena jest teraz ujemna, do $tot: dostajesz pieniądze za zużyty prąd. To, co i tak musi pracować, włącz właśnie teraz.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Twoje ceny są znane do: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Twoje dzisiejsze ceny są znane. Jutrzejsze przychodzą zwykle w ciągu popołudnia.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Twoje ceny na dziś i jutro są znane.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Z Tibber nie przyszły jeszcze żadne ceny. Aplikacja spróbuje ponownie później.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Twoja cena Tibber jest w walucie $munt. Aplikacja nie obsługuje jeszcze tej waluty, więc planuje bez twojej ceny.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Twoja cena Tibber jest w walucie $munt, ale aplikacja liczy tu w walucie $hier. Dlatego planuje bez twojej ceny.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "To nie jest adres po zalogowaniu. Skopiuj adres strony SunMoment i wklej go tutaj.";
  @override
  String get eigenPrijsGeweigerd =>
      "Tibber nie dostał zgody. Nic nie zostało połączone.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber jest teraz nieosiągalny. Spróbuj ponownie za chwilę z tym samym adresem.";
  @override
  String get eigenPrijsPlakken =>
      "Wklej";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Odłączyć?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Aplikacja usunie twoje dane logowania do Tibber i ceny z tego telefonu. Potem znów będzie planować bez twojej ceny.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Z cenami z $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Źródło: $bron (u ciebie w domu)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planuj z cenami z $bron";
  @override
  String get thuisPrijsVoor =>
      "Aplikacja planuje wtedy z tymi cenami, a nie z cenami godzinowymi, które pobiera sama.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Aplikacja odczytuje twoje ceny prądu w twojej własnej sieci Wi-Fi, prosto z $bron. Zostają na tym telefonie. Aplikacja bierze cenę taką, jaką podaje $bron. Nie ma w niej podatków i marży? Wtedy kwoty w aplikacji też są bez nich.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Aplikacja prosi $bron o ceny.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron nie podaje cen. Najpierw ustaw tam swoją cenę prądu.";
  @override
  String thuisPrijsVast(String bron) =>
      "W $bron cena jest taka sama przez cały dzień. Dla ceny nie ma więc znaczenia, kiedy coś włączysz.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron wymaga hasła. Aplikacja nie może wtedy odczytać cen.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron jest teraz poza zasięgiem. Aplikacja może odczytać ceny tylko w domu, w twojej własnej sieci Wi-Fi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Aplikacja nie może odczytać odpowiedzi z $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron podaje ceny w walucie $munt. Z tą walutą aplikacja nie może planować.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron podaje ceny w walucie $munt, ale aplikacja liczy tu w walucie $hier. Sprawdź, czy waluta w $bron jest właściwa.";
  @override
  String get thuisPrijsDagNiet =>
      "Cen na ten dzień nie ma jeszcze na tym telefonie.";
  @override
  String get thuisPrijsOpen =>
      "Otwórz aplikację w domu, w swojej sieci Wi-Fi. Wtedy je pobierze.";
  @override
  String get onlineEigenPrijs =>
      "Twoja własna cena prądu, w Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Wysłano: twoje własne dane logowania do Tibber. Odebrano: twoje własne ceny.";
  @override
  String get onlineViaInternet =>
      "Urządzenie połączone przez internet twoim własnym kluczem jest na tej liście.";
  @override
  String get koppelGroepLaadpaal =>
      "Ładowarka";
  @override
  String koppelGeluktLaden(String kw) =>
      "Gotowe: twoja ładowarka ładuje teraz z mocą $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Zostaje tylko na tym telefonie, w jego bezpiecznym magazynie.";
  @override
  String get koppelApparaatId =>
      "ID urządzenia";
  @override
  String get koppelWachtwoord =>
      "Hasło";
  @override
  String get koppelWachtwoordAlsAan =>
      "Hasło (tylko jeśli jest włączone)";
  @override
  String get koppelGebruiker =>
      "Nazwa użytkownika";
  @override
  String get koppelMeetwaarde =>
      "Wartość";
  @override
  String get koppelMeetwaardeHulp =>
      "Puste przy gniazdku. Przy czytniku licznika na przykład SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Najpierw wpisz klucz lub hasło.";
  @override
  String koppelGeluktAf(String kw) =>
      "Gotowe: licznik mówi, że teraz pobierasz z sieci $kw\u00A0kW.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Gotowe: falownik mówi, że panele dają teraz $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Gotowe: urządzenie odpowiada.";
  @override
  String get koppelStapHomeWizard =>
      "Włącz lokalne API licznika P1 w aplikacji HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Masz Fronius GEN24? Otwórz stronę internetową falownika, przejdź do Komunikacja → Solar API i włącz je. Jeśli się nie da, zapytaj instalatora.";
  @override
  String get koppelApiUit =>
      "Lokalne API jest jeszcze wyłączone.";
  @override
  String get koppelNietBereikbaar =>
      "Brak połączenia. Czy jesteś w domu, w swoim wifi?";
  @override
  String get koppelToestemming =>
      "Czy aplikacja może używać sieci domowej? Włącz „Sieć lokalna”: Ustawienia → SunMoment.";
  @override
  String get koppelOnbekend =>
      "To urządzenie daje odpowiedź, której aplikacja nie zna. Czy wybrana marka jest właściwa? Wtedy wyślij nam raport z testu poniżej.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'To urządzenie prosi o hasło. Aplikacja się nie loguje, więc na razie nie może go odczytać.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'To urządzenie prosi o hasło lub token. Wpisz je poniżej i ponownie dotknij Testuj.';
  @override
  String get amKoppelBezet =>
      'Urządzenie odpowiada, ale inne aplikacje właśnie je odczytują. Spróbuj ponownie za minutę.';
  @override
  String get amKoppelMeterPin =>
      'Twój WattWächter nie dostaje jeszcze z licznika wartości mocy. Czy jest na porcie optycznym licznika? Jeśli nadal nic nie daje, najpierw odblokuj PIN licznika.';
  @override
  String get amKoppelEsphomeNamen =>
      'Twój czytnik ESPHome nie ma czujników o nazwach „Power Consumed” i „Power Produced”. Aplikacja czyta tylko te nazwy, tak jak ma je SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Nie działa z nazwą? Wpisz wtedy adres IP; znajdziesz go w swoim routerze.';
  @override
  String get amKoppelShellyGeenEm =>
      'Ten Shelly nie ma licznika energii, który aplikacja odczytuje. Aplikacja odczytuje Shelly EM, 3EM, Pro 3EM, Pro EM lub EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Urządzenie odpowiada, ale teraz nie dostaje danych z twojego licznika. Czy jest dobrze podłączone do portu licznika? Spróbuj ponownie za minutę.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant odpowiada, ale twój panel Energia nie zna jeszcze sieci, paneli ani baterii. Ustaw je tam i ponownie dotknij Testuj.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Aplikacja nie znajduje tej wartości w twoim urządzeniu Tasmota. Podaje ono: $paden. Wpisz jedną z nich w polu Wartość.';
  @override
  String get koppelGeenThuisAdres =>
      "To nie jest adres w twoim wifi. Aplikacja nic tam nie wysyła.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "AGD przez Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Dla Bosch, Siemens, Neff, Gaggenau i Constructa. Aplikacja widzi, kiedy pralka, suszarka lub zmywarka kończy pracę.";
  @override
  String get hcWaarom =>
      "Logujesz się na stronie Home Connect, w swojej przeglądarce. Aplikacja nigdy nie widzi hasła. Klucz zostaje na tym telefonie. Tylko gdy włączysz szyfrowaną kopię zapasową kluczy urządzeń, trafia do kopii, zaszyfrowany twoją frazą hasła. Aplikacja uruchamia coś tylko wtedy, gdy dotkniesz.";
  @override
  String get hcKoppel =>
      "Połącz Home Connect";
  @override
  String get hcCodeUitleg =>
      "Zaloguj się na stronie Home Connect. Prosi o kod? Wpisz ten kod:";
  @override
  String get hcOpenPagina =>
      "Otwórz stronę";
  @override
  String get hcKopieerCode =>
      "Skopiuj kod";
  @override
  String get hcWachten =>
      "Czekam, aż się zalogujesz…";
  @override
  String get hcVerlopen =>
      "Kod wygasł. Spróbuj ponownie.";
  @override
  String get hcGeweigerd =>
      "Nie udzielono zgody. Nic nie zostało połączone.";
  @override
  String get hcGekoppeld =>
      "Połączono z Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect nie pokazuje pralki, suszarki ani zmywarki.";
  @override
  String get hcKiesMachine =>
      "Które to urządzenie?";
  @override
  String get hcNietGekozen =>
      "Jeszcze nie wybrano. Dotknij, aby wybrać.";
  @override
  String get hcOntkoppelVraag =>
      "Klucz Home Connect zostanie usunięty z tego telefonu. Urządzenia niczego nie zauważą. Udzielona przez ciebie zgoda obowiązuje w Home Connect, dopóki jej tam nie wycofasz.";
  @override
  String hcKlaarOm(String tijd) =>
      "Koniec o $tijd (według urządzenia)";
  @override
  String hcStartOm(String tijd) =>
      "Start o $tijd (według urządzenia)";
  @override
  String hcNaAdvies(String duur) =>
      "To $duur później niż w poradzie.";
  @override
  String hcVoorAdvies(String duur) =>
      "To $duur wcześniej niż w poradzie.";
  @override
  String get hcZoalsAdvies =>
      "Dokładnie tak jak w poradzie.";
  @override
  String get hcGeenEindtijd =>
      "Urządzenie nie ma jeszcze godziny zakończenia.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Ustaw godzinę zakończenia na $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Ustaw godzinę startu na $tijd";
  @override
  String get hcBevestigTitel =>
      "Ustawić urządzenie?";
  @override
  String hcBevestigEind(String tijd) =>
      "Urządzenie uruchomi wybrany program później i skończy o $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Zmywarka uruchomi wybrany program o $tijd.";
  @override
  String get hcInstellen =>
      "Ustaw";
  @override
  String get hcNietVerbonden =>
      "Urządzenie nie jest teraz połączone z Home Connect.";
  @override
  String get hcBedieningUit =>
      "Włącz na urządzeniu sterowanie zdalne.";
  @override
  String get hcStartUit =>
      "Włącz na urządzeniu zdalny start. Pozostaje włączony przez około 24\u00A0godziny.";
  @override
  String get hcLokaalBezig =>
      "Ktoś używa teraz przycisków urządzenia. Spróbuj za chwilę.";
  @override
  String get hcNietKlaar =>
      "Urządzenie nie jest gotowe do startu. Włącz je i zamknij drzwiczki.";
  @override
  String get hcGeenProgramma =>
      "Najpierw wybierz program na urządzeniu.";
  @override
  String get hcGelukt =>
      "Gotowe. Urządzenie jest ustawione.";
  @override
  String hcFout(String tekst) =>
      "Home Connect zgłasza: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect jest teraz niedostępny. Spróbuj później.";
  @override
  String get hcOpnieuwKoppelen =>
      "Połączenie już nie działa. Połącz Home Connect ponownie.";
  @override
  String get hcVernieuw =>
      "Odczytaj ponownie";
  @override
  String get hcStaatWacht =>
      "Twoje urządzenie czeka teraz na godzinę startu.";
  @override
  String get hcStaatDraait =>
      "Twoje urządzenie teraz pracuje.";
  @override
  String get hcGeenStarttijd =>
      "Twoje urządzenie nie podaje jeszcze godziny startu. Sprawdź na urządzeniu, czy czas jest ustawiony.";
  @override
  String get hcNietInAccount =>
      "Tego urządzenia nie ma już na twoim koncie Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "W Home Connect: $machines. Najpierw dodaj je do swoich urządzeń w aplikacji.";
  @override
  String get hcOpslagSlot =>
      "Nie można teraz odczytać bezpiecznego magazynu telefonu. Odblokuj telefon i spróbuj ponownie.";
  @override
  String get hcOntkoppelTitel =>
      "Rozłączyć?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: pralka, suszarka lub zmywarka (tylko wersja testowa)";
  @override
  String get onlineStuurtHomeConnect =>
      "Wysłano: klucz Home Connect i godzinę, gdy ją ustawiasz.";
  @override
  String liveOver(String kw) =>
      "Teraz $kw\u00A0kW nadwyżki: dobry moment, żeby coś włączyć.";
  @override
  String liveVanNet(String kw) =>
      "Teraz pobierasz z sieci $kw\u00A0kW.";
  @override
  String livePanelen(String kw) =>
      "Panele dają teraz $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Twój samochód ładuje się teraz z mocą $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Twoje samochody ładują się teraz razem z mocą $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "To ładowanie idzie teraz z sieci, w drogiej godzinie.";
  @override
  String get liveWachtAlsHetKan =>
      "Twoje panele dają teraz dużo mniej, niż przewidywano. Poczekaj, jeśli możesz.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Zmierzone teraz: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Bateria jest naładowana w ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Bateria pełna: to, co teraz włączysz, pochodzi ze słońca.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Wykresy";
  @override
  String get grafiekStroom =>
      "Prąd";
  @override
  String get grafiekGisteren =>
      "Wczoraj";
  @override
  String get grafiekZon =>
      "Słońce, zmierzone";
  @override
  String get grafiekZonVerwacht =>
      "Słońce, prognoza";
  @override
  String get grafiekVanNet =>
      "Z sieci";
  @override
  String get grafiekNaarNet =>
      "Do sieci";
  @override
  String get grafiekHuis =>
      "Dom";
  @override
  String get grafiekHuisUitleg =>
      "Zużycie domu jest wyliczone: sieć plus słońce plus bateria.";
  @override
  String get grafiekBesteUren =>
      "Najlepsze godziny";
  @override
  String get grafiekPrijzen =>
      "Ceny prądu";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Wyżej znaczy drożej. Kwoty zobaczysz, gdy wpiszesz własną cenę za kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Pod linią cena jest poniżej zera.";
  @override
  String get grafiekBatterij =>
      "Bateria";
  @override
  String get grafiekApparaten =>
      "Urządzenia";
  @override
  String get grafiekAuto =>
      "Ładowanie samochodu";
  @override
  String get grafiekWarmtepomp =>
      "Pompa ciepła";
  @override
  String get grafiekPerDag =>
      "Dziennie";
  @override
  String get grafiek7Dagen =>
      "7 dni";
  @override
  String get grafiek30Dagen =>
      "30 dni";
  @override
  String get grafiekAlleenOpen =>
      "Zmierzone, gdy aplikacja była otwarta.";
  @override
  String get grafiekGeenMeting =>
      "Wykresy pomiarów pojawią się, gdy połączysz licznik, falownik lub baterię.";
  @override
  String get grafiekNogNiets =>
      "Nie ma jeszcze nic do pokazania.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Słońce: najwyżej $kw o $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Z sieci $vanNet, do sieci $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Bateria teraz $nu, najniżej $laag, najwyżej $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: najwyżej $kw, dziś $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Słońce $zon, z sieci $vanNet, do sieci $naarNet.";
  @override
  String get grafiekNu =>
      "Teraz";
  @override
  String get grafiekGoedkoopsteUur =>
      "Najtańsza godzina";
  @override
  String get grafiekDeelsGemeten =>
      "Zmierzone częściowo";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct zużyte na własne potrzeby";
  @override
  String get grafiekGemiddeldPerDag =>
      "Średnio dziennie";
  @override
  String get grafiekGemiddeld =>
      "Średnia";
  @override
  String get grafiekSamenVandaag =>
      "Łącznie dziś";
  @override
  String get grafiekTotNu =>
      "Do teraz";
  @override
  String get grafiekNietGemeten =>
      "Nie zmierzono";
  @override
  String get grafiekToonTabel =>
      "Pokaż jako tabelę";
  @override
  String get grafiekVerbergTabel =>
      "Ukryj tabelę";
  @override
  String get grafiekKTijd =>
      "Godzina";
  @override
  String get grafiekKDag =>
      "Dzień";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Zmierzone przez $bron o $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Dopóki masz system opustów, pora dnia nie daje oszczędności."
        : "Dopóki masz system opustów, zużycie własne jest warte tylko opłaty za oddawanie: ${approx(kosten)} za kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Od $vanaf r. zużycie własne jest warte ${approx(later)} za kWh więcej niż oddanie prądu do sieci.";
  }
  @override
  String opDag(int weekday) => const ['w poniedziałek', 'we wtorek', 'w środę', 'w czwartek', 'w piątek', 'w sobotę', 'w niedzielę'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Twój telefon blokuje powiadomienia SunMoment.";
  @override
  String get betalingNogVerwerkt => "Płatność jest jeszcze przetwarzana. To może chwilę potrwać.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Nie musisz płacić ponownie. Później dotknij „$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Sprawdź ponownie";
  @override
  String get winkelBezig => "Trwa przetwarzanie, chwilę…";
  @override
  String get terugbetaaldTekst => "Pełna wersja jest wyłączona: sklep nie pokazuje już twojego zakupu. Dzieje się tak po zwrocie pieniędzy albo gdy w sklepie jest zalogowane inne konto.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Dziś godzina już nie ma znaczenia.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Jutro taniej: $venster.";
  @override
  String get geenWeerbericht => "Brak prognozy";
  @override
  String get geenWeerberichtTekst => "Gdy znów zadziała, zobaczysz swój moment.";
  @override
  String get meldTochThuistijd => "Powiadamiaj mimo to, według czasu w domu";
  @override
  String meldingenTijdThuis(String plaats) => "Powiadomienia przychodzą według czasu: $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Od jutra w akumulatorze będzie mało energii. Lepiej zrób pranie dziś." : "Od jutra w akumulatorze będzie mało energii.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Od jutra: $woord do ${const ['poniedziałku', 'wtorku', 'środy', 'czwartku', 'piątku', 'soboty', 'niedzieli'][weekday - 1]} włącznie.";
  @override
  String get zonKomtNietOp => "W te dni słońce tu nie wschodzi.";
  @override
  String get gebruikGoedkopeUren => "Korzystaj z tanich godzin.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Poczekaj do jutra." : "Poczekaj do ${const ['poniedziałku', 'wtorku', 'środy', 'czwartku', 'piątku', 'soboty', 'niedzieli'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Musi być dziś? $venster." : "Musi być jutro? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')} za darmo, potem jednorazowa płatność, jeśli zechcesz.";
  @override
  String get kiesEerstPlaats => "Najpierw wybierz miejscowość.";
  @override
  String get kiesPlaatsUitLijst => "Dotknij swojej miejscowości na liście.";
  @override
  String get zonVoorbijVandaag => "Dzisiejsze słońce już minęło.";
  @override
  String get zonnigsteUrenVoorbij => "Najbardziej słoneczne godziny dzisiaj już minęły.";
  @override
  String nogGratis(int days) => "Jeszcze $days ${_plural(days, one: 'dzień', few: 'dni', many: 'dni')} za darmo";
  @override
  String get weerKort => "Pogoda: niemiecka służba meteorologiczna (DWD)";
  @override
  String get prijsRedenMinstDuur => "Najtańsza pora, która pasuje.";
  @override
  String get jaMeldHetMe => "Tak, daj mi znać";
  @override
  String get eenPrijsAnders =>
      "Inna umowa? Zmień to tutaj.";
  @override
  String get alElders => "Masz już SunMoment gdzie indziej?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Najtaniej";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Masz tę taryfę: $naam? Tanio: $uren.";
  @override
  String get landVraagDureUren =>
      "Czy prąd kosztuje cię więcej w stałych godzinach?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Jutro mniej słońca.";
  @override
  String get rekenhulpTitel => "Ile jest warta twoja własna energia?";
  @override
  String get rekenhulpUitleg => "Wpisz, ile kosztuje kWh z sieci i ile dostajesz za kWh oddaną do sieci. Wtedy zobaczysz, ile jest warta kWh z twojego dachu.";
  @override
  String get zelfGebruikGeenWinst => "Przy twojej taryfie zużycie własne nie oszczędza pieniędzy. Pora nie ma znaczenia.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Tutaj prąd ze słońca daje więcej, gdy oddajesz go do sieci. Dlatego aplikacja planuje twoje urządzenia na najtańsze godziny, a nie według słońca.";
  @override
  String get boilerOpPrijs =>
      "Bojler: niech grzeje w najtańszych godzinach, a nie wtedy, gdy świeci słońce. Prąd ze słońca daje więcej, gdy oddajesz go do sieci.";
  @override
  String get zonGelijkPrijsTelt =>
      "Tutaj prąd ze słońca daje co najmniej tyle samo, gdy oddajesz go do sieci. Dlatego aplikacja planuje twoje urządzenia na najtańsze godziny, a nie według słońca.";
  @override
  String get boilerOpPrijsGelijk =>
      "Bojler: niech grzeje w najtańszych godzinach, a nie wtedy, gdy świeci słońce. Prąd ze słońca daje co najmniej tyle samo, gdy oddajesz go do sieci.";
  @override
  String get zonAllesVerkocht =>
      "Cały twój prąd ze słońca jest sprzedawany. To, czego używasz w domu, pochodzi z sieci. Pora nie ma znaczenia dla twojego rachunku.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Tutaj prąd oddany do sieci daje więcej, niż kosztuje prąd z sieci. Lepiej włączaj urządzenia, gdy słońce nie świeci na twoje panele, na przykład po zachodzie słońca${rond == null ? '' : ' (około $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Lepiej po zachodzie słońca';
  @override
  String autoMorgenZon(String kwh) =>
      "Jutro twój dach da autu około $kwh\u00A0kWh. W nocy ładuj tylko tyle, ile potrzebujesz jutro rano.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "rower elektryczny", 'laptop' => "laptop", 'phone' => "telefon lub powerbank", 'tools' => "akumulatory narzędzi", 'mower' => "robot koszący", _ => id };
  @override
  String get kleineApparatenVraag => "Co chętnie ładujesz energią słoneczną?";
  @override
  String get kleineApparatenUitleg => "Ekran „Dziś” pokaże wtedy, kiedy twoje panele dają na to dość prądu. Moc każdej ładowarki to szacunek.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Od $van do $tot twoje panele dają dość prądu, żeby ładować: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Zestaw balkonowy";
  @override
  String get salderenKlopt => "Zgadza się";
  @override
  String get salderenAnders => "U mnie jest inaczej";
  @override
  String get salderenToch => "Chcesz mimo to korzystać z własnego słońca?";
  @override
  String get salderenDagzinAan => "Pokaż najlepszy moment";
  @override
  String get huisgenootVraag => "Mieszkasz z kimś? Połącz się z domownikami: wszyscy zobaczycie, co już działa.";
  @override
  String get autoThuisVraag => "Kiedy auto stoi w dzień pod domem?";
  @override
  String get autoAlleenWeekend => "Tylko w weekend";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Dziś mało słońca. Lepszy dzień: $dag." : "Jutro mało słońca. Lepszy dzień: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Liczone bez magazynu energii. Masz go? Dodaj go w: $waar.";
  @override
  String salderenZin(String plaats) =>
      "W miejscowości $plaats zwykle obowiązuje system opustów: to, co oddajesz do sieci, odlicza się od tego, co pobierasz. Pora dnia mało wtedy zmienia na rachunku.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Kiedy chcesz o tym usłyszeć?';
  @override
  String get wanneerOchtend => 'Rano';
  @override
  String get wanneerAvond => 'Poprzedniego wieczoru';
  @override
  String get wanneerMoment => 'Gdy nadejdzie pora';
  @override
  String get wanneerAllebei => 'Rano i poprzedniego wieczoru';
  @override
  String get wanneerMomentUitleg => 'Powiadomienie przychodzi, gdy trzeba włączyć urządzenie.';
  @override
  String get kanaalDag => 'Codzienne powiadomienie';
  @override
  String get kanaalDagUitleg => 'Najlepszy moment dla twoich urządzeń';
  @override
  String get stilVraag => 'Aplikacja przez chwilę milczała, bo dawno jej nie otwierano. Nie było cię?';
  @override
  String get stilTerug => 'Tak, jestem z powrotem';
  @override
  String get stilGeen => 'Wolę bez powiadomień';
  @override
  String get ietsAnders => 'Coś innego?';
  @override
  String get balkonsetTelt => 'Zestaw balkonowy też się liczy.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Dziś mało słońca. Tanio: $venster.' : 'Jutro mało słońca. Tanio: $venster.';
  @override
  String get proefVoorbijGrijs => 'Okres próbny się skończył. Dziś nic nie tracisz: jest mało słońca.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Słońce $window.';
  @override
  String redenWisselend(String window) => 'Częściowo słonecznie: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Ustawiasz później? Wybierz ustawienie, przy którym ruszy około $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Niech ruszy około $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Nie wiesz, jaki timer ma twoje urządzenie. Aplikacja poda godzinę, o której ma ruszyć.';
  @override
  String regelTimerAanname(String uren) =>
      'Aplikacja zakłada timer sięgający najwyżej $uren naprzód.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Więcej';
  @override
  String get grpPlaatsPanelen => 'Miejsce i panele';
  @override
  String get grpMeldingenThuis => 'Powiadomienia i dom';
  @override
  String get tipsTitel => 'Porady';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Tutaj za prąd ze słońca dostajesz więcej, niż kosztuje prąd z sieci. Wtedy własne zużycie nie daje pieniędzy. Dlatego aplikacja nie pokazuje kwoty.';
  @override
  String get maandBlokken =>
      'Tutaj twoja cena zależy od tego, ile prądu zużywasz w miesiącu, a nie od godziny.';
  @override
  String get gratisTot24Kwh =>
      'W tych godzinach za darmo jest najwyżej 24\u00A0kWh dziennie. Powyżej płacisz najniższą stawkę z pozostałych godzin. Sprawdź w swojej umowie.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Do $jaar roku nadal rozliczasz się w systemie opustów. Do tego czasu pora niewiele zmienia na rachunku. Potem: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Do $jaar roku nadal rozliczasz się w systemie opustów. W polu „$tariefTerugKort” wpisz, ile sprzedawca płaci za kWh prądu, który oddajesz do sieci. To liczy się od $jaar roku. Nie wiesz? Zostaw pole puste.";
  @override
  String gebruiktKwh(String kwh) =>
      "Zużyto ${approx(withKwh(kwh))}";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Z tego $kwh dodatkowo dzięki porze";
  @override
  String waaromGebruikt(String kwh) =>
      "Ten cykl zużywa $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Jeśli włączysz teraz, będzie działać całkowicie na prądzie ze słońca."
      : pct >= 50
          ? "Jeśli włączysz teraz, będzie działać głównie na prądzie ze słońca."
          : "Jeśli włączysz teraz, będzie działać częściowo na prądzie ze słońca.";
  @override
  String get faqTitel =>
      "Częste pytania";
  @override
  String get faqNietErbij =>
      "Nie ma tu twojego pytania? Wyślij nam wiadomość.";
  @override
  String get faqAlleenEngels =>
      "Na razie te odpowiedzi są po angielsku.";
  @override
  String get aannameThuis =>
      "Aplikacja zakłada, że w ciągu dnia ktoś jest w domu.";
  @override
  String kloptNietPad(String a, String b) =>
      "To nieprawda? Zmień to w $a → $b.";
  @override
  String get perWeekAanname =>
      "To typowe liczby; nie zostały wpisane przez ciebie. Nie zgadza się? Dotknij „$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Na podstawie tych liczb aplikacja wybiera dla każdego urządzenia najbardziej słoneczne dni tygodnia. Dzisiejszy plan się nie zmienia. Kreska (–) oznacza: nie ma jeszcze liczby, więc nie ma propozycji tygodniowej dla tego urządzenia.";
  @override
  String get tijdAanpassen =>
      "Zmień godzinę";
  @override
  String get anderMoment =>
      "Włączone o innej porze";
  @override
  String get anderMomentUitleg =>
      "Wybierz godzinę. Aplikacja policzy słońce z tej chwili.";
  @override
  String dagMeesteZon(String venster) =>
      "Najwięcej słońca około $venster.";
  @override
  String get dagPlanKomt =>
      "Plan z godzinami pojawia się dzień wcześniej, w zakładce „$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Bez paneli słońce nic nie zmienia na rachunku. Aplikacja nie wie, czy będzie padać.";
  @override
  String get plaatsGeenPostcode =>
      "Nie można szukać po kodzie pocztowym. Wpisz nazwę swojej miejscowości albo większej w pobliżu.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: na płaskim dachu, pochylone na stelażu. $dakPlatLiggend: panele naprawdę leżą płasko.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "ktoś z twojego domu";
  @override
  String get terugOpDieTelefoon =>
      "Cofnąć można tylko na tamtym telefonie.";
  @override
  String get zelfInvullen =>
      "Nie, wypełnię samodzielnie";
  @override
  String get proefAppleVraagt =>
      "Potem Apple poprosi o potwierdzenie bezpłatnego zakupu. Nic nie płacisz.";
  @override
  String proefStartIosLater(int dagen) =>
      "Na iPhonie i iPadzie okres próbny uruchamiasz samodzielnie, przyciskiem „${proefStartKnop(dagen)}” na ekranie $instellingen → $volledigTitel. Żadna opłata nigdy nie zostanie pobrana automatycznie.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Napisz do nas: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Zobacz pełną wersję";
  @override
  String get typJePlaats =>
      "Wpisz swoją miejscowość";
  @override
  String get geenGpsRegel =>
      "Aplikacja nie pyta o twoją lokalizację. Po prostu wpisz swoją miejscowość.";
  @override
  String get huisgenootStart =>
      "Ktoś z domowników już używa SunMoment? Zeskanuj lub wklej kod";
  @override
  String get huisgenootStartGeen =>
      "Połączono. Ustawień domowników jeszcze tu nie ma. Odpowiedz na pytania tutaj.";
  @override
  String get huisgenootStartOffline =>
      "Brak internetu. Spróbuj ponownie później albo odpowiedz na pytania samodzielnie.";
  @override
  String herinnerMeOm(String tijd) =>
      "Przypomnij mi o $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "O $tijd dostaniesz powiadomienie.";
  @override
  String get gewoneDagLabel =>
      "Brak prognozy pogody: to zwykły dzień o tej porze roku.";
  @override
  String get verwachtingTeOud =>
      "Twoja ostatnia prognoza ma ponad trzy dni, więc nie jest już używana.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer na $uren · gotowe około $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer na $uren · start około $tijd";
  @override
  String get andersMenu =>
      "Inna godzina";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Dziś bez powiadomienia: tak ma być. W dniu z wystarczającym słońcem aplikacja znów się odezwie."
          : "Dziś bez powiadomienia: tak ma być. Aplikacja znów się odezwie w pierwszym dniu z wystarczającym słońcem. Według prognozy: $dag.";
  @override
  String get exportWeetJe =>
      "Wiesz, ile prądu z twoich paneli trafiło do sieci w zeszłym roku? Wtedy aplikacja liczy dokładniej.";
  @override
  String get invullen =>
      "Wpisz";
  @override
  String get welkomKlein =>
      "Bez konta · kilka krótkich pytań";
  @override
  String get instellingenBewaard =>
      "Twoje ustawienia są zapisane.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Mniej więcej o tej porze na twoje panele pada dużo słońca. Wtedy ten cykl działa ${bijnaAlles ? 'prawie w całości' : 'w dużej części'} na twoim własnym prądzie.";
  // Review 9 #15 (R9B): one short word in the strip of coming days;
  // "częściowo słonecznie" broke inside the word.
  @override
  String dagKortTegel(DayVerdict v) => switch (v) {
        DayVerdict.wisselend => 'zmienna',
        _ => dagKort(v),
      };
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Brakuje mi (wstaw x w nawiasy):\n[ ] cen godzinowych w moim kraju\n[ ] ładowania domowego magazynu energii z sieci\n[ ] czegoś innego:\n";
  @override
  String get huisNogEenTelefoon =>
      "Połącz kolejny telefon";
  @override
  String get huisWatGedeeld =>
      "Co jest udostępniane?";
  @override
  String get huisTelefoonNaam =>
      "Jak nazywa się ten telefon?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Tę nazwę widzą tylko twoi domownicy. Na przykład: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Połączono z: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Jeszcze do zrobienia na tym telefonie";
  @override
  String get nieuweTelefoonUitleg =>
      "Kilka rzeczy nie przechodzi w pliku. Załatw je tutaj.";
  @override
  String get nieuweTelefoonHuis =>
      "Domownicy byli połączeni? Jeśli jeszcze możesz, najpierw odłącz stary telefon. Potem połącz ten telefon ponownie.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Połącz ten telefon";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Od ${eind.day} ${_maandDatum(eind.month)} dostajesz mniej za prąd, który oddajesz do sieci. Wtedy ta aplikacja pomaga ci najbardziej.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Dziś' : 'Jutro'} $venster prąd jest dużo droższy niż zwykle.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Dziś' : 'Jutro'} pora dnia niewiele zmienia.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Między $van a $tot oddawanie prądu do sieci cię kosztuje. Zużyj wtedy jak najwięcej na miejscu.";
  @override
  String get uurWilIk =>
      "Daj znać, że tego chcesz";
  @override
  String get contractCheckAuto =>
      "Auto nie jest liczone. U ciebie to ono robi pewnie największą różnicę.";
  @override
  String get contractCheckGroot =>
      "Domowy magazyn energii i pompa ciepła nie są liczone. Wynik dotyczy tylko pralki, zmywarki i suszarki.";
  @override
  String get tariefStaatOp =>
      "Jest na twoim rozliczeniu rocznym.";
  @override
  String tariefResultaat(String gap) =>
      "Zużycie własne jest teraz warte ${approx(gap)} za kWh więcej niż oddanie prądu do sieci.";
  @override
  String get exportPerUur =>
      "Za prąd oddany do sieci dostaję co godzinę inną cenę";
  @override
  String get exportPerUurUitleg =>
      "Aplikacja liczy wtedy co godzinę z ceną giełdową. Opłat ani marż twojego sprzedawcy aplikacja nie zna: kwota jest szacunkiem. Dostajesz stałą cenę za prąd oddany do sieci? Wtedy zostaw to wyłączone.";
  @override
  String get uurTerugGeenBedrag =>
      "Za prąd oddany do sieci dostajesz co godzinę inną cenę. Aplikacja może policzyć kwotę tylko dla dzisiejszego dnia, z dzisiejszymi cenami i twoją własną ceną za kWh. Dlatego widzisz tu kWh, a nie kwotę.";
  @override
  String somUurTerug(String gap) =>
      "Za prąd oddany do sieci dostajesz co godzinę inną cenę. Aplikacja porównuje ze zwykłą porą dnia: twoja własna cena średnio z całego dnia minus cena giełdowa w słonecznych godzinach, ważona tym, ile jest wtedy słońca. Dziś to $gap za kWh. Opłat twojego sprzedawcy za oddawanie prądu aplikacja nie zna.";
  @override
  String get tariefKostenHoe =>
      "Jak płacisz za oddawanie prądu do sieci?";
  @override
  String get tariefKostenPerKwh =>
      "Za kWh";
  @override
  String get tariefKostenVast =>
      "Stała kwota za miesiąc lub próg";
  @override
  String get tariefKostenVastUitleg =>
      "Stałej kwoty aplikacja nie liczy na jeden cykl: jedno pranie na prądzie ze słońca jej nie zmienia. Oddając mniej, możesz jednak trafić do niższego progu.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Reszta (${approxKwh(kwh)}) będzie z sieci." : "Reszta (${approxKwh(kwh)}): od $from do $to.";
  @override
  String get autoOp1FaseMeer =>
      "Na 1 fazie więcej pochodzi z twojego dachu.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'dziś' : 'jutro'} zostaje mało słońca. Mimo to musisz ładować? Najwięcej słońca jest od $from do $to.";
  @override
  String get ampMinUitleg =>
      "Nie możesz zmniejszyć prądu ładowania? Wybierz wtedy ten sam co wyżej.";
  @override
  String get autoDeelsNet =>
      "Część będzie z sieci.";
  @override
  String get autoZelf =>
      "Tak, moja ładowarka sama to ustawia";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Ciepła woda: ustaw program ciepłej wody pompy ciepła na $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Wybrane przez aplikację: w dniu z prognozą pogody liczy się temperatura. Od 18\u00A0°C aplikacja nie liczy nic, przy mrozie całą moc, a pomiędzy część.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Auto jednak stoi w domu? Wtedy od $from do $to, $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Twój magazyn energii: dziś wieczorem ${approxKwh(kwh)}${ochtend ? ', wystarczy do rana' : tot == null ? '' : ', wystarczy do ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Twój magazyn energii jest pełny około $tijd. Potem twoje słońce idzie do sieci: to najlepszy moment dla twoich urządzeń.";
  @override
  String get accuVangtAlles =>
      "Twój magazyn energii nie naładuje się do pełna i przyjmie wszystko. Pora ma wtedy małe znaczenie.";
  @override
  String accuNietVol(String kwh) =>
      "Twój magazyn energii nie naładuje się do pełna: słońce doda do niego ${approxKwh(kwh)}. To, co włączasz w dzień, idzie prosto z dachu.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Auto i bojler biorą najpierw ${approxKwh(kwh)} słońca. To nie trafia do magazynu energii."
          : car
              ? "Auto bierze najpierw ${approxKwh(kwh)} słońca. To nie trafia do magazynu energii."
              : "Bojler bierze najpierw ${approxKwh(kwh)} słońca. To nie trafia do magazynu energii.";
  @override
  String get omvormerGrens =>
      "Twój falownik daje najwyżej";
  @override
  String get omvormerGrensUitleg =>
      "Puste = bez limitu. Moc jest podana na falowniku albo w jego aplikacji.";
  @override
  String omvormerVeelMeer(String panels) =>
      "To dużo więcej niż wszystkie twoje panele razem ($panels). Czy liczba jest poprawna? Literówka wpływa na każdą prognozę.";
  @override
  String omvormerVeelMinder(String panels) =>
      "To dużo mniej niż wszystkie twoje panele razem ($panels). Czy liczba jest poprawna? Aplikacja nie policzy wtedy więcej w słoneczny dzień.";
  @override
  String get basisVerbruik =>
      "Twój dom zużywa zawsze około";
  @override
  String leegIsAanname(String v) =>
      "Puste = $v (wybrane przez aplikację).";
  @override
  String get avondVerbruik =>
      "Twój dom zużywa wieczorem około";
  @override
  String get boilerVermogen =>
      "Moc twojego bojlera";
  @override
  String get ogWegVerbruik =>
      "Gdy mnie nie ma, na dzień";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Między $van a $tot twój zestaw daje ${approx(watt)} więcej, niż zużywa dom. Dobry moment na: ładowanie albo urządzenie do $watt.";
  @override
  String get balkonAllesZelf =>
      "To, co twój zestaw daje dziś, dom zużywa już sam (lodówka, router). Nie musisz nic planować.";
  @override
  String get aannamesTitel =>
      "Co zakłada aplikacja?";
  @override
  String get aannameEigen =>
      "Wybrane przez aplikację";
  @override
  String get aannameZelf =>
      "Wpisane";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Twój dom bez urządzeń: $thuis, gdy ktoś jest w domu, $weg, gdy nikogo nie ma, i w nocy.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Falownik: nie wpisano limitu. Aplikacja liczy z mocą twoich paneli." : "Falownik: najwyżej $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Z prądu twoich paneli ${percent(pct)} ginie w kablach, falowniku i przez brud na panelach. To standardowa wartość PVGIS (Komisja Europejska).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Bojler: $kw kW, $duur dziennie.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Zestaw balkonowy: nie wpisano mocy. Aplikacja liczy z mocą $watt. To limit dla zestawów balkonowych, a nie moc twojego zestawu."
          : "Zestaw balkonowy: najwyżej $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Tutaj twój zestaw może oddawać łącznie najwyżej $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Ile watów wolno i czy możesz samodzielnie go podłączyć, zależy od kraju.";
  @override
  String get stekkerRegelsKnop =>
      "Zobacz zasady tam, gdzie mieszkasz";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Zestaw balkonowy: nie wpisano mocy. Aplikacja liczy z mocą $watt${usual ? ', czyli typowym rozmiarem' : ''}. Ile watów wolno, zależy od kraju.";
  @override
  String get aannameBron =>
      "Liczba ze źródłem";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "W domu w ciągu dnia: ${overdag == null ? 'zależy od dnia' : overdag ? 'tak' : 'nie'}.${terug == null ? '' : " Z powrotem w domu około $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Aplikacja liczy jedno mycie w zmywarce jako około $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Aplikacja liczy jedno suszenie w suszarce jako około $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Link się nie otworzył. Adres jest teraz w twoim schowku.";
  @override
  String get controleTitel =>
      "Jak sprawdzić to samemu";
  @override
  String get controleOpbrengst =>
      "Produkcja dnia: porównaj z aplikacją falownika.";
  @override
  String get controleNet =>
      "Mniej oddane do sieci: spójrz na stan licznika.";
  @override
  String get controleBesparing =>
      "Oszczędność: to szacunek. Nie da się jej zmierzyć.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'To, co tu zmienisz, zapisuje się od razu.';
  @override
  String get planVerandertVraag =>
      'Twój plan się zmieni. Kontynuować?';
  @override
  String get doorgaanKnop =>
      'Kontynuuj';
  @override
  String gewijzigd(String wat) =>
      'Zmieniono: $wat';
  @override
  String get ongedaanGemaakt =>
      'Cofnięto.';
  @override
  String get paneelMinder =>
      'Jeden panel mniej';
  @override
  String get paneelMeer =>
      'Jeden panel więcej';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: raz mniej w tygodniu';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: raz więcej w tygodniu';
  @override
  String get anderDakVraag =>
      'Inny dach też?';
  @override
  String get anderDakJa =>
      'Tak, inny dach';
  @override
  String get zelfdePanelen =>
      'Nie, te same panele';
  @override
  String get vorigeInstellingenTerug =>
      'Przywróć poprzednie ustawienia';
  @override
  String get vorigeInstellingenUitleg =>
      'Wrócą ustawienia sprzed przejęcia. Możesz to zrobić przez 24 godziny.';
  @override
  String get terugzetten =>
      'Przywróć';
  @override
  String get allesWissen =>
      'Usuń wszystko i zacznij od nowa';
  @override
  String get nietAllesGewist =>
      'Nie udało się usunąć wszystkiego. Spróbuj ponownie.';
  @override
  String get allesWissenUitleg =>
      'Twoje ustawienia i oszczędności na tym telefonie znikną. Twój zakup zostaje.';
  @override
  String get wissenKnop =>
      'Usuń';
  @override
  String get nlVoorlichting =>
      'holenderski serwis informacji dla konsumentów';
  @override
  String get woordenlijstTitel =>
      'Słowniczek';
  @override
  String get paarDagenWeg =>
      'Nie będzie mnie kilka dni…';
  @override
  List<(String, String)> get woordenlijst => const [
        // Fixer 74: the Polish schemes (net-billing, RCE, depozyt) in
        // place of a feed-in fee Poland does not have (research
        // internal notes §1).
        // Factor 1.23: Ministry of Climate reply to Sejm interpellation
        // 19932 (api.sejm.gov.pl/sejm/term10/interpellations/attachment/
        // ATTDYZJ3H/i19932-o1.pdf, opened 4 Dec 2026).
        ('Net-billing',
            'Prąd, który oddajesz, jest wyceniany w złotych po cenie rynkowej (RCE), razy 1,23. Ta kwota trafia do depozytu prosumenckiego. Depozyt obniża tylko koszt energii na rachunku, nie opłaty za dystrybucję.'),
        ('System opustów (net-metering)',
            'Stary system dla instalacji zgłoszonych przed 1 kwietnia 2022 r. Za każdą oddaną kWh możesz potem pobrać z sieci 0,8 kWh (do 10 kW) lub 0,7 kWh (10–50 kW).'),
        ('Wp i kWp',
            'Wat szczytowy (Wp): tyle daje panel w standardowym teście w ostrym słońcu (1000\u00A0W/m², 25\u00A0°C). Na dworze zwykle jest to trochę mniej, a w zimny, pogodny dzień czasem więcej. 1 kWp (kilowat szczytowy) to 1000 Wp.'),
        ('Falownik',
            'Urządzenie, które zamienia prąd stały z paneli na prąd zmienny, taki jak w gniazdkach w domu.'),
        ('Opłata zależna od mocy szczytowej',
            'Płacisz też za swoją najwyższą moc pobraną w jednej chwili, nie tylko za całe zużycie.'),
        ('Umowa z ceną dynamiczną',
            'Cena twojego prądu zmienia się co godzinę lub co kwadrans, razem z ceną na rynku.'),
        ('Cena za oddaną kWh',
            'Ile dostajesz za każdą kWh, którą oddajesz do sieci.'),
        ('Cykl',
            'Jedno uruchomienie urządzenia, na przykład jedno pranie.'),
        ('Własne słońce',
            'Prąd z twoich paneli, który od razu zużywasz w domu.'),
        ('Cena giełdowa',
            'Cena prądu na giełdzie, bez podatków i bez kosztów sprzedawcy.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Słońce wróciło';
  @override
  String get meldingenUit => 'Powiadomienia są wyłączone';
  @override
  String get hulpTandwiel =>
      '„Ustawienia” oznaczają tutaj ustawienia telefonu (koło zębate), a nie ustawienia SunMoment.';
  @override
  String get hulpLaatZien =>
      'Nie udaje się? Pokaż ten ekran komuś, kto ci pomaga.';
  @override
  String get hulpAndereTelefoons => 'Inne telefony';
  @override
  String get testNietGezien => 'Nie widzisz go?';
  @override
  String get watTeldeMee => 'Co zostało policzone';
  @override
  String get weggehaald => 'Usunięto';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} z ${balkon ? 'twojej instalacji balkonowej' : 'twojego dachu'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} dodatkowo z ${balkon ? 'twojej instalacji balkonowej' : 'własnego dachu'} dzięki tej porze";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Ten cykl dostaje ${approxKwh(kwh)} z ${balkon ? 'twojej instalacji balkonowej' : 'twojego dachu'}: ${approxPercent(pct)} tego, co zużywa.";
  @override
  String waaromTijdstip(String kwh) =>
      "Różnica, ${approxKwh(kwh)}, to dodatek dzięki porze. Liczy się jako oszczędność.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Te cykle zużywają ${approxKwh(kwh)} z ${withKwh(over)}, które zostają.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Oczekiwane ${isToday ? 'dziś' : 'jutro'}: ${approxKwh(kwh)} z twojej instalacji balkonowej";
  @override
  String get batterijNietOplost =>
      "Czego magazyn energii nie załatwia: gdy jest pełny, reszta idzie do sieci. W pochmurny dzień się nie napełnia; wtedy liczy się bezpośrednie słońce. A ciężki cykl wieczorem opróżnia go przed nocą.";
  @override
  String get batterijNetLaden =>
      "Aplikacja nie liczy jeszcze ładowania z sieci.";
  @override
  String get batterijNetLadenStand =>
      "Ładuje się w nocy z sieci? Wtedy rano wpisz w „$accuStandVraag”, jak bardzo jest naładowany.";
  @override
  String get accuBruikbaarHulp =>
      "W aplikacji twojego magazynu nazywa się to często rezerwą. Rezerwa ${percent(10)}? Wybierz ${percent(90)}. Pojemność to już część użytkowa? Wybierz ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Więcej o twoim magazynie";
  @override
  String get onlineThuisnetwerk =>
      "Aplikacja odczytuje twoje połączone urządzenia w twojej sieci domowej, gdy aplikacja jest otwarta. To nie idzie przez internet. Dlatego nie ma tego na tej liście.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "magazyn energii" : "magazyn energii ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "pusty";
  @override
  String ogTegelLaagst(int pct) =>
      "najniżej ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "około $tijd";
  @override
  String ogRendement(int pct) =>
      "Z tego, co trafia do akumulatora, wraca około ${percent(pct)}. Ta liczba pochodzi od jednego producenta akumulatorów litowych (Tesla Powerwall 3, karta katalogowa 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Z tego, co trafia do akumulatora kwasowo-ołowiowego, wraca około ${percent(pct)}. Ta liczba pochodzi z badania dla Departamentu Energii USA (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Wybrane przez aplikację: bez słońca dom zużywa $avondKw\u00A0kW wieczorem i $nachtKw\u00A0kW w nocy.${warmtepompKw == null ? '' : " Po zachodzie słońca dochodzi też twoja pompa ciepła: około $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Z magazynem energii jako oszczędność liczy się to, o ile mniej dom bierze z sieci niż przy cyklu o zwykłej porze (start między $van a $tot). Aplikacja liczy to w odcinkach półgodzinnych, razem z magazynem.";
  @override
  String get geldBatterijOnbekend =>
      "Masz magazyn energii, ale aplikacja nie zna jego wielkości. Dlatego nie ma tu kwoty. Wpisz wielkość w sekcji $instellingen → $grpPlaatsPanelen → $grpDak; wtedy aplikacja policzy z twoim magazynem.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Nie trzeba";
  @override
  String timerZetVanaf(String tijd) =>
      "Ustaw timer od $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Teraz nie musisz nic robić. O $tijd dostaniesz powiadomienie.";
  @override
  String get landGewijzigdPrijzen =>
      "Kraj zmieniony. Twoje ceny zostały usunięte.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'To tłumaczenie nie zostało jeszcze sprawdzone. Widzisz błąd? Zgłoś go.';
  @override
  String get nogNietNagekeken => 'jeszcze niesprawdzone';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Ze wszystkimi opłatami płacisz wtedy średnio $prijs za kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Ze wszystkimi opłatami dostajesz wtedy pieniądze: średnio $prijs za kWh.";
  @override
  String get autoNaApparaten =>
      "Zacznij ładować, gdy inne urządzenia skończą pracę, nie w tym samym czasie.";
  @override
  String get uurprijsGeenBedrag =>
      "Przy cenach godzinowych kWh jest co godzinę warta coś innego. Aplikacja nie zna jeszcze tych cen dla twojej okolicy. Dlatego widzisz kWh, a nie kwotę.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Twoja cena w czasie cyklu, ze wszystkimi opłatami: średnio $prijs za kWh. O zwykłej porze ($van–$tot) tego dnia: średnio $gewoon.";
  @override
  String get tipEigenDroger =>
      "Policzone dla twojej suszarki (zobacz $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Z panelami aplikacja planuje według twojego słońca: w słonecznych godzinach twój własny prąd jest najtańszy. W pochmurne dni zajrzyj do aplikacji swojego sprzedawcy.";
  @override
  String get uurGeenLeverancier =>
      "Tanich godzin szukaj w aplikacji swojego sprzedawcy.";
  @override
  String get uurKiesZelf =>
      "Wybierz tanie godziny samodzielnie";
  @override
  String get salderenGestoptTitel =>
      "System opustów się skończył";
  @override
  String get salderenGestoptTekst =>
      "Prąd z paneli zużyty w domu jest teraz wart więcej niż prąd oddany do sieci. Wpisz nową cenę za oddaną kWh i opłatę za oddawanie, wtedy kwota będzie się zgadzać.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dni okresu próbnego, w których aplikacja miała dla ciebie plan: $dagen. Nie zaznaczono jeszcze żadnego cyklu. Dlatego nie policzono oszczędności.";
  @override
  String get nooitVanzelf =>
      "Nie musisz nic robić. Żadna opłata nigdy nie zostanie pobrana automatycznie.";
  @override
  String get koopGratisDal =>
      "Pozostaje bezpłatne: dzisiejsze tanie godziny.";
  @override
  String koopVia(String winkel) =>
      "Płacisz jednorazowo przez $winkel. Bez abonamentu i bez automatycznego odnawiania.";
  @override
  String get proefWinkelWeg =>
      "App Store teraz nie odpowiada. Dlatego okres próbny nie może się jeszcze zacząć. Sprawdź, czy masz internet i czy w App Store jest zalogowane twoje konto.";
  @override
  String get herstelNogNiets =>
      "Nie znaleziono jeszcze zakupu. Spróbuj ponownie za minutę. Sprawdź też, czy używasz konta, z którego kupiono aplikację.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Jakie urządzenia i jaki timer?";
  @override
  String get toonMijnPlan =>
      "Pokaż mój plan";
  @override
  String get timerKlaarOverUitleg =>
      "Wybierasz, za ile godzin program ma się skończyć.";
  @override
  String get timerStartOverUitleg =>
      "Wybierasz, za ile godzin program ma się zacząć (opóźniony start).";
  @override
  String get timerEindtijdUitleg =>
      "Wybierasz godzinę, o której program ma się skończyć.";
  @override
  String get timerGeenUitleg =>
      "Włączasz urządzenie samodzielnie. Aplikacja mówi, o której.";
  @override
  String get timerHulpKnop =>
      "Jak to sprawdzić na moim urządzeniu?";
  @override
  String get timerHulpTitel =>
      "Jak ustawić timer?";
  @override
  List<String> get timerHulpStappen => [
        "Załaduj urządzenie i wybierz program.",
        "Naciskaj przycisk z małym zegarem, aż liczba będzie taka, jak mówi aplikacja.",
        "Naciśnij start. Urządzenie czeka i zaczyna samo. Potem dotknij w aplikacji „$timerGezet”.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Jak to rozpoznać: nie możesz wybrać czasu krótszego niż program. Wybierasz 3 godziny i za 3 godziny jest gotowe.";
  @override
  String get timerHerkenStartOver =>
      "Jak to rozpoznać: czy możesz wybrać czas krótszy niż program, na przykład 1 godzinę? Wtedy masz ten timer. Wybierasz 3 godziny i za 3 godziny się zaczyna.";
  @override
  String get timerHulpMerk =>
      "Każda marka nazywa to inaczej: opóźniony start, godzina zakończenia, gotowe za. Nie masz pewności? Zajrzyj do instrukcji urządzenia.";
  @override
  String get zoLaten =>
      "Zostaw tak";
  @override
  String get geenMeldingen =>
      "Nie, bez powiadomień";
  @override
  String get meldingenLaterAan =>
      "Zawsze możesz je włączyć tutaj: $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Chcesz dostawać o tym powiadomienie rano?";
  @override
  String get plaatsTypHint =>
      "Wpisz pierwsze litery";
  @override
  String get plaatsNietGevonden =>
      "Nie ma twojej wsi na liście? Wybierz najbliższą większą miejscowość. To wystarczy.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: dziś wieczorem nic nie trzeba robić. Ustaw timer jutro rano.';
  @override
  String get testMeldingKnop => 'Wyślij powiadomienie próbne';
  @override
  String testMeldingTitel(String titel) => 'Przykład: $titel';
  @override
  String get testMeldingUitleg =>
      'To jest próba: tak wygląda twoje powiadomienie poranne.';
  @override
  String get testMeldingGestuurd =>
      'Powiadomienie próbne wysłane. Nie widzisz go? Zajrzyj do „$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Nie udało się wysłać powiadomienia próbnego.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "W domu i poza domem";
  @override
  String get stilleUrenTitel =>
      "Nie planuj, gdy śpisz";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Od $from do $to.";
  @override
  String get thuisKortIemand =>
      "Ktoś w domu w dzień";
  @override
  String get thuisKortWeg =>
      "Nikogo w domu w dzień";
  @override
  String thuisKortVanaf(String tijd) =>
      "W domu od $tijd";
  @override
  String get thuisKortPerDag =>
      "Zależnie od dnia tygodnia";
  @override
  String get stilleUrenAanKort =>
      "nie podczas snu";
  @override
  String wegKort(String datum) =>
      "poza domem do $datum włącznie";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · oddawanie $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · oddawanie $back · opłata $cost";
  @override
  String warmtepompKort(String kw) =>
      "Pompa ciepła: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "W Danii aplikacja sama dolicza opłatę dystrybucyjną twojego operatora za każdą godzinę. Nie wpisuj jej tutaj.";
  @override
  String get allInNettariefKies =>
      "W Danii aplikacja dolicza opłatę dystrybucyjną twojego operatora za każdą godzinę. Najpierw wybierz operatora sieci w sekcji $instellingen → $stroomEnPrijs. Do tego czasu nie zobaczysz kwot.";
  @override
  String get meldingOplossen =>
      "Napraw";
  @override
  String get batterijVooraf =>
      "Twój telefon ogranicza zużycie baterii przez tę aplikację. Powiadomienie może wtedy przyjść za późno albo wcale. Ustaw zużycie baterii aplikacji na „Bez ograniczeń”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Okres próbny możesz też zacząć później, gdy wróci słońce.${zon ? ' Do tego czasu dzisiejsza najbardziej słoneczna pora pozostaje bezpłatna.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "W twoim $dagen-dniowym okresie próbnym nie policzono jeszcze żadnego cyklu ani porady: było mało słońca.";
  @override
  String proefNietsGeteld(int dagen) =>
      "W twoim $dagen-dniowym okresie próbnym nie policzono jeszcze żadnego cyklu ani porady.";
  @override
  String get thuisWisselt =>
      "Zależy od dnia";
  @override
  String get thuisWisseltDagen =>
      "Dotknij dni, w które ktoś jest w domu w ciągu dnia.";
  @override
  String get thuisWisseltMeer =>
      "Własną godzinę na każdy dzień wybierzesz tutaj: $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Wolisz nie w nocy?";
  @override
  String get nieuwTijden =>
      "Aplikacja dokładniej wybiera teraz godziny startu. Mogą więc być inne niż dotychczas.";
  @override
  String get nieuwOverdagWeg =>
      "W dzień nikogo nie ma w domu? Aplikacja mówi teraz, co najlepiej zrobić przed wyjściem, a co po powrocie.";
  @override
  String get nieuwAutoZon =>
      "Twoje auto częściej dostaje teraz porę ładowania na własnym słońcu.";
  @override
  String get nieuwLangApparaat =>
      "Pompa basenowa lub inne urządzenie, które działa godzinami, dostaje teraz najbardziej słoneczne godziny.";
  @override
  String get nieuwTimerStap =>
      "Twój timer ma krok 2 lub 3 godzin? Możesz to teraz podać przy swoich urządzeniach. Wtedy rada pasuje do timera.";
  @override
  String get nieuwKoppelenZon =>
      "Nowość: połącz licznik, falownik albo domowy magazyn energii, zwykle we własnym wifi. Wtedy aplikacja pokaże, ile panele naprawdę teraz dają i ile zostaje.";
  @override
  String get nieuwKoppelenAccu =>
      "Nowość: połącz falownik albo baterię, zwykle we własnym wifi. Wtedy aplikacja pokaże, jak bardzo naładowana jest teraz naprawdę bateria i ile dają panele.";
  @override
  String get nieuwKoppelenMeter =>
      "Nowość: połącz inteligentny licznik we własnym wifi. Wtedy aplikacja pokaże, ile twój dom pobiera teraz z sieci. Tylko odczyt, tylko w domu.";
  @override
  String get nieuwGrafieken =>
      "Nowość w „$meerKnop”: $grafiekTitel. Tam widzisz, co zmierzyły połączone urządzenia, także dzień po dniu.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nowość w „$meerKnop”: $grafiekTitel. Tam widzisz dzisiejsze ceny prądu, a jutrzejsze, gdy tylko będą znane.";
  @override
  String get nieuwHuisgenoten =>
      "Telefony domowników łączą się teraz zaproszeniem ważnym 10 minut. Telefon, który jest już połączony, zatwierdza nowy. Potem dzielicie się też połączonymi urządzeniami i ich pomiarami.";
  @override
  String get nieuwSleutels =>
      "Nowość: klucze urządzeń mogą trafić do kopii zapasowej, zaszyfrowane frazą hasła, którą znasz tylko ty. Wtedy na nowym telefonie nie trzeba ponownie łączyć urządzeń.";
  @override
  String get nieuwJapan =>
      "Nowość w Japonii: aplikacja zna teraz ceny prądu z JEPX dla twojego obszaru. Twoja cena zmienia się co godzinę? Wybierz wtedy „$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Jak duży jest twój magazyn energii?";
  @override
  String get accuWeetNiet =>
      "Nie wiem";
  @override
  String get accuZonderGrootte =>
      "Bez pojemności aplikacja nie szacuje wieczoru. Pojemność znajdziesz w aplikacji lub instrukcji magazynu.";
  @override
  String get accuHint =>
      "Wpisz pojemność, a aplikacja oszacuje wieczór.";
  @override
  String get accuBruikbaar =>
      "Część do użycia";
  @override
  String get accuRendement => "Sprawność ładowania i rozładowania (z karty katalogowej)";
  @override
  String get accuVermogen =>
      "Ładowanie i rozładowanie, do";
  @override
  String accuStandaard(String v) =>
      "Nie wiesz? Zostaw tak: aplikacja liczy wtedy z $v.";
  @override
  String get accuStandVraag =>
      "Jak bardzo jest teraz naładowany?";
  @override
  String accuStand(int pct, String tijd) =>
      "Poziom: ${percent(pct)} (o $tijd). Aplikacja liczy od tego miejsca.";
  @override
  String get accuUitlegTitel =>
      "Tak aplikacja szacuje twój magazyn";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Aplikacja liczy w odcinkach półgodzinnych.\n\nMagazyn ładuje się tylko słońcem, którego nie zużywają dom i zaplanowane urządzenia, i nie szybciej, niż ustawisz. Bez słońca daje prąd do domu: wieczorem $avondKw\u00A0kW, w nocy $nachtKw\u00A0kW (wybrane przez aplikację). Z tego, co wchodzi, wraca około ${percent(rt)}. Ta liczba pochodzi od jednego producenta (Tesla Powerwall 3, karta katalogowa 2023); twój magazyn może się różnić. Jeśli aplikacja nie zna poziomu, bierze wczorajszy szacunek, a jeśli go nie ma: pusty o północy. Wszystko to szacunek.";
  @override
  String accuTot(String tijd) =>
      "Wystarczy do około $tijd.";
  @override
  String get accuTotOchtend =>
      "Wystarczy do rana.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: dziś wieczorem z magazynu, od $tijd";
  @override
  String accuAuto(String kwh) =>
      "Szacunek: około $kwh\u00A0kWh z magazynu. To, co weźmie auto, nie trafi w nocy do domu.";
  @override
  String accuWhyStartStand(String kwh) =>
      "O północy było w nim około $kwh\u00A0kWh: od podanego przez ciebie poziomu.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "O północy było w nim około $kwh\u00A0kWh: wczorajszy szacunek.";
  @override
  String get accuWhyStartLeeg =>
      "Nie wiemy, jak był naładowany: zakładamy, że o północy był pusty.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Twój magazyn: $kwh\u00A0kWh, ${percent(pct)} do użycia, ładowanie i rozładowanie do $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Dziś słońce ładuje go około $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Po zachodzie słońca dom zużywa z niego około $kwh\u00A0kWh (lodówka, światło).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: około $kwh\u00A0kWh z magazynu.";
  @override
  String accuOverzicht(String kwh) =>
      "Z magazynu dla twoich urządzeń: około $kwh\u00A0kWh własnego słońca (szacunek).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Dziś znika z planu i z powiadomień.';
  @override
  String get alGedaanUitleg =>
      'Nie liczy się jako oszczędność.';
  @override
  String get alGedaan =>
      'Już zrobione';
  @override
  String get alGedaanNietGeteld =>
      'Już zrobione. Nie liczy się jako oszczędność.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: dziś się nie mieści. Nie chcesz nic planować między $van a $tot.'
          : '$naam: jutro się nie zmieści. Nie chcesz nic planować między $van a $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: dziś nie ma w domu nikogo, kto mógłby włączyć urządzenie.'
          : '$naam: jutro nie będzie w domu nikogo, kto mógłby włączyć urządzenie.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: dziś w ciągu dnia nie mieści się w tanich godzinach. Włącz, kiedy ci pasuje."
          : "$naam: jutro w ciągu dnia nie zmieści się w tanich godzinach. Włącz, kiedy ci pasuje.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: dziś brak chwili poza drogimi godzinami.'
          : '$naam: jutro brak chwili poza drogimi godzinami.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Na 3 fazach zostaje dziś za mało słońca: potrzeba co najmniej $kw.'
          : 'Na 3 fazach zostanie jutro za mało słońca: potrzeba co najmniej $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Na 1 fazie da się od $van do $tot, jeśli ładowarka lub auto to umożliwia.';
  @override
  String widgetKlaar(String tijd) =>
      'gotowe $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: tyle może dać. Ile daje u ciebie, zobaczysz po kilku tygodniach w sekcji „$overzichtTitel”.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Twój okres próbny się zaczął';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Aplikacja może ci teraz naprawdę pomóc. Dlatego od dziś trwa twój bezpłatny okres próbny: ${_plural(dagen, one: '1 dzień', few: '$dagen dni', many: '$dagen dni')}. Tylko próbujesz? Przywróć poprzednie ustawienia ($pad) w ciągu ${_plural(proberen, one: '1 dnia', few: '$proberen dni', many: '$proberen dni')}, a ten okres próbny nie będzie się liczył. Można to zrobić tylko raz.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Nic nie jest planowane między $van a $tot. Dlatego to powiadomienie nie przychodzi: aplikacja nie planuje wtedy nic w nocy.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Nic nie jest planowane między $van a $tot. To powiadomienie przychodzi tylko dla taniej nocy poza tymi godzinami.';
  @override
  String get stilleUrenAuto => 'Nie dotyczy auta: ładuje się bezgłośnie.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, bojler i pompa ciepła';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Dziś twoja pompa ciepła sama zużywa słońce (${approx('$kw\u00A0kW')}). Dla twoich urządzeń zostaje za mało.'
          : 'Jutro twoja pompa ciepła sama zużyje słońce (${approx('$kw\u00A0kW')}). Dla twoich urządzeń zostaje za mało.')
      : 'Twoja pompa ciepła zużywa w dzień ${approx('$kw\u00A0kW')} słońca. Godziny to uwzględniają.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Nie zaktualizowano: teraz używany jest inny dom.";
  @override
  String huisKoppelingHuis(String naam) =>
      "To połączenie należy do domu „$naam”. Aplikacja udostępnia cykle i ustawienia tylko wtedy, gdy ten dom jest używany.";
  @override
  String get huisAlleenZon =>
      "Liczą się tylko cykle na prądzie ze słońca. „Już zrobione” widzą też domownicy, tylko dziś. „Nie dziś” zostaje tylko u ciebie. Widzą też, o której urządzenie zostało włączone.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Przejmij ustawienia z telefonu $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Przejmij ustawienia z telefonu: $name";
  @override
  String get huisgenootVeranderd =>
      "Ktoś z domowników coś zmienił. Przejąć?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Na tym telefonie ustawione inaczej: $wat. Przejęcie zastąpi także to.';
  @override
  String get huisgenootBekijken =>
      "Zobacz";
  @override
  String get pauzeSamenTitel =>
      "Przerwa";
  @override
  String get pauzeSamenUitleg =>
      "Przez jakiś czas bez powiadomień. Nie ma cię w domu? Wtedy też bez planu i widżetu. Ostatniego wieczoru przyjdzie jednak powiadomienie na następny dzień.";
  @override
  String get pauzeOokPlan =>
      "Też bez planu i widżetu (nie ma mnie w domu)";
  @override
  String get huisToevoegenNog =>
      "Dodaj kolejny dom";
  @override
  String get jeGegevens =>
      "Nowy telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Zasady obliczeń są publiczne';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Domy";
  @override
  String get huisToevoegen =>
      "Dodaj drugi dom";
  @override
  String get huisToevoegenUitleg =>
      "Na przykład dom wakacyjny. Każdy dom ma własne miejsce, panele, urządzenia i dziennik.";
  @override
  String get huisToevoegenKnop =>
      "Dodaj";
  @override
  String get huisNaamDit =>
      "Nazwa tego domu";
  @override
  String get huisNaamNieuw =>
      "Nazwa nowego domu";
  @override
  String get huisNaamThuis =>
      "Dom";
  @override
  String get huisNaamVakantie =>
      "Dom wakacyjny";
  @override
  String get huisNieuwStart =>
      "Nowy dom zaczyna z tymi samymi ustawieniami, bez dziennika. Potem wybierz w ustawieniach ($grpPlaatsPanelen) miejsce i panele tego domu.";
  @override
  String huisWisselMislukt(String name) =>
      "Przełączenie się nie udało. Nadal używasz domu $name. Spróbuj ponownie później.";
  @override
  String huisWisselVraag(String name) =>
      "Przełączyć na $name? Aplikacja uruchomi się ponownie z ustawieniami i dziennikiem tego domu.";
  @override
  String get huisWisselen =>
      "Przełącz";
  @override
  String get huisInGebruik =>
      "W użyciu";
  @override
  String get huisHernoemen =>
      "Zmień nazwę";
  @override
  String get huisVerwijderen =>
      "Usuń dom";
  @override
  String huisVerwijderVraag(String name) =>
      "Usunąć $name? Ustawienia i dziennik tego domu zostaną usunięte. Tego nie można cofnąć.";
  @override
  String huisOpties(String naam) =>
      "Opcje: $naam";
  @override
  String get huisAppBreed =>
      "Język, powiadomienia i twój zakup obowiązują dla wszystkich domów. Domownicy są przypisani do jednego domu. Plik na nowy telefon zawiera wszystkie domy.";
  @override
  String batterijAvond(String kwh) =>
      "Szacunek: po zachodzie słońca magazyn energii odda około $kwh\u00A0kWh na wieczór.";
  @override
  String get batterijWhyTitel =>
      "Jak szacujemy twój magazyn energii";
  @override
  String get batterijWhyRendement =>
      "Z energii słońca, która wchodzi, wraca około 89%: część traci się przy ładowaniu, część przy rozładowaniu. Ta liczba pochodzi od jednego producenta (Tesla Powerwall 3, karta katalogowa 2023). Twój magazyn może się różnić.";
  @override
  String get batterijWhyOnzeker =>
      "To szacunek: słońce, twoje rzeczywiste zużycie i poziom naładowania magazynu mogą być inne.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Pompa basenowa";
  @override
  String get ogGeneratorKnop =>
      "Agregat";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Uruchomię agregat na $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Jak długo?";
  @override
  String get ogGeneratorKw =>
      "Ile kW trafia do akumulatora?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Liczy się tego dnia jako +$kwh\u00A0kWh, w chwili, gdy akumulator jest najbardziej rozładowany. To twoje własne liczby.";
  @override
  String ogGenerator(String kwh) =>
      "Agregat: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "W %";
  @override
  String get ogInVolt =>
      "W woltach";
  @override
  String get ogVoltUitleg =>
      "Zmierz napięcie, gdy akumulator przez 6 godzin nie był ani ładowany, ani rozładowywany. Na przykład wcześnie rano, zanim słońce padnie na panele, przy jak największej liczbie wyłączonych urządzeń. Pod obciążeniem akumulator wygląda na bardziej rozładowany, niż jest. Tabela pochodzi od Trojan, dla akumulatorów kwasowo-ołowiowych z ciekłym elektrolitem w 25\u00A0°C. Dla AGM lub żelowych to szacunek.";
  @override
  String get inAgenda =>
      "Dodaj do kalendarza";
  @override
  String agendaTitel(String apparaat) =>
      "Włącz: $apparaat";
  @override
  String get agendaMislukt =>
      "Nie znaleziono kalendarza na tym telefonie.";
  @override
  String get csvKnop =>
      "Dziennik jako arkusz (CSV)";
  @override
  String get fooiUitleg =>
      "Napiwek pomaga opłacić serwery pogody, cen prądu i udostępniania domownikom oraz koszty samego tworzenia aplikacji, takie jak GitHub. Dzięki temu SunMoment pozostaje bez reklam i bez konta, i darmowy dla tych, których nie stać. Napiwek jest dobrowolny: nie dostajesz za niego nic dodatkowego.";
  @override
  String fooiKnop(String prijs) =>
      "Napiwek $prijs";
  @override
  String get fooiDank =>
      "Dziękuję za napiwek.";
  @override
  String get fooiMinder =>
      "O jeden mniej";
  @override
  String get fooiMeer =>
      "O jeden więcej";
  @override
  String get fooiAantal =>
      "Liczba";
  @override
  String get fooiAantalInPlay =>
      "Więcej niż jeden? Liczbę wybierzesz na ekranie płatności Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Twoja własna cena za kWh";
  @override
  String get allInUitleg =>
      "Przy cenach godzinowych płacisz więcej niż cena giełdowa. Wpisz, co dochodzi do każdej kWh, tak jak na rachunku lub w umowie: podatki i opłaty oraz marżę sprzedawcy, obie bez VAT. Wtedy zobaczysz, ile pieniędzy kosztuje każdy cykl. Bez tych liczb widzisz tylko tanio i drogo. Wyczyść pola, aby usunąć swoją cenę.";
  @override
  String get allInBelasting =>
      "Podatki i opłaty za kWh (bez VAT)";
  @override
  String get allInOpslag =>
      "Marża sprzedawcy za kWh (bez VAT)";
  @override
  String get allInBtw =>
      "VAT";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Przykład: przy cenie giełdowej $beurs za kWh płacisz $prijs za kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag przy twojej cenie";
  @override
  String get vergelijkFormule =>
      "Oblicz średnią według własnej ceny";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Średnia z godzin znanych aplikacji ($uren\u00A0godz.), każda godzina liczy się tak samo. Rachunek roczny jest dokładniejszy: uwzględnia, kiedy prąd był naprawdę zużywany.";
  @override
  String get voorproefTitel =>
      "Oddawanie do sieci rocznie";
  @override
  String get voorproefVeld =>
      "kWh oddane do sieci w zeszłym roku (z rozliczenia rocznego)";
  @override
  String voorproefTekst(String kwh) =>
      "Oddajesz do sieci ${approxKwh(kwh)} rocznie.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Przy $n ${_plural(n, one: 'cyklu', few: 'cyklach', many: 'cyklach')} tygodniowo na prądzie z własnych paneli oddasz do sieci ${approxKwh(kwh)} mniej rocznie. To szacunek.";
  @override
  String get voorproefStaffels =>
      "Niektórzy sprzedawcy naliczają opłaty za oddawanie energii progowo: powyżej pewnej liczby kWh płacisz wyższą kwotę. Jak to wygląda u ciebie, powie ci twój sprzedawca.";
  @override
  String balkonTitel(int watt) =>
      "Ile dałoby $watt W na moim balkonie?";
  @override
  String get balkonUitleg =>
      "Tylko próba: twoje ustawienia się nie zmieniają. Aplikacja liczy ze zwykłymi panelami słonecznymi po 430\u00A0Wp. Wybierz poniżej, jak mocny jest twój zestaw.";
  @override
  String get balkonRechtop =>
      "Pionowo (na balustradzie balkonu)";
  @override
  String get balkonSchuin =>
      "Pod kątem (na ziemi lub płaskim dachu)";
  @override
  String balkonJaar(String kwh) =>
      "W zwykłym roku ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Dziś, przy obecnej pogodzie: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Tyle wytwarzają panele. Oszczędzasz tylko na tym, co dom zużywa w danej chwili; reszta często trafia do sieci bez zapłaty.";
  @override
  String get balkonNietOpgeslagen =>
      "To szacunek w kWh. Nic nie zostało zapisane. Aplikacja liczy balkon bez cienia. Jeśli pada na niego cień, będzie mniej.";
  @override
  String get stroomkaartTitel =>
      "Cena za godzinę";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Cena za godzinę. Tanio: $goedkoop. Drogo: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Przy twojej cenie: od ${approx(laag)} do ${approx(hoog)} za kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "W domu według dnia tygodnia";
  @override
  String get weekroosterUitleg =>
      "Na przykład w poniedziałek w domu, a w środę w pracy. Suszarka i urządzenia bez timera czekają wtedy, aż ktoś będzie w domu.";
  @override
  String get weekroosterThuis =>
      "W domu";
  @override
  String get weekroosterWegWisselt =>
      "Poza domem, pora się zmienia";
  @override
  String weekroosterWegTot(String tijd) =>
      "Poza domem, w domu od $tijd";
  @override
  String get weekroosterGelijk =>
      "Codziennie tak samo";
  @override
  String get huisInstellingenOvernemen =>
      "Przejmij ustawienia od domowników";
  @override
  String get huisInstellingenVraag =>
      "Przejąć ustawienia od domowników?";
  @override
  String get huisInstellingenUitleg =>
      "Twoje miejsce, dach, urządzenia, timery, umowa i ceny, operator sieci i samochód będą jak na drugim telefonie. Twoje powiadomienia, język, „$grpThuisWeg”, zakup i połączenie zostają twoje.";
  @override
  String get huisInstellingenKnop =>
      "Przejmij";
  @override
  String get huisInstellingenKlaar =>
      "Ustawienia przejęte";
  @override
  String get huisInstellingenFout =>
      "Nie udało się. Spróbuj ponownie później.";
  @override
  String get huisInstellingenDelen =>
      "Domownicy dostają też twoje miejsce, dach, urządzenia, timery, umowę, ceny i samochód, zaszyfrowane, żeby mogli je przejąć. Nigdy nie dzieje się to samoczynnie. Widzą też nazwę tego telefonu.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Udostępniaj moje ustawienia domownikom";
  @override
  String wegVanTot(String van, String tot) =>
      "Poza domem od $van do $tot włącznie";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Nie ma cię w domu do $tot włącznie. Do tego czasu bez planu i bez powiadomień.${offGrid ? " Aplikacja śledzi tylko akumulator." : ""}";
  @override
  String get wegTerug =>
      "Jestem z powrotem";
  @override
  String get wegWidget =>
      "Nie ma cię w domu";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Jutro nie ma cię w domu";
  @override
  String get dakPlatLiggend =>
      'Leżące płasko (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Płaski dach ze wschodem i zachodem? Zrób z tego dwie części';
  @override
  String get warmtepompVraag =>
      'Pompa ciepła do ogrzewania';
  @override
  String warmtepompKw(String kw) =>
      'W dzień zimą ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'To szacunek. Zimą pompa ciepła zużywa prąd także w dzień. Ten prąd trafia najpierw do pompy ciepła, więc dla twoich urządzeń zostaje mniej słońca. W łagodniejsze dni aplikacja liczy mniej, w ciepłe dni nic. Ile pompa zużywa w dzień, może pokazać aplikacja twojej pompy ciepła. Nie wliczaj tutaj ciepłej wody. O nią aplikacja pyta przy bojlerze.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Dziś w nocy tanio: $venster';
  @override
  String get avondmeldingNacht =>
      'Powiadomienie wieczorne: tania noc';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Co wysyła aplikacja";
  @override
  String get privacyKopWeer =>
      "Pogoda";
  @override
  String get privacyKopHuisgenoten =>
      "Domownicy";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Bez konta. Aplikacja nie wysyła nam niczego, co moglibyśmy przeczytać.",
        "Dociera do nas tylko wiadomość z opinią, którą wyślesz samodzielnie.",
        "Wszystkie twoje ustawienia zostają na twoim telefonie, chyba że połączysz domowników. Przy umowie dynamicznej telefon pobiera też z Bunny.net plik cen twojej strefy cenowej.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Twój telefon sam pobiera prognozę pogody (dane służb meteorologicznych, np. niemieckiej DWD). Jak przy każdym zapytaniu w internecie, źródło pogody widzi twój adres IP.",
        "Twoja prognoza jest przygotowana dla twojego miejsca. Telefon pobiera duży region z naszych plików pogodowych w Bunny.net i sam wybiera z niego twoje miejsce. Dzięki temu nikt nie wie, gdzie mieszkasz. Jak przy każdym zapytaniu w internecie, Bunny.net widzi twój adres IP, ale nie twoje miejsce ani twoje ustawienia.",
        "Bright Sky to tylko rezerwa: jeśli nasze własne pliki pogodowe zawiodą, telefon z Androidem pyta Bright Sky o pogodę. Bright Sky dostaje wtedy twoją lokalizację, zaokrągloną do obszaru około 10 km. Nie na iPhonie i iPadzie.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Tylko jeśli połączysz domowników.",
        "Wtedy twoja lista tego, które urządzenie kiedy zostało włączone, oraz ustawienia twojego domu (miejscowość, dach, urządzenia, umowa) są przesyłane w postaci zaszyfrowanej przez nasz mały skrypt w Bunny.net. Przesyłana jest też informacja, które urządzenie oznaczono dziś jako „Już zrobione”. To nigdy nie liczy się jako oszczędność.",
        "Nie możemy ich odczytać. Domownik przejmie twoje ustawienia tylko przyciskiem, nigdy samoczynnie.",
      ];
  @override
  String get privacyAllesLezen =>
      "Przeczytaj całość";
  @override
  String get beloftesKop =>
      "Obietnice, które możesz sprawdzić";
  @override
  String get belofteAccount =>
      "Bez konta";
  @override
  String get belofteAccountCheck =>
      "Nie zakładasz u nas konta i nigdy się u nas nie logujesz.";
  @override
  String get belofteTracking =>
      "Bez śledzenia";
  @override
  String belofteTrackingCheck(String online) =>
      "W „$online” widzisz ostatnie zapytania aplikacji i dokąd trafiły.";
  @override
  String get belofteData =>
      "Twoje dane należą do ciebie";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: wszystkie twoje dane w jednym pliku.";
  @override
  String get belofteSom =>
      "Każda oszczędność ma swoje wyliczenie";
  @override
  String get belofteSomCheck =>
      "Dotknij (i) obok oszczędności.";
  @override
  String get belofteOnafhankelijk =>
      "Niezależna";
  @override
  String get belofteOnafhankelijkCheck =>
      "Żadnych umów z dostawcami energii. Bez reklam, bez subskrypcji.";
  @override
  String get helpVerbeterenTitel =>
      "Pomóż ulepszyć SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Wyślij kilka liczb, które najpierw zobaczysz";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment nie ma oprogramowania śledzącego. Chcesz pomóc? Wyślij te liczby. Poniżej widzisz je dokładnie tak, jak trafią do maila. Nic nie jest wysyłane automatycznie: maila wysyłasz ty i możesz najpierw coś z niego usunąć.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'ok.\u00A0';
  // P063-4: "Ok." at the start of a line reads like "OK"; write it out.
  @override
  String approxStart(Object value) => 'Około\u00A0$value';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Wszystko jest dla ciebie bezpłatne";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Nie masz paneli słonecznych i płacisz tę samą cenę przez cały dzień. Nie ma więc czego odblokowywać: wszystko w aplikacji zostaje bezpłatne. Jeśli dojdą panele, tanie godziny albo ceny godzinowe, możesz tutaj samodzielnie włączyć bezpłatny okres próbny ($dagen ${_plural(dagen, one: "dzień", few: "dni", many: "dni")})."
      : "Nie masz paneli słonecznych i płacisz tę samą cenę przez cały dzień. Nie ma więc czego odblokowywać: wszystko w aplikacji zostaje bezpłatne. Jeśli dojdą panele, tanie godziny albo ceny godzinowe, zacznie się wtedy bezpłatny okres próbny ($dagen ${_plural(dagen, one: "dzień", few: "dni", many: "dni")}).";
  @override
  String get koopMens =>
      "Twój zakup opłaca prognozy pogody i utrzymuje aplikację bez reklam i bez konta SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Płacisz tę samą cenę przez cały dzień. Czy umowa z tanimi godzinami oszczędziłaby ci pieniądze? Wpisz ceny ze znalezionej przez siebie oferty.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Twoja cena teraz: $prijs za kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Cena w tanich godzinach, wszystko wliczone";
  @override
  String get vergelijkDuur =>
      "Cena w drogich godzinach, wszystko wliczone";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Najpierw wpisz swoją cenę za kWh. Wtedy aplikacja może porównać.";
  @override
  String get vergelijkEenAltijd =>
      "Przy tych cenach twoja cena jest zawsze niższa.";
  @override
  String get vergelijkUrenAltijd =>
      "Przy tych cenach umowa z tanimi godzinami jest zawsze tańsza. Nawet jej cena w drogich godzinach jest niższa niż twoja cena.";
  @override
  String vergelijkDrempel(int procent) =>
      "Tanie godziny oszczędzają pieniądze dopiero wtedy, gdy zużywasz w nich ponad ${percent(procent)} swojego prądu.";
  @override
  String get vergelijkUurUitleg =>
      "Masz umowę z cenami godzinowymi. Porównaj swoją średnią cenę z jedną stałą ceną.";
  @override
  String get vergelijkGemiddeld =>
      "Średnio zapłacone za kWh, wszystko wliczone (z rachunku)";
  @override
  String get vergelijkVast =>
      "Stała cena do porównania, wszystko wliczone";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Przy cenach godzinowych twoja cena była o ok. $verschil za kWh niższa niż ta stała cena.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Ta stała cena jest o ok. $verschil za kWh niższa niż twoja średnia przy cenach godzinowych.";
  @override
  String get vergelijkGelijk =>
      "Przy tych cenach koszt jest mniej więcej taki sam.";
  @override
  String get vergelijkZonderPrijzen =>
      "Wpisz obie ceny powyżej, a aplikacja je porówna.";
  @override
  String get vergelijkGrens =>
      "Liczy się tu tylko cena za kWh. Stałe opłaty miesięczne i rabaty nie są wliczone; porównaj je samodzielnie. Aplikacja nie wymienia żadnych sprzedawców.";
  @override
  String get prijzenVeranderdTitel =>
      "Czy twoje ceny się zmieniły?";
  @override
  String get prijzenVeranderdTekst =>
      "Ceny mogą się zmieniać, na przykład w nowym roku albo z nową umową. Zajrzyj do ostatniego rachunku. Z właściwymi cenami kwoty w aplikacji się zgadzają.";
  @override
  String get prijzenNakijken =>
      "Sprawdź ceny";
  @override
  String get prijzenKloppen =>
      "Nadal aktualne";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Zasady i kwoty dla twojego kraju ostatnio sprawdzone ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Prąd i cena';
  @override
  String get zonnepanelenGeen =>
      'Panele słoneczne: brak';
  @override
  String get geenAuto =>
      'Brak auta';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases faza, $amps\u00A0A', few: 'Auto: $phases fazy, $amps\u00A0A', many: 'Auto: $phases faz, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 auta';
  @override
  String get kwhPerBeurtVraag =>
      'Ile prądu zużywa jeden cykl?';
  @override
  String kwhStandaard(String v) =>
      'Nie wiesz? Zostaw $v.';
  @override
  String get drogerSoortVraag =>
      'Jaką masz suszarkę?';
  @override
  String get drogerCondens =>
      'Suszarka kondensacyjna lub wyciągowa';
  @override
  String get drogerWarmtepomp =>
      'Suszarka z pompą ciepła';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Suszarka z pompą ciepła zużywa dużo mniej prądu. Liczymy około $kwh na cykl. To szacunek: jeśli znasz dokładną wartość, zmień ją poniżej.';
  @override
  String get stilleUrenUitleg =>
      'Aplikacja nie planuje w tych godzinach żadnego cyklu, nawet gdy prąd jest wtedy najtańszy. Przydatne, gdy nie chcesz przeszkadzać sąsiadom.';
  @override
  String get stilleUrenVan =>
      'Od';
  @override
  String get wakkerUrenTitel =>
      'Kiedy nie śpisz?';
  @override
  String get stilleUren2Titel =>
      'Także cisza w ciągu dnia';
  @override
  String get stilleUrenTot =>
      'Do';
  @override
  String get resetTitel =>
      'Przywrócono jedno ustawienie';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Przy starcie aplikacja nie mogła odczytać jednego ustawienia. Jest znów takie jak na początku. Sprawdź w Ustawieniach, czy wszystko się zgadza.' : 'Przy starcie aplikacja nie mogła odczytać jednego ustawienia w „$groep”. Jest znów takie jak na początku. Sprawdź tam w Ustawieniach, czy wszystko się zgadza.';
  // r4-c
  @override
  String get crashKaartTitel => 'Coś poszło nie tak';
  @override
  String get crashKaartTekst =>
      'Chcesz wysłać raport? Najpierw zobaczysz, co w nim jest. Nic nie wysyła się samo.';
  @override
  String get crashKaartKnop => 'Pokaż raport';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Nie dziś';
  @override
  String get vandaagNietAlle => 'Wszystkie: nie dziś';
  @override
  String get alGedaanNietOpZon => 'Już zrobione (nie na prądzie ze słońca)';
  @override
  String get alGedaanTeltNiet => 'Już zrobione, nie na prądzie ze słońca. Nie liczy się jako oszczędność.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: nie dziś lub już zrobione';
  @override
  String drogerMorgen(String tijd) => 'Jutro o $tijd suszarka zmieści się w słonecznych godzinach.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Zimą: w niedzielę wieczorem najlepszy dzień na pranie w tygodniu, jeśli taki jest. A w słoneczny dzień powiadomienie rano.';
  @override
  String get meldingAvondSub =>
      'Wieczorem przed słonecznym dniem: co przygotować na jutro.';
  @override
  String meldingGemist(int n) =>
      'W ostatnich dniach poranne powiadomienie nie dotarło $n ${_plural(n, one: 'raz', few: 'razy', many: 'razy')}. Telefon często wstrzymuje aplikację, aby oszczędzać baterię.';
  @override
  String get balkUitlegKnop => 'Co oznaczają paski?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Słońce i temperatura';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Dziś najwięcej słońca między $from a $to.'
          : 'Jutro najwięcej słońca między $from a $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Dziś mało słońca.' : 'Jutro mało słońca.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Do $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'do $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Wieszasz pranie na dworze? Słońce i ciepło pomagają. Aplikacja nie wie, czy będzie padać.';
  @override
  String somInJaar(int jaar, String som) => 'W $jaar r.: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Twoje dane w jednym pliku';
  @override
  String get verhuisUitleg =>
      'Zapisz ustawienia i dziennik w jednym pliku. Wyślij go sobie, na przykład e-mailem albo do swojej chmury. Potem otwórz go tutaj na nowym telefonie. Plik jest też czytelną kopią twoich danych.\n\nW pliku jest twoja miejscowość, więc udostępnij go tylko sobie. Klucza twojego domu w nim nie ma: połącz nowy telefon jeszcze raz. Zakup odzyskasz przyciskiem „$herstelKnop” na ekranie $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Utwórz i udostępnij plik';
  @override
  String get verhuisOpenen =>
      'Otwórz plik';
  @override
  String get verhuisVervangVraag =>
      'Przenieść dane?';
  @override
  String get verhuisOverzetten =>
      'Przenieś';
  @override
  String get verhuisKlaar =>
      'Gotowe: twoje dane są teraz na tym telefonie.';
  @override
  String get verhuisFoutGeenBestand =>
      'To nie jest plik SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Ten plik pochodzi z nowszej wersji SunMoment. Najpierw zaktualizuj aplikację.';
  @override
  String get verhuisFoutKapot =>
      'Ten plik jest uszkodzony. Wybierz inny plik z SunMoment, na przykład starszą kopię zapasową, albo utwórz nowy plik.';
  @override
  String get verhuisGeenDeelscherm =>
      'Udostępnianie nie działa na tym telefonie.';
  @override
  String get verhuisHuizenOntbreken =>
      "Uwaga: w tym pliku jest tylko dom w użyciu.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: moje dane';
  @override
  String get verhuisNotitie =>
      'Twoje ustawienia i dziennik z SunMoment. Otwórz SunMoment na nowym telefonie i na pierwszym ekranie dotknij „$alElders → $verhuisStart”. Albo później: $instellingen → $grpApp → $jeGegevens. Plik zawiera twoją miejscowość: udostępnij go tylko sobie.';
  @override
  String get verhuisStart =>
      'Nowy telefon albo kopia zapasowa? Przywróć swoje dane';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Cień na panelu balkonowym?'
      : 'Cień na dachu?';
  @override
  String get schaduwUitleg =>
      'Czy przed słońcem stoi drzewo albo dom? Wybierz, do której godziny lub od której godziny panele są w cieniu. W tych godzinach aplikacja liczy tylko światło z nieba, nie samo słońce. Cień przesuwa się z porami roku, więc to szacunek.';
  @override
  String get schaduwTot =>
      'Cień do ok.';
  @override
  String get schaduwVanaf =>
      'Cień od ok.';
  @override
  String get schaduwGeen =>
      'Brak';
  @override
  String ampSpoken(int amps) => '$amps ${_plural(amps, one: 'amper', few: 'ampery', many: 'amperów')}';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilowatogodzina', few: 'kilowatogodziny', many: 'kilowatogodzin')}';
  @override
  String get autoKlaarVraag =>
      'O której auto ma być naładowane?';
  @override
  String get autoKwhVraag =>
      'Ile zwykle ładujesz?';
  @override
  String get autoKwhUitleg =>
      'Mniej więcej ile kWh zwykłe ładowanie dodaje do baterii. Wiele aut i ładowarek pokazuje to po ładowaniu. Jeśli nie wiesz, aplikacja poda cały tani okres.';
  @override
  String get autoKwhWeetNiet =>
      'Nie wiem';
  @override
  String get autoKwhAnders =>
      "Inna ilość";
  @override
  String get autoZelfZetten =>
      'Aplikacja sama nie zaczyna ładowania. Ustaw tę godzinę w aplikacji auta lub na ładowarce.';
  @override
  String get autoTijdMaaktNietUit =>
      "Auto: ceny prawie nie różnią się z godziny na godzinę. Pora (prawie) nie zmienia twojego rachunku.";
  @override
  String get autoPrijzenNogNiet =>
      "Auto: cen godzinowych do godziny, o której auto ma być naładowane, jeszcze nie ma. Zwykle pojawiają się po południu lub wieczorem.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Ustawienia i dziennik na tym telefonie zostaną zastąpione danymi z pliku.'
      : 'Ustawienia i dziennik na tym telefonie zostaną zastąpione danymi z pliku z ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Domownicy to zauważą: cykle z tego telefonu zostaną zastąpione.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Zastąpiony zostanie tylko dom $naam. Twoje inne domy zostaną bez zmian.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Inne domy z pliku nie zostaną dodane: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Inne domy z pliku zostaną dodane: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: ładuj od $from do $to. Wtedy prąd jest najtańszy.'
          : 'Auto: ładuj od $from do $to ($kwh\u00A0kWh). Wtedy prąd jest najtańszy.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: do $to prąd jest o każdej godzinie tak samo tani. Ładuj, kiedy ci wygodnie.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: ładuj od $from do $to ($kwh\u00A0kWh). Same tanie godziny na to nie wystarczą.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: do $to zabraknie czasu na $kwh\u00A0kWh. Ładuj od $from do $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'W tym czasie zmieści się około $fits\u00A0kWh. Chcesz więcej? W sekcji $waar ustaw późniejszą godzinę, o której auto ma być naładowane.';
  // top10-c
  @override
  String get feedbackZin =>
      'To zdanie jest błędne';
  @override
  String get feedbackZinUitleg =>
      'Jakieś zdanie w aplikacji jest błędne albo brzmi dziwnie? Przepisz je poniżej i napisz, jak byłoby lepiej. Do wiadomości zostaną dołączone twój język i nazwy ostatnich ekranów; widzisz je poniżej.';
  @override
  String get feedbackZinSjabloon =>
      'Zdanie w aplikacji:\n\nTak byłoby lepiej:\n';
  @override
  String get maandDelenTip =>
      'Udostępnij jako obrazek';
  @override
  String get deelPlaatjeUitleg =>
      'Ten obrazek udostępniasz. Nie ma na nim imienia ani miejscowości.';
  @override
  String get deelOpPlay =>
      'SunMoment · w Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · w App Store';
  @override
  String get weerdataKortZonder =>
      'Pogoda: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Od ${_weekdagDo(weekday)} w akumulatorze będzie mało energii.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Od ${_weekdagDo(weekday)} w akumulatorze będzie mało energii. Pranie lepiej zrób ${opDag(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      '1 kWh kosztuje wtedy $at, o zwykłej porze $normal. To nie jest taniej, więc aplikacja nie liczy tu oszczędności.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Zima: mało słońca';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Twoja instalacja balkonowa dostaje mało słońca mniej więcej do ${const ['stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca', 'lipca', 'sierpnia', 'września', 'października', 'listopada', 'grudnia'][maand - 1]}. W słoneczny dzień nadal zobaczysz tu najlepszy moment.'
      : 'Twoje panele dostają mało słońca mniej więcej do ${const ['stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca', 'lipca', 'sierpnia', 'września', 'października', 'listopada', 'grudnia'][maand - 1]}. W słoneczny dzień nadal zobaczysz tu najlepszy moment.';
  @override
  String netTip(String van, String tot) =>
      "Dobre dla sieci: między $van a $tot zużywaj jak najmniej prądu. Światło, telewizor i laptop to nie problem.";
  @override
  String get netTipBron =>
      'Źródło: rząd Holandii (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Otwiera się w przeglądarce';
  @override
  String get nieuwTitel =>
      'Co nowego';
  @override
  String get nieuwTekst =>
      "Teraz możesz połączyć licznik, falownik albo domowy magazyn energii, zwykle we własnym wifi. Wtedy widzisz, co naprawdę dzieje się teraz, także na wykresach w „$meerKnop”.";
  @override
  String get onlineTitel =>
      'Co aplikacja robiła w internecie?';
  @override
  String get onlineUitleg =>
      'Ostatnie 50 razy, gdy aplikacja coś pobrała lub wysłała przez internet. Ta lista zostaje na twoim telefonie. Widzisz „Nie udało się”? To normalne, jeśli przez chwilę nie było internetu. Aplikacja spróbuje później jeszcze raz. Bunny.net i Bright Sky to serwery, z których aplikacja pobiera pogodę i ceny. Nie ma tu: zakupów, napiwków i ocen. Tym zajmuje się sam telefon przez Google Play lub App Store.';
  @override
  String get onlineLeeg =>
      'Jeszcze nic.';
  @override
  String get onlineWissen =>
      "Wyczyść listę";
  @override
  String get onlineVaakGelezen =>
      "To, co aplikacja odczytuje w internecie co minutę, na przykład urządzenie przez internet, widać tu tylko z ostatnich 10 razy.";
  @override
  String get onlineWeerBestanden =>
      'Pogoda (własne pliki pogodowe, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Pogoda (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Ceny prądu (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Taryfa dystrybucyjna (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Wysłano: duży obszar wokół twojej miejscowości (mniej więcej wielkości kraju). Nie to, gdzie mieszkasz.';
  @override
  String get onlineStuurtPlaats =>
      'Wysłano: twoja miejscowość, zaokrąglona do ok. 10\u00A0km, i data';
  @override
  String get onlineStuurtZone =>
      'Wysłano: twoja strefa cenowa i data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Wysłano: twój operator sieci';
  @override
  String get onlineStuurtNiets =>
      'Wysłano: nic o tobie';
  @override
  String get onlineStuurtHuis =>
      'Wysłano: losowy kod twojego domu i tego telefonu (nie twój numer telefonu) oraz liczbę kontrolną. Reszta jest zaszyfrowana.';
  @override
  String get onlineGelukt =>
      'Udało się';
  @override
  String get onlineNietNieuw =>
      'Udało się, nic nowego';
  @override
  String get onlineMislukt =>
      'Nie udało się';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Opłata za oddaną kWh';
  @override
  String get tariefKostenVraag =>
      'Ile płacisz za każdą kWh oddaną do sieci? Jeśli nic nie płacisz, zostaw puste.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'To więcej niż twoja cena prądu. Czy chodzi o $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Dopóki masz system opustów, każda kWh zużyta samemu oszczędza opłatę za oddawanie: około $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Dopóki masz system opustów, dobra pora daje niewiele. Płacisz opłatę za oddawanie energii? Wpisz ją w „Twoja cena prądu”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Z twoją taryfą każda kWh zużyta samemu oszczędza teraz $now (opłata za oddawanie), a od $fromYear roku $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Z twoją taryfą: zakup prądu kosztuje $prijs za kWh, oddanie do sieci daje $terug i kosztuje $kosten. Każda kWh zużyta samemu oszczędza więc $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Dopóki masz system opustów, to, co oddajesz, jest odliczane od tego, co pobierasz. Ale opłatę za oddawanie płacisz od wszystkiego, co oddajesz. Każda kWh zużyta samemu oszczędza więc $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Opłata za oddawanie energii: kwota, którą wpisano samodzielnie, z rozliczenia rocznego lub cennika.';
  @override
  String get waarom =>
      'Dlaczego?';
  @override
  String get waaromMoment =>
      'Dlaczego ta pora?';
  @override
  String waaromVan(String naam) =>
      '$naam: dlaczego ta pora?';
  @override
  String get zoRekenenWe =>
      'Tak liczymy';
  @override
  String get bronnenKop =>
      'Źródła';
  @override
  String get weerBronHint => 'Pokazuje źródło pogody';
  @override
  String get alleBronnen =>
      'Wszystkie źródła';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'O zwykłej porze (start między $van a $tot) to średnio ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Aplikacja porównuje godziny startu w półgodzinnych odstępach i wybiera tę, przy której słońce najlepiej pokrywa cykle.';
  @override
  String get regelNaWas =>
      'Suszarka rusza dopiero, gdy pralka skończy.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Nie mieści się już w najbardziej słonecznej części dnia. Potem słońce pokrywa jeszcze ${approxPercent(pct)}; od ${percent(min)} aplikacja i tak go planuje.';
  @override
  String get regelNaElkaar =>
      'Dwa urządzenia nigdy nie grzeją naraz: następne startuje po nagrzaniu poprzedniego.';
  @override
  String regelTimerPast(String uren) =>
      'Twój timer sięga najwyżej $uren naprzód; ta pora się w tym mieści.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Twój timer sięga najwyżej $uren naprzód. Dlatego ustawiasz go od $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Podano, że w dzień ktoś jest w domu.'
      : 'Podano, że w dzień nikogo nie ma w domu. Wtedy cykl uruchamia timer, a suszarka działa tylko, gdy ktoś jest w domu.';
  @override
  String regelThuiskomst(String tijd) =>
      'Wracasz około $tijd: wtedy cykl właśnie się kończy.';
  @override
  String get regelOffGrid =>
      'Off-grid: aplikacja planuje tylko to, co udźwigną twój akumulator i falownik.';
  @override
  String waaromSchatting(String tijd) =>
      'Szacunek z prognozy pogody z $tijd. Im dalej, tym mniej pewnie.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'O najlepszej porze twoje panele dają tylko ${approxKwh(kwh)} więcej własnego słońca niż o zwykłej porze. Poniżej $grens\u00A0kWh aplikacja nie podaje godziny.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag pranie może dostać ${approxKwh(kwhDag)} własnego słońca, ${isToday ? 'dziś' : 'jutro'} ${approxKwh(kwhNu)}. Aplikacja mówi „zaczekaj” tylko, gdy późniejszy dzień daje co najmniej $grens\u00A0kWh więcej.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Z twoją taryfą: zakup prądu kosztuje $prijs za kWh, oddanie do sieci daje $terug. Każda kWh zużyta samemu oszczędza więc $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Nie podano własnej taryfy. Aplikacja liczy według szacunku dla twojego kraju: kWh zużyta samemu oszczędza $bereik. Bierzemy dolną granicę: $laag.';
  @override
  String get bronSchatting =>
      'Szacunek dla twojego kraju: własne badanie SunMoment cen prądu i wynagrodzenia za oddaną energię (październik–listopad 2026).';
  @override
  String get somNietGeteld =>
      'Nie wliczono: reszty twojego zużycia prądu ani tego, co robi domowy magazyn energii.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Liczą się tylko cykle oznaczone „$aan” lub „$timer”.';
  @override
  String somBeurten(int n, String kwh) =>
      '$n ${_plural(n, one: 'cykl', few: 'cykle', many: 'cykli')}: razem ${approxKwh(kwh)} dodatkowego własnego słońca.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Zwykła pora ($van–$tot): średnio $prijs za kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Twój zwyczaj ($uren): średnio $prijs za kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam o zaplanowanej porze: średnio $prijs za kWh.';
  @override
  String get somPrijzenEigen =>
      'Ceny: te, które podano.';
  @override
  String somPrijzenVast(String bron) =>
      'Ceny: stałe ceny dla tych godzin ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Dziś" : "Jutro"} od $van do $tot cena może być ujemna. To szacunek, więc nie jest to pewne. To, co i tak musi pracować, włącz właśnie wtedy.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Cena może być teraz ujemna, do $tot. To szacunek, więc nie jest to pewne. To, co i tak musi pracować, włącz właśnie teraz.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Między $van a $tot cena może być ujemna: oddawanie prądu do sieci może cię wtedy kosztować. Zużyj wtedy jak najwięcej na miejscu.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Szacowana cena w czasie cyklu: średnio $prijs za kWh, prawdopodobnie od $lo do $hi. O zwykłej porze ($van–$tot) tego dnia: średnio $gewoon. To szacunek, nie cena giełdowa.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Cena giełdowa w czasie cyklu: średnio $prijs za kWh. O zwykłej porze ($van–$tot) tego dnia: średnio $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Z taryfą dystrybucyjną twojego operatora, bez podatków i marży sprzedawcy.'
      : 'Bez podatków, opłat dystrybucyjnych i marży sprzedawcy.';
  @override
  String regelWakker(String van, String tot) =>
      'Urządzenia, które włączasz samodzielnie, i suszarkę aplikacja planuje tylko między $van a $tot.';
  @override
  String get regelGoedkoopst =>
      'Aplikacja wybiera najtańszą porę, która jest jeszcze możliwa.';
  @override
  String get somGoedkoopBeurt =>
      'Przy każdym cyklu patrzymy na różnicę cen: cena porównawcza minus cena w tej chwili. Ta różnica razy kWh cyklu to twoja oszczędność. Liczymy z twoimi cenami z chwili oznaczenia.';
  @override
  String get somTip =>
      'Na poradę: kWh ze źródła × twoja cena.';
  @override
  String somMetUren(String som) =>
      'Z twoimi tanimi godzinami: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Z jedną ceną: $som';
  @override
  String somOpZon(String som) =>
      'Na własnym słońcu: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Tanie godziny i porady: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Słońce: ${approxKwh(zon)}. Stałe zużycie: ${approxKwh(vast)}. Zaplanowane cykle: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Akumulator: ${approxKwh(begin)} na początku dnia, ${approxKwh(eind)} na końcu.';
  @override
  String ogSomKrap(String reserve) =>
      '„Mało energii” oznacza: na koniec dnia akumulator ma mniej niż ${approxKwh(reserve)} albo się rozładowuje. Tyle aplikacja sama zostawia jako rezerwę.';
  @override
  String get taalLandWijzig => 'Zmień';
  @override
  String get beveiligingMail =>
      'Problem z bezpieczeństwem? Napisz do nas.';
  @override
  String get meldingAanzetten => 'Włącz';
  @override
  String get urenOntbreken =>
      'Wybierz jeszcze, które godziny są tańsze. Do tego czasu aplikacja liczy z jedną ceną.';
  @override
  String urenVerlopen(String naam) =>
      'Aplikacja nie ma pewności, czy twoje godziny ($naam) są nadal aktualne. Zaktualizuj aplikację albo wpisz własne tanie godziny. Do tego czasu aplikacja liczy z jedną ceną.';
  @override
  String get urenKiezen =>
      'Wybierz tanie godziny';
  @override
  String get uurprijzenNogNiet =>
      "Cen godzinowych na ten dzień jeszcze nie ma. Ceny na jutro zwykle pojawiają się po południu lub wieczorem.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Nie ma połączenia, więc ceny godzinowe na ten dzień nie dotarły.";
  @override
  String dektMetZon(int pct) => 'Słońce pokrywa ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} słońca';
  @override
  String morgenTijd(String tijd) => 'jutro $tijd';
  @override
  String startMorgenRond(String tijd) => 'Start jutro około $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Twój operator sieci jest we wschodniej Danii (DK2), twoja miejscowość w zachodniej (DK1). Aplikacja używa cen twojego operatora sieci.'
      : 'Twój operator sieci jest w zachodniej Danii (DK1), twoja miejscowość we wschodniej (DK2). Aplikacja używa cen twojego operatora sieci.';
  @override
  String get teWeinigZonKort =>
      'Twoje panele dadzą za mało prądu dla twoich urządzeń.';
  @override
  String get huisOnder16 =>
      'Nie masz jeszcze 16 lat? Najpierw zapytaj rodzica.';
  @override
  String get huisQrUitleg =>
      'Obok siebie? Zeskanuj ten kod drugim telefonem: $huisHebCode, potem $huisScan.';
  @override
  String get huisQrLabel =>
      'Kod jako kod QR. Zeskanuj go drugim telefonem';
  @override
  String get huisScan =>
      'Zeskanuj kod';
  @override
  String get huisScanUitleg =>
      'Skieruj aparat na kod QR na drugim telefonie.';
  @override
  String get huisGeenCamera =>
      'Aparat tu nie działa. Wklej lub wpisz kod.';
  @override
  String get kwhWatIs =>
      'Co to jest kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh to ilość prądu. Aplikacja liczy jedno pranie jako około $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Im dłuższy pasek, tym więcej słońca tego dnia.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Twoje panele dadzą ${isToday ? 'dziś' : 'jutro'} za mało prądu dla twoich urządzeń. Włącz je, kiedy ci pasuje.';
  @override
  String get zonVergelijk =>
      clockTexts('W porównaniu ze zwykłą porą między 07:00 a 22:00: jako oszczędność liczy się tylko dodatkowy prąd z własnego słońca.');
  @override
  String get checkMeldingKlaar => 'Następne powiadomienie jest zaplanowane';
  @override
  String get checkMeldingGeen =>
      'Teraz nie ma zaplanowanego powiadomienia. To normalne, gdy nie zbliża się dobra pora lub gdy to nie jest twój dzień powiadomień.';
  @override
  String get checkGeplandGeenPanelen =>
      'Brak zaplanowanego porannego powiadomienia. To normalne, gdy dziś nie będzie już taniej pory lub gdy dziś nie jest twój dzień powiadomień.';
  @override
  String proefStartKort(int dagen) =>
      "Okres próbny zaczyna się, gdy dotkniesz przycisku, i trwa $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}.";
  @override
  String get plaatsVraag =>
      'Gdzie mieszkasz?';
  @override
  String get apparatenVraag =>
      'Z jakich urządzeń korzystasz?';
  @override
  String get meldingGoedkoop =>
      'Wysyłaj mi powiadomienie o tanich godzinach';
  @override
  String get ogOpHetNet =>
      'Podłączony do sieci';
  @override
  String get koopGeeftJe =>
      'Kup raz, a dostaniesz:';
  @override
  String get netbedrijfGeen =>
      'Brak operatora sieci o tej nazwie.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'W porównaniu z twoim zwyczajem: ze średnią ceną $uren tego dnia.';
  @override
  String planScheeltGewoonte(String money) =>
      'W porównaniu z twoim zwyczajem ten plan oszczędzi ci około $money';
  @override
  String get netbedrijfVraag =>
      'Twój operator sieci';
  @override
  String get netbedrijfHint =>
      'Nazwa jest na twoim rachunku.';
  @override
  String get netbedrijfZoek =>
      'Szukaj';
  @override
  String get netbedrijfNietGeladen =>
      'Nie udało się wczytać listy. Sprawdź połączenie z internetem i spróbuj ponownie.';
  @override
  String get contractCheckTitel =>
      'Czy twoja umowa ci pasuje?';
  @override
  String get contractCheckKanNiet =>
      'Czy twoja umowa ci pasuje? Dla tej umowy aplikacja nie umie jeszcze tego obliczyć.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Cykle w zeszłym miesiącu: $beurten. Z twoją umową z tanimi godzinami kosztowały ${approx(eigen)}, przy jednej cenie ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Cykle od $sinds: $beurten. W tanich godzinach kosztowały ${approx(eigen)}, przy jednej cenie ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Cykle w zeszłym miesiącu: $beurten z $nodig. Sprawdzenie umowy pojawi się od $nodig cykli.';
  @override
  String get contractCheckPast =>
      'Dla tych urządzeń twoja umowa pasuje.';
  @override
  String get contractCheckNiet =>
      'Dla tych urządzeń taniej wyszłaby jedna cena.';
  @override
  String get contractCheckScope =>
      'Tylko dla pralki, zmywarki i suszarki. Reszta twojego prądu się nie liczy.';
  @override
  String get prijsEenVergelijk =>
      'Jedna cena przez cały dzień (do porównania)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Powiadomienie, gdy robi się tanio';
  @override
  String get nuGoedkoopUitleg =>
      'Gdy zaczynają się tanie godziny, a w aplikacji nie ma jeszcze informacji, że urządzenie pracuje.';
  @override
  String get nuGoedkoopTitel =>
      'Teraz tanio';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Dobry moment na: $apparaten. Tanio do $tot.';
  @override
  String proefStartTitel(int dagen) =>
      "Wypróbuj SunMoment za darmo przez $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}";
  @override
  String proefStartUitleg(int dagen) =>
      "Okres próbny zaczyna się, gdy dotkniesz przycisku, i trwa $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}. Potem bezpłatna pozostaje tylko dzisiejsza najbardziej słoneczna pora.";
  @override
  String get proefStartDicht =>
      'Po okresie próbnym te funkcje będą niedostępne, dopóki nie kupisz aplikacji:';
  @override
  String proefStartPrijs(String prijs) =>
      'Pełna wersja kosztuje jednorazowo $prijs. Bez abonamentu.';
  @override
  String proefStartKnop(int dagen) =>
      "Zacznij $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')} za darmo";
  @override
  String proefGestart(int dagen) =>
      "Okres próbny się zaczął: wszystko jest otwarte przez $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}.";
  @override
  String proefUitlegVast(int dagen) =>
      "Okres próbny trwa $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')} od dnia jego rozpoczęcia.";
  @override
  String get winkelWegIos =>
      'App Store jest teraz niedostępny. Otwórz App Store, sprawdź, czy jest tam zalogowane twoje konto, i spróbuj ponownie.';
  @override
  String get geenAankoopIos =>
      'Nie znaleziono zakupu na tym koncie Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Ostatnia aktualizacja w tle: $tijd. Otwieraj SunMoment od czasu do czasu, a powiadomienia będą aktualne.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Powiadomienie zaplanowane na $tijd jeszcze nie przyszło.';
  @override
  String get hulpIntroIos =>
      'Dzięki temu powiadomienia będą przychodzić:';
  @override
  List<String> get hulpStappenIos => const [
        'Otwieraj od czasu do czasu SunMoment. Wtedy aplikacja przygotowuje powiadomienia na kolejne dni.',
        'Sprawdź, czy powiadomienia są włączone: Ustawienia → Powiadomienia → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Włącz Odświeżanie aplikacji w tle: Ustawienia → Ogólne → Odświeżanie aplikacji w tle → SunMoment. Tryb niskiego zużycia energii je wstrzymuje.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Przytrzymaj puste miejsce na ekranie początkowym. Potem dodaj widżet SunMoment.';
  @override
  String get vooruitTitel =>
      'Dziś może wyjrzeć słońce';
  @override
  String get vooruitTekst =>
      'Prognoza pogody jest stara. Otwórz SunMoment, a zobaczysz dzisiejszy plan.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'W okresie próbnym: ${[
        if (beurten > 0) '$beurten ${_plural(beurten, one: 'cykl', few: 'cykle', many: 'cykli')}',
        if (tips > 0) '$tips ${_plural(tips, one: 'porada', few: 'porady', many: 'porad')}',
      ].join(' i ')}, ${approxKwh(kwh)} zużyte${geld == null ? '' : '. Zaoszczędziło ci to około $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Jeszcze ${approx(beurten)} ${_plural(beurten, one: 'cykl', few: 'cykle', many: 'cykli')}, a zwróci ci się $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'To szacunkowo już więcej niż cena SunMoment ($prijs).';
  @override
  String get terugverdiendTitel =>
      'SunMoment już się zwrócił (szacunkowo)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Od początku zaoszczędził ci ${approx(bespaard)}. SunMoment kosztował $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Jak to działa: aplikacja wybiera najbardziej słoneczne dni, około 2 lub 3 w tygodniu, ${timer ? 'i mówi, na ile godzin ustawić timer' : 'i mówi, o której godzinie włączyć urządzenie'}. Szary dzień? Wtedy mówi, czy warto poczekać.${knop ? ' Stuknij „${timer ? timerGezet : gedaan}”, gdy to zrobisz; nic więcej nie musisz pamiętać.' : ''}'
      : 'Jak to działa: codziennie widzisz, co możesz dziś zrobić, żeby oszczędzić. Dotknij przycisku, gdy to robisz: wtedy aplikacja liczy, ile oszczędzasz.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Dziś tanio' : 'Jutro tanio'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Godzina nie ma znaczenia';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Akumulator dziś wieczorem ${approxPercent(pct)}' : 'Akumulator jutro wieczorem ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Przy twojej cenie prądu godzina nie ma znaczenia. Dlatego aplikacja nie wysyła powiadomień.';
  @override
  String get ritmeElkeDag => 'Codziennie';
  @override
  String get panelenOngeveer => 'Mniej więcej ile paneli?';
  @override
  String panelenGeschat(String panelen) =>
      'Wtedy aplikacja liczy: $panelen. Plan jest wtedy szacunkiem.';
  @override
  String get meerDetails => 'Więcej szczegółów';
  @override
  String get meesteZon => 'najwięcej słońca';
  @override
  String get panelenVraag =>
      'Masz panele słoneczne?';
  @override
  String get contractVraag =>
      'Jak płacisz za prąd?';
  @override
  String get contractEen =>
      'Ta sama cena przez cały dzień';
  @override
  String get contractVast =>
      'Taniej w stałych godzinach';
  @override
  String get contractUur =>
      'Inna cena co godzinę lub kwadrans';
  @override
  String get contractHint =>
      'Spójrz na rachunek. Dwie lub więcej różnych cen za kWh: taniej w stałych godzinach. Jedna cena albo dwa razy ta sama cena: ta sama cena przez cały dzień.';
  @override
  String get contractDk =>
      clockTexts('Prawie każdy operator sieci liczy więcej od 17:00 do 21:00. Aplikacja to uwzględnia.');
  @override
  String get contractUurGeen =>
      "Aplikacja nie umie pokazać cen godzinowych dla twojej okolicy. Sprawdź je w aplikacji swojego sprzedawcy.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Na razie aplikacja nie pokazuje już tutaj cen godzinowych: nie możemy już korzystać z tych cen. Sprawdź je w aplikacji swojego sprzedawcy.";
  @override
  String get welkeUren =>
      'Które godziny są tańsze?';
  @override
  String get eigenUren =>
      'Moje własne godziny';
  @override
  String get goedkoopVan =>
      'Taniej od';
  @override
  String get goedkoopTot =>
      'do';
  @override
  String get weekendGoedkoop =>
      'Taniej przez cały weekend';
  @override
  String get extraBlok =>
      'Jeszcze jeden tani przedział';
  @override
  String get weekendEigenUren =>
      'Inne tańsze godziny w weekend';
  @override
  String get seizoenEigenUren =>
      'Inne tańsze godziny latem lub zimą';
  @override
  String get seizoenUitleg =>
      'Wybierz miesiące z innymi godzinami. W pozostałych miesiącach obowiązują godziny powyżej.';
  @override
  String get seizoenMaanden =>
      'W których miesiącach?';
  @override
  String get seizoenGeenMaand =>
      'Wybierz co najmniej jeden miesiąc. Bez miesiąca te godziny nigdy nie obowiązują.';
  @override
  String get seizoenWeekendVoorrang =>
      'W weekend obowiązują ustawienia na weekend, także w tych miesiącach.';
  @override
  String get nlVoorstel =>
      'Zwykle tak jest. W niektórych regionach inaczej: sprawdź umowę.';
  @override
  String get prijzenVraag =>
      'Ile kosztuje kWh? Możesz zostawić puste.';
  @override
  String get bandLaag =>
      'Za darmo lub bardzo tanio';
  @override
  String get bandDal =>
      'Tanie godziny';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Część programu działa w tanich godzinach ($tijd).";
  @override
  String get bandMidden =>
      'Zwykłe godziny';
  @override
  String get bandPiek =>
      'Drogie godziny';
  @override
  String get prijsPerKwh =>
      'Cena za kWh';
  @override
  String get geenGoedkoopMoment =>
      'Dziś nie będzie już taniej pory.';
  @override
  String get heleDagGoedkoop =>
      'Dziś przez cały dzień obowiązuje twoja niższa taryfa. Godzina nie ma znaczenia.';
  @override
  String get eenPrijs =>
      'Płacisz tę samą cenę przez cały dzień. Wtedy godzina nie ma znaczenia.';
  @override
  String get prijsUitnodiging =>
      'Wpisz swoje ceny, a zobaczysz, ile to oszczędza.';
  @override
  String get prijzenInvullen =>
      'Wpisz ceny';
  @override
  String get goedkoopTitel =>
      'Tanie godziny i porady';
  @override
  String get goedkoopUitleg =>
      clockTexts('W porównaniu ze średnią ceną od 07:00 do 22:00 tego dnia.');
  @override
  String get tipKop =>
      'Porada';
  @override
  String get tipWas30 =>
      'Pierz w 30\u00A0°C zamiast 40\u00A0°C. Pralka zużywa wtedy tylko od jednej trzeciej do połowy prądu.';
  @override
  String get tipWasEco =>
      'Wybierz program eco 40-60. Zużywa średnio 25% mniej prądu niż program bawełna.';
  @override
  String get tipWasVol =>
      'Zawsze pierz z pełnym bębnem.';
  @override
  String get tipVaatEco =>
      'Ustaw zmywarkę na eco. To oszczędza ponad 25% prądu.';
  @override
  String get tipVaatVol =>
      'Włączaj zmywarkę dopiero, gdy jest całkiem pełna. Wtedy pracuje rzadziej: włączanie zawsze pełnej zamiast zapełnionej w trzech czwartych oszczędza prawie 20% prądu.';
  @override
  String get tipVoorspoelen =>
      'Nie płucz naczyń wcześniej ciepłą wodą.';
  @override
  String get tipLijn =>
      'Dziś jest słonecznie. Powieś pranie na dworze zamiast używać suszarki.';
  @override
  String get tipWarmtepomp =>
      'Suszarka z pompą ciepła zużywa około 70% mniej prądu niż zwykła.';
  @override
  String get doeIk =>
      'Robię tak';
  @override
  String get nietVoorMij =>
      'Nie dla mnie';
  @override
  String get tipGeteld =>
      'Policzone';
  @override
  String contractHintLand(String naam) =>
      'Na rachunku nazywa się to: $naam.';
  @override
  String bron(String b) =>
      'Źródło: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} w tanich godzinach';
  @override
  String tipScheelt(String x) =>
      'Oszczędza ${approx(x)} za każdym razem.';
  @override
  String goedkoopWeek(int n) =>
      'W tym tygodniu ${_plural(n, one: 'raz', few: '$n razy', many: '$n razy')} w tanich godzinach';
  @override
  String tipsAantal(int n) =>
      'Wykonane porady: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Taniej: $uren${weekend ? ', cały weekend' : ''}${zondag ? ', całą niedzielę' : ''}${feestdagen ? ' i w święta' : ''}';
  @override
  String get huisNieuweCode =>
      'Utwórz nowy kod do połączenia';
  @override
  String get huisNieuweCodeVraag =>
      'Zrób to, jeśli ktoś ma kod, a nie powinien widzieć twoich cykli, na przykład na starym telefonie. Ten telefon używa potem tylko nowego kodu. Poproś pozostałych domowników, żeby wkrótce raz wpisali nowy kod: do tego czasu ten, kto ma stary kod, nadal widzi, co udostępniają.';
  @override
  String get huisNieuweCodeKnop =>
      'Utwórz nowy kod';
  @override
  String get huisNieuweCodeGemaakt =>
      'Nowy kod utworzony. Wyślij go pozostałym domownikom.';
  @override
  String get huisVerhuisd =>
      'Ktoś z domowników utworzył nowy kod. Poproś o nowy kod i wpisz go poniżej.';
  @override
  String get huisOpnieuwKoppelen =>
      'Po przywróceniu kopii zapasowej ten telefon nie jest już połączony. Połącz go ponownie.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Powiadomienie zaplanowane na $tijd.',
        DayNote.sent => 'Powiadomienie wysłane o $tijd.',
        DayNote.heldBack => 'Powiadomienie zaplanowane na $tijd jeszcze nie przyszło: Android je wstrzymuje.',
        DayNote.off => 'Brak powiadomienia: poranne powiadomienie jest wyłączone.',
        DayNote.quiet => 'Brak powiadomienia: powiadomienia są wstrzymane.',
        DayNote.noForecast => 'Brak powiadomienia: nie było jeszcze prognozy.',
        DayNote.trialOver => 'Brak powiadomienia: okres próbny się skończył.',
        DayNote.trialNotStarted => 'Brak powiadomienia: okres próbny jeszcze się nie zaczął.',
        DayNote.otherZone => 'Brak powiadomienia: telefon był w innej strefie czasowej.',
        DayNote.noGoodMoment => 'Brak powiadomienia: brak dobrego momentu ze słońcem.',
        DayNote.rhythm => 'Brak powiadomienia: to nie jest jeden z najbardziej słonecznych dni.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Brak powiadomienia: słońca tyle samo co w poprzednich dniach, a wtedy powiadomienie już przyszło.',
        DayNote.notRun => 'Brak powiadomienia: aplikacja nie mogła zaplanować.',
      };
  @override
  String get meldingPerDag => 'Dzień po dniu';
  @override
  String get checkAllesGoed => 'Na tym telefonie wszystko jest gotowe na powiadomienie.';
  @override
  String get fixMeldingen => 'Włącz powiadomienia';
  @override
  String get fixBatterij => 'Otwórz ustawienia baterii';
  @override
  String fixUitleg(String merk) => 'Pomoc: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} z własnych paneli';
  @override
  String planScheelt(String money) => 'Ten plan oszczędzi ci około $money';
  @override
  String get overzichtTitel =>
      "Twoje oszczędności";
  @override
  String get dezeWeek => 'W tym tygodniu';
  @override
  String get dezeMaand => 'W tym miesiącu';
  @override
  String get sindsBegin => 'Od początku';
  @override
  String waardVanaf(String money, int year) =>
      'Gdy system opustów się skończy ($year r.), tyle samo własnego słońca będzie warte ${approx(money)}. To, co robisz do tego czasu, wciąż podlega systemowi opustów.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Szacunek: ile mniej więcej zużywa każdy cykl. Pieniądze: dodatkowy prąd z własnego słońca razy o ile więcej jest warta jego kWh niż oddana do sieci.'
      : 'Szacunek: ile mniej więcej zużywa każdy cykl.';
  @override
  String get overzichtSamen =>
      'Tydzień i miesiąc liczą cały dom. Od początku: tylko twoje cykle.';
  @override
  String get voorwaarden => 'Regulamin';
  @override
  String get koopGeldTerug =>
      "Aplikacja nie spełnia twoich oczekiwań? W ciągu 14 dni od zakupu oddamy ci pieniądze.";
  @override
  String get ogVraag =>
      "Bez przyłącza do sieci elektrycznej (dom, domek, łódź, kamper)";
  @override
  String get ogVraagUitleg =>
      'Dla domku, łodzi, kampera lub domu tylko z panelami i akumulatorem. Aplikacja liczy wtedy w kWh i akumulatorze, nie w pieniądzach.';
  @override
  String get ogTitel =>
      'Off-grid i akumulator';
  @override
  String ogKort(String kwh, int pct) =>
      'Akumulator $kwh\u00A0kWh, ${percent(pct)} do użytku';
  @override
  String get ogBatterijKwh =>
      'Jak duży jest twój akumulator?';
  @override
  String get ogBatterijKwhHint =>
      'Wolty × Ah ÷ 1000. Na przykład 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Rodzaj akumulatora';
  @override
  String get ogLithium =>
      'Litowy (LiFePO4)';
  @override
  String get ogLood =>
      'Kwasowo-ołowiowy, AGM lub żelowy';
  @override
  String ogBruikbaar(int pct) =>
      'Używasz najwyżej ${percent(pct)} akumulatora';
  @override
  String get ogBruikbaarUitleg =>
      'Akumulator ołowiowy żyje dużo krócej, jeśli rozładowujesz go poniżej połowy. Zużywa się też, gdy długo nie jest naładowany do pełna. Dlatego od czasu do czasu naładuj go do pełna.';
  @override
  String get ogVerbruik =>
      'Zużycie na dobę bez dużych urządzeń';
  @override
  String get ogVerbruikUitleg =>
      'Lodówka, światło, pompa, ładowanie i sam falownik. Bez pralki: tę planuje aplikacja.';
  @override
  String get ogSchatten =>
      'Pomóż mi oszacować';
  @override
  String ogApparaat(int n) =>
      'Urządzenie $n';
  @override
  String get ogWatt =>
      'Waty';
  @override
  String get ogUren =>
      'Godziny na dobę';
  @override
  String ogSchatting(String kwh) =>
      'Razem ${approxKwh(kwh)} na dobę';
  @override
  String get ogOmvormer =>
      'Ile watów może dać twój falownik?';
  @override
  String get ogOmvormerUitleg =>
      'Jest na tabliczce znamionowej. Zostaw puste, jeśli nie wiesz.';
  @override
  String get ogWaarschuw =>
      'Ostrzegaj mnie wieczorem, gdy jutro będzie mało energii';
  @override
  String get ogKaartTitel =>
      'Twój akumulator';
  @override
  String ogNu(int pct) =>
      'Teraz ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Dziś wieczorem ${approxPercent(pct)}' : 'Jutro wieczorem ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Dziś w zapasie: ${approxKwh(kwh)} na pranie.' : 'Jutro w zapasie: ${approxKwh(kwh)} na pranie.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Dziś wystarczy na stałe zużycie, mało zostaje na duże urządzenia.' : 'Jutro wystarczy na stałe zużycie, mało zostaje na duże urządzenia.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Dziś za mało: oszczędzaj albo zaplanuj agregat.' : 'Jutro za mało: oszczędzaj albo zaplanuj agregat.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Od ${_weekdagDo(weekday)} w akumulatorze będzie mało energii. Lepiej zrób pranie wcześniej.';
  @override
  String get ogGeschat =>
      'Szacunek: aplikacja nie wie, jak naładowany jest twój akumulator.';
  @override
  String get ogStandKnop =>
      'Ile jest teraz?';
  @override
  String get ogStandVraag =>
      'Jak naładowany jest teraz twój akumulator?';
  @override
  String get ogStandUitleg =>
      'Sprawdź na monitorze akumulatora lub falowniku.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Dziś nie mieści się w akumulatorze: $names.' : 'Jutro nie mieści się w akumulatorze: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Za mocne dla twojego falownika: $names.';
  @override
  String get ogKoudeWas =>
      "Pranie na zimno nie podgrzewa wody i potrzebuje dużo mniej prądu.";
  @override
  String get ogMeldingTitel =>
      'Jutro mało energii w akumulatorze';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Twój akumulator jutro około $tijd pewnie się rozładuje. Oszczędzaj prąd albo zaplanuj agregat.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Twój akumulator jutro pewnie się rozładuje. Oszczędzaj prąd albo zaplanuj agregat.' : 'Twój akumulator rozładuje się jutro do ${approxPercent(pct)}. Oszczędzaj prąd.';
  @override
  String get prijsKop => 'Umowa dynamiczna';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Najtaniej${nacht ? ' (w nocy)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Prąd jest drogi ${isToday ? 'dziś' : 'jutro'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Cena giełdowa jest ujemna ${isToday ? "dziś" : "jutro"} od $van do $tot. Prąd jest wtedy najtańszy w ciągu dnia. To, co i tak musi pracować, włącz właśnie wtedy.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Cena giełdowa jest teraz ujemna, do $tot. Prąd jest teraz najtańszy w ciągu dnia. To, co i tak musi pracować, włącz właśnie teraz.";
  @override
  String get prijsBron =>
      'Ceny giełdowe (umowa dynamiczna): Energinet (www.energidataservice.dk), CC BY 4.0. Aplikacja szereguje je dla każdego dnia.';
  @override
  String get schattingLabel =>
      "Szacunek";
  @override
  String get schattingLabelUitleg =>
      "Szacunek, nie cena giełdowa. Dotknij, aby zobaczyć wyjaśnienie.";
  @override
  String get schattingUitlegTitel =>
      "Tak robimy ten szacunek";
  @override
  String get schattingKopEigen =>
      "Nasze własne obliczenie";
  @override
  String get schattingKopHoe =>
      "Jak liczymy";
  @override
  String get schattingKopGoed =>
      "Jak dobry jest szacunek?";
  @override
  String get schattingKopBronnen =>
      "Źródła";
  @override
  String get schattingKopNiet =>
      "Czego nie używamy";
  @override
  String get schattingEigen =>
      "Ceny godzinowe w aplikacji to szacunek, który SunMoment robi sam. To nie jest prawdziwa cena giełdowa, a prawdziwa cena może być inna. Dlatego przy szacunku nie widzisz kwoty, ile kosztuje cię kWh.";
  @override
  String get schattingMethodeNu =>
      "Giełda energii codziennie publikuje ceny godzinowe na jutro. Aplikacja nie ma tych cen dla twojego kraju, więc liczymy je sami. Zaczynamy od cen giełdowych z krajów sąsiednich, w takiej postaci, w jakiej Energinet publikuje je na otwartej licencji, i korygujemy je prognozami wiatru, słońca i zużycia prądu w Niemczech i Danii.";
  @override
  String get schattingMethodeVooruit =>
      "Dla dni, które nie mają jeszcze ceny, liczymy z wyprzedzeniem. Patrzymy tylko na prawdziwe ceny z ostatnich dni w tym obszarze oraz na dzień i godzinę. Prognoz pogody tu nie używamy. Im dalej w przyszłość, tym mniej pewnie.";
  @override
  String schattingFout(String cent) =>
      "Średnio szacunek różnił się od prawdziwej ceny o około $cent centa za kWh.";
  @override
  String schattingTop3(int n) =>
      "Jeśli spojrzeć na 3 najtańsze godziny dnia, szacunek trafiał średnio w $n na 10 z nich.";
  @override
  String schattingBand(int n) =>
      "Czasem widzisz przedział: „prawdopodobnie od … do …”. W $n przypadkach na 10 prawdziwa cena mieściła się w tym przedziale.";
  @override
  String get schattingNietTeMeten =>
      "Dla samego twojego kraju nie możemy tego zmierzyć, bo nie mamy prawdziwej ceny. Dlatego mierzymy na podobnych obszarach, na których znamy prawdziwą cenę. W twoim kraju szacunek może bardziej odbiegać.";
  @override
  String get schattingAchterafGemeten =>
      "Mierzymy to, porównując później szacunek z prawdziwą ceną.";
  @override
  String schattingGemetenOp(String waar) =>
      "Zmierzono na: $waar.";
  @override
  String get schattingZekerHoog =>
      "Pewność: wysoka.";
  @override
  String get schattingZekerMiddel =>
      "Pewność: średnia. Traktuj szacunek jako wskazówkę, nie obietnicę.";
  @override
  String get schattingZekerLaag =>
      "Pewność: niska. Traktuj szacunek tylko jako przybliżoną wskazówkę.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Te liczby zaktualizowano $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Szacunek to nasza własna praca, zrobiona z otwartych danych. Przetworzyliśmy te dane. Ich autorzy nie zrobili ani nie zatwierdzili szacunku.";
  @override
  String get schattingNiet =>
      "Nic o tobie nie jest wysyłane: aplikacja pobiera tylko plik twojego obszaru cenowego, taki sam dla wszystkich tam. Jak przy każdym zapytaniu serwer widzi twój adres IP (zob. politykę prywatności). Nie używamy płatnych danych z giełdy energii, tylko otwartych danych z licencją lub z pisemną zgodą.";
  @override
  String get schattingTwijfel =>
      "Masz wątpliwości? Zajrzyj do aplikacji swojego sprzedawcy: tam jest twoja prawdziwa cena.";
  @override
  String get schattingWebsite =>
      "Więcej wyjaśnień na naszej stronie";
  @override
  String get schattingNietBeschikbaar =>
      "Dla twojego obszaru nie ma teraz szacunku ceny godzinowej. Aplikacja nie używa wtedy cen godzinowych.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "W obszarach podobnych do twojego szacunek różnił się od prawdziwej ceny giełdowej średnio o około $cent centa za kWh.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Które godziny będą najtańsze, trudno powiedzieć kilka dni naprzód. Z 3 najtańszych godzin dnia szacunek trafiał średnio tylko w $n na 10, mniej więcej tak samo często, jak gdyby po prostu spojrzeć na poprzedni tydzień. Szacunek mówi głównie, czy dzień będzie tani, czy drogi.";
  @override
  String get schattingAchtervoegsel =>
      " (szacunek)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Ceny godzinowe w Nowej Zelandii pojawiają się dopiero w danym dniu, zwykle w ciągu przedpołudnia.";
  @override
  String get prijsBronNz =>
      "Ceny godzinowe w Nowej Zelandii: prognoza Electricity Authority, CC BY 4.0. Aplikacja szereguje je w ramach dnia.";
  @override
  String prijsBronPse(String dag) =>
      "Ceny godzinowe w Polsce: RCE, PSE S.A. (raporty.pse.pl), według stanu na dzień $dag. Informacja została przetworzona: aplikacja szereguje ceny w ramach dnia.";
  @override
  String get prijsOntarioRpp =>
      "Większość gospodarstw domowych w Ontario płaci stałą taryfę strefową. Wybierz to tylko wtedy, gdy twoja cena prądu zmienia się co godzinę razem z rynkiem.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Prawdopodobnie tanio${nacht ? ' (w nocy)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Przewidywana cena hurtowa jest ujemna ${isToday ? "dziś" : "jutro"} od $van do $tot. Prąd jest wtedy prawdopodobnie najtańszy w ciągu dnia. To, co i tak musi pracować, włącz właśnie wtedy.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Przewidywana cena hurtowa jest teraz ujemna, do $tot. Prąd jest teraz prawdopodobnie najtańszy w ciągu dnia. To, co i tak musi pracować, włącz właśnie teraz.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Przewidywana cena hurtowa w czasie cyklu: średnio $prijs za kWh. O zwykłej porze ($van–$tot) tego dnia: średnio $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Przewidywana cena hurtowa poniżej zera: $venster";
  @override
  String get prijsBronIeso =>
      "Ceny godzinowe w Ontario: IESO. © Independent Electricity System Operator; zob. warunki korzystania na www.ieso.ca. Aplikacja szereguje je w ramach dnia.";
  @override
  String get prijsSchattingBron =>
      'Szacowane ceny godzinowe: nasze własne oszacowanie, nie cena giełdowa. Na podstawie cen giełdowych krajów sąsiednich (Źródło: Energinet, www.energidataservice.dk) i niemieckich prognoz (Źródło: Bundesnetzagentur | SMARD.de), CC BY 4.0, przetworzone. Rzeczywista cena może się różnić.';
  @override
  String get prijsBronAemo =>
      'Ceny giełdowe (umowa dynamiczna) w Australii. Źródło: AEMO. Aplikacja szereguje je dla każdego dnia.';
  @override
  String tariefBedoelJe(String amount) =>
      'To za dużo za 1 kWh. Czy chodzi o $amount?';
  @override
  String get tariefTitel =>
      'Twoja cena prądu';
  @override
  String get tariefPrijsKort =>
      'Cena prądu za kWh';
  @override
  String get tariefPrijsVraag =>
      'Ile płacisz za kWh? Z podatkami, opłatami i VAT. Jest to na rachunku.';
  @override
  String get tariefTerugKort =>
      'Cena za oddaną kWh';
  @override
  String get tariefTerugVraag =>
      'Ile dostajesz za każdą kWh oddaną do sieci? Jeśli nic, wpisz 0.';
  @override
  String get tariefSaldeerVraag =>
      'Mam system opustów / mój licznik kręci się do tyłu';
  @override
  String get tariefSaldeerUitleg =>
      'Prąd oddany do sieci rozlicza się z prądem pobranym z sieci.';
  @override
  String get tariefSaldeerTot =>
      'Do końca którego roku?';
  @override
  String get tariefWeetNiet =>
      'Nie wiem';
  @override
  String get btwFout =>
      "Wpisz procent od 0 do 50, na przykład 23 lub 5,5.";
  @override
  String get tariefFout =>
      'Wpisz kwotę za kWh, z przecinkiem lub kropką.';
  @override
  String tariefSchatting(String gap) =>
      'Szacunek dla twojego kraju: kWh zużyta samemu jest warta około $gap więcej niż oddana do sieci.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Dostajesz jednak zapłatę za prąd oddany do sieci? Wpisz wtedy swoją taryfę.';
  @override
  String get tariefUitnodiging =>
      'Wpisz cenę prądu, a zobaczysz, co to daje.';
  @override
  String get tariefInvullen =>
      'Wpisz cenę prądu';
  @override
  String get metJouwTarief =>
      'według twojej taryfy';
  @override
  String get tariefSaldeert =>
      'Dopóki masz system opustów, dobra pora daje na rachunku niewiele.';
  @override
  String get tariefGeenVerschil =>
      'Według twojej taryfy prąd zużyty samemu nie jest wart więcej niż oddany. Dobra pora daje wtedy niewiele.';
  @override
  String maandBespaard(String money) =>
      'To dało ci ${approx(money)} oszczędności';
  @override
  String get tariefWissen =>
      'Wyczyść';
  @override
  String maandNaam(int month) => const [
        'styczeń', 'luty', 'marzec', 'kwiecień', 'maj', 'czerwiec', 'lipiec',
        'sierpień', 'wrzesień', 'październik', 'listopad', 'grudzień'
      ][month - 1];

  /// The month in a date: "9 listopada".
  String _maandDatum(int month) => const [
        'stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca',
        'lipca', 'sierpnia', 'września', 'października', 'listopada',
        'grudnia'
      ][month - 1];

  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} na prądzie z własnych paneli';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Razem: ' : ''}$runs× na prądzie z własnych paneli, '
      'w $days ${_plural(days, one: 'dniu', few: 'dniach', many: 'dniach')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Około $kwh\u00A0kWh zużyto o dobrej porze (szacunek)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Razem: ' : ''}$runs× na prądzie z własnych paneli w tym '
      'tygodniu, w $days ${_plural(days, one: 'dniu', few: 'dniach', many: 'dniach')}';
  @override
  String get kaartSluiten => 'Zamknij';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'sty', 'lut', 'mar', 'kwi', 'maj', 'cze', 'lip', 'sie', 'wrz',
        'paź', 'lis', 'gru'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) => '${const [
        'pon.', 'wt.', 'śr.', 'czw.', 'pt.', 'sob.', 'niedz.'
      ][d.weekday - 1]} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dni';
  @override
  String get pauzeWeek => '1 tydzień';
  @override
  String get pauze2Weken => '2 tygodnie';
  @override
  String get pauzeDatum => 'Wybierz datę…';
  @override
  String pauzeTot(String datum) => 'Wstrzymane do $datum włącznie';
  @override
  String pauzeKort(String datum) => 'wstrzymane do $datum włącznie';
  @override
  String pauzeVandaag(String datum) => 'Powiadomienia wstrzymane do $datum włącznie';
  @override
  String pauzeCheck(String datum) =>
      'Twoje powiadomienia są wstrzymane do $datum włącznie.';
  @override
  String get pauzeWeerAan => 'Włącz ponownie';
  @override
  String get snelMorgenKort => 'Jutro';
  @override
  String get snelMorgenLang => 'Plan na jutro';
  @override
  String get snelDelenKort => 'Udostępnij';
  @override
  String get snelDelenLang => 'Udostępnij plan';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Tyle słońca na twojej instalacji balkonowej nie było od ${d.day} ${_maandDatum(d.month)}.'
      : 'Tyle słońca na twoim dachu nie było od ${d.day} ${_maandDatum(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Tyle słońca na twojej instalacji balkonowej nie było od $maanden '
          '${_plural(maanden, one: 'miesiąca', few: 'miesięcy', many: 'miesięcy')}.'
      : 'Tyle słońca na twoim dachu nie było od $maanden '
      '${_plural(maanden, one: 'miesiąca', few: 'miesięcy', many: 'miesięcy')}.';
  @override
  String get perWeekKop => 'Tygodniowo';
  @override
  String get perWeekGeleerd => 'Tak często były włączane.';
  @override
  String get kloptGisteren => 'Czy wczoraj się zgadzało?';
  @override
  String get weetJePrecies => 'Znasz dokładną liczbę? Wpisz kWh';
  @override
  String get nietPerWeek => 'nigdy';
  @override
  String zetTimerOp(String uren) => 'Ustaw timer na $uren';
  @override
  String klaarRondZin(String tijd) => 'Gotowe około $tijd.';
  @override
  String startZelfRond(String tijd) => 'Włączy się samoczynnie około $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Ustaw ${_plural(n, one: 'timer', few: 'timery', many: 'timery')} '
      '${vanaf == null ? 'jutro rano' : 'jutro, od $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Twój plan na ${isToday ? 'dziś' : 'jutro'}';
  @override
  String get kiesEerstTimer => 'Najpierw wybierz timer';
  @override
  String voorstelLabel(String namen) => 'propozycja: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Zapisano. Jeszcze $n ${_plural(n, one: 'dzień', few: 'dni', many: 'dni')}, a prognoza dopasuje się do twoich paneli.';
  @override
  String get opbrengstLeert =>
      'Zapisano. Prognoza dopasowuje się do twoich paneli.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Aplikacja spodziewa się teraz o ${percent(pct)} ${lager ? 'mniej' : 'więcej'}. '
      'Nauczyła się tego z $dagen ${_plural(dagen, one: 'wpisanego dnia', few: 'wpisanych dni', many: 'wpisanych dni')}.';
  // begin il
  @override
  String get ilTitel =>
      'Uczenie się z falownika';
  @override
  String get ilUitleg =>
      'Wieczorem aplikacja odczytuje, ile prądu wytworzyły tego dnia twoje panele. Dzięki temu prognoza coraz lepiej pasuje do twojego dachu. Urządzenie musi mierzyć wszystkie twoje panele.';
  @override
  String get ilWacht =>
      'Nie ma jeszcze pomiaru z całego dnia. Otwórz aplikację przez dwa wieczory z rzędu, po zachodzie słońca i w domu.';
  @override
  String ilControle(int n) =>
      'Zmierzone dni: $n z 5. Potem aplikacja się z nich uczy.';
  @override
  String ilAnders(String paneel) =>
      'Pomiar bardzo odbiega od tego, czego spodziewa się aplikacja. Dlatego aplikacja się z niego nie uczy. Czy urządzenie mierzy wszystkie twoje panele? Czy twoje dane w „$paneel” są poprawne?';
  @override
  String ilLeert(int n) =>
      'Aplikacja uczy się z twoich paneli. Zmierzone dni: $n.';
  @override
  String get ilWeg =>
      'Zmierzone dni usunięto. Twoje własne wpisy zostają.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Aplikacja spodziewa się teraz o ${percent(pct)} ${lager ? 'mniej' : 'więcej'}. Nauczyła się tego z twojej zmierzonej produkcji.';
  @override
  String get ilFactorGoed =>
      'Prognoza zgadza się z twoją zmierzoną produkcją.';
  @override
  String ilMarge(int pct) =>
      'W 4 na 5 dni twoje panele dały najwyżej o ${percent(pct)} więcej lub mniej, niż przewidywano.';
  @override
  String ilWaakhond(String titel) =>
      'Czy „$titel” jest włączone? Wtedy liczy się też to, co mierzy sama aplikacja. Twoje własne wpisy mają pierwszeństwo.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognoza zgadza się z twoimi wpisami ($dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Wykorzystaj ${isToday ? 'dzisiejszy' : 'jutrzejszy'} dzień: potem '
      'prawdopodobnie ${switch (n) { 2 => 'dwa dni', 3 => 'trzy dni', _ => 'kilka dni' }} '
      'z dużo mniejszą ilością słońca.';
  @override
  String get grijsNa => ' Potem mniej słońca.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Na tydzień: $lijst.${geleerd ? ' Tak często były włączane.' : ''}';
  @override
  String get voorstelAanpassen => 'Zmień';
  @override
  String get hoeVaakPerWeek => 'Jak często w tygodniu pracuje każde urządzenie?';
  @override
  String get geenVoorstel => 'Bez propozycji';
  @override
  String heroTimerNu(String namen) => 'Ustaw teraz timer: $namen';
  @override
  String heroAanNu(String namen) => 'Włącz teraz: $namen';
  @override
  String get statusTimerNu => 'Ustaw teraz timer';
  @override
  String get statusAanNu => 'Włącz teraz';
  @override
  String get timerGezet => 'Timer ustawiony';
  @override
  String timerGezetRond(String tijd) => 'Timer ustawiony · start około $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: timer ustawiony';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Oczekiwane ${isToday ? 'dziś' : 'jutro'}: ${approxKwh(kwh)} z twojego dachu';
  @override
  String get koopGratis =>
      'Pozostaje bezpłatna: dzisiejsza najbardziej słoneczna pora.';
  @override
  String get koopOok => 'Kup raz, a dostaniesz też:';
  @override
  List<String> get koopPunten => const [
        'Twój plan z ustawieniami timera',
        'Powiadomienia',
        'Jutro i najbliższe dni',
        'Widżet',
        'Auto i bojler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: włączone';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Zapisano.'
          : '${actieAangezet(apparaat)}. Zapisano.';
  @override
  String aangezetOm(String tijd) => 'Włączone o $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: włączone';
  @override
  String get opbrengstFout => 'Wpisz liczbę, na przykład 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Wczoraj aplikacja przewidywała $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "To więcej, niż twoje panele mogą dać w jeden dzień. Jest tam Wh? Wtedy podziel przez 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Godziny są według czasu w miejscowości $plaats. Powiadomienia są wstrzymane, dopóki telefon jest w innej strefie czasowej.';
  @override
  String zonweekBespaard(String money) => 'Zaoszczędzone od początku: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Od $year r. oszczędzi ci to około $money';
  @override
  String get waakhond => 'Strażnik produkcji';
  @override
  String get waakhondUnknown =>
      'Za mało danych. Wpisuj od czasu do czasu dzienną produkcję, a aplikacja będzie pilnować, czy twoje panele dają tyle, ile powinny.';
  @override
  String waakhondHealthy(int pct) =>
      'Twoje panele dają około ${percent(pct)} tego, czego oczekuje aplikacja. Wygląda dobrze.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Twoje panele dają około ${percent(pct)} tego, czego oczekuje aplikacja: trochę mniej niż zwykle. Miej to na oku (cień, brud?).';
  @override
  String waakhondCheck(int pct) =>
      'Od jakiegoś czasu twoje panele dają tylko około ${percent(pct)} tego, czego oczekuje aplikacja. Sprawdź instalację: zajrzyj do aplikacji falownika i zadzwoń do instalatora, póki trwa gwarancja.';
  @override
  String get voerOpbrengstIn => 'Wpisz wczorajszą produkcję';
  @override
  String get opbrengstVraag =>
      'Ile kWh pokazała wczoraj aplikacja falownika?';
  @override
  String get opbrengstVeld => 'Wczorajsza produkcja';
  @override
  String get waakhondUitlegTitel => 'Co robi strażnik?';
  @override
  String get waakhondUitleg =>
      'Każdego dnia aplikacja oblicza, ile prądu powinny wyprodukować twoje panele.\n\nOd czasu do czasu wpisz, co pokazuje aplikacja falownika. Strażnik porównuje wtedy te dwie liczby. Liczą się tylko dni z wystarczającą ilością słońca.\n\nGdy wpiszesz co najmniej 5 takich dni, strażnik zestawia średnią z twoich ostatnich wpisów (najwyżej 20) z tym, czego oczekiwano. Wynik widzisz tutaj, na ekranie Dziś. Jeśli jest wyraźnie za niski, coś może być nie tak: falownik, który ciągle się wyłącza, uszkodzony panel, brud lub nowy cień.\n\nAplikacja wykorzystuje twoje wpisy też do dopasowania prognozy. Najbardziej liczą się ostatnie dni.\n\nJeśli nic nie wpiszesz, strażnik nic nie robi.';
  @override
  String get begrepen => 'Rozumiem';
  @override
  String get opslaan => 'Zapisz';
  @override
  String get annuleren => 'Anuluj';
  @override
  String get opbrengstBedankt => 'Zapisano. Strażnik się tym zajmie.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Dziś' : 'Jutro';
    final dayLower = isToday ? 'dziś' : 'jutro';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ok. ${percent(pct)} mniej z powodu upału na instalacji balkonowej (szacunek).'
          : '$day ok. ${percent(pct)} mniej z powodu upału na dachu (szacunek).',
      ExplanationKind.heavyClouds =>
        'Gęste chmury $dayLower: twoje panele dadzą mało.',
      ExplanationKind.mixedClouds =>
        '$day prawdopodobnie zmienne zachmurzenie: słońce pojawia się i znika.',
      ExplanationKind.evenGrey =>
        '$day prawdopodobnie jednolicie szaro (mgła lub cienka warstwa chmur): panele cały dzień dają mniej.',
      ExplanationKind.clearCool =>
        'Bezchmurnie i dość chłodno – świetne warunki dla twoich paneli.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: bezchmurnie, ale o tej porze roku słońce stoi za nisko dla twojej instalacji balkonowej.'
          : '$day: bezchmurnie, ale o tej porze roku słońce stoi za nisko dla twojego dachu.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Dziś słonecznie' : 'Częściowo słonecznie'}: $window';
  @override
  String get tikVoorPlan => ' Dotknij, aby zobaczyć cały plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Jutro słonecznie' : 'Jutro częściowo słonecznie'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: ustaw timer na $uren dziś wieczorem. Wtedy jutro będzie gotowe około $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: ustaw timer na $uren dziś wieczorem. Wtedy jutro włączy się około $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: ustaw dziś wieczorem czas zakończenia na $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: włącz jutro o $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: timer nie sięga tak daleko – ustaw go jutro rano.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: timer nie sięga tak daleko – ustaw go od $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Dziś mało słońca' : 'Jutro mało słońca';
  @override
  String get widgetOud => 'Otwórz SunMoment, aby zobaczyć nowy plan';
  @override
  String widgetBijgewerkt(String tijd) => 'zaktualizowano $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'zaktualizowano ${opDag(weekday)} o $tijd';
  @override
  String get widgetPinTitel => 'Dodaj SunMoment do ekranu głównego';
  @override
  String get widgetPinUitleg =>
      'Zobacz dzisiejszy plan bez otwierania aplikacji.';
  @override
  String get widgetPinKnop => 'Dodaj widżet';
  @override
  String get nietNu => 'Nie teraz';

  @override
  String get feedbackTitel => 'Opinie i pomoc';
  @override
  String get feedbackRij => 'Napisz do nas wiadomość';
  @override
  String feedbackNaar(String email) => 'Nasz adres e-mail: $email';
  @override
  String get feedbackUitleg =>
      'Coś nie działa albo masz pomysł? Wiadomość wyślesz przez własną aplikację pocztową lub komunikator. Pisz śmiało po polsku.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Coś nie działa',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Pomysł',
        FeedbackKind.melding => 'Powiadomienie nie przychodzi',
        FeedbackKind.anders => 'Coś innego',
      };
  @override
  String get feedbackBericht => 'Twoja wiadomość';
  @override
  String get feedbackTechInfo => 'Dołącz informacje techniczne';
  @override
  String get feedbackTechUitleg =>
      'Pomaga naprawiać problemy. Bez imienia i adresu, ale z twoim miejscem i ustawieniami: poniżej widzisz dokładnie, co zostanie dołączone. Twoja aplikacja pocztowa wyśle jednak twój adres e-mail.';
  @override
  String get feedbackVersturen => 'Wyślij';
  @override
  String get feedbackKopieer => 'Kopiuj';
  @override
  String get feedbackGekopieerd =>
      'Skopiowano. Wklej to do e-maila lub wiadomości.';
  @override
  String get feedbackGeenApp =>
      'Nie znaleziono aplikacji do wysłania. Tekst został skopiowany; wklej go do e-maila lub wiadomości.';
  @override
  String get feedbackGeenAppVraag =>
      'Nie znaleziono aplikacji do wysłania. Skopiować tekst, aby samodzielnie wkleić go do e-maila lub wiadomości?';
  @override
  String get techInfoKop => 'Informacje techniczne (możesz je usunąć)';
  @override
  String get beoordeel => 'Oceń SunMoment';
  @override
  String get checkTitel => 'Sprawdzenie powiadomień';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Powiadomienia SunMoment są włączone'
      : 'Powiadomienia SunMoment są wyłączone';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategoria „$naam” jest włączona'
      : 'Kategoria „$naam” jest wyłączona w Androidzie';
  @override
  String get checkBatterijOfStop =>
      "Oszczędzanie baterii może blokować powiadomienie. A może wymuszono zatrzymanie SunMoment w ustawieniach telefonu? Wtedy zaplanowane powiadomienia znikają, dopóki nie otworzysz aplikacji ponownie.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Bateria: bez ograniczeń'
      : 'Oszczędzanie baterii może blokować powiadomienie';
  @override
  String checkGepland(bool ok) => ok
      ? 'Następne poranne powiadomienie jest zaplanowane'
      : 'Brak zaplanowanego porannego powiadomienia. To normalne przy małej ilości słońca lub gdy to nie jest jeden z twoich najbardziej słonecznych dni.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Aplikacja jeszcze sama się nie zaktualizowała. Stanie się to w ciągu doby.'
      : 'Ostatnia aktualizacja w tle: $tijd';
  @override
  String get openAppInstellingen => 'Otwórz ustawienia aplikacji';

  @override
  String weetjesTitel(Country c) => 'Warto wiedzieć';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Włączaj urządzenia jedno po drugim', 'Pralki i zmywarki pobierają najwięcej prądu przy grzaniu wody. Jedno po drugim – więcej zmieści się w prądzie ze słońca.');
  static const _weetje2 = ('Domowy magazyn energii: najpierw policz', 'Magazyn często spłaca się przez wiele lat. Policz to na podstawie własnego zużycia.');
  static const _weetje3 = ('Suszarkę włączaj tylko, gdy ktoś jest w domu', 'Eksperci od bezpieczeństwa radzą nie włączać suszarki, gdy nikogo nie ma w domu. Zamontuj czujnik dymu w pomieszczeniu, w którym stoi.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'System opustów kończy się w całości 1 stycznia 2027 r.',
              'Nie ma stopniowego wygaszania. Od tej chwili prąd zużyty samemu jest wart dużo więcej niż prąd oddany do sieci.',
            ),
            (
              'Umowa ze stałą ceną zwykle nie zachowuje systemu opustów',
              'Od 2027 r. płacisz podatek energetyczny i VAT od całego prądu z sieci, także przy umowie ze stałą ceną. Tylko jeśli twoja umowa dosłownie obiecuje system opustów, może być inaczej. Przeczytaj ją.',
            ),
            (
              'Od 2027 r.: zużycie na miejscu jest warte około 0,22⁠–⁠0,30 € za kWh',
              'Oddawanie do sieci przy większości umów ze stałą ceną nie przynosi netto prawie nic: od 0 do 3 centów za kWh.',
            ),
            (
              'Nie wyłączaj paneli',
              'Przy umowie ze stałą ceną to się nie opłaca. Tylko przy umowie dynamicznej, przy ujemnych cenach, może to mieć sens.',
            ),
            (
              'Domowy magazyn energii zwykle (jeszcze) się nie opłaca',
              'Często działa około 10 lat, ale zwrot może trwać 15 lat lub dłużej. Nie ma dotacji.',
            ),
            _weetje1,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'Sieć jest najbardziej obciążona od 16:00 do 21:00',
              'Rząd prosi, by w tych godzinach zużywać mniej prądu. Światło, laptop, telewizor i gotowanie nie są wtedy problemem.',
            ),
            (
              'Panele na dachu: zwykle bez pozwolenia',
              'Panele muszą mieć takie samo nachylenie jak dach. Czasem pozwolenie jest jednak potrzebne, np. gdy nie pozwala na to plan miejscowy. Twoja gmina to wie.',
            ),
            (
              'Zgłoś swoje panele słoneczne',
              'To obowiązek prawny i robi się to przez energieleveren.nl. Operator sieci potrzebuje tej informacji.',
            ),
            (
              'Zgłoś też swój magazyn energii',
              'Twój magazyn energii jest podłączony do sieci i ma moc 0,8\u00A0kW lub więcej? Wtedy zarejestruj go samodzielnie przez energieleveren.nl.',
            ),
            (
              'Panele słoneczne na domu: 0% VAT',
              'Montaż też jest bez VAT. Panele z kilkoma funkcjami, np. panele PVT, kolektory słoneczne lub panele w oknach, mają jednak 21% VAT.',
            ),
            (
              'VAT od oddanego prądu: zwykle nic do zrobienia',
              'Kto oddaje prąd do sieci, jest formalnie podatnikiem VAT. Bez numeru VAT i przy najwyżej 15\u00A0000 watów szczytowych paneli nie musisz nic robić.',
            ),
            (
              'Maj to najbardziej słoneczny miesiąc',
              'W maju słońce świeci w Holandii średnio 223 godziny, więcej niż w każdym innym miesiącu.',
            ),
            (
              'W grudniu dziesięć razy mniej słońca niż w czerwcu',
              'W ciągu całej doby promieniowanie słoneczne w grudniu to tylko jedna dziesiąta czerwcowego. Zimą panele dają więc dużo mniej prądu.',
            ),
            (
              'Najwięcej słońca jest na zachodnim wybrzeżu',
              'Także na zachodnich Wyspach Fryzyjskich. Przy wietrze od morza zimna woda sprawia, że tworzy się mniej chmur kłębiastych.',
            ),
            (
              'Latem słońce jest najsilniejsze około wpół do drugiej',
              'Nie w południe: w Holandii latem słońce stoi najwyżej około wpół do drugiej. Wtedy jest najsilniejsze.',
            ),
            (
              'W 2025 r. prąd miał ujemną cenę przez 581 godzin',
              'Chodzi o giełdę energii, około 7% roku. Przyczyna: więcej prądu ze słońca i wiatru, niż było trzeba, w słoneczne i wietrzne dni wiosną i latem.',
            ),
            (
              'Zmywarka: wybierz program eko',
              'Trwa dłużej, ale zużywa ponad 25% mniej prądu niż program standardowy. Włączanie zawsze pełnej zamiast w trzech czwartych oszczędza jeszcze prawie 20%.',
            ),
          ],
        Country.be => const [
            (
              'Oddawanie do sieci przynosi mało',
              'Za każdą kWh oddaną do sieci dostajesz tylko kilka centów. Prąd z sieci kosztuje łatwo 25 centów lub więcej. Najwięcej oszczędzasz, zużywając własny prąd ze słońca.',
            ),
            (
              'Opłata zależna od mocy szczytowej: unikaj dużych szczytów',
              'Operator sieci co miesiąc mierzy kwadrans, w którym pobierasz z sieci najwięcej prądu. Płacisz według średniej z tych miesięcznych szczytów z 12 miesięcy, co najmniej 2,5 kW. Włączaj urządzenia jedno po drugim, nie naraz.',
            ),
            (
              'Tanie godziny w sieci od 11:00 do 17:00',
              'Od 2026 r. taryfa dzienna/nocna ma tanie godziny codziennie od 11:00 do 17:00, a także w nocy. To pasuje do słonecznych godzin.',
            ),
            (
              'Starsze instalacje: licznik kręcący się wstecz do 2030 r.',
              'Instalacje do 10\u00A0kW sprzed 2024 r. zachowują go do końca 2030 r., także z licznikiem cyfrowym. Dla nich planowanie daje teraz niewiele. Nowsze lub większe instalacje go nie mają.',
            ),
            (
              'Panele balkonowe: poniżej 800 W',
              'Poniżej 800 W z licznikiem cyfrowym nie trzeba się rejestrować. Ze starym licznikiem musisz zgłosić to Fluvius w ciągu 30 dni.',
            ),
            (
              'Sprawdź swoje zużycie w Mijn Fluvius',
              'Z licznikiem cyfrowym widzisz tam z podziałem na kwadranse, ile pobierasz z sieci i ile do niej oddajesz.',
            ),
            (
              'Bruksela: nowe taryfy dystrybucyjne w 2028 i 2030 r.',
              'Od 1 stycznia 2028 r. część opłaty dystrybucyjnej zależy od mocy dostępnej dla twojego domu, a nie od tego, kiedy zużywasz prąd. Od 1 stycznia 2030 r. są trzy bloki: szczyt 17:00\u2060–\u206022:00, dzień 07:00\u2060–\u206017:00, noc 22:00\u2060–\u206007:00.',
            ),
            (
              'Osobna taryfa nocna kończy się 1 stycznia 2028 r.',
              'Wtedy osobna taryfa nocna dla bojlera lub ogrzewania akumulacyjnego całkiem znika, tak jak sygnał, który je włącza. Do tego czasu sieć sama włącza taki bojler: nie potrzebuje on programatora.',
            ),
            _weetje2,
            (
              'Włączaj suszarkę, gdy jesteś w domu',
              'Tak radzi straż pożarna. Zadbaj o działający czujnik dymu.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Najbardziej słoneczny jest lipiec, nie czerwiec',
              'W czerwcu dni są najdłuższe, ale w lipcu słońce świeci średnio najwięcej. Tak mierzy belgijski instytut meteorologiczny (KMI) w Uccle.',
            ),
            (
              'Umowa dynamiczna: cena co kwadrans',
              'Przy umowie dynamicznej cena prądu zmienia się co kwadrans. Ceny na jutro znasz dzień wcześniej. Potrzebujesz do tego licznika cyfrowego.',
            ),
            (
              'Bojler z pompą ciepła: ciepła woda ze słońca',
              'Bojler z pompą ciepła zużywa dużo mniej prądu niż zwykły bojler elektryczny. Niech grzeje wodę, gdy twoje panele produkują prąd, około południa.',
            ),
            (
              'Oddawanie do sieci nie liczy się do twojego szczytu',
              'W opłacie zależnej od mocy szczytowej liczy się tylko prąd, który bierzesz z sieci. Gdy twoje panele oddają dużo prądu, twój szczyt nie rośnie.',
            ),
            (
              'Opłaty sieciowe 2027: około 498\u00A0€ rocznie',
              'W 2027 r. przeciętne gospodarstwo domowe we Flandrii zapłaci około 498\u00A0€ opłat sieciowych za prąd, z VAT. To o 35\u00A0€ więcej niż w 2026 r.',
            ),
            (
              'Licznik cyfrowy dla wszystkich do lipca 2029',
              'Najpóźniej do 1\u00A0lipca 2029 r. wszystkie stare liczniki we Flandrii muszą zostać wymienione na cyfrowe.',
            ),
            (
              'Stroomvoorspeller pokazuje słońce i wiatr u ciebie',
              'Ta strona rządu flamandzkiego co godzinę szacuje, ile prądu pochodzi ze słońca i wiatru, także dla każdej gminy. Jest też prognoza na jutro.',
            ),
            (
              'Tarif Impact: trzy ceny dziennie',
              'Z licznikiem cyfrowym możesz poprosić sprzedawcę o tarif Impact. Sieć kosztuje wtedy najmniej od 01:00 do 07:00 i od 11:00 do 17:00, a najwięcej od 17:00 do 22:00.',
            ),
            (
              'Także w weekend są drogie godziny',
              'Od 2026 r. weekend w taryfie dzień/noc nie jest już cały tani. Także w sobotę i niedzielę prąd kosztuje więcej od 07:00 do 11:00 i od 17:00 do 22:00.',
            ),
            (
              'Licznik cyfrowy: za darmo, dla wszystkich do końca 2029',
              'Wymiana starego licznika na cyfrowy jest bezpłatna. Do 31\u00A0grudnia 2029 r. wszystkie liczniki w Walonii mają być cyfrowe.',
            ),
            (
              'Bruksela: inteligentny licznik na życzenie, bez dopłat',
              'Każde gospodarstwo w Brukseli może poprosić Sibelgę o założenie inteligentnego licznika bez dodatkowych kosztów. Płacisz tylko za nowe przyłącze lub dodatkowy licznik.',
            ),
            (
              'Bruksela: cały weekend w taniej taryfie',
              'Z licznikiem dzień/noc płacisz w Brukseli niską stawkę w nocy, przez cały weekend i w ustawowe święta. Wysoka stawka obowiązuje tylko w dni robocze w ciągu dnia.',
            ),
          ],
        Country.de => const [
            (
              'Zużycie własnego prądu opłaca się najbardziej',
              'Nowe małe instalacje dostają około 7,7 centa za każdą kWh oddaną do sieci (2026). Prąd z sieci kosztuje średnio około 37 centów. Każda kWh zużyta samemu jest więc warta dużo więcej.',
            ),
            (
              'Ustawa o szczytach słonecznych: zużywaj prąd w południe',
              'Od 25 lutego 2025 r. nowe instalacje bez inteligentnego licznika mogą oddawać do sieci najwyżej 60% swojej mocy szczytowej. Z inteligentnym licznikiem przy ujemnych cenach na giełdzie nie ma zapłaty.',
            ),
            (
              'Panele balkonowe: prąd oddany do sieci nie przynosi prawie nic',
              'Instalacje balkonowe mogą mieć mikrofalownik do 800 W i panele do 2000 W. Zarejestruj je w Marktstammdatenregister. Prąd oddany do sieci prawie nigdy nie jest opłacany.',
            ),
            _weetje1,
            (
              'Domowy magazyn energii: najpierw policz',
              'Magazyn nie opłaca się w każdym domu. To zależy od ceny prądu, zapłaty za oddany prąd i tego, ile prądu zużywasz wieczorem.',
            ),
            (
              'Suszarkę włączaj tylko, gdy ktoś jest w domu',
              'Stiftung Warentest radzi nie zostawiać pracującej suszarki bez nadzoru, na przykład gdy wychodzisz. Zamontuj czujnik dymu w pomieszczeniu, w którym stoi.',
            ),
            (
              'Ładowarka lub pompa ciepła: sieć może ją ograniczyć',
              'Operator sieci może ograniczać moc nowych ładowarek, pomp ciepła i domowych magazynów energii, ale nigdy ich nie wyłącza. Opłata sieciowa zależna od pory jest tylko z takim urządzeniem i dotyczy całego prądu z tego licznika.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Bez VAT na panele słoneczne i magazyn energii',
              'Za panele słoneczne na domu lub przy nim nie płacisz VAT. Dotyczy to też falownika, montażu i domowego magazynu energii.',
            ),
            (
              'Najem lub mieszkanie: możesz prosić o panele balkonowe',
              'Wynajmujący musi co do zasady zgodzić się na panele balkonowe; sam inny wygląd nie jest powodem do odmowy, orzekł Federalny Trybunał Sprawiedliwości. We własnym mieszkaniu współwłaściciele też muszą się zgodzić, ale decydują jak.',
            ),
            (
              'Bez podatku dochodowego od prądu ze słońca',
              'To, co zarabiają panele do 30 kWp na domu jednorodzinnym, jest wolne od podatku dochodowego. Dotyczy to też zapłaty za prąd oddany do sieci.',
            ),
            (
              'Każdy sprzedawca musi oferować taryfę dynamiczną',
              'Od 2025 roku każdy sprzedawca prądu musi oferować taryfę dynamiczną. Potrzebujesz do niej inteligentnego licznika. Możesz samodzielnie o niego poprosić; jednorazowa opłata do 100 euro uchodzi za rozsądną.',
            ),
            (
              'Cena giełdowa zmienia się co kwadrans',
              'Od października 2025 roku giełda energii ustala cenę dla każdego kwadransa. Oferty na następny dzień muszą wpłynąć do 12:00, więc po południu ceny na jutro są znane.',
            ),
            (
              '573 godziny z ujemną ceną',
              'W 2025 roku giełdowa cena prądu była ujemna przez 573 godziny, więcej niż w 2024 roku (457 godzin). Przy taryfie dynamicznej takie godziny to najtańsza pora na pranie.',
            ),
            (
              'Zimą dużo mniej słońca',
              'W czerwcu i lipcu na każdy metr kwadratowy pada średnio ponad 160 kWh światła słonecznego miesięcznie, w grudniu mniej niż 20 kWh. Zimą twoje panele dają więc dużo mniej prądu.',
            ),
            (
              'Zimne, słoneczne dni są dobre dla paneli',
              'Panele słoneczne pracują wydajniej, gdy jest zimno. Pogodny, zimny dzień daje więc sporo prądu.',
            ),
            (
              'Krótkie pranie nie oszczędza prądu',
              'Krótki program oszczędza czas, nie energię. Temperatura liczy się dużo bardziej niż długość. Do zwykłego prania wybierz program Eco.',
            ),
            (
              'Zmywarka: nie płucz naczyń wcześniej',
              'Pełna zmywarka w programie Eco zużywa mniej niż zmywanie ręczne. Nie płucz naczyń przed włożeniem, zwłaszcza ciepłą wodą.',
            ),
            (
              '2025: rekordowy rok prądu ze słońca',
              'W 2025 roku 16% prądu wytworzonego w Niemczech pochodziło z paneli słonecznych: 70,1 mld kWh. To najwięcej w całym roku od początku liczenia w 2018 roku.',
            ),
            (
              'Dziel się prądem z paneli',
              'Od 1 czerwca 2026 operator sieci musi umożliwić dzielenie się prądem z twojej instalacji z innymi w jego obszarze sieci (energy sharing). Resztę prądu kupują oni nadal od sprzedawcy.',
            ),
          ],
        Country.at => const [
            (
              'Własne zużycie jest zwykle więcej warte',
              'Wielu sprzedawców płaci tylko około 2⁠–⁠6 centów za każdą kWh oddaną do sieci (2026). OeMAG płaci cenę rynkową, ustalaną na nowo co miesiąc. Prąd z sieci kosztuje dużo więcej.',
            ),
            (
              'Nowe instalacje: operator może ograniczyć oddawanie do 70%',
              'W nowych lub rozbudowanych instalacjach operator sieci może ograniczyć oddawaną moc do 70% mocy paneli. Dom oddaje wtedy tylko ok. 2% mniej rocznie. W słoneczne południa zużywaj więcej na miejscu.',
            ),
            _weetje1,
            (
              'Domowy magazyn energii: najpierw policz',
              'Magazyn często spłaca się przez wiele lat. Niektóre kraje związkowe dają dotację, na przykład Burgenland. Policz to na podstawie własnego zużycia.',
            ),
            _weetje3,
            (
              'Lato: tańsza sieć od 10:00 do 16:00',
              'Od 1 kwietnia do 30 września opłata sieciowa za kWh jest codziennie od 10:00 do 16:00 niższa o 20% (2026). Ten przedział godzin wraca też w 2027 r. Potrzebujesz inteligentnego licznika, który mierzy zużycie co kwadrans.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Dziel się prądem z PV bez zakładania stowarzyszenia',
              'Dzięki nowej ustawie o energii (ElWG) możesz dzielić się prądem ze słońca także w ramach umowy P2P (peer-to-peer). Nie trzeba już zakładać stowarzyszenia. Cenę ustalacie sami, może być nawet zerowa.',
            ),
            (
              'Wspólnota energetyczna: mniej opłat od dzielonego prądu',
              'We wspólnocie energii odnawialnej (EEG) od dzielonego prądu nie płacisz podatku od energii ani dopłaty na OZE. W strefie lokalnej lub regionalnej niższa jest też opłata sieciowa.',
            ),
            (
              'Krótki skok przy włączaniu nie liczy się sam w sobie',
              'Przy nowej cenie za twój najwyższy szczyt liczy się średnia z całego kwadransa. Kilka minut dużej mocy przy włączaniu urządzenia nie sprawia samo w sobie, że ten kwadrans jest drogi.',
            ),
            (
              'Od października 2027: tańsza sieć w zimowe noce',
              'Od 1 października do 31 marca opłata sieciowa będzie niższa każdej nocy od 23:00 do 05:00, po raz pierwszy w październiku 2027. Operator sieci musi móc odczytywać twój licznik co kwadrans.',
            ),
            (
              'Pomiar co kwadrans: często włączysz go samodzielnie',
              'Do tańszej opłaty sieciowej latem potrzebujesz inteligentnego licznika, który mierzy co kwadrans. Zwykle możesz to włączyć samodzielnie w portalu klienta.',
            ),
            (
              'Umowa dynamiczna nie dla każdego',
              'W umowie dynamicznej cena zmienia się co godzinę, a nawet co kwadrans, a ceny poznajesz dopiero dzień wcześniej. Jeśli zużywasz prąd głównie wcześnie rano i wieczorem, według ministerstwa stała cena jest prawdopodobnie lepsza.',
            ),
            (
              'Taryfa socjalna: 6 centów za kWh energii',
              'Jeśli masz zwolnienie z opłaty ORF (ale nie jako student), za energię płacisz tylko 6 centów za kWh, maksymalnie za 2900 kWh rocznie. Sieć, podatki i opłaty dochodzą osobno.',
            ),
            (
              'Pompa ciepła: do 5000 euro dotacji w 2027',
              'Jeśli zamienisz ogrzewanie olejowe, gazowe, węglowe lub piece akumulacyjne na pompę ciepła, w 2027 dostaniesz do 5000 euro, dopóki starczy środków. Złóż wniosek, zanim cokolwiek zamówisz: wcześniejsze prace się nie liczą.',
            ),
            (
              'Słońca jest bardzo różnie w różnych regionach',
              'W Neusiedl am See słońce świeci średnio około 2100 godzin rocznie, w Krimml tylko około 1360 godzin. Ile prądu ze słońca wytworzysz, mocno zależy od miejsca zamieszkania.',
            ),
            (
              'Około 11 GW paneli słonecznych',
              'Pod koniec 2025 roku Austria miała około 11 GW paneli słonecznych. Tylko w 2025 roku przybyło około 1,8 GW.',
            ),
            (
              'Więcej aut elektrycznych niż benzynowych i diesli razem',
              'W październiku 2026 w Austrii zarejestrowano 8434 nowe auta elektryczne. Drugi miesiąc z rzędu było ich więcej niż nowych aut benzynowych i diesli razem.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panele balkonowe: poniżej 800 W',
              'Poniżej 800 W nie potrzebujesz umowy o dostęp do sieci. Zgłoś instalację operatorowi sieci dwa tygodnie przed włączeniem.',
            ),
            (
              'Od 2027 r.: liczyć się będzie twój najwyższy kwadrans',
              'Od 2027 roku operator sieci rozlicza też twój najwyższy kwadrans w miesiącu. Termin startu zależy od obszaru sieci. Najpóźniej od 1 lipca 2028 r. dotyczy to wszystkich. Włączaj duże urządzenia jedno po drugim: wtedy szczyt pozostaje niski.',
            ),
          ],
        Country.ch => const [
            (
              'Zużycie własnego prądu daje około 15⁠–⁠20 Rp za kWh więcej niż oddanie go do sieci',
              'W 2026 r. prąd z sieci kosztuje około 27,7 Rp za kWh (mediana). Prąd ze słońca oddany do sieci przynosi 6⁠–⁠13 Rp, zależnie od zakładu energetycznego.',
            ),
            (
              'Zużycie własnego prądu opłaca się najbardziej',
              'Od 1 stycznia 2027 r. prąd z sieci kosztuje około 26,5 Rp za kWh (mediana). Za oddany prąd dostajesz dużo mniej, więc zużycie na miejscu oszczędza najwięcej.',
            ),
            (
              "Wielu operatorów sieci: najwyżej 70% mocy",
              "Wielu operatorów sieci (np. CKW i WWZ) pozwala nowym instalacjom i instalacjom z nowym falownikiem oddawać do sieci najwyżej 70% mocy paneli. Od 1 stycznia 2026 r. prawo pozwala im w ten sposób ograniczyć najwyżej 3% rocznej produkcji. W słoneczne południa zużywaj więcej na miejscu.",
            ),
            (
              'Od 2027 r. zapłata za oddany prąd może zależeć od ceny rynkowej',
              'Od 1 stycznia 2027 r. zakład energetyczny może płacić cenę z chwili oddania. W słoneczne południe ta cena jest często niska. Małe instalacje zachowują ustawowe minimum.',
            ),
            (
              'Sprawdź taryfę nocną i południową',
              'Wiele zakładów energetycznych rezygnuje z taniej taryfy nocnej. Niektóre zamiast tego obniżają cenę w południe. Zajrzyj do cennika, zanim zaczniesz włączać urządzenia w nocy.',
            ),
            (
              'Panele balkonowe: do 600 W',
              'Małe instalacje balkonowe są dozwolone do 600 W. Zgłoś je operatorowi sieci, zanim je włączysz.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Dziel się prądem ze słońca z sąsiadami: 40% mniej za sieć",
              "Od 1 stycznia 2026 r. możesz z sąsiadami z tego samego obszaru sieci utworzyć lokalną wspólnotę energetyczną (LEG). Za wspólny prąd ze słońca płacisz o 40% mniej za sieć, albo o 20%, jeśli prąd musi przejść przez transformator.",
            ),
            (
              "Małe instalacje: co najmniej 6 Rp za kWh",
              "Instalacje poniżej 30 kW dostają z mocy prawa co najmniej 6 Rp za kWh za prąd ze słońca oddany do sieci. Jeśli cena rynkowa jest niższa, operator sieci co kwartał dopłaca różnicę.",
            ),
            (
              "Strome panele dostają premię",
              "Czy twoje panele są nachylone co najmniej pod kątem 75 stopni, np. na fasadzie? Wtedy Pronovo dodaje premię do jednorazowej dopłaty: 400 CHF za kW, jeśli są wbudowane w fasadę, i 200 CHF za kW, jeśli są na niej zamontowane.",
            ),
            (
              "Jednorazowa dopłata od 2 kW",
              "Jednorazową dopłatę Pronovo dostają tylko instalacje o mocy co najmniej 2 kW w stałym miejscu. Mały panel balkonowy jej nie dostaje.",
            ),
            (
              "2027: energia i sieć kosztują prawie tyle samo",
              "W 2027 r. typowe gospodarstwo domowe płaci ok. 11,35 Rp za kWh za samą energię i 10,94 Rp za sieć (mediana). Cenę w twojej gminie znajdziesz na strompreis.elcom.admin.ch.",
            ),
            (
              "Dynamiczne taryfy sieciowe są już dozwolone",
              "Od 2026 r. operator sieci może stosować dynamiczną taryfę sieciową, która nagradza zużycie, gdy sieć jest spokojna. Jeśli to jego taryfa standardowa, musi też oferować taryfę bez części dynamicznej.",
            ),
            (
              "Pralka: ok. 10% twojego prądu",
              "Pralka zużywa średnio ok. 10% prądu w gospodarstwie domowym. Wybierz program oszczędny na 20\u2060–\u206030 stopni: trwa dłużej, ale program krótki zużywa dużo więcej prądu i wody.",
            ),
            (
              "Zmywarka wygrywa z myciem ręcznym",
              "Nowoczesna zmywarka zużywa przy tej samej ilości naczyń o połowę mniej wody i o jedną czwartą mniej prądu niż mycie ręczne. Włączaj ją dopiero, gdy jest pełna, i nie płucz naczyń wcześniej.",
            ),
            (
              "Prąd ze słońca pokrywa prawie 14% zużycia",
              "W 2025 r. panele słoneczne w Szwajcarii wytworzyły 7948 GWh prądu. To 13,7% całego prądu zużytego w tym roku w kraju.",
            ),
            (
              "W kwietniu prąd ze słońca był wart tylko 2,3 Rp",
              "W kwietniu 2026 r. prąd ze słońca był na rynku wart średnio tylko 2,3 Rp za kWh (bez VAT). Prąd z sieci kosztuje ponad dziesięć razy więcej. Wiosną własne zużycie opłaca się więc szczególnie.",
            ),
            (
              "Sprawdź, ile słońca dostaje twój dach",
              "Na sonnendach.ch władze federalne pokazują dla każdego dachu, ile prądu i ciepła może dać. Jest też wersja dla fasad.",
            ),
            (
              "Samochód stoi 23 godziny na dobę",
              "Według EnergieSchweiz samochód osobowy stoi średnio 23 godziny na dobę. Często jest więc czas, by naładować auto elektryczne, gdy świeci słońce.",
            ),
          ],
        Country.li => const [
            (
              'Zapytaj, ile dostajesz za oddany prąd',
              'Porównaj, ile dostajesz za oddany prąd, z ceną prądu. Jeśli prąd z sieci kosztuje więcej, najwięcej oszczędzasz, zużywając go samemu.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            (
              'Od 2027 r.: liczy się twój najwyższy kwadrans',
              'Od 1 stycznia 2027 r. w Liechtensteinische Kraftwerke (LKW) płacisz też za kwadrans w miesiącu, w którym zużywasz najwięcej prądu naraz: 2,10 CHF za kW. Od 17:00 do 22:00 każda kWh kosztuje 2,10 Rp więcej. Włączaj urządzenia po kolei.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Oddawanie prądu: cena giełdowa każdego kwadransa',
              'W rozliczeniu LKW według ceny rynkowej oddany prąd dostaje cenę giełdową każdego kwadransa, ale nigdy mniej niż zero. W słoneczne popołudnia ta cena jest często niska: wtedy najbardziej opłaca się zużywać prąd samemu.',
            ),
            (
              '303 godziny z ceną poniżej zera',
              'W 2025 r. cena na giełdzie energii była poniżej zera przez 303 godziny. Przy tylu panelach słonecznych zdarza się to coraz częściej. Najniższa była 11 maja między 13:00 a 14:00.',
            ),
            (
              'Sieć latem kosztuje mniej',
              'W 2027 r. sieć w LKW kosztuje 6,70 Rp za kWh od 1 kwietnia do 30 września. Od października do marca to 8,80 Rp za kWh (bez VAT).',
            ),
            (
              'LKWfree: od 2027 r. cena za każdy kwadrans',
              'Od 2027 r. dynamiczna taryfa LKWfree podąża za ceną giełdową każdego kwadransa, plus 1,40 Rp za kWh. Ceny na jutro widzisz dzień wcześniej.',
            ),
            (
              'Inna taryfa? Tylko od 1 stycznia lub 1 lipca',
              'W LKW taryfę możesz zmienić tylko od 1 stycznia lub 1 lipca. Zgłoś to dwa miesiące wcześniej: na 1 lipca najpóźniej do końca kwietnia.',
            ),
            (
              'Panele słoneczne: 650 CHF za kWp od państwa',
              'Na istniejącym dachu państwo daje 650 CHF za kWp, czyli 6500 CHF za 10 kWp. Gmina zwykle dokłada do tej samej kwoty. Zapytaj w swojej gminie.',
            ),
            (
              'Dotacja? Najpierw zgoda, potem prace',
              'Zacznij montaż paneli słonecznych lub pompy ciepła dopiero po przyznaniu dotacji. Jeśli zaczniesz wcześniej, tracisz prawo do dotacji.',
            ),
            (
              'Pompa ciepła do ciepłej wody: 750 CHF dotacji',
              'Na podgrzewacz wody z pompą ciepła państwo daje 750 CHF. Dotację dostaje jeden podgrzewacz na mieszkanie.',
            ),
            (
              'Co trzeci budynek produkuje prąd ze słońca',
              'Pod koniec 2025 r. w Liechtensteinie działały 3852 instalacje słonecznych o łącznej mocy 87,1 MWp. Około jednej trzeciej budynków produkuje więc własny prąd ze słońca.',
            ),
            (
              'Pierz w 20 stopniach',
              'Niezbyt brudne pranie dobrze dopiera się w 20 stopniach, mówi LKW. To oszczędza do 70% energii w porównaniu z praniem w 60 stopniach.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panele balkonowe: do 600 W',
              'Małe instalacje balkonowe są dozwolone do 600 W. Zarejestruj swoją w LKW. LKW bezpłatnie dostosuje twój licznik.',
            ),
          ],
        Country.lu => const [
            (
              'Oddawać czy zużywać samemu?',
              'Sprawdź, ile dostajesz za oddany prąd, i porównaj to z ceną prądu. Jeśli prąd z sieci kosztuje więcej, najbardziej opłaca się zużywać go samemu.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Stała stawka dla instalacji od 2027',
              'Jeśli twoja instalacja do 10 kWp zacznie oddawać prąd do sieci w 2027 roku, stała stawka wyniesie 0,1293 euro za kWh. Od 10 do 30 kWp to 0,1215 euro.',
            ),
            (
              'Klimabonus albo stała stawka',
              'Jeśli dostajesz Klimabonus na nowe panele słoneczne, rezygnujesz ze stałej stawki za prąd oddany do sieci. Nadwyżkę możesz jednak sprzedać po cenie rynkowej.',
            ),
            (
              'Klimabonus od razu z faktury',
              'Od 1 stycznia 2027 Klimabonus na nowe panele słoneczne, z magazynem energii lub bez, można odjąć od razu z faktury. Firma musi przekazać ci całą kwotę jako rabat.',
            ),
            (
              'Magazyn energii: do 2\u00A0250 euro z Klimabonusu',
              'Na domowy magazyn energii do paneli słonecznych dostajesz Klimabonus. Musi mieć co najmniej 2 kWh; od 9 kWh dostajesz maksimum, 2\u00A0250 euro.',
            ),
            (
              'Pompa ciepła: wyższy Klimabonus do końca czerwca 2027',
              'Jeśli zamówisz pompę ciepła do istniejącego domu najpóźniej 30 czerwca 2027, Klimabonus jest wyższy. Faktura musi wtedy być wystawiona najpóźniej 31 grudnia 2028.',
            ),
            (
              'Twój inteligentny licznik mierzy co kwadrans',
              'Licznik Smarty firmy Creos zapisuje twoje zużycie prądu co kwadrans. Ma gniazdo na osobny wyświetlacz lub system inteligentnego domu.',
            ),
            (
              'Lipiec: sześć razy więcej słońca niż grudzień',
              'Według MeteoLux słońce świeci w lipcu średnio około sześć razy dłużej niż w grudniu. Twoje panele dają więc zimą dużo mniej prądu.',
            ),
            (
              'Słońce to największe źródło prądu',
              'W 2025 roku 34% prądu wytworzonego w Luksemburgu pochodziło ze słońca. Słońce po raz pierwszy wyprzedziło wiatr.',
            ),
            (
              'Starsza instalacja? Bezpłatnie na własne zużycie',
              'Czy twoja starsza instalacja oddaje cały prąd do sieci? Możesz bez dodatkowych kosztów przejść na zużywanie go samemu. Skontaktuj się w tej sprawie z operatorem sieci.',
            ),
            (
              'Suszarka: wybierz do prasowania',
              'Program do prasowania zużywa mniej energii niż do szafy. Jeszcze lepiej: susz pranie na dworze i najpierw dobrze je odwiruj.',
            ),
            (
              'Dopłata do prądu także w 2027',
              'Rząd uzgodnił, że w 2027 roku nadal będzie płacić 4 centy za kWh (z VAT) twojej ceny prądu. Dotyczy to gospodarstw, które zużywają mniej niż 25\u00A0000 kWh rocznie.',
            ),
            (
              'Opłaty dystrybucyjne: zwracaj uwagę na moc',
              'Od 1 stycznia 2025 r. każde gospodarstwo domowe ma moc referencyjną. Jeśli naraz zużywasz więcej prądu, ta dodatkowa część kosztuje więcej za kWh. Dla większości gospodarstw różnica jest na razie mała. Pomaga włączanie urządzeń jedno po drugim.',
            ),
          ],
        Country.gb => const [
            (
              'Własny prąd ze słońca jest wart więcej niż oddany do sieci',
              'Każda jednostka (kWh) zużyta samemu oszczędza około 33 pensów przy limicie cen na styczeń⁠–⁠marzec 2027 r. Większość taryf eksportowych płaci od 3 do 15 pensów za jednostkę.',
            ),
            (
              'Sprawdź, ile płaci twoja taryfa eksportowa',
              'Duzi sprzedawcy muszą płacić więcej niż 0 pensów za każdą oddaną jednostkę. Niektórzy płacą tylko około 3 pensów; taryfy dla własnych klientów płacą często od 12 do 15 pensów. Firma, której oddajesz prąd, nie musi być twoim sprzedawcą prądu.',
            ),
            (
              'Stary system Feed-in Tariff (FIT)? Liczy się każda zużyta jednostka',
              'Przy starym systemie Feed-in Tariff (FIT) bez licznika eksportu oddany prąd liczy się zwykle jako połowa tego, co produkują panele. Większe zużycie w domu nie obniża tej wypłaty.',
            ),
            (
              'Panele balkonowe są dozwolone od 27 sierpnia 2026',
              'W Anglii, Szkocji i Walii możesz używać jednego zatwierdzonego zestawu na wtyczkę do 800 W na dom. Kup kompletny zestaw. W Irlandii Północnej nie jest to jeszcze dozwolone.',
            ),
            (
              'Bez VAT na prąd do 31 marca 2027',
              'Od 1 października 2026 r. do 31 marca 2027 r. nie ma VAT na prąd w domu. Panele słoneczne i magazyny montowane przez instalatora też mają do tego czasu 0% VAT.',
            ),
            (
              'Irlandia Północna: zużycie na miejscu opłaca się najbardziej',
              'Power NI pobiera od lipca 2026 r. około 34 pensów za jednostkę z VAT. Za oddany prąd płaci 11,88 pensa za jednostkę od 1 października 2026 r. do 30 września 2027 r., raz w roku.',
            ),
            (
              'Auto elektryczne: ładowarka może ruszyć później',
              'Nowe domowe ładowarki domyślnie omijają najbardziej obciążone godziny w dni robocze. Możesz to zmienić. Mogą też ruszyć do pół godziny później niż ustawiono. Ładowanie może więc zacząć się po pokazanej godzinie.',
            ),
            (
              'Suszarkę włączaj tylko, gdy ktoś jest w domu',
              'Straż pożarna w Kornwalii radzi, by nigdy nie zostawiać pralki ani suszarki włączonej na noc lub bez nadzoru. Londyńska straż pożarna radzi czyścić filtr suszarki po każdym suszeniu.',
            ),
            (
              'Suszarka z pompą ciepła? Sprawdź akcję naprawczą',
              'Straż pożarna w Londynie prosi, by nie używać niektórych suszarek z pompą ciepła marek Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona i Montpellier. Sprawdź swoją i oddaj ją do poprawki.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: tanie godziny są zwykle w nocy',
              'Z Economy 7 masz co noc siedem tańszych godzin, zwykle od 00:00 do 07:00. Dokładne godziny zależą od sprzedawcy i licznika. Sprawdź rachunek.',
            ),
            (
              'Prąd jest najdroższy wczesnym wieczorem',
              'Na rynku hurtowym prąd jest zwykle najdroższy w wieczornym szczycie, a najtańszy w nocy. Ofgem podaje godziny od 16:00 do 19:00 jako wieczorny szczyt.',
            ),
            (
              'Zarabiaj, zużywając mniej prądu w godzinach szczytu',
              'W programie Demand Flexibility Service operatora systemu NESO sprzedawca może cię nagrodzić, gdy w godzinach szczytu zużywasz mniej prądu. Potrzebujesz inteligentnego licznika. Pominięcie nic nie kosztuje.',
            ),
            (
              'Jak czysty jest twój prąd? Sprawdź dni naprzód',
              'NESO przewiduje dla każdego regionu Wielkiej Brytanii, jak czysty jest prąd, ponad cztery dni naprzód, na stronie carbonintensity.org.uk. Włączaj urządzenia, gdy prąd jest najczystszy.',
            ),
            (
              'Opóźniony start: najwyżej dzień naprzód',
              'Zgodnie z prawem opóźnionego startu nowej pralki, pralko-suszarki lub zmywarki nie da się ustawić na więcej niż dzień naprzód. Ustaw go więc najwcześniej dzień przed słonecznymi godzinami.',
            ),
            (
              'Panele balkonowe w Anglii: nie na drewnie',
              'Bez pozwolenia na budowę balkonowego zestawu solarnego w Anglii nie wolno mocować do drewnianej ściany, balkonu, płotu ani bramy ani do drewnianej okładziny. Wybierz miejsce, które nie jest z drewna.',
            ),
            (
              'Bez podatku dochodowego od sprzedanego prądu z paneli',
              'Nie płacisz podatku dochodowego od prądu, który sprzedajesz z paneli przy swoim domu. Warunek: nie planujesz wytwarzać dużo więcej prądu, niż zużywa twój dom.',
            ),
            (
              'Szetlandy: maj jest bardziej słoneczny niż czerwiec',
              'W Lerwick na Szetlandach słońce świeci w maju średnio około 192 godzin, więcej niż w czerwcu (148 godzin). W grudniu to tylko około 21 godzin.',
            ),
            (
              'Irlandia Północna: Economy 7 przesuwa się ze zmianą czasu',
              'W Power NI siedem tanich godzin trwa od 01:00 do 08:00 w czasie zimowym i od 02:00 do 09:00 w czasie letnim. Przesuwają się przy zmianie czasu.',
            ),
            (
              'Irlandia Północna: maj to najbardziej słoneczny miesiąc',
              'W Irlandii Północnej słońce świeci najwięcej w maju, a najmniej w grudniu. Lipiec i sierpień mają często mniej słońca, niż się wydaje, bo jest więcej chmur i wiatru z zachodu.',
            ),
          ],
        Country.fr => const [
            (
              'Własny prąd ze słońca jest wart około 0,19 € za kWh',
              'Prąd z sieci kosztuje około 0,20 € za kWh (tarif Bleu Base od 1 sierpnia 2026 r.). Nowe instalacje (od 5 czerwca 2026 r.) dostają tylko 0,011 € za każdą kWh oddaną do sieci.',
            ),
            (
              'Koniec premii słonecznej dla nowych instalacji',
              'Od 5 czerwca 2026 r. nowe instalacje nie dostają już „prime à l’autoconsommation”, a zapłata za oddany prąd spadła do 0,011 € za kWh. Starsze umowy zachowują swoją stawkę przez 20 lat.',
            ),
            (
              'Tanie godziny przesuwają się na popołudnie',
              'Enedis przesuwa część „heures creuses” na popołudnie, zależnie od pory roku. Sprawdź rachunek: twoje godziny mogły się zmienić.',
            ),
            (
              'Zestaw balkonowy: najpierw zgłoś go do Enedis',
              'Zestaw plug-and-play trzeba zgłosić do Enedis za pomocą bezpłatnej umowy CACSI. Prąd oddany do sieci nie jest opłacany. Włączaj więc urządzenia, gdy zestaw produkuje prąd.',
            ),
            (
              'Tempo: zachowaj słońce na czerwone dni',
              'W opcji Tempo prąd w godzinach szczytu w 22 czerwone dni kosztuje ponad 0,70 € za kWh. W czerwony dzień włączaj urządzenia na prądzie ze słońca albo poczekaj na niebieski dzień.',
            ),
            (
              'Suszarkę włączaj tylko, gdy jesteś w domu',
              'Strażak radzi nie włączać suszarki, gdy wychodzisz lub śpisz. Czyść filtr po każdym użyciu. W każdym domu powinien być czujnik dymu.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Panele na dachu? Najpierw do gminy',
              'Na panele słoneczne na dachu najpierw składasz „déclaration préalable” w mairie. Gdy wniosek jest kompletny, gmina ma 1 miesiąc na odpowiedź. Brak odpowiedzi w terminie zwykle oznacza zgodę.',
            ),
            (
              '5,5% VAT na małe instalacje słoneczne',
              'Panele do 9 kW na budynku mieszkalnym mają 5,5% VAT zamiast 20%. Instalator musi mieć certyfikat, a prąd trzeba zużywać na miejscu. Domowy magazyn energii nie jest tym objęty.',
            ),
            (
              'Do 3 kWp: bez podatku od sprzedanego prądu',
              'Pieniądze za prąd z instalacji do 3 kWp są wolne od podatku dochodowego i składek społecznych. Dotyczy to sprzedaży całości lub tylko nadwyżki, jeśli instalacja nie służy działalności zawodowej.',
            ),
            (
              'Tempo: kolor jutra o 10:30',
              'RTE codziennie o 10:30 publikuje kolor Tempo na następny dzień. Wiesz więc na czas, czy pralkę lepiej włączyć dziś, czy jutro.',
            ),
            (
              '24 i 31 grudnia nigdy nie są czerwone',
              'Od 1 listopada 2026 r. 24 i 31 grudnia nie mogą już być czerwonymi dniami Tempo. Mogą być nadal niebieskie lub białe.',
            ),
            (
              'W nocy zawsze co najmniej 5 tanich godzin',
              'Nawet przy tanich godzinach po południu zostaje ci w nocy co najmniej 5 tanich godzin z rzędu, między 23:00 a 07:00.',
            ),
            (
              'Bojler z programatorem? Przestaw go ręcznie',
              'Bojler podłączony do licznika sam dostosuje się do nowych tanich godzin. Jeśli używasz ręcznego programatora, pamiętaj, by go zmienić, gdy zmienią się twoje godziny.',
            ),
            (
              'Taryfa regulowana zmienia się w lutym i sierpniu',
              'Tarif Bleu zmienia się dwa razy w roku, w lutym i w sierpniu. Sprawdź wtedy, czy przesuwanie zużycia nadal daje tyle samo oszczędności.',
            ),
            (
              'W południe prąd czasem kosztuje mniej niż nic',
              'W 2025 r. cena hurtowa była ujemna przez 513 godzin, głównie w południe od kwietnia do sierpnia. Przy stałej cenie nie widzisz tego na rachunku.',
            ),
            (
              'Południe ma prawie dwa razy więcej słońca',
              'Brest i Rouen mają około 1500 godzin słońca rocznie, Marsylia około 2800. Im dalej na południe mieszkasz, tym więcej prądu robią twoje panele.',
            ),
            (
              'EcoWatt: prognoza pogody dla prądu',
              'EcoWatt od RTE i ADEME pokazuje, jak obciążona jest sieć. Zielony: brak alertu. Pomarańczowy: sieć jest napięta. Czerwony: bardzo napięta i bez mniejszego zużycia będą przerwy w dostawie.',
            ),
            (
              'Domowy magazyn energii: we Francji rzadko się opłaca',
              'Według photovoltaique.info magazyn na własny prąd słoneczny rzadko się we Francji opłaca, bo dużo kosztuje. Lepiej włączaj urządzenia, gdy świeci słońce.',
            ),
          ],
        Country.dk => const [
            (
              'Zużycie własnego prądu ze słońca nadal opłaca się bardziej niż sprzedaż',
              'Nadwyżka jest opłacana według godzinowej ceny rynkowej, wiosną w południe często tylko około 20 øre za kWh. Zakup prądu kosztuje dużo więcej, bo dochodzą opłaty dystrybucyjne i VAT.',
            ),
            (
              'Zimą unikaj godzin 17:00⁠–⁠21:00',
              'Od 1 października do 31 marca większość operatorów sieci stosuje najwyższą taryfę od 17:00 do 21:00. W Radius zimą 2026\u2060–\u206027 to około 100 øre za kWh, wobec około 11 øre w nocy.',
            ),
            (
              'Podatek od prądu prawie zerowy w 2026 i 2027 r.',
              'Elafgift wynosi około 1 øre za kWh od 1 stycznia 2026 r. do 31 grudnia 2027 r. Wcześniej było to około 90 øre. Prąd jest tańszy, więc przesunięcie zużycia na słońce oszczędza trochę mniej.',
            ),
            (
              'Panele balkonowe: nie do zwykłego gniazdka',
              'W Danii panele słoneczne nie mogą być podłączane przez zwykłą wtyczkę i gniazdko. Panele balkonowe są dozwolone tylko wtedy, gdy uprawniony elektryk podłączy je jak zwykłą instalację.',
            ),
            (
              'Suszarka: czujnik dymu i czysty filtr',
              'Według Bolius działający czujnik dymu może uratować życie podczas pożaru: regularnie go sprawdzaj. Czyść filtr suszarki po każdym suszeniu.',
            ),
            (
              'Taryfa sieciowa zmienia się w ciągu dnia',
              'Według Forbrugerrådet Tænk taryfa sieciowa zmienia się w ciągu dnia, przy cenie stałej i zmiennej. Zimą zwykle jest najwyższa od 17:00 do 21:00. Przesuń, co możesz, na najtańsze godziny.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Nie wyłączaj zamrażarki w drogich godzinach',
              'Duńska agencja energii mówi: nie wyłączaj zamrażarki, żeby zaoszczędzić kilka koron. Jedzenie krócej zachowuje świeżość, a potem zamrażarka zużywa więcej prądu, by znów się schłodzić.',
            ),
            (
              'Długi program eko zużywa mniej',
              'Krótki program zmywarki często zużywa więcej energii niż długi program eko, mówi Sparenergi. Wybierz eko i pozwól mu spokojnie działać, gdy świeci słońce.',
            ),
            (
              'Opóźniony start prawie nic nie kosztuje',
              'Pralka czekająca na godzinę startu zużywa tylko kilka watów, mówi Sparenergi. Późniejszy start opłaca się nawet przy stałej cenie za kWh: przesył prądu jest w nocy tańszy.',
            ),
            (
              'Najwięcej słońca nad Kattegatem i na Bornholmie',
              'W Danii słońce świeci średnio około 1669 godzin rocznie (1991–2020). Najwięcej słońca ma region Kattegatu i Bornholm, najmniej środkowa Jutlandia.',
            ),
            (
              'W czerwcu pięć razy więcej słońca niż w grudniu',
              'Zwykle słońce świeci w czerwcu około 227 godzin, a w grudniu tylko około 43 godzin (DMI, 1991–2020). Zimą panele dają więc dużo mniej prądu.',
            ),
            (
              'Panele działają też bez widocznego słońca',
              'Dania nie jest krajem z największą liczbą godzin słońca. Mimo to energia słoneczna działa tam dobrze, mówi Energistyrelsen: słońce nie musi być widoczne, żeby panele dawały prąd.',
            ),
            (
              'Pierwsza na świecie morska farma wiatrowa',
              'Pierwsza na świecie morska farma wiatrowa jest duńska: Vindeby przy Lolland, z 1991 r. Dziś ponad 40% duńskiego prądu pochodzi z wiatraków.',
            ),
            (
              'Około 175\u00A0tys. instalacji słonecznych',
              'Na dzień 30 września 2026 r. w Danii do sieci podłączonych było 175\u00A0455 instalacji słonecznych, razem około 5468\u00A0MW.',
            ),
            (
              'Co czwarte auto jest elektryczne',
              'Pod koniec października 2026 r. w Danii jeździło 741\u00A0200 aut elektrycznych: 24,9% wszystkich samochodów osobowych. Prawie 9 na 10 należy do gospodarstw domowych.',
            ),
            (
              'Auto z gniazdka: najwyżej 6\u00A0A',
              'Zwykłe duńskie gniazdko wytrzymuje długo tylko 6\u00A0A, mówi Sikkerhedsstyrelsen. Lepiej: obwód ładowania z własnym wyłącznikiem różnicowoprądowym, wykonany przez uprawnionego elektryka (Bolius).',
            ),
            (
              'Ulga za montaż paneli lub pompy ciepła',
              'Robocizna przy panelach słonecznych (także z magazynem energii) lub pompie ciepła liczy się do håndværkerfradrag: do 9200\u00A0kr. na osobę w 2027 r. (9000\u00A0kr. w 2026 r.). Materiały się nie liczą; nie płać gotówką.',
            ),
            (
              'Sprzedaż prądu ze słońca: bez podatku do 7000\u00A0kr.',
              'Prąd zużyty na własne potrzeby jest wolny od podatku. Jeśli sprzedasz go za ponad 7000\u00A0kr. rocznie, zwykle 60% nadwyżki liczy się jako dochód (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Zużycie własnego prądu ze słońca często opłaca się najbardziej',
              'Sprawdź, ile dostajesz za prąd oddany do sieci i ile płacisz za prąd z sieci. Zakup kosztuje więcej? To zużywaj własny prąd, gdy świeci słońce.',
            ),
            (
              'Zasady różnią się w zależności od kraju',
              'System opustów, zapłata za oddany prąd, panele balkonowe i opłaty dystrybucyjne różnią się w zależności od kraju, a czasem regionu. Zapytaj operatora sieci lub sprzedawcę energii, co dotyczy ciebie.',
            ),
            (
              'Panele balkonowe: najpierw sprawdź zasady',
              'W niektórych krajach można podłączyć małe panele do gniazdka. W innych może je podłączyć tylko elektryk.',
            ),
            (
              'Suszarka: tylko gdy jesteś w domu',
              'Włączaj suszarkę tylko, gdy jesteś w domu i nie śpisz. Czyść filtr po każdym użyciu. Zadbaj o działający czujnik dymu.',
            ),
            (
              'Prognoza może być tu mniej dokładna',
              'Tutaj prognoza pochodzi z modelu pogody, a nie z pomiarów w pobliżu. Chmura może nadejść wcześniej lub później, niż pokazuje model. Patrz też na niebo.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Półkula południowa: lato w okolicach grudnia',
              'Mieszkasz na południe od równika? Tam lato przypada w okolicach grudnia, a zima w okolicach czerwca. Najbardziej słoneczne miesiące są tam około Nowego Roku.',
            ),
            (
              'W styczniu Ziemia jest najbliżej słońca',
              'Mimo to na północy jest wtedy zima. Pory roku wynikają z nachylenia Ziemi, a nie z odległości od słońca.',
            ),
            (
              'Południe słoneczne przesuwa się w ciągu roku',
              'Chwila, gdy słońce jest najwyżej, to południe słoneczne. Przesuwa się ono w ciągu roku, więc nie wypada codziennie o tej samej godzinie zegarowej.',
            ),
            (
              'Panele słoneczne lubią chłód',
              'Ogniwa słoneczne zwykle działają najlepiej w niskich temperaturach. Słoneczny, chłodny dzień jest więc dobry dla twoich paneli.',
            ),
            (
              'Pranie: większość energii grzeje wodę',
              'Około 90% energii pralki idzie na podgrzewanie wody. Pranie w niższej temperaturze zużywa dużo mniej prądu.',
            ),
            (
              'Zmywarka: pełna i bez płukania',
              'Zmywarka zużywa mniej więcej tyle samo prądu i wody, czy jest w połowie pełna, czy pełna. Płukanie naczyń wcześniej dodaje wody i energii: wystarczy zgarnąć resztki.',
            ),
            (
              'Suszarka z pompą ciepła: dużo mniej prądu',
              'Suszarka z pompą ciepła zużywa około 70% mniej energii niż zwykła suszarka.',
            ),
            (
              'Pierwsze praktyczne ogniwo słoneczne jest z 1954 roku',
              'Badacze z Bell Telephone w USA zbudowali w 1954 roku pierwsze ogniwo słoneczne, które naprawdę się nadawało do użytku. Twoje panele z niego wyrosły.',
            ),
            (
              'W 2025 roku słońce wyprzedziło wiatr',
              'W 2025 roku panele słoneczne po raz pierwszy wyprodukowały na świecie więcej prądu niż wiatraki: 2778 TWh, o 30% więcej niż w 2024 roku.',
            ),
            (
              'Prawie wszędzie od 3 do 5 kWh dziennie',
              '93% ludzi mieszka w kraju, gdzie 1 kWp paneli daje średnio od 3 do 5 kWh dziennie. W słonecznych krajach uzysk często mało się zmienia w ciągu roku.',
            ),
            (
              'Hiszpania: cały weekend to tania strefa',
              'W hiszpańskiej taryfie 2.0TD sobota, niedziela i święta państwowe o stałej dacie to przez cały dzień tania strefa. W dni robocze prąd jest najdroższy od 10:00 do 14:00 i od 18:00 do 22:00 (Ceuta i Melilla: godzinę później).',
            ),
            (
              'Ontario: bardzo tani prąd w nocy',
              'W taryfie Ultra-Low Overnight w Ontario (Kanada) prąd kosztuje 3,7 centa za kWh każdej nocy od 23:00 do 07:00. W dni robocze od 16:00 do 21:00 kosztuje 37,7 centa. Ceny w centach kanadyjskich, ustalone przez OEB od 1 listopada 2026.',
            ),
            (
              'USA: koniec ulgi podatkowej na panele',
              'W USA federalna ulga podatkowa w wysokości 30% nie obejmuje paneli słonecznych ani domowych magazynów energii uruchomionych po 31 grudnia 2025 roku.',
            ),
            (
              'Całkowite zaćmienie słońca 2 sierpnia 2027',
              '2 sierpnia 2027 roku słońce będzie całkiem zakryte nawet przez 6 minut i 23 sekundy, m.in. w Maroku, Hiszpanii, Egipcie i Arabii Saudyjskiej. Twoje panele dadzą wtedy przez chwilę dużo mniej prądu.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'Powiadomienie nie przychodzi?';
  @override
  String get hulpIntro =>
      'Android ogranicza aplikacje, których dawno nie otwierano. '
      'Dzięki temu powiadomienia będą przychodzić:';
  @override
  String get hulpAlleTelefoons => 'Wszystkie telefony';
  @override
  List<String> get hulpAlleStappen => const [
        'Otwieraj od czasu do czasu SunMoment – wtedy Android uznaje aplikację za „aktywną”.',
        'Ustawienia → Aplikacje → SunMoment → Bateria → wybierz „Bez ograniczeń” lub wyłącz „Wstrzymuj aktywność w aplikacji, jeśli jest nieużywana”.',
        'Sprawdź, czy powiadomienia są włączone: Ustawienia → Aplikacje → SunMoment → Powiadomienia.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Ustawienia → Bateria → Limity użycia w tle → usuń SunMoment z „Uśpione aplikacje” i „Aplikacje w głębokim uśpieniu”.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Ustawienia → Aplikacje → SunMoment → Oszczędzanie baterii → „Bez ograniczeń”.',
        'Włącz „Autostart” dla SunMoment.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Ustawienia → Bateria → Zaawansowane → wyłącz optymalizację dla SunMoment.',
        'Włącz „Autostart” dla SunMoment.',
      ];
  @override
  String get hulpSlot =>
      'Nadal brak powiadomienia? Otwórz aplikację: zawsze zobaczysz najnowszy plan.';
  @override
  String get grpPlaats => 'Miejscowość';
  @override
  String get grpDak => "Panele i magazyn energii";
  @override
  String get grpApparaten => 'Urządzenia';
  @override
  String get grpHulp => 'Pomoc i informacje';
  @override
  String get gekochtKort => 'Kupione';
  @override
  String get gratisHierKort => 'Bezpłatnie na tym telefonie';
  @override
  String get gratisHier =>
      'Google Play nie może sprzedać tej aplikacji na twoim telefonie, więc tutaj wszystko jest bezpłatne.';
  @override
  String get geenApparatenKort => 'Jeszcze brak urządzeń';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Wyłączone'
          : [
              if (ochtend != null) 'rano $ochtend',
              if (avond != null) 'wieczorem $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'teraz';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'słonecznie',
        DayVerdict.wisselend => 'częściowo słonecznie',
        DayVerdict.weinigZon => 'mało słońca',
      };
  @override
  String get programmaDuurVraag =>
      'Ile trwa program, który zwykle wybierasz? (widać na wyświetlaczu)';
  @override
  String get programmaDuurEco =>
      'Program eco trwa często od 3 do 4\u00A0godzin.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Dziś' : 'Jutro'} nie ma już słonecznej pory dla: $names.';
  @override
  String get timerStapVraag =>
      "Jaki krok ma twój timer?";
  @override
  String timerStapHint(String uur) =>
      "Najpierw co pół godziny, a potem co godzinę? Wybierz „$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Powyżej $grens timer w tym urządzeniu ma krok jednej godziny. Przy krokach wybierz „$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "Krok timera w tym urządzeniu: $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Maksimum zależy od modelu.";
  @override
  String get timerLetOpKop =>
      "Urządzenie robi coś innego?";
  @override
  String get timerLetOpStart =>
      "Nie odlicza czasu? Sprawdź, czy drzwiczki są dobrze zamknięte i czy naciśnięto start.";
  @override
  String get timerLetOpMeteen =>
      "Zaczyna od razu? Wybrany czas jest krótszy niż program. Wybierz dłuższy.";
  @override
  String get timerLetOpUit =>
      "Urządzenie zostało wyłączone albo zabrakło prądu? Ustawienie timera często wtedy znika. Ustaw go ponownie.";
  @override
  String get timerLetOpSlot =>
      "Przyciski nie działają? Może jest włączona blokada przed dziećmi. Często wyłącza się ją, przytrzymując przez kilka sekund przycisk z kłódką.";
  @override
  String get timerLetOpWasmiddel =>
      "Pranie ma długo czekać? Lepszy będzie proszek niż płyn do prania.";
  @override
  String get accuVeilig =>
      "Ładuj baterię roweru, hulajnogi lub skutera tylko wtedy, gdy jesteś w domu i nie śpisz. Gdy jest pełna, wyjmij wtyczkę.";
  @override
  String get voorbeeldAirco =>
      "Klimatyzator mobilny";
  @override
  String get voorbeeldBroodbakmachine =>
      "Wypiekacz do chleba";
  @override
  String get voorbeeldStep =>
      "E-hulajnoga";
  @override
  String get voorbeeldScooter =>
      "Skuter elektryczny";
  @override
  String get voorbeeldSlowcooker =>
      "Wolnowar";
  @override
  String get voorbeeldWasDroog =>
      "Pralko-suszarka";
  @override
  String get timerMerkStopUit =>
      "Chcesz anulować? Wyłącz urządzenie.";
  @override
  String get timerMerkStopNul =>
      "Chcesz anulować? Naciskaj przycisk timera, aż czas zniknie.";
  @override
  String get timerMerkStopPauze =>
      "Chcesz anulować? Najpierw naciśnij start/pauza, a potem ustaw czas na zero.";
  @override
  String get timerMerkStopStart =>
      "Chcesz anulować? Przytrzymaj przycisk start przez kilka sekund.";
  @override
  String get timerMerkStopTimer =>
      "Chcesz anulować? Przytrzymaj przycisk timera przez kilka sekund.";
  @override
  String get timerMerkStopProgramma =>
      "Chcesz anulować? Wybierz inny program.";
  @override
  String get timerMerkStopMeteen =>
      "Jeśli potem jeszcze raz naciśniesz przycisk timera, program zacznie się od razu.";
  @override
  String get timerMerkStroomWeg =>
      "Zabrakło prądu albo wtyczka była wyjęta? Ustawienie timera zniknęło. Ustaw go ponownie.";
  @override
  String get timerMerkStroomKlok =>
      "Zabrakło prądu? Ustaw ponownie zegar i timer.";
  @override
  String get timerMerkStroomBlijft =>
      "Zegar działa dalej, gdy zabraknie prądu.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Nie umieszczaj programatora czasowego ani innego wyłącznika między gniazdkiem a tym urządzeniem. Instrukcja tego zabrania.";
  @override
  String get timerMerkTeKort =>
      "Czas jest krótszy niż program? Wtedy urządzenie zaczyna od razu.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: przy kroku timera $stap nie mieści się w słonecznych godzinach. Możesz włączyć ręcznie o $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Wybierasz na zegarze tylko godzinę początku. Przepisz ją z aplikacji.";
  @override
  String get timerMerkVensterUren =>
      "Wybierasz na zegarze godzinę początku, a potem liczbę godzin. Policz godziny od początku do końca w aplikacji.";
  @override
  String get timerMerkStopKnop =>
      "Chcesz anulować? Naciśnij przycisk timera jeszcze raz.";
  @override
  String get timerMerkSlotOpen =>
      "Ładowarka jest zablokowana? Wtedy ładowanie się nie zacznie. Najpierw ją odblokuj.";
  @override
  String get timerMerkLaadklep =>
      "Podłącz kabel i zamknij auto. Potem w ciągu minuty naciśnij przycisk w klapce ładowania. Dopiero wtedy auto czeka.";
  @override
  String get timerMerkVenster =>
      "Wybierasz na zegarze godzinę początku i końca. Przepisz je z aplikacji.";
  @override
  String get timerLetOpSchakelklok =>
      "Nie podłączaj pralki, suszarki ani zmywarki do programatora czasowego lub inteligentnego gniazdka. Wielu producentów tego zabrania. Używaj timera w samym urządzeniu.";
  @override
  String timerMerkFout(String modellen) =>
      "Masz model $modellen, wyprodukowany od sierpnia do listopada 2024? Z powodu usterki może zacząć od razu. Producent naprawia to bezpłatnie.";
  @override
  String get timerMerkStap10 =>
      "Timer w tym urządzeniu ustawia się w krokach po dziesięć minut.";
  @override
  String get timerMerkEenSchema =>
      "Ładowarka też ma harmonogram? Włącz tylko jeden, inaczej auto może się nie naładować.";
  @override
  String get apparaatRijstkoker =>
      "Garnek do ryżu";
  @override
  String get apparaatAirco =>
      "Klimatyzator";
  @override
  String get timerMerkAlle =>
      "Wszystko";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0godz.';
    return h == 0 ? '½\u00A0godz.' : '$h½\u00A0godz.';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Okres próbny: jeszcze $days ${_plural(days, one: 'dzień', few: 'dni', many: 'dni')}'
      : 'Twój bezpłatny okres próbny zaraz się kończy';
  @override
  String get ongedaanMaken => 'Cofnij';
  @override
  String get apparatenKiezen => 'Wybierz urządzenia';
  @override
  String get kiesMinstensEen => 'Wybierz co najmniej jedno urządzenie.';
  @override
  String get apparaatWeg => 'Urządzenie usunięte.';
  @override
  String get naamNodig => 'Najpierw wpisz nazwę';
  @override
  String get prijzenWissen => 'Wyczyść ceny';
  @override
  String get ogBatterijPerDag => 'Akumulator dzień po dniu';
  @override
  String get nachtMagWel => 'W nocy może być';
  @override
  String get faqNietGevonden => 'Nie znaleziono pytania.';
  @override
  String get faqZoeken => 'Szukaj w pytaniach';
  @override
  String get accuInvullen => 'Wpisz domowy magazyn energii';
  @override
  String get feedbackEerstBericht => 'Najpierw napisz wiadomość';
  @override
  String get widgetHandmatig =>
      'Nie działa? Przytrzymaj palec na ekranie głównym i wybierz Widżety → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Nie wcześniej niż o $tijd: wieczorne powiadomienie dotyczy jutra.';
  @override
  String get huisNietBijgewerkt =>
      'Jeszcze nie zaktualizowano. Spróbuj ponownie później.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Brak połączenia z internetem. Gospodarstwo domowe zostanie zaktualizowane, gdy tylko znów będzie połączenie.';
  @override
  String get aiSyncHalf =>
      'To, co zrobili pozostali domownicy, już dotarło. To, co zrobił ten telefon, zostanie wysłane następnym razem.';
  @override
  String get aiWachttijdVoorbij =>
      'Czas oczekiwania minął. Spróbuj ponownie teraz.';
  @override
  String get aiNieuweCodeLater =>
      'Pozostałe telefony dowiedzą się o tym, gdy tylko znów będzie połączenie.';
  @override
  String get huisNuBijwerken => 'Zaktualizuj teraz';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatyczna kopia zapasowa';
  @override
  String get backupUitleg =>
      'Aplikacja sama zapisuje kopię twoich danych w folderze, który wybierzesz, na przykład Dokumenty albo karta SD. Dzieje się to, gdy otwierasz aplikację: raz w tygodniu, a po zmianie najwyżej raz dziennie. Zostają 2 najnowsze kopie. Zanim otworzysz plik, aplikacja zapisuje tam też kopię. Zostaje, dopóki samodzielnie jej nie usuniesz. Nie potrzebujesz konta, a aplikacja nic nam nie wysyła. Folder jest tylko na tym telefonie? Wtedy kopia przepadnie, jeśli telefon zginie lub się zepsuje. Dlatego lepiej wybierz kartę SD albo od czasu do czasu przenoś pliki także gdzie indziej.';
  @override
  String backupMap(String map) => 'Folder: $map';
  @override
  String backupLaatste(String datum) => 'Ostatnia kopia: $datum';
  @override
  String get backupNogGeen =>
      'Jeszcze nie ma kopii.';
  @override
  String get backupNu =>
      'Zrób kopię teraz';
  @override
  String get backupAndereMap =>
      'Wybierz inny folder';
  @override
  String get backupGeenToegang =>
      'Aplikacja nie ma już dostępu do folderu. Wybierz folder jeszcze raz.';
  @override
  String get backupMislukt =>
      'Ostatnia kopia się nie udała. Aplikacja spróbuje później.';
  @override
  String get backupNietNodig =>
      "Teraz nie zrobiono nowej kopii zapasowej. Ostatnia kopia nadal jest w twoim folderze.";
  @override
  String get backupNuNiet =>
      "Teraz nie utworzono kopii zapasowej. Spróbuj ponownie później.";
  @override
  String get backupTerugzetten =>
      'Przywrócić? Dotknij „$verhuisOpenen” i wybierz najnowszy plik w tym folderze.';
  @override
  String get backupIphone =>
      'Na iPhonie lub iPadzie twoje dane są w kopii zapasowej samego urządzenia (iCloud lub komputer), jeśli ją masz włączoną.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Dziś jednak ktoś jest w domu"
      : "Jutro jednak ktoś jest w domu";
  @override
  String nogEenWas(String van, String tot) =>
      "Masz jeszcze jedno pranie? Włącz je między $van a $tot, a też będzie działać głównie na prądzie ze słońca.";
  @override
  String nogTeKomen(String kwh) => "Jeszcze dziś: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Też dobrze: włącz o $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Lepsze tłumaczenie? Daj nam znać';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "kWh, którą zużywasz na miejscu, jest warta około $bedrag więcej niż kWh, którą oddajesz do sieci.";
  @override
  String get regelWaardeSchatting =>
      "To ostrożny szacunek. Obliczyliśmy go sami na podstawie źródła poniżej.";
  @override
  String regelTotEnMet(String datum) =>
      "Obowiązuje do $datum włącznie";
  @override
  String get regelAlleenOnderzoek =>
      "Nie znaleziono oficjalnego źródła. To wynik naszego własnego sprawdzenia.";
  @override
  String get regelSalderenUitleg =>
      "Możesz odjąć prąd oddany do sieci od prądu pobranego z sieci.";
  @override
  String get regelIedereenSaldeert =>
      "Tutaj wszyscy z panelami słonecznymi mają system opustów (net-metering).";
  @override
  String get regelPiekKwartier =>
      "Część opłaty sieciowej zależy od kwadransa, w którym twoje zużycie w miesiącu było najwyższe. Wiele dużych urządzeń naraz ją podnosi.";
  @override
  String get regelPiekVermogen =>
      "Zużywasz naraz więcej prądu niż twoja moc referencyjna? Wtedy ta dodatkowa część kosztuje więcej za kWh. Dla większości gospodarstw domowych na razie niewiele to zmienia.";
  @override
  String regelStekkerTot(int watts) =>
      "Zestaw paneli balkonowych może oddawać łącznie najwyżej $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Tylko dla osób, które nadal mają stary system: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Koniec systemu opustów";
  @override
  String get regelFeitSalderen =>
      "Systemu opustów (net-metering) już nie ma. Płacisz podatek energetyczny i VAT od całego prądu pobranego z sieci. Prąd oddany do sieci już go nie zmniejsza.";
  @override
  String get regelFeitMinimumTitel =>
      "Minimalna zapłata za oddany prąd";
  @override
  String get regelFeitMinimum =>
      "Masz jednego sprzedawcę do zakupu i oddawania prądu oraz zwykłe przyłącze domowe? Wtedy za oddany prąd dostajesz co najmniej połowę uzgodnionej ceny prądu (bez podatku energetycznego i VAT). Ta zasada obowiązuje w latach 2027, 2028 i 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Opłaty za oddawanie prądu";
  @override
  String get regelFeitKosten =>
      "Czy twój sprzedawca pobiera opłaty za prąd, który oddajesz do sieci? Od 2027 roku te opłaty są na rachunku podane za kWh. W umowie jest napisane, jak sprzedawca je liczy.";
  @override
  String get regelFeitBatterijTitel =>
      "Podwójny podatek energetyczny przy magazynie energii";
  @override
  String get regelFeitBatterij =>
      "Masz domowy magazyn energii? Od 2027 roku twój sprzedawca może sprawić, że nie zapłacisz dwa razy podatku energetycznego od prądu, który magazynujesz i potem oddajesz do sieci. Nie musi tego robić. Zapytaj swojego sprzedawcę.";
  @override
  String get regelFeitTijdTitel =>
      "Taryfa z cenami zależnymi od godziny";
  @override
  String get regelFeitTijd =>
      "Duzi sprzedawcy muszą zaproponować taryfę, w której cena zmienia się z porą dnia, jeśli masz inteligentny licznik. Zapytaj o nią swojego sprzedawcę.";
  @override
  String get regelFeitOverschotTitel =>
      "Nadwyżka rozliczana co miesiąc";
  @override
  String get regelFeitOverschot =>
      "Przy uproszczonej kompensacji energia oddana do sieci jest rozliczana co miesiąc i nigdy nie jest warta więcej niż energia pobrana z sieci w tym miesiącu. Reszta przepada.";
  @override
  String get regelFeitNegatiefTitel =>
      "Brak wynagrodzenia przy ujemnych cenach";
  @override
  String get regelFeitNegatief =>
      "Nowsze panele słoneczne mogą nie dostawać wynagrodzenia za energię oddaną do sieci, dopóki cena giełdowa jest ujemna. W tym czasie zużywaj własną energię słoneczną, na przykład do pralki.";
  @override
  String get regelFeitExportgrensTitel =>
      "Najwyżej 60% do sieci";
  @override
  String get regelFeitExportgrens =>
      "Dopóki nie ma inteligentnego licznika, oddawanie prądu z paneli sprzed 2027 roku z taryfą za oddawaną energię bywa ograniczone do 60% ich mocy. Reszta przepada: w słoneczne południa zużyj ją na miejscu, na przykład na samochód, bojler lub domowy magazyn energii.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panele od 2027 roku: do sieci najwyżej 50%";
  @override
  String get regelFeitExportHelft =>
      "Oddawanie prądu z paneli uruchomionych w 2027 roku lub później bywa ograniczone do 50% ich mocy, dopóki nie ma inteligentnego licznika z modułem sterującym. Od 20\u00A0kWp limit może zostać także później. Do 2\u00A0kWp ten limit nie obowiązuje. Resztę zużyj na miejscu w słoneczne południa.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Opłata sieciowa zależna od godziny";
  @override
  String get regelFeitNettariefTijd =>
      "Z pompą ciepła, ładowarką lub domowym magazynem energii, którymi operator sieci może sterować (§ 14a), i inteligentnym licznikiem możesz wybrać opłatę sieciową zmienną w ciągu dnia. Operator sieci ustala godziny co roku.";
  @override
  String get regelFeitExportVastTitel =>
      "Przez dziewięć lat trochę więcej za oddaną energię";
  @override
  String get regelFeitExportVast =>
      "Klienci PG&E i SCE, którzy zgłoszą przyłączenie nowych paneli przed końcem 2027 roku, przez dziewięć lat dostają nieco wyższe kredyty za energię oddaną do sieci.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problem ze sprzedawcą prądu?";
  @override
  String regelFeitHulp(String naam) =>
      "Najpierw złóż reklamację w firmie. Nie ma rozwiązania? $naam pomoże ci za darmo.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Dopłata do magazynu energii maleje";
  @override
  String get regelFeitAccusubsidie =>
      "Państwowa dopłata do domowego magazynu energii maleje stopniowo. Liczy się dzień montażu, a nie dzień zamówienia.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Bez podatku od oddanego prądu";
  @override
  String get regelFeitBelastingvrij =>
      "Nie płacisz podatku dochodowego od tego, co dostajesz za prąd oddany z domu do sieci, do rocznego limitu.";
  @override
  String get regelFeitKortingWegTitel =>
      "Koniec ulgi podatkowej za oddany prąd";
  @override
  String get regelFeitKortingWeg =>
      "Za prąd oddawany od 2026 roku nie ma już ulgi podatkowej. Dlatego samodzielne zużywanie prądu ze słońca opłaca się bardziej niż wcześniej.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Stała cena kończy się po 10 latach";
  @override
  String get regelFeitTienJaarPrijs =>
      "Przez 10 lat dostajesz stałą cenę za swój prąd ze słońca. Potem wybierz nowego odbiorcę albo zużywaj więcej prądu w domu. Bez nowej umowy nic za niego nie dostaniesz.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Stare zasady trwają 10 lat";
  @override
  String get regelFeitTienJaarOud =>
      "Masz jeszcze stare zasady, w których oddany prąd odejmuje się od zużycia? Kończą się 10 lat po uruchomieniu paneli. Sprawdź tę datę. Potem lepiej zużywać prąd ze słońca w domu.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Dopłata do paneli na dom";
  @override
  String get regelFeitSubsidiePanelen =>
      "Możesz dostać państwową dopłatę do paneli słonecznych na swoim domu. Złóż wniosek na oficjalnej stronie PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Teraz bez VAT na panele i magazyny energii";
  @override
  String get regelFeitGeenBtw =>
      "Montujesz panele słoneczne lub domowy magazyn energii? Teraz nie płacisz VAT. Potem będzie to 5%. Jeśli kupujesz je bez montażu, płacisz VAT.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Dodatek za prąd oddany w godzinach szczytu";
  @override
  String get regelFeitPiekVergoeding =>
      "Operatorzy sieci muszą płacić za prąd, który domy oddają w godzinach szczytu. Zapytaj sprzedawcę, które to godziny i ile dostaniesz.";
  @override
  String get regelFeitUurprijsTitel =>
      "Wybór cen godzinowych";
  @override
  String get regelFeitUurprijs =>
      "Czy za oddany prąd nadal dostajesz cenę miesięczną? Możesz poprosić sprzedawcę o ceny godzinowe. Wtedy można ci wypłacić większą część niewykorzystanych środków. Powrotu do ceny miesięcznej nie ma.";
  @override
  String get regelFeitAftrekTitel =>
      "Ulga podatkowa na panele z 2026 roku";
  @override
  String get regelFeitAftrek =>
      "Czy w 2026 roku zamontowano u ciebie panele i za nie zapłacono? Część możesz odliczyć od podatku dochodowego. Wpisz to w zeznaniu za 2026 rok i zachowaj faktury.";
  @override
  String get regelFeitDelenTitel =>
      "Dzielenie się prądem ze słońca";
  @override
  String get regelFeitDelen =>
      "Prądem ze słońca, którego nie zużywasz, możesz przez sieć dzielić się z innymi adresami, na przykład z rodziną lub sąsiadami. Najpierw trzeba to zgłosić. Zasady znajdziesz w źródle.";
  @override
  String get regelFeitVerlooptTitel =>
      "Twoje środki tracą ważność";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Środki za oddany prąd są ważne $maanden mies. Potem nie obniżają już rachunku. Wykorzystaj je na czas.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Użyj środków dla innego domu";
  @override
  String get regelFeitAnderHuis =>
      "Zostały ci środki za oddany prąd? Możesz ich użyć także dla innego domu na twoje nazwisko, u tego samego operatora lub sprzedawcy. Zapytaj o to.";
  @override
  String get regelFeitPerMaandTitel =>
      "Rozliczenie co miesiąc";
  @override
  String get regelFeitPerMaand =>
      "Oddany prąd rozlicza się tylko z prądem pobranym z sieci w tym samym miesiącu. W słoneczne miesiące zużywaj więc jak najwięcej w domu.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Zgłoś swoje panele";
  @override
  String get regelFeitAanmelden =>
      "Panele podłączone do sieci trzeba zgłosić w Eskom lub w swojej gminie. Masz prąd bezpośrednio od Eskom? Wtedy zgłoszenie instalacji do 50 kVA jest na razie bezpłatne.";
  @override
  String get regelFeitContractTitel =>
      "Chcesz pieniędzy za prąd? Podpisz umowę";
  @override
  String get regelFeitContract =>
      "Pieniądze za oddany prąd dostajesz tylko wtedy, gdy masz umowę z odbiorcą. Bez umowy twój prąd trafia do sieci za darmo.";
  @override
  String get regelFeitHelftTitel =>
      "Sprzedaj do połowy";
  @override
  String get regelFeitHelft =>
      "Zwykle możesz sprzedać do sieci do połowy prądu ze swojego dachu. Jako gospodarstwo domowe nie musisz w tym celu rejestrować firmy.";
  @override
  String get regelFeitKortingOverTitel =>
      "Została ulga z poprzednich lat?";
  @override
  String get regelFeitKortingOver =>
      "Na panele zamontowane po 2025 roku nie ma już federalnej ulgi podatkowej. Została ci część wcześniejszej ulgi? Możesz ją przenieść do następnego zeznania.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Stare zasady kończą się w ustalonym dniu";
  @override
  String get regelFeitOudeDatum =>
      "Masz jeszcze stare zasady, w których oddany prąd odejmuje się od zużycia? Kończą się dla wszystkich w dniu, który tu widać. Potem lepiej zużywać prąd ze słońca w domu.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nowe panele słoneczne? Zgłoś je";
  @override
  String regelFeitMeldNa(String naam) =>
      "Zgłoś nowe panele słoneczne: $naam. Jeśli zrobisz to w ciągu czterech tygodni od uruchomienia, zdążysz na czas.";
  @override
  String get regelNetbeheerderDno =>
      "u regionalnego operatora sieci (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Najpierw zgłoś, potem włącz";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Zgłoś panele słoneczne, zanim zaczną wytwarzać prąd: $naam. Często robi to firma instalacyjna. Zapytaj o to.";
  @override
  String get regelFeitNulBtwTitel =>
      "Bez VAT na panele słoneczne w domu";
  @override
  String get regelFeitNulBtw =>
      "Montujesz panele słoneczne na swoim domu? Nie płacisz VAT za panele i montaż.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Mała instalacja? Bez podatku dochodowego";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Sprzedajesz prąd z paneli słonecznych na własnym domu? Przy małej instalacji nie płacisz od tego podatku dochodowego. W źródle sprawdzisz, do jakiej wielkości to działa.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Wynagrodzenie trwa 20 lat";
  @override
  String get regelFeitTwintigJaar =>
      "Ustawowe wynagrodzenie za oddany prąd trwa 20 lat. Sprawdź, kiedy kończy się twoje. Wtedy na czas wybierzesz coś nowego.";
  @override
  String get regelFeitUurMarktTitel =>
      "Wynagrodzenie zależy od ceny w danej chwili";
  @override
  String get regelFeitUurMarkt =>
      "Nie masz innej umowy z operatorem sieci? Wtedy wynagrodzenie za oddany prąd zależy od ceny rynkowej w danej chwili. W słonecznych godzinach może być niska. Małe instalacje zachowują wynagrodzenie minimalne.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Zdalne ograniczanie paneli w sytuacji awaryjnej";
  @override
  String get regelFeitOpAfstand =>
      "Nowe panele słoneczne muszą dać się zdalnie ograniczyć lub wyłączyć. Dzieje się to tylko w sytuacji awaryjnej w sieci, w ostateczności. Czasem dotyczy to dopiero instalacji od pewnej wielkości.";
  @override
  String get regelFeitStopcontactTitel =>
      "Prąd ze słońca, gdy nie ma prądu";
  @override
  String get regelFeitStopcontact =>
      "Nie ma prądu? Wiele instalacji słonecznych ma tryb awaryjny z własnym gniazdkiem. Sprawdź już teraz, gdzie jest to gniazdko i jak włączyć tryb awaryjny.";
  @override
  String get regelFeitSteunTitel =>
      "Wsparcie na panele słoneczne w domu";
  @override
  String regelFeitSteun(String naam) =>
      "Jest wsparcie na panele słoneczne na twoim domu: $naam. Sprawdź w źródle, czy możesz je dostać. Zrób to, zanim coś zamówisz.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Prosty widok';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Pokazuje tylko to, co masz teraz zrobić, dużymi literami.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Większy kontrast';
  @override
  String get meerContrastUitleg =>
      'Ciemniejszy tekst i wyraźniejsze krawędzie, nawet jeśli telefon o to nie prosi.';
  @override
  String get planAlleTijden =>
      'Wszystkie godziny i odhaczanie';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Godzina startu, przycisk i dlaczego', few: '$n urządzenia · godziny startu, przyciski i dlaczego', many: '$n urządzeń · godziny startu, przyciski i dlaczego');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${d.day} ${const [
        'stycznia', 'lutego', 'marca', 'kwietnia', 'maja', 'czerwca',
        'lipca', 'sierpnia', 'września', 'października', 'listopada',
        'grudnia'
      ][d.month - 1]}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Aplikacja nie wie jeszcze, jak płacisz za prąd. Dlatego nie podaje jeszcze godziny. Spójrz na rachunek: jeśli są na nim dwie różne ceny za kWh, masz tańsze godziny.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Czy to się zgadza? Na akumulatorze często podane są Ah. $ah\u00A0Ah przy $volt\u00A0V to $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Straż pożarna w Kornwalii odradza zostawianie pralki lub suszarki włączonej na noc. Wolisz nie w nocy?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: ładuj od $from do $to prądem $amps\u00A0A na fazę. Wolne ładowanie utrzymuje twój najwyższy szczyt w miesiącu na niskim poziomie.';
  @override
  String get ampMinVraag =>
      "Jaki jest najniższy prąd ładowania twojego samochodu?";
  @override
  String get autoTraagVerlies =>
      'Wolne ładowanie traci nieco więcej prądu w ładowarce samochodu.';
  @override
  String get frTempoNoot =>
      'Tempo: aplikacja nie zna jeszcze koloru dnia. Liczy każdy dzień jako niebieski. W czerwone dni drogie godziny kosztują dużo więcej.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Najpierw wybierz odpowiedź.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panele: $dak, $wp na panel'
      '${hoek == null ? '' : ', nachylenie $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Godziny się zmieniły.'
      '${clockChanged ? ' Zegary zostały przestawione o godzinę.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Znalezione miejscowości: $n';
  @override
  String plaatsGekozen(String naam) => 'Wybrano: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Przeprowadzka w tej samej miejscowości?';
  @override
  String get helpGetallenFout =>
      'Aplikacja nie może teraz odczytać liczb. Spróbuj ponownie. Nie działa? Wyślij nam po prostu zwykłą wiadomość.';
  @override
  String get checkGetallenFout => 'Aplikacja nie może teraz odczytać liczb. Spróbuj ponownie.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Godziny w strefie czasowej: $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Do cen prądu i tanich godzin w twojej okolicy oraz do pogody. Bez adresu, bez GPS: wystarczy miejscowość w pobliżu.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Słoneczne dni: codziennie między $van a $tot. Damy znać, gdy to się zmieni.';
  @override
  String get nieuweTelefoonBackup =>
      'Automatyczna kopia zapasowa jest wyłączona na tym telefonie.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "Pełny dostęp: $dagen ${_plural(dagen, one: 'dzień', few: 'dni', many: 'dni')}. Potem najbardziej słoneczna pora dzisiaj pozostaje bezpłatna; za resztę płacisz raz, jeśli chcesz.";
  @override
  String get welkomAuto =>
      "To działa też dla twojego auta elektrycznego.";
  @override
  String get boilerKlokSeizoenDal =>
      "Bojler: w tych tygodniach za mało słońca. Niech grzeje w tanich godzinach.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Bojler: w tych tygodniach za mało słońca. Pora nie zmienia twojego rachunku.";
  @override
  String get boilerVoetDal =>
      "Zimą za mało ciepłej wody? Dodaj drugi blok w tanich godzinach. Nie ustawiaj bojlera poniżej 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Zimą za mało ciepłej wody? Dodaj drugi blok. Nie ustawiaj bojlera poniżej 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Inny balkon też?";
  @override
  String get anderBalkonJa =>
      "Tak, inne miejsce";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Twoje nowe miejsce: $name. Twój zestaw balkonowy wisi teraz inaczej? Wtedy aplikacja usunie cień, moc twojego mikrofalownika i produkcję z zeszłego roku. Zniknie też to, czego aplikacja nauczyła się o twoim zestawie balkonowym. Twój dziennik i oszczędności zostają."
      : "Twoje nowe miejsce: $name. Inny dach albo inne panele? Wtedy aplikacja usunie cień, moc twojego falownika i produkcję z zeszłego roku. Zniknie też to, czego aplikacja nauczyła się o twoich panelach. Twój dziennik i oszczędności zostają.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'poniżej $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Masz kopię zapasową? Przywróć ją.';
  @override
  String get onleesbaarBackupKnop => 'Przywróć kopię zapasową';
  @override
  String allesWissenBackupMap(String map) =>
      'Twoje kopie zapasowe w folderze „$map” zostają. Możesz je usunąć.';
  @override
  String get toegankelijkheid => 'Dostępność';
  @override
  String huisVerhuisdDoor(String naam) =>
      'Telefon „$naam” utworzył nowy kod. Poproś o nowy kod i wpisz go poniżej.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Ktoś z domowników utworzył nowy kod. Poproś o nowy kod i wpisz go.'
      : 'Telefon „$naam” utworzył nowy kod. Poproś o nowy kod i wpisz go.';
  @override
  String get huisNieuweCodeTitel => 'Nowy kod do połączenia';
  @override
  String get huisCodeInvullen => 'Wpisz kod';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Nie pokazuj ponownie';
  @override
  String get tegelLabel => 'Kiedy włączyć?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Przy urządzeniu';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: start około $aan, gotowe około $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Jak na tę porę roku, to dobry dzień.';
  @override
  String get maandZonMinder =>
      'Słońca było mniej niż zwykle o tej porze roku. To przez pogodę, nie przez ciebie.';
  @override
  String get maandZonMeer =>
      'Słońca było więcej niż zwykle o tej porze roku.';
  @override
  String get maandZonGewoon =>
      'Słońca było mniej więcej tyle, co zwykle o tej porze roku.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Pora ma małe znaczenie: włącz między $van a $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: pora ma małe znaczenie, włączyć między $van a $tot";
  @override
  String get heelGoedMoment => "Bardzo dobry moment";
  @override
  String get goedMoment => "Dobry moment";
  @override
  String get prijsVastZonSchatting =>
      "Ceny na jutro są już ustalone. Ile będzie słońca, to wciąż szacunek.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Ostatnia kopia: ${datumEind(datum)} Sprawdzona: plik da się odczytać.';
  @override
  String get backupNietLeesbaar =>
      'Nowej kopii nie udało się poprawnie odczytać. Twoje wcześniejsze kopie zostają. Aplikacja spróbuje później.';
  @override
  String verhuisInhoud(int beurten) =>
      'Wpisy w dzienniku tego pliku: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Wszystko, co sprawdziła aplikacja';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Prognoza nie została jeszcze pobrana.'
      : 'Prognoza ostatnio pobrana: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Aplikacja zakłada:';
  @override
  String aannameChipHoek(int hoek) =>
      'nachylenie $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt na panel';
  @override
  String get aannameChipsKlopt =>
      'Zgadza się';
  @override
  String get aannameChipsHint =>
      'Dotknij, aby zmienić to w Ustawieniach.';
  @override
  String get snelVragen =>
      'Teraz czy później?';
  @override
  String get snelVragenUitleg =>
      'Ile słońca dostaniesz, jeśli uruchomisz w innym czasie.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Uruchamiasz o $tijd, zgodnie z planem? Wtedy ${approxPercent(pct)} prądu pochodzi z twojego własnego słońca.';
  @override
  String snelNu(int pct) =>
      'Uruchamiasz teraz? Wtedy to ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Wolisz później? Uruchom najpóźniej o $tijd. To prawie tak samo dobre.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Musi być w ciągu $duur? Uruchom wtedy o $tijd. Wtedy ${approxPercent(pct)} pochodzi z twojego własnego słońca.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nowa prognoza: start teraz o $nu (wcześniej $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Zaćmienie Słońca $venster: Księżyc zakryje tu do około ${percent(procent)} Słońca. Twoje panele dadzą wtedy mniej prądu.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Specjalne godziny dziś';
  @override
  String get specialTitel =>
      'Specjalne godziny, tylko dziś';
  @override
  String get specialUitleg =>
      'Sprzedawca prądu lub operator sieci wysłał wiadomość o dzisiejszym dniu? Wpisz tu godziny. Aplikacja zaplanuje dziś wokół nich. Jutro znikną.';
  @override
  String get specialLieverNiet =>
      'Wtedy lepiej nie używać prądu';
  @override
  String get specialJuist =>
      'Wtedy właśnie używać prądu (za darmo lub bardzo tanio)';
  @override
  String get specialVan =>
      'Od której godziny?';
  @override
  String get specialTot =>
      'Do której godziny?';
  @override
  String get specialFout =>
      'Godzina końca musi być po godzinie początku.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Prośba na dziś: od $from do $to nie używać prądu. Aplikacja nic wtedy nie planuje.'
      : 'Według twojej informacji prąd jest dziś od $from do $to darmowy lub bardzo tani. Aplikacja wybiera te godziny, gdy może.';
  @override
  String get prijsVanafKnop =>
      'Nowa cena od wybranego dnia';
  @override
  String get prijsVanafUitleg =>
      'Na przykład nowa umowa od 1 stycznia. Ten dzień może też już minąć. Do tego dnia aplikacja liczy z obecną ceną, potem z nową. To, co udało ci się zaoszczędzić w poprzednich latach, liczy się dalej według starej ceny. To, co udało ci się zaoszczędzić w roku zmiany przed tym dniem, też liczy się według nowej ceny.';
  @override
  String get prijsVanafDag =>
      'Od';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Od $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Aplikacja zachowuje $min minut odstępu od początku i końca tanich godzin, jeśli program nadal się zmieści. Zegar w liczniku może się trochę różnić. Te $min minut to własny wybór aplikacji.';
  @override
  String margeRandPastNiet(int min) =>
      'Przy $min minutach odstępu od początku lub końca tanich godzin ten program się nie mieści. Dlatego jest blisko krawędzi. Trzymaj się więc dokładnie tej godziny.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Czy przed słońcem stoi drzewo albo dom? Wybierz, do której godziny lub od której godziny panele są w cieniu. W tych godzinach aplikacja liczy tylko światło z nieba, nie samo słońce. Aplikacja zapamiętuje dzień, w którym to wybierasz. W innych miesiącach słońce stoi gdzie indziej; wtedy aplikacja sama przelicza godzinę. Drzewo, które gubi liście, nie trzyma się tej zasady.";
  @override
  String get terugleverGrens =>
      "Twój falownik może oddać do sieci najwyżej";
  @override
  String get terugleverGrensUitleg =>
      "Puste = bez limitu. Wie to twój operator sieci lub instalator. Aplikacja używa tego tylko do pory ładowania magazynu energii.";
  @override
  String accuLaadPas(String tijd) =>
      "Pozwól magazynowi energii ładować się dziś dopiero od około $tijd. Wtedy będzie miał jeszcze miejsce, gdy będziesz mieć więcej prądu ze słońca, niż możesz oddać do sieci. Nie każda aplikacja magazynu pozwala ustawić godzinę startu.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Pozwól magazynowi energii ładować się jutro dopiero od około $tijd. Wtedy będzie miał jeszcze miejsce, gdy będziesz mieć więcej prądu ze słońca, niż możesz oddać do sieci. Nie każda aplikacja magazynu pozwala ustawić godzinę startu.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Jeśli słońce będzie takie, jak przewidujemy, zachowasz około $kwh\u00A0kWh słońca, które inaczej przepadłoby powyżej twojego limitu oddawania do sieci $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment nie może jeszcze używać aparatu. Włącz aparat w ustawieniach telefonu. Albo wklej lub wpisz kod.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "W Niemczech i Luksemburgu płacisz też opłatę sieciową za kWh (Netzentgelt). Jest na twoim rachunku. Dodaj ją do „$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Aplikacja nie dolicza taryfy sieciowej i taryfy systemowej Energinet. Są osobno na twoim rachunku. Dodaj je do „$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Masz Norgespris? Wybierz wtedy „$contractEen”. Z Norgespris cena prądu jest taka sama w każdej godzinie.";
  @override
  String get tariefPrijzenGelijk =>
      "Twoje ceny są takie same. Wtedy pora nie ma znaczenia dla rachunku. Lepiej wybierz „$contractEen”.";
  @override
  String get blokGelijk =>
      'Początek i koniec są takie same. Wybierz inną godzinę końca.';
  @override
  String get alNetUrenAlEr =>
      "Te godziny już są na liście.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Zaokrąglono do pełnych kwadransów: $uren.";
  @override
  String get blokHalf =>
      'Wybierz godzinę początku i końca. Inaczej ten blok się nie liczy.';
  @override
  String get prijsAndereOok =>
      'Wpisz też drugą cenę.';
  @override
  String contractLiepKop(String datum) =>
      "Twoja umowa obowiązywała do $datum. Czy twoje tanie godziny i cena są nadal aktualne?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Przy cenach godzinowych, które aplikacja zna teraz, twoja cena byłaby o ok. $verschil za kWh niższa niż ta stała cena. Jeden lub dwa dni mówią niewiele o całym roku.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Przy cenach godzinowych, które aplikacja zna teraz, ta stała cena byłaby o ok. $verschil za kWh niższa. Jeden lub dwa dni mówią niewiele o całym roku.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Ustawiasz później? Właściwe ustawienie zobaczysz wtedy w aplikacji.';
  @override
  String get gisterenAlGezet => 'Timer ustawiony już wczoraj wieczorem? Zostaw go tak.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Ustawiasz później? Wybierz ustawienie, przy którym skończy około $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: niech ruszy jutro około $tijd.';
  @override
  String get prijsVanafKosten =>
      'Zmienia się też opłata za oddaną energię? Tego dnia zmień ją samodzielnie.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Pora dnia mało zmienia na rachunku';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Twoja pompa ciepła sama zużywa słońce. Dla twoich urządzeń zostaje za mało.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "brak";
  @override
  String stroomkaartGoedkoop(String tijden) => "Tanio: $tijden";
  @override
  String get stroomkaartTikHint => "Dotknij godziny, aby zobaczyć więcej.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Pozostaje bezpłatne: dzisiejsze tanie godziny oraz jutrzejsze, gdy ceny będą znane.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag jeden cykl urządzenia może dostać ${approxKwh(kwhDag)} własnego słońca, ${isToday ? 'dziś' : 'jutro'} ${approxKwh(kwhNu)}. Aplikacja mówi „zaczekaj” tylko, gdy późniejszy dzień daje co najmniej $grens\u00A0kWh więcej.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag jeden cykl urządzenia może dostać ${approxKwh(kwhDag)} własnego słońca, ${isToday ? 'dziś' : 'jutro'} ${approxKwh(kwhNu)}. ${isToday ? 'Dziś' : 'Jutro'} nie ma dobrego słonecznego momentu dla twoich urządzeń, tamtego dnia prawdopodobnie tak.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Te same panele? Wtedy aplikacja usunie cień i to, czego nauczyła się o twoich panelach. Twoje panele${batterij ? ' i magazyn energii' : ''} zostają.";
  @override
  String get verhuisKoppelVraag =>
      "Czy połączone urządzenia przenosisz ze sobą?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Połączone: $namen.\n\nJeśli je zabierasz, zachowaj połączenia. Zostają na miejscu? Wtedy aplikacja przestaje je odczytywać i usuwa ich klucze i hasła z tego telefonu. Zabierasz tylko część? Zachowaj je teraz, a resztę odłącz w „$plek”.";
  @override
  String get verhuisKoppelHoud => "Zachowaj połączenia";
  @override
  String get verhuisKoppelWeg => "Usuń połączenia";
  @override
  String verhuisOokGewist(String namen) => 'Usunie się też: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Przy „$ja” usunie się też: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Wpisz liczbę od $van do $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Twoje własne ceny prądu i odpowiedzi o umowie też zostaną usunięte.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Ten timer nie sięga dalej, niż trwa program. Wtedy aplikacja poda godzinę, o której trzeba włączyć urządzenie samemu.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Aplikacja jest ustawiona od nowa? Wtedy wybierz „$bestand”. Są w nim twoje wcześniejsze dane.";
  @override
  String get backupTelefoonKwijt =>
      "Folder jest na tym telefonie? Wtedy kopia zniknie, gdy zgubisz telefon albo się on zepsuje. Dlatego od czasu do czasu zapisz plik także gdzie indziej.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Aplikacja najpierw zapisuje kopię twoich obecnych danych w folderze kopii zapasowych. Ta kopia ma w nazwie „voor-overzetten”.";
  @override
  String get verhuisKopieMislukt =>
      "Nie udało się zrobić kopii. Nic się nie zmieniło. Chcesz mimo to przenieść dane? Najpierw wyłącz automatyczną kopię zapasową.";
  @override
  String get backupVoorOverzetten =>
      "Chcesz wrócić do stanu sprzed przeniesienia pliku? Wybierz plik z „voor-overzetten” w nazwie.";
  @override
  String get backupGemaakt => "Kopia zapasowa zrobiona.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Masz licznik cyfrowy, a twój zestaw oddaje mniej niż $watts\u00A0W? Wtedy nie musisz go zgłaszać. We wszystkich innych przypadkach zgłoś go operatorowi sieci.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Nie znaleźliśmy tu oficjalnego limitu. Aplikacja liczy z zestawami do $watts\u00A0W.";
  @override
  String get regelStekkerMelden =>
      "Zgłoś swój zestaw operatorowi sieci.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Poniżej $watts\u00A0W i z licznikiem cyfrowym nie musisz zgłaszać zestawu. Od $watts\u00A0W albo ze starym licznikiem zgłoś go operatorowi sieci.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Sprawdź też, czy tańsze godziny są naprawdę tańsze. U wielu sprzedawców kosztują tyle samo.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Opłata sieciowa ponad twoją moc referencyjną";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Po przeprowadzce możesz mieć innego operatora sieci.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Chodzi o to, jak ładuje się twoje auto, a nie o przyłącze domu. Nie wiesz? Wybierz 1 fazę.";
  @override
  String get ampUitleg =>
      "Znajdziesz to w aplikacji albo na tabliczce znamionowej ładowarki. Jeśli samochód ładuje się mniejszym prądem, wybierz to, co przyjmuje samochód.";
  @override
  String autoGemeten(String kw) =>
      "Zmierzone przez twoją ładowarkę: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Przejmij";
  @override
  String get autoZelfUitleg =>
      "Aplikacja nie poda wtedy godzin ładowania auta.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Ustaw wtedy prąd ładowania na $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Aplikacja na razie liczy z 1 fazą i prądem ładowania $amps\u00A0A. Masz 3 fazy albo inny prąd? Wtedy to zmień w $where."
      : "Aplikacja na razie liczy z 1 fazą i prądem ładowania $amps\u00A0A. Ładujesz innym prądem? Zmień to tutaj: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Lodówka: kWh na rok (na etykiecie energetycznej)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Czy to się zgadza? Na akumulatorze często podane są Ah. $ah\u00A0Ah to ${withKwh(kwh12)} przy 12\u00A0V, ${withKwh(kwh24)} przy 24\u00A0V lub ${withKwh(kwh48)} przy 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Jesteś w podróży? Wybierz wtedy w sekcji $instellingen → $grpPlaatsPanelen → $grpPlaats, gdzie teraz jesteś. Sprawdź też, czy kierunek twoich paneli wciąż się zgadza.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} na dobę";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Stałe zużycie na dobę, bez dużych urządzeń: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Czy akumulator spada poniżej ${percent(pct)} części użytecznej? Wtedy aplikacja uznaje, że tego dnia jest mało energii. To twoja rezerwa na wypadek, gdyby prognoza pogody się myliła.";
  @override
  String get aannameOgStart =>
      "Aplikacja nie wie, jak pełny jest twój akumulator? Wtedy liczy tak, jakby część użyteczna była w połowie pełna.";
  @override
  String aannameOgWeg(String kwh) =>
      "Nie ma cię? Wtedy aplikacja liczy ${withKwh(kwh)} na dobę. Jeśli nic nie wpiszesz, to jedna czwarta twojego stałego zużycia.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Cena w tanich godzinach jest wyższa niż w drogich godzinach. Czy to się zgadza?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Porada liczy się, gdy tylko dotkniesz „$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Nie masz paneli słonecznych, a aplikacja nie umie pokazać twoich cen godzinowych. Dopóki tak jest, wszystko w aplikacji zostaje bezpłatne.";
  @override
  String get gratisVoorJouProefAl =>
      "Nie masz paneli słonecznych i płacisz tę samą cenę przez cały dzień. Nie ma więc czego odblokowywać: wszystko w aplikacji zostaje bezpłatne. Jeśli dojdą panele, tanie godziny albo ceny godzinowe, nowy bezpłatny okres próbny się nie zacznie. Nadal obowiązuje twój wcześniejszy okres próbny.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Ten plik jest za duży. Plik SunMoment jest znacznie mniejszy. Wybierz plik utworzony na starym telefonie.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Miejscowości: GeoNames (CC BY 4.0). Przebieg poboru prądu przez urządzenia: REFIT, University of Strathclyde (CC BY 4.0). Rok słoneczny dla miejscowości: PVGIS, © Unia Europejska. Aplikacja przetworzyła te dane.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Puste = brak limitu. Twój operator sieci lub instalator to wie. Aplikacja chętniej ustawi wtedy urządzenia o dużym zużyciu na godziny, gdy twoje panele dają więcej niż ten limit.";
  @override
  String get eigenGrens =>
      "Maksymalna moc przyłącza";
  @override
  String get eigenGrensUitleg =>
      "Puste = brak limitu. Na przykład twój bezpiecznik główny lub moc w umowie. Aplikacja ostrzega, gdy twój plan łącznie przekracza limit. Tylko samochód dostaje wtedy inną godzinę lub niższy prąd ładowania, reszta zostaje. W kW: 3 × 25\u00A0A to około 17 kW, 1 × 40\u00A0A około 9 kW.";
  @override
  String get eigenGrensIt =>
      "We Włoszech większość domów ma 3\u00A0kW; licznik pozwala na co najmniej 10% więcej, czyli około 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Jedno po drugim, nie naraz: to pomaga nie przekroczyć twojego limitu $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Około $tijd twój plan pobiera łącznie mniej więcej $kw. To więcej niż twój limit $grens. Włącz jedno urządzenie później.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Naraz: $lijst. Aplikacja dolicza szacunek zużycia reszty domu.";
  @override
  String get eigenGrensDeAuto => "samochód";
  @override
  String get eigenGrensDeBoiler => "bojler";
  @override
  String eigenGrensAuto(String pad) =>
      "Czy samochód wtedy się ładuje? Wybierz niższy prąd ładowania ($pad) albo ładuj później.";
  @override
  String get klaarVoor =>
      "Gotowe przed";
  @override
  String get klaarVoorUitleg =>
      "Musi skończyć na czas? Wtedy aplikacja wybiera najlepszą chwilę, która kończy się wcześniej.";
  @override
  String get klaarVoorGeen =>
      "Bez stałej godziny";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (godzina końca $tijd): około $kwh mniej własnego słońca niż w najlepszej chwili.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (godzina końca $tijd): dziś słońca na to nie wystarczy.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Jutro słońce nie naładuje do pełna twojego magazynu energii. Chcesz go naładować tej nocy w tanich godzinach ($van–$tot)? Wtedy wystarczy około $lo–$hi\u00A0kWh. Tylko szacunek: aplikacja nie jest połączona z twoim magazynem energii, nie zna prawdziwego poziomu i niczym nie steruje.";
  @override
  String get accuNetDynamisch =>
      "Przy cenach zmieniających się co godzinę aplikacja nie doradza ładowania magazynu energii z sieci tej nocy: potrzebuje stałych tanich godzin.";
  @override
  String get accuNetNiet =>
      "Jutro słońce naładuje twój magazyn energii do pełna. Ładowanie z sieci tej nocy nie jest wtedy potrzebne. Tylko szacunek: aplikacja nie jest połączona z twoim magazynem energii, nie zna prawdziwego poziomu i niczym nie steruje.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Jutro słońce nie naładuje do pełna twojego magazynu energii. Chcesz go naładować tej nocy w tanich godzinach ($van–$tot)? Wtedy wystarczy około $lo–$hi\u00A0kWh. Szacunek na podstawie obecnego poziomu twojego połączonego magazynu energii. Aplikacja niczym nie steruje.";
  @override
  String get accuNetNietGemeten =>
      "Jutro słońce naładuje twój magazyn energii do pełna. Ładowanie z sieci tej nocy nie jest wtedy potrzebne. Szacunek na podstawie obecnego poziomu twojego połączonego magazynu energii. Aplikacja niczym nie steruje.";
  @override
  String get accuZonderPanelen =>
      "Bez paneli twój magazyn energii ładuje się tylko z sieci.";
  @override
  String accuNetPct(String lo, String hi) =>
      "To około $lo–$hi% twojego magazynu energii.";
  @override
  String get accuNetPiek =>
      "Ładuj powoli, rozkładając na te godziny, nie z pełną mocą: wtedy ładowanie nie wywoła nowego szczytu miesiąca.";
  @override
  String get accuNetGrens =>
      "Ładuj spokojnie, rozkładając na te godziny, nie z pełną mocą: wtedy twój dom razem z autem i innymi urządzeniami łatwiej zmieści się w twoim własnym limicie.";
  @override
  String get vergelijkMetPanelen =>
      "Przy panelach to wyliczenie dotyczy tylko prądu, który pobierasz z sieci.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Tutaj rozliczenie odbywa się w strefach czasowych: prąd z paneli oddany w dzień liczy się zwykle mniej, gdy zużywasz prąd wieczorem. Zużycie go w dzień na miejscu się więc opłaca.";
  @override
  String get regelPiekPerDag =>
      "Część opłaty sieciowej zależy od kwadransa, w którym twoje zużycie było najwyższe danego dnia. Te dzienne szczyty sumują się na całym rachunku. Wiele dużych urządzeń naraz ją podnosi.";
  @override
  String get regelPiekAfschakelen =>
      "Masz moc umowną. Jeśli naraz zużyjesz więcej, licznik odetnie prąd i trzeba go ponownie włączyć. Wiele dużych urządzeń naraz może to spowodować.";
  @override
  String get piekNotitieAfschakelen =>
      "Jedno po drugim, nie naraz: wtedy nie przekroczysz mocy umownej i licznik nie odetnie prądu.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Umowa ważna do";
  @override
  String get contractTotUitleg =>
      "Wpiszesz datę końca? Wtedy mniej więcej sześć tygodni wcześniej zobaczysz jedną spokojną kartę, żeby przejrzeć umowę.";
  @override
  String get nietIngevuld =>
      "Nie wpisano";
  @override
  String contractEindeKop(String datum) =>
      "Twoja umowa jest ważna do $datum. Dobry moment, żeby spokojnie sprawdzić:";
  @override
  String get contractKijkUren =>
      "czy ma tańsze godziny, i które";
  @override
  String get contractKijkTerug =>
      "ile kosztuje lub daje prąd oddany do sieci";
  @override
  String get contractKijkSoort =>
      "stała cena czy cena godzinowa";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Porównaj oddawanie prądu";
  @override
  String get terugVergelijkUitleg =>
      "Ile dałoby ci oddawanie prądu w innej ofercie? Wpisz kwoty ze znalezionej przez siebie oferty.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Twoja cena teraz: $vergoeding za oddaną kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Twoja opłata teraz: $kosten za oddaną kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Twoja opłata za rok (stała kwota lub próg)";
  @override
  String get terugVergelijkVergoeding =>
      "Cena z oferty za oddaną kWh";
  @override
  String get terugVergelijkKosten =>
      "Opłata z oferty za oddaną kWh (brak: zostaw puste)";
  @override
  String get terugVergelijkVast =>
      "Opłata z oferty za rok, stała kwota lub próg (brak: zostaw puste)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Jeśli oddasz do sieci tyle co w zeszłym roku (${withKwh(kwh)}), ta oferta da ci rocznie ${approx(bedrag)} więcej. To szacunek.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Jeśli oddasz do sieci tyle co w zeszłym roku (${withKwh(kwh)}), twoja obecna umowa da ci rocznie ${approx(bedrag)} więcej. To szacunek.";
  @override
  String get terugVergelijkNodig =>
      "Wpisz cenę z oferty i kWh oddane do sieci w zeszłym roku. Wtedy aplikacja porówna.";
  @override
  String get terugVergelijkEigenNodig =>
      "Najpierw wpisz swoją cenę za oddaną kWh. Wtedy aplikacja może porównać.";
  @override
  String get terugVergelijkGrens =>
      "Tak liczymy: twoje kWh z zeszłego roku razy cena minus opłata za kWh, minus opłata za rok. Inne koszty i rabaty nie są wliczone.";
  @override
  String get terugVergelijkUurprijs =>
      "Za oddaną energię dostajesz cenę godzinową. Dlatego aplikacja nie może porównać oddawania energii ze stałą ceną.";
  @override
  String get slimStekkerKopieer =>
      "Kopiuj godziny dla inteligentnego gniazdka";
  @override
  String get slimStekkerUitleg =>
      "Zwykły tekst do aplikacji gniazdka lub auta. Nic nie jest łączone ani wysyłane.";
  @override
  String slimStekkerAuto(String venster) =>
      "Ładuj auto: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Skopiowano. Wklej to do aplikacji gniazdka lub auta.";
  @override
  String get machineNotitie =>
      "Notatka przy urządzeniu";
  @override
  String get machineNotitieUitleg =>
      "Jedna linijka, którą widzisz przy urządzeniu, na przykład: wybrać program Eco 40.";
  @override
  String get systeemTitel =>
      "Twoja instalacja";
  @override
  String get systeemUitleg =>
      "Na później: kto ją zamontował i do kiedy trwa gwarancja. Wszystko może zostać puste. Trafia to do kopii zapasowej.";
  @override
  String get systeemInstallateur =>
      "Instalator";
  @override
  String get systeemGeplaatst =>
      "Zamontowana";
  @override
  String get systeemGarantie =>
      "Gwarancja do";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Poziom: ${percent(pct)} ($moment). Aplikacja liczy od tego miejsca.";
  @override
  String get boilerOpwarmUren =>
      'Czas nagrzewania (od zimnej wody)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Źródło: MeteoSwiss (ICON-CH), CC BY 4.0, zmodyfikowane";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Agregat: ${isToday ? 'dziś' : 'jutro'} niepotrzebny. Słońce i tak naładuje akumulator do pełna.";
  @override
  String ogWeerVoor(String plaats) =>
      "Pogoda dotyczy miejsca $plaats. Jesteś gdzie indziej? Wybierz miejsce ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Więcej niż $max? Wybierz $max. W $pad dodasz resztę jako drugą część dachu.";
  @override
  String get aannamePanelenGeschat =>
      "Liczba paneli jest szacunkowa: przy konfiguracji nie była jeszcze znana.";
  @override
  String get accuStandHuisUitleg =>
      "Sprawdź w aplikacji magazynu energii lub falownika. Wpisz podany tam procent.";
  @override
  String get allInZonderNettarief =>
      "Do tego dochodzi opłata dystrybucyjna twojego operatora. Aplikacja ją uwzględnia.";
  @override
  String frAchtUren(String duur) =>
      "We Francji licznik z tańszymi godzinami ma 8 tańszych godzin na dobę. Wpisano ${datumEind(duur)} Czy brakuje jakiegoś bloku, np. po południu?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× na prądzie z własnych paneli';
  @override
  String get hetHelePlan =>
      "Cały plan";
  @override
  String get gebruiktAanname =>
      "To zwykły cykl: aplikacja zakłada takie zużycie.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: dla aplikacji program trwa ${datumEind(duur)}";
  @override
  String get timerAndersKop =>
      "Nie do końca pasuje?";
  @override
  String timerAndersUitleg(String geen) =>
      "Czy w twoim urządzeniu możesz ustawić tylko godzinę startu, np. start o 10:00? Wybierz wtedy „$geen” i ustaw tę godzinę samodzielnie. Aplikacja planuje wtedy tylko w dni, gdy ktoś jest w domu. Twój timer nie da się ustawić tak krótko, jak mówi aplikacja? Włącz wtedy urządzenie w tej chwili ręcznie.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Twój magazyn energii do gniazdka nie naładuje się do pełna: słońce doda do niego ${approxKwh(kwh)}. To, co włączasz w dzień, idzie prosto z paneli.";
  @override
  String kaartSluitenVan(String titel) =>
      "Zamknij: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Liczone jako $bedrag za kWh.";
  @override
  String get ogGeneratorOok =>
      "Ładujesz z prądu z lądu albo w czasie jazdy? Wpisz tu te godziny i kW.";
  @override
  String get ecoDuurtLanger =>
      "Trwa jednak dłużej.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (godzina końca $tijd): to kosztuje więcej niż w najtańszej chwili.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (godzina końca $tijd): to się nie mieści. Bez tej godziny końca chwila by się znalazła.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Nie zaktualizowano: dom tego połączenia został usunięty, więc aplikacja niczego już nie udostępnia. Aby znowu udostępniać, dotknij „$huisOntkoppelen”. Potem poproś domownika o kod i dotknij „$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Wyślij ten kod na nowy telefon albo pozwól mu zeskanować kod QR. Ten telefon pokaże wtedy liczbę; dotknij tutaj tej samej liczby. Dopiero wtedy jest połączony.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Ważny do $tijd, dla jednego telefonu.';
  @override
  String get uitnodigingGeldig =>
      'Kod działa raz, przez 10 minut.';
  @override
  String get uitnodigingMaken =>
      'Tworzenie zaproszenia…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Brak połączenia z serwerem łączenia. Spróbuj ponownie.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam chce się połączyć. Jaka liczba jest na tym telefonie?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Telefon chce się połączyć. Jaka liczba jest na tym telefonie?';
  @override
  String get uitnodigingWeigerKnop =>
      'Nie znam, odrzuć';
  @override
  String get uitnodigingGeweigerd =>
      'Odrzucono. Nic nie zostało udostępnione.';
  @override
  String get uitnodigingKlaar =>
      'Połączono. Teraz dzielicie się danymi domu.';
  @override
  String get uitnodigingMislukt =>
      'Połączenie się nie udało. Nic nie zostało udostępnione; utwórz nowy kod.';
  @override
  String get uitnodigingFoutGetal =>
      'Ta liczba była błędna. Nic nie zostało udostępnione; utwórz nowy kod.';
  @override
  String get uitnodigingTeVeel =>
      'Dwa telefony użyły tego kodu. Dla bezpieczeństwa został zatrzymany; nic nie zostało udostępnione.';
  @override
  String get uitnodigingVerlopen =>
      'Ten kod wygasł. Nic nie zostało udostępnione.';
  @override
  String get uitnodigingNieuw =>
      'Utwórz nowy kod';
  @override
  String get uitnodigingGetalTitel =>
      'Dotknij tej liczby na telefonie, który jest już połączony';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Dotknij liczby $getal na telefonie, który jest już połączony.';
  @override
  String get uitnodigingWachten =>
      'Czekanie na drugi telefon…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Czekanie na: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Ten kod już nie działa. Poproś o nowy.';
  @override
  String get hOntkoppeld =>
      'Rozłączono. Ten telefon niczego już nie udostępnia.';
  @override
  String get hOntkoppeldLater =>
      'Rozłączono. Serwer zostanie zaktualizowany, gdy tylko znów będzie połączenie.';
  @override
  String get hTeVaakGeprobeerd =>
      'Zbyt wiele prób połączenia z tej sieci w ciągu ostatniej godziny. Spróbuj ponownie za godzinę.';
  @override
  String hTeVaakOver(int m) =>
      'Zbyt wiele prób połączenia z tej sieci w ciągu ostatniej godziny. Spróbuj ponownie za ${_plural(m, one: '1 minutę', few: '$m minuty', many: '$m minut')}.';
  @override
  String get hScanGeenCode =>
      'Ten kod QR nie jest kodem połączenia. Skieruj aparat na kod QR na drugim telefonie.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Nadal nieczytelne. Przywróć kopię zapasową albo skonfiguruj aplikację od nowa.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Zabierz też klucze urządzeń (zaszyfrowane)";
  @override
  String get backupSleutelsUitleg =>
      "Wtedy na nowym telefonie nie trzeba ponownie łączyć urządzeń. Klucze trafiają do pliku zaszyfrowane, z frazą hasła, którą znasz tylko ty.";
  @override
  String get backupSleutelsKies =>
      "Wybierz frazę hasła";
  @override
  String get backupSleutelsWaarschuwing =>
      "Użyj co najmniej 10 znaków. Bez tej frazy hasła nie da się przywrócić kluczy. Nie możemy w tym pomóc. Zapisz ją w bezpiecznym miejscu.";
  @override
  String get backupSleutelsVeld =>
      "Fraza hasła";
  @override
  String get backupSleutelsNogEens =>
      "Fraza hasła jeszcze raz";
  @override
  String get backupSleutelsTeKort =>
      "Użyj co najmniej 10 znaków.";
  @override
  String get backupSleutelsNietGelijk =>
      "Obie frazy hasła nie są takie same.";
  @override
  String get backupSleutelsAan =>
      "Włącz";
  @override
  String get backupSleutelsTerugVraag =>
      "Przywrócić klucze urządzeń?";
  @override
  String get backupSleutelsTerugUitleg =>
      "W tym pliku są klucze twoich urządzeń, zaszyfrowane. Wpisz frazę hasła, aby je przywrócić. Pomijasz ten krok? Wtedy połączysz urządzenia ponownie.";
  @override
  String get backupSleutelsFout =>
      "Ta fraza hasła jest błędna. Spróbuj ponownie.";
  @override
  String get backupSleutelsOverslaan =>
      "Pomiń";
  @override
  String get backupSleutelsKlaar =>
      "Klucze urządzeń zostały przywrócone.";
  @override
  String get backupSleutelsMislukt =>
      "Przywracanie się nie udało. Połącz urządzenia ponownie.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Zaloguj się ponownie do tych połączeń: $namen.";
  @override
  String get huisCodeLabel =>
      'Kod do połączenia. Użyj Kopiuj lub Udostępnij.';
  @override
  String get backupSleutelsNietMee =>
      "Klucze twoich urządzeń nie mogły tym razem trafić do pliku. Spróbuj później.";
  @override
  String get backupMetSleutels =>
      "Z kluczami twoich urządzeń, zaszyfrowanymi.";
  @override
  String get backupZonderSleutels =>
      "Bez kluczy urządzeń. Utwórz nową kopię.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Użyj więcej różnych znaków.";
  @override
  String get backupSleutelsToon =>
      "Pokaż frazę hasła";
  @override
  String get backupSleutelsVerberg =>
      "Ukryj frazę hasła";
  @override
  String get backupSleutelsOokHier =>
      "Zabieraj je też na tym telefonie";
  @override
  String backupSleutelsDatum(String datum) =>
      "Ten plik pochodzi z dnia ${datumEind(datum)} Użyj frazy hasła ustawionej w tamtym czasie.";
  @override
  String get backupSleutelsInloggen =>
      "Niektóre połączenia mogą mimo to poprosić o ponowne zalogowanie.";
  @override
  String get backupSleutelsUitMelding =>
      "Nowe kopie nie zawierają już kluczy urządzeń. Starsze pliki wciąż je mają, zaszyfrowane.";
  @override
  String get backupSleutelsVoorstel =>
      "W polach poniżej jest już gotowa silna fraza hasła dla ciebie: pięć losowych angielskich słów. Zapisz ją albo przechowuj w menedżerze haseł. Możesz też wpisać własną.";
  @override
  String get backupSleutelsAndere =>
      "Inna fraza hasła";
  @override
  String get backupSleutelsGekopieerd =>
      "Fraza hasła skopiowana. Przechowuj ją w bezpiecznym miejscu.";
  @override
  String get backupSleutelsTeZwak =>
      "Tę frazę hasła zbyt łatwo odgadnąć. Wydłuż ją słowami, które do siebie nie pasują, albo użyj zaproponowanej.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Lista wycofanych reguł wygasła $datum. Aplikacja nadal z niej korzysta, ale nie udało się pobrać nowszej.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Zaloguj się ponownie";
  @override
  String get verhuisSleutelsInBestand =>
      "W tym pliku są klucze twoich urządzeń, zaszyfrowane. Miej frazę hasła pod ręką.";
  @override
  String get nieuweTelefoonSleutels =>
      "Przywróć klucze urządzeń";
  @override
  String get huisMetingenDelenAan =>
      "Udostępniaj moje pomiary domownikom";
  @override
  String get uitnodigingGastMislukt =>
      "Ten telefon nie mógł zapisać połączenia. Poproś o nowy kod.";
  @override
  String get uitnodigingWachtOvername =>
      "Czekanie, aż drugi telefon je przejmie…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Drugi telefon go nie przejął. Utwórz nowy kod.";
  @override
  String get uitnodigingGeenGetal =>
      "Nie widzisz liczby na nowym telefonie? Wtedy dotknij „$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Brak połączenia. Próbujemy dalej.";
  @override
  String get huisUitlegPrijs =>
      "Połącz telefony w domu. Wtedy widzisz, co ktoś już włączył. Wszystko jest zaszyfrowane; nie możemy tego odczytać.";
  @override
  String get huisAlleenZonPrijs =>
      "Domownicy widzą, jakie urządzenia zostały u ciebie włączone dziś lub wczoraj i o której, a także „$alGedaan”. Twoje oszczędności liczą się tylko na twoim telefonie. „$vandaagNiet” zostaje tylko u ciebie.";
  @override
  String get uitnodigingNieuweApp =>
      "Nie masz jeszcze SunMoment na telefonie? Zainstaluj aplikację, dotknij „$alElders” na pierwszym ekranie i wklej kod.";
  @override
  String get uitnodigingEerstApp =>
      "Na drugim telefonie nie ma jeszcze SunMoment? Najpierw zainstaluj tam aplikację. Kod działa tylko 10 minut.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Razem około $totaal\u00A0kWp ($wp na panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Odłączenie się nie udało. Spróbuj ponownie.";
  @override
  String get iOostEnWest =>
      "Wschód i zachód";
  @override
  String iRichtingGeschat(String richting) =>
      "Dopóki nie wiesz, aplikacja liczy z najbardziej nasłonecznioną stroną: $richting.";
  @override
  String get iKwpWeetIk =>
      "Znam łączną moc (kWp)";
  @override
  String get iKwpVeld =>
      "Łączna moc";
  @override
  String get iKwpUitleg =>
      "Jest w ofercie lub w aplikacji falownika. Aplikacja obliczy liczbę paneli.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: jeśli trzeba, najlepiej o $tijd";
  @override
  String get lVoorDeZon =>
      "Przed słonecznymi godzinami, żeby słońce zostało dla suszarki.";
  @override
  String get bwZonEnPrijs =>
      "Wybrane według słońca i ceny prądu.";
  @override
  String get sJaarBedragFout =>
      "Wpisz kwotę za rok, z przecinkiem lub kropką.";
  @override
  String get sGetalGroterDanNul =>
      "Wpisz liczbę większą od 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Bez słońca dom zużywa $avondKw\u00A0kW wieczorem (twoja własna liczba) i $nachtKw\u00A0kW w nocy (wybrane przez aplikację).${warmtepompKw == null ? '' : " Po zachodzie słońca dochodzi też twoja pompa ciepła: około $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Według twojego wpisu z tego, co wchodzi, wraca ${percent(pct)}. Z tą wartością liczy aplikacja.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Bateria $nu przy ostatnim pomiarze ($tijd), najniżej $laag, najwyżej $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Zmierzone, gdy aplikacja była otwarta, tutaj lub w telefonie któregoś z domowników.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Włączone o $aan · gotowe około $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Włączone o $aan · gotowe';
  @override
  String get akAllesKlaar =>
      'Wszystko gotowe.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment to niezależna aplikacja firmy Gala Apps. Wymienieni producenci nie stworzyli, nie przetestowali ani nie zatwierdzili aplikacji i nie udzielają do niej pomocy. Nazwy marek należą do ich właścicieli i są tu tylko po to, by powiedzieć, które urządzenie możesz odczytać.";
  @override
  String get koppelAlleenEigen =>
      "Łącz tylko urządzenie, które należy do ciebie lub którym możesz zarządzać. Jeśli należy do wynajmującego lub kogoś innego, najpierw zapytaj. Nigdy nie obchodź hasła ani innego zabezpieczenia.";
  @override
  String get koppelGevorderden =>
      "Dla zaawansowanych";
  @override
  String get koppelGevorderdenUitleg =>
      "Te urządzenia odczytuje się przez Modbus lub inny interfejs bez hasła. Włączasz go ty albo twój instalator. Najpierw przeczytaj ostrzeżenie.";
  @override
  String get koppelOpenWaarschuwing =>
      "Przeczytaj to, zanim włączysz ten interfejs. Nie ma on hasła. Gdy jest włączony, każde urządzenie w twojej sieci domowej, także urządzenie gościa lub zainfekowane, może odczytać twoje urządzenie, a czasem też nim sterować. Nie otwieraj w routerze żadnego portu do tego urządzenia. Wyłącz interfejs, gdy już nie korzystasz z połączenia: rozłączenie w SunMoment tego nie robi. Masz wątpliwości? Zostaw go wyłączonego; aplikacja działa też bez połączenia.";
  @override
  String get koppelOpenUit =>
      "Wyłącz interfejs w swoim urządzeniu, gdy już go nie używasz.";
  @override
  String get koppelNieuwLabel =>
      "Łączenie to nowość i jest jeszcze mało testowane. Test od razu pokazuje, czy działa u ciebie.";
  @override
  String get koppelNieuwUitleg =>
      "To połączenie powstało według dokumentacji producenta, ale nie zostało jeszcze potwierdzone raportem z testu na prawdziwym urządzeniu; test poniżej od razu pokaże, czy działa u ciebie.";
  @override
  String get koppelGarantieAlgemeen =>
      "Aplikacja tylko odczytuje pomiary i nie wysyła żadnych ustawień do twojego urządzenia. Za gwarancję odpowiada producent; w razie wątpliwości sprawdź warunki gwarancji.";
  @override
  String get koppelGarantieMaker =>
      "Aplikacja tylko odczytuje; w razie wątpliwości sprawdź warunki gwarancji.";
  @override
  String get koppelGarantieBosch =>
      "Aplikacja raz tworzy klucz dostępu na twojej bramce i nie wysyła żadnych innych ustawień. Rozłączenie nie usuwa tego klucza z bramki. W razie wątpliwości sprawdź warunki gwarancji.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL pisze, że każde niewłaściwe użycie kończy gwarancję.";
  @override
  String get koppelGarantieAnker =>
      "Anker pisze, że niewłaściwe użycie może wpłynąć na gwarancję lub uszkodzić urządzenie.";
  @override
  String get koppelGarantieVictron =>
      "Victron udostępnia Modbus TCP w obecnej postaci, bezpłatnie i bez gwarancji.";
  @override
  String get koppelGarantieFritz =>
      "AVM nie udziela gwarancji na ten interfejs i może go zmienić bez zapowiedzi.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong pisze, że używasz tego interfejsu na własne ryzyko i że SunStrong nie ponosi za to odpowiedzialności.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber pisze, że nie gwarantuje stabilności, pomocy ani zgodności dla własnych integracji takich jak ta.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU pisze, że używasz tego interfejsu na własne ryzyko i że może się on zmienić.";
  @override
  String get vKoppelDruk =>
      "Urządzenie odpowiada, ale teraz nie podaje danych. Może właśnie się uruchamia. Spróbuj ponownie za minutę.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Serwer $merk prosi aplikację, żeby poczekała. Spróbuj ponownie za kwadrans.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Serwer $merk zgłasza teraz błąd. Nic na to nie poradzisz. Spróbuj ponownie później.";
  @override
  String get vKoppelKaartOnbekend =>
      "Urządzenie daje odpowiedź, której aplikacja nie zna. Stuknij tutaj, żeby przetestować je jeszcze raz.";
  @override
  String get vKoppelEcoflowHoofd =>
      "To nie jest jednostka główna twojego systemu EcoFlow. Wpisz adres IP jednostki głównej.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Twój FRITZ!Box odpowiada, ale nie widzi teraz żadnego FRITZ!Smart Energy 250. Czy jest włączony i zarejestrowany w twoim FRITZ!Boxie?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Urządzenie odpowiada, ale nie ma teraz świeżego pomiaru. Sprawdź w aplikacji urządzenia, czy nadal mierzy.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Policzone dni: $n z $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Twoje panele dają około ${percent(pct)} tego, czego oczekuje aplikacja. To zaskakująco dużo. Czy liczba paneli i moc jednego panelu się zgadzają?";
  @override
  String get vWaakhondGrens =>
      "Masz wpisany limit oddawania prądu do sieci. W słoneczne dni ten limit może hamować twoje panele. Wtedy niższa produkcja jest normalna.";
  @override
  String get vCsvLeeg =>
      "W twoim dzienniku nie ma jeszcze uruchomień. Nie ma więc jeszcze czego udostępnić.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Miesiąc po miesiącu';
  @override
  String get perMaandTelefoon =>
      'To cykle z tego telefonu.';
  @override
  String perMaandEerder(String sinds) =>
      'Aplikacja nie zna już miesiąca starszych cykli. Liczą się w „$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Pierwszy cykl: $maand';
  @override
  String get balkonOvernemen =>
      'Mam ten zestaw';
  @override
  String get balkonOvernemenUitleg =>
      'Wtedy aplikacja planuje twoje urządzenia według słońca z tego zestawu.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum zmienia się czas o godzinę. Zajrzyj tu wtedy ponownie: godzina może być inna.';
  @override
  String meldTijdTip(String tijd) =>
      'Zwykle włączasz urządzenia około $tijd. Powiadomienie może przyjść tuż przed tym.';
  @override
  String meldTijdZet(String tijd) =>
      'Ustaw powiadomienie na $tijd';
  @override
  String get nachtMeten =>
      'Oblicz to z licznika prądu';
  @override
  String get nachtMetenUitleg =>
      'Odczytaj licznik, gdy kładziesz się spać i gdy wstajesz, z cyframi po przecinku. W tych godzinach nie włączaj pralki ani zmywarki i nie ładuj samochodu. Są dwa odczyty? Dodaj je.';
  @override
  String get nachtStandAvond =>
      'Stan przed snem';
  @override
  String get nachtStandOchtend =>
      'Stan rano';
  @override
  String get nachtUren =>
      'Godziny pomiędzy';
  @override
  String nachtUitkomst(String watt) =>
      'Twój dom zużywa wtedy około $watt.';
  @override
  String get nachtKanNiet =>
      'To nie może się zgadzać. Sprawdź jeszcze raz odczyty i godziny.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Dlatego ruszy około $echt, a nie w najlepszym momencie, około $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Jeśli ustawisz timer o $tijd, ruszy w najlepszym momencie.";
  @override
  String aiMorgenAan(String tijd) =>
      'Włącz jutro o $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Dziś nie ma odpowiedniej pory dla: $namen.' : 'Jutro nie ma odpowiedniej pory dla: $namen.'} Nie chcesz nic planować między $van a $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: dziś z magazynu, od $tijd" : "$name: jutro z magazynu, od $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Teraz $kw\u00A0kW nadwyżki, dość dla: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Ceny godzinowe tutaj to prognoza (ostatnia aktualizacja: $tijd). Nowszej teraz nie ma, więc ceny mogą być inne.";
  @override
  String backupLogBestand(String bestand) =>
      "Brakuje starszych wpisów? Wtedy wybierz „$bestand”. Ten plik jest sprzed uszkodzenia dziennika.";
  @override
  String get logBeschadigd =>
      "Część twojego dziennika była uszkodzona i nie dało się jej odczytać. Dlatego może tu brakować starszych wpisów. Od teraz aplikacja liczy dalej jak zwykle.";
  @override
  String get opbrengstTitelDag =>
      "Wpisz produkcję swoich paneli";
  @override
  String get opbrengstVraagDag =>
      "Ile kWh pokazuje aplikacja falownika dla tego dnia?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Tego dnia aplikacja przewidywała $verwacht. To duża różnica. Czy liczba i dzień się zgadzają? Wtedy dotknij jeszcze raz „$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Aplikacja przewiduje teraz o ${percent(pct)} mniej. To przez twoje odpowiedzi na „$vraag”."
      : "Aplikacja przewiduje teraz o ${percent(pct)} więcej. To przez twoje odpowiedzi na „$vraag”.";
  @override
  String get tipLijnLijst =>
      "W ciepły, słoneczny dzień wywieś pranie na dworze zamiast używać suszarki.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "W zmierzonych godzinach aplikacja przewidywała $kwh słońca.";
  @override
  String csvBereik(int dagen) =>
      "Plik zawiera twoje cykle z ostatnich $dagen dni.";
  @override
  String bespaardBekend(String bedrag) =>
      "Oszczędność w cyklach ze znaną ceną: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Stałe godziny bez prądu';
  @override
  String get stroomuitvalHint =>
      'Prąd jest wyłączany według harmonogramu? Wpisz godziny.';
  @override
  String get stroomuitvalUitleg =>
      'Prąd jest u ciebie wyłączany według harmonogramu? Wpisz tu te godziny. Aplikacja nic wtedy nie planuje, także w kwadransie przed i po. Harmonogram się zmienia? Zmień go tutaj, bo aplikacja sama go nie pobiera.';
  @override
  String get stroomuitvalDagen =>
      'W które dni?';
  @override
  String get stroomuitvalNacht =>
      'Trwa po północy? Wybierz wtedy dzień, w którym się zaczyna.';
  @override
  String get stroomuitvalGeenDag =>
      'Wybierz co najmniej jeden dzień.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: przed startem nie będzie prądu. Ustawienie timera może wtedy zniknąć. Lepiej ustaw go dopiero po $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Według harmonogramu w słonecznych godzinach nie ma prądu ($uren). Dlatego aplikacja nic wtedy nie planuje.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Dziś brak dobrej pory dla: $namen. Aplikacja nic nie planuje w godzinach bez prądu ($uren).'
          : 'Jutro brak dobrej pory dla: $namen. Aplikacja nic nie planuje w godzinach bez prądu ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Bez prądu według harmonogramu: $uren.';
}

/// Polish plural by the CLDR rules (plural.dart): [one] 1, [few] 2–4,
/// 22–24 … (not 12–14), [many] 0, 5–21, 25–31 …. CLDR "other" is for
/// fractions ("1,5 godziny"); the counts here are whole numbers.
String _plural(int n,
        {required String one, required String few, required String many}) =>
    plural(AppLanguage.pl, n, one: one, few: few, many: many, other: many);
