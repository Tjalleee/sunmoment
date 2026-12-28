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

/// Italian plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.it, n, one: one, other: other);

/// Italiano. Informal "tu", as in most Italian consumer apps. The appliance
/// timer is "timer" ("Fine tra … h", "Avvio tra … h", as on Italian
/// washing-machine displays); "op eigen zon" is "con il tuo sole".
class StringsIt extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'C’è sole solo nelle ore in cui l’app non pianifica nulla ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Probabilmente non ci sarà molto più sole ${isToday ? 'nei prossimi giorni' : 'nei giorni successivi'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Scaldabagno: lascialo scaldare nelle tue ore economiche ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Scaldabagno: lascialo scaldare nelle ore più economiche ($window).";
  @override
  String get boilerZonderPanelen =>
      "Scaldabagno: lascialo scaldare nelle ore più economiche.";
  @override
  String get boilerVoetZonderPanelen =>
      "Non impostare lo scaldabagno sotto i 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "La partenza è cambiata: la notifica delle $tijd è stata annullata.";
  @override
  String get pHerinneringMislukt =>
      "Non è stato possibile impostare il promemoria. Riprova.";
  @override
  String get pHeroAllesGeregeld =>
      "Tutto sistemato per oggi.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Ricordamelo domani alle $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Riceverai una notifica domani alle $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: è ancora troppo presto per il timer. Impostalo domani dalle $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Quell’orario di fine oggi è già passato. Scegli un orario più tardi.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Con $scheme la corrente immessa vale più o meno quanto quella che usi tu. L’orario conta allora soprattutto per il sole, non per i tuoi soldi. Gli orari del sole restano.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Con $scheme ricevi per la corrente immessa una tariffa fissa più alta del prezzo della rete. Usarla in casa allora non fa risparmiare, finché quel regime non finisce.";
  @override
  String get terugleverenLevertNiets =>
      "Qui non ricevi nulla per la corrente che immetti in rete. Ogni kWh che usi in casa fa risparmiare il prezzo pieno.";
  @override
  String get terugleverenMinder =>
      "Qui per la corrente immessa ricevi meno di quanto costa quella della rete. Usarla in casa quindi conviene.";
  @override
  String get terugkoopEigen =>
      "Qui il compenso per l’energia immessa è nel tuo contratto con il fornitore. Inseriscilo tra i tuoi prezzi ($instellingen → $stroomEnPrijs) e l’app mostra quanto vale usare la tua energia.";
  @override
  String get regelPiekNetbedrijf =>
      "Una parte dei costi di rete dipende da quanta corrente usi contemporaneamente. Il tuo gestore di rete decide come viene misurata. Molti grandi apparecchi insieme di solito la fanno salire.";
  @override
  String get regelPiekBlokken =>
      "Una parte dei costi di rete dipende dalla potenza concordata per fascia oraria. È la media dei tuoi cinque quarti d’ora più alti per fascia, misurati da ottobre a settembre. Se la superi, paghi un extra per l’eccedenza. Molti grandi apparecchi insieme la fanno salire. Puoi chiedere al tuo gestore di rete di cambiare la potenza concordata.";
  @override
  String get piekNotitieAlgemeen =>
      "Uno dopo l’altro, non insieme: così il tuo consumo più alto resta basso, e con esso una parte dei costi di rete.";
  const StringsIt();

  /// P065-0: the article before a date, elided before "8" (otto) and
  /// "11" (undici): "l’8 ott", "dall’11 nov", "all’8 dic".
  String _prep(String p, String datum) =>
      datum.startsWith('8 ') || datum.startsWith('11 ')
          ? '${const {
              'il': 'l’',
              'dal': 'dall’',
              'Dal': 'Dall’',
              'al': 'all’',
              'del': 'dell’',
            }[p]!}$datum'
          : '$p $datum';

  /// Italian editor (translation review, 27 Nov 2026): the article before
  /// a percentage, elided before a number read with a vowel: "l’8%",
  /// "l’11%", "all’80%", "dell’85%" (uno, otto, undici, ottanta…).
  String _art(String p, Object n) {
    final s = '$n';
    final vowel = s.startsWith('8') || RegExp(r'^1{1,2}([.,]|$)').hasMatch(s);
    return vowel
        ? '${const {'il': 'l’', 'al': 'all’', 'del': 'dell’', 'dal': 'dall’'}[p]!}${percent(n)}'
        : '$p ${percent(n)}';
  }

  @override
  String get zonnig => 'Soleggiato';
  @override
  String get wisselend => 'Sole e nuvole';
  @override
  String get weinigZon => 'Poco sole';

  @override
  String get vandaag => 'Oggi';
  @override
  String get morgen => 'Domani';
  @override
  String get besteMoment => 'Sole sui tuoi pannelli';

  @override
  String get deelKnop => 'Condividi con la famiglia';
  @override
  String get deelOnderwerp => 'Piano solare di SunMoment';
  @override
  String get deelVoet =>
      'Stima basata sulle previsioni meteo, tramite SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Soleggiato' : 'Sole e nuvole'} ${isToday ? 'oggi' : 'domani'}, '
      'momento migliore: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: accendi ora, finisce verso le $klaar.'
      : '$naam: avvio alle $start, finisce verso le $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'Nessun buon momento per i grandi elettrodomestici '
      '${isToday ? 'oggi' : 'domani'}.';
  @override
  String get geenVerwachting =>
      'Ancora nessuna previsione per questo giorno. Riprova più tardi.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas =>
      'Se non può aspettare, userà soprattutto corrente dalla rete. Se puoi, scegli il programma eco: consuma meno corrente.';

  @override
  String weekdagKort(int weekday) =>
      const ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'lunedì',
        'martedì',
        'mercoledì',
        'giovedì',
        'venerdì',
        'sabato',
        'domenica',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Prossimi giorni';
  @override
  String get besteLabel => 'migliore';
  @override
  String get weekOnzeker => 'Più i giorni sono lontani, meno la previsione è sicura.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Rimanda il bucato a ${isTomorrow ? 'domani' : weekdagLang(weekday)}: '
      'più sole quel giorno, nella finestra $venster '
      '(${onzeker ? 'ancora incerto' : 'stima'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Probabilmente non ci sarà molto più sole '
      '${isToday ? 'nei prossimi giorni' : 'nei giorni successivi'}. Se il '
      'bucato non può aspettare, ${isToday ? 'oggi' : 'domani'} nella finestra '
      '$venster è la tua occasione migliore (in parte con il tuo sole).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Rimanda il bucato a ${weekdagLang(weekday)}${onzeker ? ' (ancora incerto)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Momento migliore: $venster';
  @override
  String get kanaalWeek => 'Giorno migliore per il bucato (inverno)';
  @override
  String get kanaalWeekUitleg =>
      'La domenica sera: il giorno migliore della settimana per il bucato, nella metà più buia dell’anno';
  @override
  String weekTitel(int weekday) =>
      'Giorno migliore per il bucato: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Più sole: $venster. Ancora incerto: guarda l’app quella mattina.';
  @override
  String get weerdata =>
      'Dati meteo: Deutscher Wetterdienst (DWD), modello globale ICON, licenza CC BY 4.0, trasformati da SunMoment in file meteo propri (Bunny.net). Su Android a volte come riserva tramite Bright Sky. Per una parte dei luoghi anche DMI (HARMONIE DINI) ed ECMWF (IFS open data), licenza CC BY 4.0, e negli Stati Uniti NOAA (HRRR). Convertiti in energia solare da SunMoment. Anno solare tipico per luogo: PVGIS, © Unione europea.';
  @override
  String get opnieuw => 'Riprova';
  @override
  String get brandveilig =>
      'Per sicurezza, meglio non far funzionare gli elettrodomestici mentre dormi o sei fuori casa. Usa il timer solo se è sicuro per il tuo elettrodomestico. Assicurati di avere un rilevatore di fumo funzionante.';
  @override
  String get teZonnig => 'Previsione troppo soleggiata';
  @override
  String get klopte => 'Più o meno giusta';
  @override
  String get teSomber => 'Previsione troppo cupa';
  @override
  String get bedanktKalibratie => 'Grazie. La previsione si adatterà.';
  @override
  String get batterijNotitie =>
      'Con una batteria domestica il momento conta meno: la batteria accumula già l’energia in più.';
  @override
  String get stekkerbatterijNotitie =>
      'Con una batteria plug-in scegliere il momento conviene ancora: mentre scaldano, lavatrice e lavastoviglie assorbono molto più di quanto eroghi la batteria.';
  @override
  String get capaciteitNotitie =>
      'Uno dopo l’altro, non insieme: così il tuo picco per la tariffa di capacità (Fiandre) resta basso.';
  @override
  String get piekNotitie =>
      'Uno dopo l’altro, non insieme: così il tuo picco più alto del mese resta basso.';
  @override
  String verouderdeData(String tijd) =>
      'Nessuna connessione — ultima previsione: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ancora nessuna nuova previsione — ultima previsione: $tijd.';
  @override
  String get taalEnWeergave => 'Lingua e aspetto';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Una direzione può avere al massimo $max pannelli. Togli prima dei pannelli dalle falde del tetto.';
  @override
  String get taalMeertalig => 'Lingua / Language';
  @override
  String get waarPanelen => 'Dove sono i tuoi pannelli?';
  @override
  String get panelenOpDak => 'Sul tetto';
  @override
  String get panelenDakStekker => 'Tetto + pannelli plug-in';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof sul tetto + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Tetto';
  @override
  String get stekkerDeel => 'Pannelli plug-in';
  @override
  String deel(int n) => 'Parte $n';
  @override
  String get geenAutoBoiler => 'Niente auto né scaldabagno';
  @override
  String get omvormerVraag => 'Potenza del tuo inverter';
  @override
  String get omvormerUitleg => 'Quanti watt può erogare il tuo kit? '
      'Lo trovi sull’inverter o nel manuale.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n pannello', other: '$n pannelli');
  @override
  String get timerBereikHint =>
      'Guarda fin dove arriva il numero, ad es. 24 h.';
  @override
  String get checkGeplandUit =>
      'Nessuna notifica del mattino programmata: è disattivata. Attivala in '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Nessuna notifica del mattino programmata: il telefono è in un altro '
      'fuso orario rispetto ai pannelli.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Ultimo aggiornamento automatico: $tijd. È passato troppo tempo: '
      'Android sta limitando l’app.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer impostato';
  @override
  String get alleenStekker => 'Solo pannelli plug-in';
  @override
  String get stekkerStand => 'Come sono montati?';
  @override
  String get dakRechtop => 'In verticale (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Più tardi: $naam alle $tijd';
  @override
  String get heroAllesAan => 'Tutto avviato. Il resto va da sé.';
  @override
  String get statusStraks => 'Più tardi';
  @override
  String get statusVoorbij => 'Passato';
  @override
  String boilerKlok(String from, String to) =>
      'Scaldabagno: imposta il programmatore orario su $from⁠–⁠$to. Questo orario va bene per le prossime settimane.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Scaldabagno: imposta ora il programmatore orario su $from⁠–⁠$to.'
      '${clockChanged ? ' L’ora legale o solare è cambiata.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Fatto';
  @override
  String get boilerKlokSeizoen =>
      'Scaldabagno: troppo poco sole in queste settimane. Lascialo scaldare di notte.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Abbastanza sole oggi.' : 'Abbastanza sole domani.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Un po’ di sole per lo scaldabagno ${today ? 'oggi' : 'domani'}: il resto viene dalla rete.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Resta poco sole per lo scaldabagno ${today ? 'oggi' : 'domani'}: usa corrente dalla rete.';
  @override
  String stapVan(int n, int total) => 'Passo $n di $total';
  @override
  String besparingKop(String amount) => 'Circa $amount all’anno';
  @override
  String get besparingModelKort =>
      'Dal 2027, se lavatrice, lavastoviglie e asciugatrice vanno con la tua '
      'energia solare (famiglia media).';
  @override
  String get besparingModelExtra =>
      'Con uno scaldabagno elettrico o un’auto elettrica possono essere '
      '40⁠–⁠370 € all’anno.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Lavatrice, lavastoviglie e asciugatrice insieme possono spostare circa '
      '$kwh kWh all’anno nelle ore di sole. Un kWh che usi '
      'tu vale circa $gap in più di uno immesso in rete.';
  @override
  String get besparingAlgemeenExtra =>
      'Con uno scaldabagno elettrico o un’auto elettrica può essere molto di più.';
  @override
  String get wattPerPaneelKort =>
      'Watt per pannello (sul preventivo, es. 430)';
  @override
  String get codeGekopieerd => 'Codice copiato.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Il widget fa parte della versione completa.";
  @override
  String get beurtenVolledig =>
      "Il conteggio dei cicli fa parte della versione completa.";
  @override
  String get autoBoilerVolledig =>
      "Auto e acqua calda fanno parte della versione completa.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Fine della prova: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Dopo non arrivano più notifiche.";
  @override
  String get meldingenVolledig =>
      'Le notifiche fanno parte della versione completa.';
  @override
  String panelenNaar(bool north) => north
      ? 'Ora i pannelli sono rivolti a nord, come di solito in questo luogo.'
      : 'Ora i pannelli sono rivolti a sud, come di solito in questo luogo.';
  @override
  String avondmeldingAan(String hhmm) =>
      'La notifica della sera ora è attiva ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'ieri alle $tijd';

  @override
  String get wasmachine => 'Lavatrice';
  @override
  String get vaatwasser => 'Lavastoviglie';
  @override
  String get wasdroger => 'Asciugatrice';

  @override
  String eindtijd(String tijd) => 'Imposta l’ora di fine alle $tijd';
  @override
  String startOm(String tijd) => 'Accendi alle $tijd';
  @override
  String get momentVoorbij =>
      'Troppo tardi per un ciclo intero con il sole.';
  @override
  String get zetNuAan => 'Accendi ora';
  @override
  String get geenApparaten =>
      'Scegli in $instellingen → $grpApparaten quali elettrodomestici pianificare.';
  @override
  String get drogerNaThuiskomst =>
      'Pianifichiamo l’asciugatrice solo quando c’è qualcuno in casa. Secondo le tue impostazioni, nessuno è in casa nella parte più soleggiata della giornata.';
  @override
  String get alleenAlsThuis =>
      'Pianifichiamo questi elettrodomestici solo quando c’è qualcuno in casa. Secondo le tue impostazioni, nessuno è in casa nella parte più soleggiata della giornata.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Ancora troppo lontano per il timer. Impostalo domani, dalle $tijd.'
      : 'Ancora troppo lontano per il timer. Impostalo dalle $tijd.';
  @override
  String get timerMorgenochtend =>
      'Ancora troppo lontano per il timer. Impostalo domani mattina.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0ora', other: '$h\u00A0ore');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'mezz’ora';
    return '$h,5\u00A0ore';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Il momento migliore per i tuoi elettrodomestici';
  @override
  String get welkomUitleg =>
      "Al mattino l’app ti dice su quante ore impostare il timer. Se hai pannelli solari, nelle giornate di sole l’elettrodomestico va così con il tuo sole: la corrente dei tuoi pannelli. Se hai ore economiche, l’app te le indica.";
  @override
  String get welkomAutoBoiler => "Funziona anche per la tua auto elettrica e l’acqua calda.";
  @override
  String get besparingModel =>
      'Dal 2027 una famiglia media con pannelli solari risparmia circa '
      '10⁠–⁠70 € all’anno (stima) usando lavatrice, '
      'lavastoviglie e asciugatrice con la propria energia solare. Con uno '
      'scaldabagno elettrico o un’auto elettrica possono essere '
      '40⁠–⁠370 € all’anno.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Lavatrice, lavastoviglie e asciugatrice insieme possono spostare circa '
      '50⁠–⁠220 kWh all’anno nelle ore di sole. Un kWh che usi '
      'tu vale circa $gap in più di uno immesso in rete. Sono circa $perYear '
      'all’anno. Con uno scaldabagno elettrico o un’auto elettrica può essere '
      'molto di più.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => 'DKK $amount',
  };
  @override
  String get besparingZonderBedrag =>
      'Lavatrice, lavastoviglie e asciugatrice insieme possono spostare circa '
      '50⁠–⁠220 kWh all’anno nelle ore di sole. Quanto si '
      'risparmia dipende dalla differenza tra il prezzo della tua corrente e '
      'quanto ricevi per la corrente immessa in rete.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Con il vecchio regime ($scheme) la corrente che immetti in rete viene '
      'compensata con quella che prelevi. Usare il sole allora fa risparmiare '
      'poco in bolletta, finché il regime non finisce.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Hai ancora il vecchio regime ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Non è più aperto ai nuovi impianti. Attivalo se il tuo impianto ne fa ancora parte: così l’app ne tiene conto.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Attivo: l’app non dà più consigli sul denaro, perché con questo regime l’orario cambia poco la bolletta. Le ore di sole restano.';
  @override
  String get land => 'Paese';
  @override
  String get plaats => 'Località';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Paesi Bassi',
    Country.be => 'Belgio',
    Country.de => 'Germania',
    Country.at => 'Austria',
    Country.ch => 'Svizzera',
    Country.li => 'Liechtenstein',
    Country.lu => 'Lussemburgo',
    Country.gb => 'Regno Unito',
    Country.fr => 'Francia',
    Country.dk => 'Danimarca',
    Country.world => 'Altro Paese',
  };

  @override
  String get stap1Titel => 'Dove sono i tuoi pannelli?';
  @override
  String get stap1Uitleg => "Per il meteo e i prezzi dell’elettricità della tua zona. Niente indirizzo, niente GPS: basta una località vicina.";
  @override
  String get weerdataKort =>
      'Meteo: DWD (CC BY 4.0), convertito in energia solare da SunMoment.';
  @override
  String get opbrengstLink =>
      'La stima è giusta? Inserisci la produzione di ieri';
  @override
  String get ritmeVraag => 'Quanto spesso vuoi una notifica?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Circa 2 volte a settimana',
        NudgeRhythm.some => 'Circa 3 volte a settimana',
        NudgeRhythm.every => 'Ogni giorno di sole',
      };
  @override
  String get ritmeUitleg =>
      'L’app sceglie i giorni più soleggiati tra i prossimi. Una notifica vale per tutti i tuoi elettrodomestici.';
  @override
  String get meldingSub => 'Nei giorni più soleggiati.';
  @override
  String startRond(String tijd) => 'Parte verso le $tijd';
  @override
  String get thuiskomVraag => 'Di solito a che ora torna a casa qualcuno?';
  @override
  String get thuiskomWisselt => 'Dipende';
  @override
  String get thuiskomAnderUur => 'Altro orario…';
  @override
  String get thuiskomUitleg =>
      'Così il bucato è pronto quando torni, ancora con il sole. L’asciugatrice va solo quando c’è qualcuno in casa.';
  @override
  String proefNog(int days) => _plural(days, one: 'Prova gratuita: ancora $days giorno', other: 'Prova gratuita: ancora $days giorni');
  @override
  String proefEindigtOm(String tijd) =>
      "Prova gratuita: finisce oggi alle $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Prova gratuita: finisce domani alle $tijd";
  @override
  String get proefVoorbijTitel => 'La tua prova gratuita è finita';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Acquista' : 'Acquista a $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Già acquistato? Ripristina l’acquisto.";
  @override
  String get gekocht => 'Acquistato. Grazie per il tuo sostegno.';
  @override
  String get koopMislukt => 'L’acquisto non è riuscito. Riprova più tardi.';
  @override
  String get koopWacht =>
      'Il pagamento è ancora in elaborazione. Può volerci un po’.';
  @override
  String get winkelWeg =>
      'Il Play Store al momento non è raggiungibile. Apri il Play Store, controlla di aver effettuato l’accesso e riprova.';
  @override
  String get geenAankoop => "Nessun acquisto trovato su questo account Google. Hai acquistato con un altro account? Passa a quell’account nel Play Store e riprova.";
  @override
  String get huisTitel => 'Famiglia';
  @override
  String get huisUitleg =>
      'Collega i telefoni di casa. La scheda della settimana conta allora i cicli al sole di tutti, e vedi cosa ha già avviato qualcun altro. Tutto è cifrato: noi non possiamo leggerlo.';
  @override
  String get huisStart => 'Mostra il mio codice';
  @override
  String get huisCodeUitleg =>
      'Manda questo codice all’altro telefono e inseriscilo lì in $instellingen, poi $grpApp, poi $huisTitel, poi $huisHebCode. Non darlo a nessun altro: con il codice si vedono il tuo luogo e le tue impostazioni, e si può cambiare ciò che condividete.';
  @override
  String get huisCodeDelen => 'Condividi il codice';
  @override
  String get huisHebCode => 'Ho un codice';
  @override
  String get huisCodeVeld => 'Codice della tua famiglia';
  @override
  String get huisCodeFout =>
      'Questo codice non è valido. Tocca «$huisScan» e inquadra il codice QR sull’altro telefono, oppure copia il codice per intero e tocca «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'Questo è il codice di questo telefono. Inserisci il codice dell’altro telefono.';
  @override
  String get huisKoppelenMislukt =>
      'Il collegamento non è riuscito. Controlla la connessione a internet e riprova.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Negli appunti non c’è un codice della famiglia. Copia il codice per intero e incollalo di nuovo.';
  @override
  String get huisBezigBijwerken =>
      'Aggiornamento in corso…';
  @override
  String get huisPlakken => 'Incolla';
  @override
  String get huisKoppelen => 'Collega';
  @override
  String get huisWelGekoppeld => 'Collegato.';
  @override
  String get huisOntkoppelen => 'Scollega';
  @override
  String get huisOntkoppelenVraag =>
      'Scollegare? Gli altri telefoni non vedranno più i tuoi cicli. Quello che è già arrivato resta.';
  @override
  String get huisNietGekoppeld => 'Non collegato';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: codice di collegamento';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Non ancora collegato. Condividi il codice con l’altro telefono.'
      : 'Collegato a $others ${_plural(others, one: 'altro telefono', other: 'altri telefoni')}';
  @override
  String huisLaatst(String when) => 'Ultimo aggiornamento: $when';
  @override
  String huisBericht(String code) =>
      'Collega il tuo SunMoment al mio: $instellingen, poi $grpApp, poi $huisTitel, poi $huisHebCode. Non condividere questo codice con nessun altro.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      _plural(runs, one: 'Insieme: $runs ciclo con il tuo sole questa settimana', other: 'Insieme: $runs cicli con il tuo sole questa settimana');
  @override
  String get widgetProefVoorbij => 'Prova finita · apri SunMoment';
  @override
  String get volledigTitel => 'SunMoment versione completa';
  @override
  String get eenmalig => 'Un solo pagamento, nessun abbonamento.';
  @override
  String get geenPlaatsGevonden =>
      'Nessuna località trovata. Prova una città più grande lì vicino.';
  @override
  String get schattingBewolking =>
      'Qui la nostra fonte meteo non misura la luce del sole. Stimiamo il sole dalle nuvole, quindi è meno preciso.';
  @override
  String get aantalPanelen => 'Numero di pannelli';
  @override
  String get richting => 'In che direzione sono rivolti i pannelli?';
  @override
  List<String> get compass => const [
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SO',
    'O',
    'NO',
  ];
  @override
  List<String> get compassLong => const [
    'Nord',
    'Nord-est',
    'Est',
    'Sud-est',
    'Sud',
    'Sud-ovest',
    'Ovest',
    'Nord-ovest',
  ];
  @override
  String get tweedeKant => 'In che direzione è il secondo lato?';
  @override
  String get meerDakvlakken => 'Pannelli in più di una direzione';
  @override
  String get meerDakvlakkenUitleg =>
      'Per esempio est e ovest, oppure un tetto piano e uno inclinato.';
  @override
  String dakvlak(int n) => 'Falda $n';
  @override
  String get dakvlakToevoegen => 'Aggiungi una parte';
  @override
  String get dakvlakWeghalen => 'Togli questa parte';
  @override
  String get weergave => 'Aspetto';
  @override
  String get themaSysteem => 'Come il telefono';
  @override
  String get themaLicht => 'Chiaro';
  @override
  String get themaDonker => 'Scuro';
  @override
  String get verdelingVraag => 'Quanti pannelli ci sono su ogni lato?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'pannello', other: 'pannelli')} · '
      '$kant2: $n2 ${_plural(n2, one: 'pannello', other: 'pannelli')}';
  @override
  String get soortDak => 'Tipo di tetto';
  @override
  String get dakSchuin => 'Inclinato (${approx('35°')})';
  @override
  String get dakPlat => 'Piano (${approx('12°')})';
  @override
  String get dakSteil => 'Molto ripido (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Se rispondi, l’app calcola in modo più preciso per i tuoi pannelli. Quanti kWh hanno prodotto l’anno scorso? Lo trovi nell’app del tuo inverter.';
  @override
  String get jaarOpbrengstKort => 'kWh dell’anno scorso (facoltativo)';
  @override
  String get jaarOpbrengstFout =>
      'Inserisci un numero intero, per esempio 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'È un numero insolito per questi pannelli. Controlla il numero di zeri.';
  @override
  String get batterijVraag => 'Hai una batteria per la tua energia solare?';
  @override
  String get batterijNee => 'No';
  @override
  String get batterijThuis => 'Batteria domestica';
  @override
  String get batterijStekker => 'Batteria plug-in';
  @override
  String get batterijStekkerUitleg => 'Le hai tutte e due? Scegli entrambe.';
  @override
  String get stap3Titel => 'Quali elettrodomestici vuoi far andare con il sole?';
  @override
  String get timerVraag => 'Che timer ha la tua lavatrice?';
  @override
  String get timerVraagVaatwasser => 'Che timer ha la tua lavastoviglie?';
  @override
  String get zelfdeTimerVaatwasser =>
      'La lavastoviglie ha lo stesso timer della lavatrice';
  @override
  String get timerVraagDroger => 'Che timer ha la tua asciugatrice?';
  @override
  String get zelfdeTimerDroger =>
      'L’asciugatrice ha lo stesso timer della lavatrice';
  @override
  String get eigenApparaatToevoegen => 'Aggiungi un tuo elettrodomestico';
  @override
  String get eigenApparaatAanpassen => 'Il tuo elettrodomestico';
  @override
  String get eigenVoorbeelden => 'Scelta rapida:';
  @override
  String get eigenNaam => 'Nome';
  @override
  String get eigenNaamHint => 'Es. macchina del pane';
  @override
  String get eigenVermogen =>
      'Quanti watt? Guarda l’etichetta dell’apparecchio.';
  @override
  String get eigenDuur => 'Quanto dura?';
  @override
  String get eigenPiekDuur => 'Quanto dura la parte che consuma di più?';
  @override
  String get eigenPiekVraag => 'Quando consuma di più?';
  @override
  String get eigenPiekGelijk => 'Più o meno uguale per tutto il tempo';
  @override
  String get eigenPiekBegin => 'Soprattutto all’inizio (quando scalda)';
  @override
  String get eigenTimerVraag => 'Che timer ha?';
  @override
  String get eigenWegVraag => 'Può andare quando non c’è nessuno in casa?';
  @override
  String get eigenNietVoor =>
      'Non per stufe, piani cottura, friggitrici o ferri da stiro: non devono restare accesi senza qualcuno vicino.';
  @override
  String get weghalen => 'Rimuovi';
  @override
  String get wijzigingenBewaren => 'Salvare le modifiche?';
  @override
  String get weggooien => 'Scarta';
  @override
  String get voorbeeldEbike => 'Batteria e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Deumidificatore';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0ora', other: '$h\u00A0ore');
    final ms = _plural(m, one: '$m\u00A0minuto', other: '$m\u00A0minuti');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs e $ms';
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
  String get timerKlaarOver => 'Fine tra … h';
  @override
  String get timerStartOver => 'Avvio tra … h';
  @override
  String get timerEindtijd => clockTexts('Ora di fine (es. finisce alle 14:00)');
  @override
  String get timerGeen => 'Nessun timer';
  @override
  String get timerBereik => 'Fino a quante ore arriva il timer?';
  @override
  String get thuisVraag =>
      'Di giorno c’è di solito qualcuno in casa per accendere gli elettrodomestici?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Sì: l’app sceglie il momento più soleggiato della giornata per ogni '
          'elettrodomestico. Lo accendi tu, oppure usi il timer. Anche '
          'l’asciugatrice può andare di giorno.'
      : 'No: per lavatrice e lavastoviglie l’app ti dice come impostare il timer, così '
          'vanno con il sole mentre sei fuori. L’asciugatrice aspetta che tu '
          'torni: è più sicuro essere in casa mentre va. Con la notifica della '
          'sera sai già dalla sera prima come impostare il timer.';
  @override
  String get infoStekkerTitel => 'Cosa sono i pannelli plug-in?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'I pannelli solari plug-in (o da balcone) sono pochi pannelli che '
      'si collegano direttamente a una presa. ${general ? 'Quanti watt sono permessi cambia da Paese a Paese.' : 'Insieme possono erogare al massimo $watts watt.'}\n\n'
      'In «$omvormerVraag» scegli quanti watt può erogare il tuo kit. Hai '
      'anche pannelli sul tetto? Allora questo vale solo per i pannelli '
      'plug-in, non per il tetto.';
  @override
  String get infoBatterijTitel => 'Batteria domestica o batteria plug-in?';
  @override
  String get infoBatterij =>
      'Batteria domestica: una batteria grande (spesso da 5 a 15 kWh) '
      'collegata da un installatore. Accumula gran parte della tua energia '
      'solare del giorno.\n\n'
      'Batteria plug-in: una batteria più piccola (spesso da 1 a 3 kWh) '
      'che si collega direttamente a una presa. Di solito eroga al massimo 800 '
      'watt. Quanti watt sono permessi cambia da Paese a Paese.\n\n'
      'Puoi averle tutte e due. Allora scegli entrambe.\n\n'
      'Cosa cambia per l’app? Con una batteria domestica il momento conta '
      'meno: la batteria accumula già l’energia in più. Con solo una batteria '
      'plug-in scegliere il momento conviene ancora: una lavatrice assorbe '
      'circa 2.000 watt mentre scalda, molto più di quanto eroghi la batteria.\n\n'
      'Blackout? Una batteria alimenta la casa solo se è stata installata con un’uscita di backup. Chiedi al tuo installatore.';
  @override
  String get infoThuisTitel => 'Perché questa domanda?';
  @override
  String get infoThuis =>
      'La tua risposta cambia il piano così:\n\n'
      '• Sì: l’app sceglie il momento più soleggiato per ogni '
      'elettrodomestico. Lo accendi tu, oppure usi il timer.\n\n'
      '• No: per lavatrice e lavastoviglie l’app ti dice come impostare il timer, '
      'così vanno con il sole mentre sei fuori. L’app pianifica '
      'l’asciugatrice solo per quando sei in casa: è più sicuro. Con la '
      'notifica della sera sai già dalla sera prima come impostare il timer.\n\n'
      '• Di giorno anche il frigorifero, il router e gli altri apparecchi usano la corrente del sole. '
      'Così ne resta meno per la lavatrice. '
      'Con qualcuno in casa questo consumo è più alto: l’app conta circa 400\u00A0watt, altrimenti 250\u00A0watt. '
      'Per questo l’app pianifica con un po’ più di prudenza.';
  @override
  String get auto2Vraag => "Ricarichi a casa anche una seconda auto elettrica?";
  @override
  String get auto2ThuisVraag => "Quando è a casa la seconda auto durante il giorno?";
  @override
  String get auto2Uitleg =>
      "La seconda auto riceve il sole che resta mentre la prima si ricarica. Le ore economiche e la notifica restano per la prima auto.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Seconda auto: imposta la corrente di ricarica su $amps\u00A0A, dalle $from alle $to. Circa $kwh\u00A0kWh dal tuo tetto.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Seconda auto: è a casa lo stesso? Allora dalle $from alle $to a $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Seconda auto: oggi dopo la prima auto resta troppo poco sole."
      : "Seconda auto: domani dopo la prima auto resterà troppo poco sole.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: imposta la wallbox o l’app dell’auto su $amps A (corrente di ricarica), dalle $from alle $to. Circa $kwh kWh dal tuo tetto.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Auto e acqua calda'
          : (car ? 'Auto elettrica' : 'Acqua calda');
  @override
  String get autoNiet =>
      'Auto: oggi non c’è più abbastanza sole. Ricarica quando ti è comodo.';
  @override
  String get autoVoorbij =>
      'Auto: per oggi il sole è finito. Ricarica quando ti è comodo.';
  @override
  String get boilerVoet =>
      "Poca acqua calda in inverno? Aggiungi una seconda fascia di notte. Non impostare lo scaldabagno sotto i 60 °C.";
  @override
  String get autoVraag => 'Ricarichi un’auto elettrica a casa?';
  @override
  String get autoGeen => 'No';
  @override
  String get auto1Fase => 'Sì, monofase (1\u00A0fase)';
  @override
  String get auto3Fasen => 'Sì, trifase (3\u00A0fasi)';
  @override
  String get ampVraag =>
      "Con quanti ampere per fase si ricarica la tua auto? Scegli il valore più basso tra auto e wallbox.";
  @override
  String get boilerVraag =>
      'Hai uno scaldabagno con programmatore orario o una pompa di calore con serbatoio dell’acqua calda?';
  @override
  String get boilerGeen =>
      "No, o non lo so";
  @override
  String get boilerElektrisch => 'Scaldabagno elettrico';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Bollitore solare con resistenza elettrica';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Pompa di calore con serbatoio dell’acqua calda e un suo programma orario";
  @override
  String get ja => 'Sì';
  @override
  String get nee => 'No';
  @override
  String get meldingKnop => 'Avvisami nei giorni di sole';
  @override
  String get zonderMelding => 'Mostra il mio piano';
  @override
  String get verder => 'Avanti';
  @override
  String get terug => 'Indietro';
  @override
  String get klaar => 'Fatto';

  @override
  String get instellingen => 'Impostazioni';
  @override
  String get meldingen => 'Notifiche';
  @override
  String get ochtendmelding => 'Notifica del mattino';
  @override
  String get tijdOchtendmelding => 'Ora della notifica del mattino';
  @override
  String get tijdAvondmelding => 'Ora della notifica della sera';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Scegli un’ora dalle 16:00 in poi. Scompare a mezzanotte; poi il piano è nell’app.');
  @override
  String get avondmelding => 'Notifica della sera: piano per domani';
  @override
  String get privacyBronnen => 'Privacy e fonti';
  @override
  String get privacyTekst =>
      'Non serve un account e l’app non ci manda niente che possiamo leggere. Riceviamo solo i messaggi di feedback che ci mandi tu.\n\nPer il meteo è il telefono stesso a chiedere una previsione (dati di servizi meteorologici come il tedesco DWD). La previsione è per il tuo punto, e l’app la combina con i tuoi pannelli, il tuo tetto e i tuoi elettrodomestici. In tutti i Paesi l’app chiede prima ai nostri file meteo su Bunny.net (un’azienda europea). Per mantenere privata la tua posizione, lì il telefono scarica il meteo di una regione ampia, poi è il telefono stesso a scegliere la previsione per il tuo punto, un quadrato di circa 10\u00A0km. Così nessuno sa dove abiti, e la previsione resta locale. Se i nostri file meteo non rispondono, un telefono Android chiede a Bright Sky e in quel caso invia la tua posizione, arrotondata a una zona di circa 10 km. Come per ogni richiesta su Internet, il servizio meteo interpellato vede il tuo indirizzo IP.\n\nSu un iPhone o un iPad l’app chiede il meteo solo ai nostri file meteo su Bunny.net, in tutti i Paesi.\n\nSenza collegamento, tutte le tue impostazioni restano sul telefono. Se colleghi la tua famiglia, i tuoi cicli passano cifrati attraverso il nostro piccolo script su Bunny.net; noi non possiamo leggerli. Se colleghi la tua famiglia, partono cifrate anche le impostazioni della tua casa (come località, tetto, elettrodomestici e contratto), così un familiare può riprenderle con un solo pulsante. Noi non possiamo leggerle. Viene trasmesso anche quale elettrodomestico hai segnato oggi come «Già fatto». Non conta mai come risparmio.\n\nCon un contratto dinamico il telefono scarica da Bunny.net anche il file dei prezzi della tua zona di prezzo. In Australia (tranne Australia Occidentale e Territorio del Nord) è il file della tua regione del NEM. In Danimarca, se scegli il tuo gestore di rete, scarica anche il suo file delle tariffe. La tua località non viene inviata. A ogni richiesta, anche su Android, il servizio vede il tuo indirizzo IP, come per qualsiasi sito web.';
  @override
  String get privacyTekstKoppelen =>
      "Se colleghi un contatore, un inverter o una batteria, il telefono li legge solo finché l’app è aperta: di solito direttamente sulla tua rete Wi-Fi, per alcune marche tramite il servizio del produttore, con una chiave che crei tu lì. Quella chiave va solo a quel produttore, non a noi. Se colleghi anche la tua famiglia, l’indirizzo del dispositivo (senza chiave) e le sue misurazioni viaggiano cifrati.";
  @override
  String get privacyVerklaring => 'Informativa sulla privacy completa';
  @override
  String get ossLicenties => 'Licenze open source';
  @override
  String get weerdataLicentie => 'Licenza dei dati meteo (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Le notifiche sono disattivate per SunMoment. Attivale nelle impostazioni dell’app.';

  @override
  String klaarRond(String tijd) => 'finisce verso le $tijd, quando torni';

  @override
  String get gedaan => 'Avviato';
  @override
  String get widgetMeerApparaten => 'Altri elettrodomestici';
  @override
  String mijlpaal(int n) =>
      'Traguardo: il tuo ciclo numero $n con la tua energia solare.';
  @override
  String zonweek(int n) => n == 0
      ? 'Ancora nessun ciclo con il tuo sole questa settimana'
      : _plural(n, one: '$n ciclo con il tuo sole questa settimana', other: '$n cicli con il tuo sole questa settimana');
  @override
  String get huisVol =>
      'Questa famiglia è al completo: può avere 8 telefoni. I vecchi telefoni non scollegati contano ancora per 90 giorni. Non vuoi aspettare? Tocca «$huisNieuweCode» e invia il nuovo codice agli altri.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Ora non puoi pagare? Usa SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "Usare SunMoment gratis";
  @override
  String get gratisVragenUitleg =>
      "Tutti meritano di usare con intelligenza il proprio sole o le ore economiche, anche quando per un periodo i soldi scarseggiano. Ogni kWh della tua energia solare che usi tu è un kWh che non prendi dalla rete. Per questo puoi usare SunMoment anche gratis. Hai accesso a tutto su questo telefono, senza che ti chiediamo nulla.";
  @override
  String get gratisVragenUitleg2 =>
      "Più avanti le cose vanno meglio? Puoi sempre acquistare la versione completa o lasciare una mancia ($instellingen → $volledigTitel). Così aiuti anche chi non può permettersela.";
  @override
  String get gratisVragenJa =>
      "Usa gratis";
  @override
  String get gratisGekozen =>
      "Stai usando SunMoment gratis. Siamo contenti che tu ci sia.";
  @override
  String get gratisGekozenKort =>
      "Stai usando SunMoment gratis.";
  @override
  String get tochKopen =>
      "Acquista comunque";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Puoi acquistare SunMoment adesso?";
  @override
  String get gratisVraagTekst =>
      "Usi SunMoment gratis da un po’. Adesso puoi pagarlo? Con un acquisto aiuti l’app ad andare avanti, e anche chi non può pagare. Continuare gratis va benissimo; non cambia nulla.";
  @override
  String get gratisDoorgaan =>
      "Continua gratis";
  @override
  String get nietMeerVragen =>
      "Non chiedere più";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Meteo: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Meteo: KNMI e servizio meteorologico tedesco (DWD)";
  @override
  String get knmiBron => "Fonte: KNMI, CC BY 4.0, modificato";
  @override
  String bronBewerkt(String bron) =>
      "Fonte: $bron, modificato";
  @override
  String weerKortVan(String namen) => 'Meteo: $namen';
  @override
  String get dmiBron => "Fonte: DMI, CC BY 4.0, modificato";
  @override
  String get ecmwfBron =>
      'Questo servizio si basa su dati e prodotti dell’European Centre for Medium-Range Weather Forecasts (ECMWF). Fonte: www.ecmwf.int, licenza CC BY 4.0, modificati da SunMoment. L’ECMWF non risponde di errori o lacune nei dati, della loro disponibilità o di danni derivanti dal loro uso.';
  @override
  String get noaaBron => "Fonte: NOAA (HRRR), modificato";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Scegli la tua marca";
  @override
  String get koppelMerkNietInProef =>
      "Questa marca non fa parte di questa prova. L’app non la legge. Scollegala qui.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment ha disattivato questa marca a distanza, per ora. L’app ora non legge questo dispositivo. Appena la marca torna attiva, riprende da sola; non devi fare nulla.";
  @override
  String get koppelNieuwereVersie =>
      "Questi collegamenti vengono da una versione più recente dell’app. Aggiorna l’app per modificarli.";
  @override
  String get koppelModbusWaarschuwing =>
      "Leggi questo prima di attivare Modbus. Modbus non ha password. Se è attivo, qualsiasi apparecchio della tua rete di casa, anche quello di un ospite o uno infetto, può leggere il tuo inverter e, su molti modelli, anche cambiarne le impostazioni. Scegli «sola lettura» se il tuo apparecchio ce l’ha. Non aprire nel router nessuna porta verso questo apparecchio. Se una wallbox o un gestore di energia usa già Modbus, chiedi prima al tuo installatore. Disattiva di nuovo Modbus quando non usi più il collegamento: scollegare in SunMoment non lo fa. Hai dubbi? Lascialo spento; l’app funziona anche senza collegamento.";
  @override
  String get koppelModbusZelfAan =>
      "Lo attivo io";
  @override
  String get koppelModbusUit =>
      "Disattiva di nuovo Modbus sul tuo apparecchio quando non lo usi più.";
  @override
  String get koppelTesterMededeling =>
      "Stai provando una versione di prova. Questa marca non è ancora stata provata su un apparecchio vero. L’app legge solo valori misurati e non invia impostazioni. Se devi attivare qualcosa sul tuo apparecchio, leggi prima l’avviso a quel passaggio e disattivalo di nuovo dopo la prova se non vuoi tenerlo. Non disattivare mai una password per questa prova. Se qualcosa va storto o hai dubbi: fermati e scrivici un’e-mail. Partecipare è gratuito e volontario; puoi smettere quando vuoi.";
  @override
  String get koppelVerslagUitleg =>
      "Con «Invia rapporto di prova» invii a Gala Apps: marca, modello, firmware, porta e valori misurati arrotondati. Nessun indirizzo IP e nessun numero di serie. Vediamo anche il nome e l’indirizzo e-mail o il numero con cui lo invii. Lo usiamo per migliorare il collegamento e per registrare che una marca funziona su un apparecchio vero. Cancelliamo il tuo messaggio al più tardi dopo 12 mesi; il rapporto lo conserviamo senza il tuo nome e il tuo indirizzo. Inviarlo è volontario; inviandolo dai il tuo consenso. Per revocare o cancellare: scrivici una mail.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Come lo chiama la tua marca?";
  @override
  String get timerMerkIntro =>
      "Dai libretti che abbiamo letto. Tocca la tua marca.";
  @override
  String timerMerkNaam(String naam) =>
      "Nel libretto si chiama «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "Scegli nell’app: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "Questa macchina si regola a passi di mezz’ora.";
  @override
  String get timerMerkStapUur =>
      "Questa macchina si regola a passi di un’ora.";
  @override
  String timerMerkMax(String uren) =>
      "Puoi impostarla fino a $uren in anticipo.";
  @override
  String timerMerkMin(String uren) =>
      "Il tempo più breve è $uren.";
  @override
  String get timerMerkBron =>
      "Questo viene dal libretto o dalla pagina di assistenza della marca. Un altro modello può funzionare in modo diverso. In quel caso guarda il libretto della tua macchina.";
  @override
  String get timerHulpMerkNiet =>
      "La tua marca non c’è? Ogni marca lo chiama a modo suo. Guarda il libretto della macchina.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Solo se c’è qualcuno in casa";
  @override
  String get thuisAlleenUit =>
      "Può funzionare con il timer quando sei fuori.";
  @override
  String get thuisAlleenAan =>
      "Così pianifichiamo l’elettrodomestico solo quando c’è qualcuno in casa. In un giorno in cui sei fuori, aspetta che tu torni.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: accendi poco prima di uscire. Sole: ${approxPercent(pct)} (al rientro ${approxPercent(later)}). Fallo solo se è sicuro per questo elettrodomestico.";
  @override
  String zodraThuis(String name) =>
      "$name: accendi appena torni a casa. Ogni ora più tardi c’è meno sole.";
  @override
  String get avondMaaktNietUit =>
      "Quando torni a casa, il sole è quasi sparito. Allora non importa a che ora accendi qualcosa.";
  @override
  String get eerderWegHint =>
      "Esci prima? Fai arrivare la notifica più presto.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: oggi di giorno non c’è nessuno in casa."
      : "$names: domani di giorno non c’è nessuno in casa.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Domani c’è qualcuno in casa ed è previsto sole."
      : "${const ['Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato', 'Domenica'][weekday - 1]} c’è qualcuno in casa ed è previsto sole.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "In «$tegel» risulta che ${const ['il lunedì', 'il martedì', 'il mercoledì', 'il giovedì', 'il venerdì', 'il sabato', 'la domenica'][weekday - 1]} di giorno c’è qualcuno in casa.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Nel fine settimana sei in casa? Indicalo in «$tegel». Così pianifichiamo anche l’asciugatrice in quei giorni."
      : "Nel fine settimana sei in casa? Indicalo in «$tegel». Così in quei giorni pianifichiamo anche gli apparecchi che vanno solo quando c’è qualcuno in casa.";
  @override
  String get weekendInstellen => "Imposta il fine settimana";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "La tua batteria plug-in è piena verso le $tijd. Quello che accendi dopo va col sole che altrimenti andrebbe in rete.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Scelto dall’app: la tua batteria plug-in ${kw == null ? '' : 'si carica e si scarica fino a $kw kW e '}dà corrente alla casa quando serve. Dà sempre la stessa quantità? Allora il momento dopo che è piena conta ancora di più.";
  @override
  String get accuStekkerGrootteVraag =>
      "Quanto è grande la tua batteria plug-in?";
  @override
  String get accuStekkerZonderGrootte =>
      "Senza la capacità, l’app non può dire quando è piena. La trovi nell’app o nel manuale della batteria.";
  @override
  String get accuStekkerHint =>
      "Inserisci la capacità e l’app ti dirà quando è piena.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calcolato senza la tua batteria plug-in. Per questo qui non c’è un importo. Inserisci la capacità in $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Con la batteria plug-in conta come risparmio quanto la casa preleva in meno dalla rete rispetto allo stesso ciclo in un momento qualsiasi (avvio tra le $van e le $tot). L’app lo calcola ogni mezz’ora, batteria compresa.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Nei giorni di sole il tuo sole e le ore economiche di solito indicano lo stesso momento: verso mezzogiorno. Così questo piano ti aiuta anche con un contratto dinamico.";
  @override
  String voorproefGeld(String money) =>
      "Con la tua tariffa vale ${approx(money)} all’anno.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Con la tua tariffa dal $year vale ${approx(money)} all’anno.";
  @override
  String get voorproefZonderKosten =>
      "Paghi costi di immissione? Inseriscili e l’app li conta.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'In 4 giorni su 5 i tuoi pannelli hanno prodotto al massimo ${_art('il', pct)} in più o in meno del previsto. Lo mostrano i dati di ${_plural(dagen, one: '$dagen giorno', other: '$dagen giorni')} che hai inserito.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Ricarichi un’auto elettrica a casa o hai uno scaldabagno? Consumano molta corrente. Allora l’app ti dice anche le ore più economiche per usarli.'
      : boiler
      ? 'Ricarichi un’auto elettrica a casa o hai uno scaldabagno? Consumano molta corrente. Allora l’app li pianifica anche sul tuo sole.'
      : 'Ricarichi un’auto elettrica a casa? Allora l’app ti dice anche quando ricaricare costa meno.';
  @override
  String get grootTijdschakelaar =>
      'Imposti l’orario una volta sola. Va bene per le prossime settimane.';
  @override
  String kanAltijdBij(String group) =>
      'Puoi sempre cambiarlo in $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: puoi ricaricare dalle $from alle $to, a $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Caricamento della tua giornata…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Trascina lo schermo verso il basso per riprovare.";
  @override
  String get verouderdOnlineVervolg =>
      "Non devi fare nulla: la nuova previsione arriverà da sola. Fino ad allora il piano è meno affidabile.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Impossibile leggere le impostazioni";
  @override
  String get instellingenOnleesbaarTekst =>
      "L’app ora non riesce a leggere le tue impostazioni. Riprova. Non funziona? Allora configura di nuovo l’app. Puoi anche mandarci un rapporto.";
  @override
  String get opnieuwInstellen =>
      "Configura di nuovo";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'La Corsica non è ancora inclusa. Lì le regole per l’energia che immetti in rete sono diverse da quelle della Francia continentale.';
  @override
  String get tariefBandUitleg =>
      'L’app calcola il tuo risparmio con il tuo prezzo delle ore economiche qui sopra, non con questo prezzo.';
  @override
  String get tariefBandLeeg =>
      'Inserisci qui sopra il tuo prezzo delle ore economiche e di quelle care.';
  @override
  String get tariefUurUitleg =>
      'Quanto paghi in media per kWh, con tasse e IVA. Quindi non solo quello che si aggiunge al prezzo di borsa.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Fino al $jaar compreso avevi ancora lo scambio sul posto. Ciò che hai fatto allora conta solo per i costi di immissione."
      : "Fino al $jaar compreso avevi ancora lo scambio sul posto. Ciò che hai fatto allora non conta in denaro.";
  @override
  String get koopPuntAuto => "Ricarica dell’auto nelle ore economiche";
  @override
  String get koopPuntKlein => "Quando la tua energia solare basta per ricaricare e per i piccoli apparecchi";
  @override
  String get proefNietGestartKort => "Prova gratuita non ancora iniziata";
  @override
  String get proefWachtGoedkeuring =>
      "La prova gratuita è ancora in attesa di approvazione. È l’account di un bambino? Allora un genitore deve prima dire di sì sul proprio dispositivo. Non paghi nulla.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Oggi" : "Domani"} dalle $van alle $tot il prezzo di borsa è sotto zero. Eppure c’è un momento che costa ancora meno, perché in quelle ore i costi di rete sono più alti.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Il prezzo di borsa è sotto zero adesso, fino alle $tot. Eppure c’è un momento che costa ancora meno, perché in quelle ore i costi di rete sono più alti.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "In Germania il prezzo di borsa è sotto zero ${isToday ? "oggi" : "domani"} $uren.";
  @override
  String get deMeestalNl => "Nei Paesi Bassi di solito è così.";
  @override
  String get deMeestalBe => "In Belgio di solito è così.";
  @override
  String get deAdviesDynamisch =>
      "Con il tuo contratto dinamico, in quelle ore meglio non immettere in rete. Se serve, spegni l’inverter nella sua app. Usa gli apparecchi grandi in quelle ore.";
  @override
  String get deAdviesVast =>
      "Con un prezzo fisso o lo scambio sul posto non devi fare nulla. Usa semplicemente la tua energia solare.";
  @override
  String deGoedkoopst(String uren) =>
      "Secondo il prezzo tedesco, le tre ore più economiche sono $uren. Di solito sono le più economiche anche per te.";
  @override
  String get deBron =>
      "In base al prezzo di borsa tedesco, non al tuo prezzo. Fonte: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Fonte: prezzo di borsa tedesco, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Anche in Austria il prezzo di borsa può allora scendere sotto zero.";
  @override
  String get deKanOokCh =>
      "Anche in Svizzera il prezzo di borsa può allora scendere sotto zero.";
  @override
  String get deKanOokCz =>
      "Anche in Cechia il prezzo di borsa può allora scendere sotto zero.";
  @override
  String get de51Nieuw =>
      "Gli impianti più recenti potrebbero non ricevere alcun compenso per l’energia immessa in quelle ore. Usa o accumula allora la tua energia solare.";
  @override
  String get de51Mogelijk =>
      "Il tuo impianto è entrato in funzione il 25 febbraio 2025 o dopo? Allora potresti non ricevere alcun compenso per l’energia immessa in quelle ore. Usa o accumula allora la tua energia solare.";
  @override
  String get deNieuwVraag =>
      "Impianto entrato in funzione il 25 febbraio 2025 o dopo";
  @override
  String get deNieuwUitleg =>
      "Allora potresti non ricevere alcun compenso per l’energia immessa nelle ore con prezzo di borsa sotto zero.";
  @override
  String de60Voorstel(String watt) =>
      "Proposta: il 60% della potenza, $watt. Gli impianti nuovi senza contatore intelligente spesso non possono immettere di più. Modificalo se per te è diverso.";
  @override
  String get deVanaf2027Vraag =>
      "Impianto entrato in funzione il 1º gennaio 2027 o dopo";
  @override
  String get deVanaf2027Uitleg =>
      "Allora spesso puoi immettere al massimo il 50% della potenza, invece del 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Proposta: il 50% della potenza, $watt. Gli impianti in funzione dal 2027 spesso non possono immettere di più finché non c’è un contatore intelligente con unità di controllo. Modificalo se per te è diverso.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Proposta: il 50% della potenza, $watt. Gli impianti da 20\u00A0kWp in su in funzione dal 2027 spesso non possono immettere di più, nemmeno con un contatore intelligente. Modificalo se per te è diverso.";
  @override
  String get netUrenTitel =>
      "Ore di rete economiche (§ 14a, modulo 3)";
  @override
  String get netUrenUitleg =>
      "Hai dal tuo gestore di rete una tariffa di rete variabile nel tempo per la pompa di calore, la wallbox o la batteria domestica? Scegli il tuo gestore di rete. Se non è nell’elenco, inserisci le ore economiche dal suo listino.";
  @override
  String get netUrenOpRekening =>
      'Sulla bolletta della luce cerca «Netzbetreiber». Può essere un’azienda diversa dal tuo fornitore.';
  @override
  String get netUrenZoek =>
      'Cerca per nome o luogo';
  @override
  String get netUrenOmgeving =>
      'Nella tua zona';
  @override
  String get netUrenAlle =>
      'Tutti i gestori di rete';
  @override
  String netUrenVanafDag(String datum) =>
      "${_prep('Dal', datum)} la tua tariffa di rete dipende dall’ora. L’app pianifica allora nelle ore più economiche.";
  @override
  String get netUrenZelf =>
      'L’app non ha le ore di questa azienda. Inseriscile tu dal listino prezzi.';
  @override
  String get netUrenToevoegen =>
      "Aggiungi ore";
  @override
  String get netUrenGeen =>
      "Non inserito";
  @override
  String get deAdviesEigenApp =>
      "Guarda la tua app dei prezzi; se lì il prezzo è negativo, meglio non immettere in rete.";
  @override
  String get gbMeterOpGmt => 'Il mio contatore resta sull’ora GMT tutto l’anno';
  @override
  String get gbWintertijdUren =>
      "Alcuni contatori restano sull’ora invernale (GMT) tutto l’anno. Allora d’estate le tue ore economiche iniziano un’ora più tardi sull’orologio. Controlla la bolletta o chiedi al tuo fornitore.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "La tua batteria si carica più lentamente di quanto producono i tuoi pannelli. Già verso le $tijd una parte del tuo sole va in rete: un buon momento per i tuoi apparecchi.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Acqua calda: troppo poco sole in queste settimane. Lascia che la pompa di calore segua il suo programma.";
  @override
  String get warmtepompBoilerVoet =>
      "La tua pompa di calore ha un programma che ogni tanto scalda l’acqua più del solito (contro la legionella, un batterio)? Lascialo attivo.";
  @override
  String get boilerBalkonDal =>
      "Scaldabagno: il tuo pannello da balcone è troppo piccolo per lo scaldabagno. Lascialo scaldare nelle tue ore economiche.";
  @override
  String get boilerBalkonEenPrijs =>
      "Scaldabagno: il tuo pannello da balcone è troppo piccolo per lo scaldabagno. L’orario non cambia la bolletta.";
  @override
  String get boilerBalkonNacht =>
      "Scaldabagno: il tuo pannello da balcone è troppo piccolo per lo scaldabagno. Lascialo scaldare di notte.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "È una stima: l’app non sa quanto è carica la tua batteria. Controlla il livello di carica e inseriscilo nell’app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Avanza oggi: ${approxKwh(kwh)} per i grandi elettrodomestici.'
      : 'Avanza domani: ${approxKwh(kwh)} per i grandi elettrodomestici.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Se non può aspettare: tieni d’occhio la batteria.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Domani l’ora non conta';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Domani la tua batteria non riceve quasi sole.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Nel contratto c’è scritto «dinamico», o l’app del tuo fornitore mostra un prezzo per ogni ora o quarto d’ora? Allora scegli «$contractUur».";
  @override
  String get contractUurWel =>
      "L’app scarica ogni giorno i prezzi orari della tua zona e ti dice quando i tuoi elettrodomestici costano meno.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "L’orologio del tuo telefono non è giusto. Imposta l’ora su automatico nelle impostazioni del telefono e gli orari dell’app saranno corretti.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'La notifica della sera non è arrivata ${_plural(n, one: 'una volta', other: '$n volte')} negli ultimi giorni. Spesso il telefono ferma l’app per risparmiare batteria.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funziona quando le notifiche sono attive ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (orologio della macchina non ancora spostato? Allora $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Spiegazione: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Questo numero riguarda il luogo dove vivevi prima e qui non conta. Quando sai quanto hanno prodotto qui i tuoi pannelli in un anno, inseriscilo.";
  @override
  String get wegVervangVraag =>
      "Hai già programmato questo viaggio. Vuoi sostituirlo con quello nuovo?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Non è stato possibile preparare il tuo piano in questo momento. Non dipende dalla connessione a Internet. Riprova.";
  @override
  String get autoNietMorgen =>
      "Auto: domani non ci sarà abbastanza sole per ricaricare. Ricarica quando ti è comodo.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "La tua batteria: domani sera ${approxKwh(kwh)}${ochtend ? ', basta fino al mattino' : tot == null ? '' : ', basta fino alle $tot circa'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: domani sera con la batteria, dalle $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Domani la tua tariffa bassa vale tutto il giorno. L’ora non conta.';
  @override
  String get frSeizoenUren =>
      'In Francia le tue ore economiche possono cambiare tra estate e inverno. Controllale in bolletta quando cambia la stagione (1º aprile e 1º novembre).';
  @override
  String get landVraagPerioden =>
      'La tua bolletta mostra un prezzo per kWh diverso per P1, P2 e P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'oggi $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tariffa bioraria";
  @override
  String get tariefTijdvakken => "Tariffa multioraria";
  @override
  String get tariefNachtLaag => "Tariffa notturna molto bassa";
  @override
  String get tariefMiddag => "Ore di mezzogiorno più economiche";
  @override
  String get tariefNetUren => "Tariffa di rete per fascia oraria";
  @override
  String get salderenNaam => "scambio sul posto";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Riscatta un codice';
  @override
  String get huisTeGroot =>
      'C’è troppo da condividere. Per ora chi vive con te non vede i nuovi cicli di questo telefono. Riprova più tardi.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Alle $tijd hai indicato il livello: circa $kwh\u00A0kWh. Da lì l’app calcola con quel valore.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Alle $tijd la tua batteria collegata indicava circa $kwh\u00A0kWh. Da lì l’app calcola con quel valore.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Il momento migliore per i tuoi elettrodomestici: con il tuo sole o nelle ore economiche."
          : zon
              ? "Il momento migliore per i tuoi elettrodomestici: con il tuo sole."
              : "Il momento migliore per i tuoi elettrodomestici: nelle ore economiche.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag un lavaggio può avere ${approxKwh(kwhDag)} di sole, ${isToday ? 'oggi' : 'domani'} ${approxKwh(kwhNu)}. ${isToday ? 'Oggi' : 'Domani'} non c’è un buon momento di sole per i tuoi elettrodomestici; quel giorno probabilmente sì.";
  @override
  String get regelNaVensterZon =>
      "Non ci sta più nella parte più soleggiata della giornata. Dopo, il sole copre ancora gran parte del ciclo; quanto, è indicato sopra.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Quando accendere?";
  @override
  String get inAgendaBestand =>
      "Condividi come file di calendario";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Questo confronto è un po’ a favore del tuo contratto: l’app ha messo questi cicli proprio nelle sue ore economiche.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Gli orari sono quelli di casa.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'I termini o l’informativa sulla privacy sono cambiati. Si trovano in $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Condividi le ore economiche (es. da stampare)";
  @override
  String get koelkastTitel =>
      "Ore economiche per i prossimi 7 giorni";
  @override
  String get koelkastVoet =>
      "Le ore fisse del tuo contratto elettrico. Tramite SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Mancano i prezzi orari di oggi. Controlla la connessione a internet e riprova.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Scegli prima il tuo Paese.";
  @override
  String get adStekkerTelt =>
      "Contano anche i pannelli plug-in.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Per il meteo della tua zona. Niente indirizzo, niente GPS: basta una località vicina.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Quando accendi un elettrodomestico, tocca «$timer» o «$aan»: così viene contato qui.';
  @override
  String get dagenWeerLanger =>
      'Le giornate si allungano già di nuovo.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Questo numero riguarda i tuoi pannelli di prima e ora non conta. Quando sai quanto producono in un anno i pannelli di adesso, inseriscilo.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Anche i cicli precedenti contano con i tuoi prezzi di oggi. Se i prezzi cambiano, cambia anche questo importo.";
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
      'Rimanda gli elettrodomestici a ${isTomorrow ? 'domani' : weekdagLang(weekday)}: '
      'più sole quel giorno, nella finestra $venster '
      '(${onzeker ? 'ancora incerto' : 'stima'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Probabilmente non ci sarà molto più sole '
      '${isToday ? 'nei prossimi giorni' : 'nei giorni successivi'}. Se '
      'non puoi aspettare, ${isToday ? 'oggi' : 'domani'} nella finestra '
      '$venster è la tua occasione migliore (in parte con il tuo sole).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Aspetta fino a ${weekdagLang(weekday)}${onzeker ? ' (ancora incerto)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Giorno migliore per i tuoi apparecchi: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      "Il salvataggio non è riuscito. Il telefono è pieno? Libera un po’ di spazio e riprova.";
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'dalle $van alle $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Grazie. La previsione resta così.";
  @override
  String get terugbetaaldBewaard => "Le tue impostazioni e il tuo registro restano.";
  @override
  String allesWissenBewaar(String knop) =>
      "Non si può annullare. Vuoi conservare i tuoi dati? Allora tocca prima «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "Vengono cancellate anche le tue altre case: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Questo telefono esce anche dalla tua famiglia. Gli altri conservano i loro dati.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vuoi continuare a ricevere notifiche? Tocca qui o apri l’app. Altrimenti le notifiche si fermano da sole.";
  @override
  String get laatsteVoorStilLente =>
      "Dopo ne riceverai al massimo un’altra, quando in primavera torna il sole.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Le batterie sono cariche ${_art('al', a)} e ${_art('al', b)}.";
  @override
  String get kanaalLopend =>
      "Cicli in corso";
  @override
  String get kanaalLopendUitleg =>
      "Mentre un apparecchio è in funzione: a che ora finisce";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: finisce verso le $tijd";
  @override
  String get snelWanneerKort =>
      "Quando?";
  @override
  String get snelWanneerLang =>
      "Lavatrice: quando?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Impostazioni → Batteria → Avvio app → SunMoment → disattiva «Gestisci automaticamente» e attiva tutti gli interruttori.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Impostazioni → App → SunMoment → Utilizzo batteria dell’app → scegli «Senza restrizioni».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Impostazioni → Batteria → Impostazioni di risparmio energetico → Gestione batteria app → SunMoment → attiva «Consenti attività in background».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Tieni premuta l’icona di SunMoment → Info app → Batteria → Ottimizzazione batteria → scegli «Non ottimizzata».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Cosa puoi fare";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Confronta il tuo prezzo con un’offerta con ore economiche, usando i tuoi numeri.";
  @override
  String get eenPrijsTipsUitleg =>
      "Come consumare meno elettricità, con la fonte.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Solo una prova: le tue impostazioni restano come sono.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "L’app non riesce a leggere questo file. Scegli un file creato da SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Domenica: giorno migliore della settimana per il bucato";
  @override
  String get weekKeuzeUitleg =>
      "Una notifica la domenica sera, solo se un giorno è chiaramente più soleggiato.";
  @override
  String get kanaalOverzicht =>
      "Riepiloghi";
  @override
  String get kanaalOverzichtUitleg =>
      "La domenica sera il giorno migliore della settimana per il bucato, e il primo del mese il tuo mese con il tuo sole";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Ieri: previsti $verwacht, reali $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Ieri l’app prevedeva $verwacht. Non sa quanto hanno prodotto davvero i tuoi pannelli.";
  @override
  String get recordSindsBegin =>
      "Probabilmente il giorno più soleggiato da quando usi l’app.";
  @override
  String recordSinds(String datum) =>
      "Probabilmente il giorno più soleggiato ${_prep('dal', datumEind(datum))}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notifica quando il prezzo è basso";
  @override
  String get prijsMeldingUitleg =>
      "Al massimo una al giorno, solo di giorno.";
  @override
  String get prijsMeldingNegatief =>
      "Prezzo di borsa sotto 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Il tuo prezzo sotto $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Inserisci il tuo prezzo per kWh per scegliere anche un tuo limite.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Prezzo di borsa sotto 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Quanto paghi in quelle ore dipende dal tuo contratto.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Prezzo basso: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "In quelle ore il tuo prezzo scende sotto $grens per kWh, compresi imposte, oneri e margine del fornitore.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Il telefono non è riuscito a salvare la chiave del tuo contatore in questo momento. Riprova tra poco.";
  @override
  String get nietBewaard =>
      "Il telefono non è riuscito a salvarlo ora. Riprova tra poco.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Oggi la tua batteria non riceve quasi sole.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Fatto: i pannelli ora danno $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Controllo: le regole nell’app sono ancora giuste? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Controllo: quali marche da collegare sono disattivate per ora? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regole dove vivi";
  @override
  String get regelsUitleg =>
      "Queste sono le regole che valgono per il tuo luogo. Per ognuna vedi la fonte e quando l’abbiamo controllata.";
  @override
  String get regelsGeen =>
      "L’app non ha regole proprie per il tuo luogo. Calcola con quello che inserisci tu.";
  @override
  String get regelsVerouderd =>
      "Alcune regole per il tuo luogo non sono state controllate da tempo. Torneranno dopo un aggiornamento dell’app.";
  @override
  String get regelBesparing =>
      "Quanto fa risparmiare un kWh del tuo sole";
  @override
  String get regelRegeling =>
      "Regime per l’immissione in rete";
  @override
  String get regelOudeRegeling =>
      "Vecchio regime per l’immissione in rete";
  @override
  String get regelPiek =>
      "Tariffa di rete sul tuo consumo più alto";
  @override
  String get regelSpitsuren =>
      "Ore di punta sulla rete";
  @override
  String get regelStekker =>
      "Pannelli plug-in";
  @override
  String get regelFeestdagen =>
      "Festivi con fascia economica";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "L’elenco di quest’anno non è ancora uscito. Fino ad allora l’app considera un festivo come un normale giorno lavorativo.";
  @override
  String regelTarief(String naam) =>
      "Tariffa $naam";
  @override
  String regelNagekeken(String datum) =>
      "Controllato ${_prep('il', datum)}";
  @override
  String get regelStatusGeldt =>
      'Vale ora';
  @override
  String get regelStatusBesloten =>
      'Deciso, non ancora in vigore';
  @override
  String regelVanaf(String datum) =>
      "Vale ${_prep('dal', datum)}";
  @override
  String get regelKloptNiet =>
      "Non è corretto?";
  @override
  String regelFeedback(String id) =>
      "La regola $id non è corretta.\nCosa c’è di diverso?\nConosci la fonte ufficiale? Metti qui il link:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Misurato dal tuo contatore, nelle ore suggerite: $kwh dal tuo sole.";
  @override
  String get gemetenAlleenOpen =>
      "Misurato solo mentre Oggi era aperto. La stima sopra conta tutte le ore.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Una settimana con poco sole. Quando arriva una giornata di sole, la vedrai qui.";
  @override
  String stekkerMinderDan(int watts) =>
      "Qui il tuo kit deve fornire in tutto meno di $watts watt.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Il telefono non è riuscito a leggere la chiave del tuo contatore in questo momento. Riprova tra poco: il collegamento resta com’è.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Qui i pannelli non si possono collegare a una presa con la spina. Solo un elettricista abilitato può collegarli in modo fisso.";
  @override
  String get stekkerRegelsOnbekend =>
      "Non conosciamo le regole per i kit solari da balcone nel tuo Paese. Quanti watt sono ammessi e se puoi collegarlo alla presa per conto tuo cambia da Paese a Paese. Controlla le regole locali prima di collegarlo.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Il tuo Shelly ha una password? Allora per ora l’app non può leggerlo. Lascia attiva la password.";
  @override
  String get koppelStapHuawei =>
      "Chiedi al tuo installatore di attivare Modbus TCP nel dongle o nell’inverter Huawei. L’app legge soltanto.";
  @override
  String get koppelStapSungrow =>
      "Chiedi al tuo installatore di attivare Modbus TCP nel tuo Sungrow WiNet-S, oppure usa la porta LAN dell’inverter. Scrivi qui l’indirizzo IP.";
  @override
  String get koppelStapOpenDtu =>
      "Lascia attiva la lettura senza password nelle impostazioni di sicurezza di OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Attiva la modalità locale nell’app AP EasyPower. L’app legge tramite la porta 8050.";
  @override
  String get koppelStapMarstek =>
      "Attiva l’Open API nell’app Marstek. Se non funziona, chiedi all’assistenza Marstek. Scrivi qui l’indirizzo IP della batteria.";
  @override
  String get koppelStapHomey =>
      "Attiva l’API locale nelle impostazioni del tuo Energy Dongle nell’app Homey. Lì trovi anche l’indirizzo IP. L’app legge solo un contatore senza crittografia, come nei Paesi Bassi e in Belgio.";
  @override
  String get koppelStapSparky =>
      "L’API locale è attiva dal firmware 95 (Flint: 105). Puoi controllarlo nell’app Chargee: Profile → My House → Local API. L’app legge solo un contatore senza crittografia, come nei Paesi Bassi e in Belgio.";
  @override
  String get koppelStapSmartGateways =>
      "Collega il gateway alla tua rete Wi-Fi come indica il manuale di Smart Gateways. Scrivi qui l’indirizzo IP del gateway; lo trovi nel tuo router. L’app legge la porta 82.";
  @override
  String get koppelStapEcoTracker =>
      "Scrivi qui l’indirizzo IP del tuo EcoTracker; lo trovi nel tuo router. Nessuna connessione? Controlla nell’app everHome che Lokaler HTTP-Server sia attivo.";
  @override
  String get aqKoppelStapAdres =>
      "Scrivi qui l’indirizzo IP di questo dispositivo; lo trovi nel tuo router. L’app legge soltanto.";
  @override
  String get aqKoppelStapGoEController =>
      "Nell’app go-e, attiva l’API HTTP v2 locale del tuo Controller. Scrivi qui l’indirizzo IP del Controller. L’app legge soltanto la rete e i pannelli.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Scrivi l’indirizzo IP della tua SmartEVSE. L’app legge il contatore che nel menu si chiama EV METER; se è su Disabled, non c’è potenza da leggere.";
  @override
  String aqKoppelMenu(String pad) =>
      "Nel menu del produttore: $pad. In un’altra lingua può avere un nome diverso.";
  @override
  String get koppelStapEvcc =>
      "Scrivi qui l’indirizzo IP del dispositivo su cui gira evcc; lo trovi nel router. L’app legge da evcc la tua batteria domestica, i tuoi pannelli e quanto sta caricando ora la tua wallbox, porta 7070. Non comanda nulla. Se evcc ha un contatore di rete, l’app legge anche ciò che misura.";
  @override
  String get koppelStapIammeter =>
      "Collega il tuo IAMMETER alla tua rete Wi-Fi. Scrivi qui il suo indirizzo IP; lo trovi nel router. L’app legge solo la potenza, senza il cloud di IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "In IoTaWatt chiama Grid la serie del tuo allaccio alla rete e Solar quella dei tuoi pannelli. Attiva «Allow negative values» per Grid, così l’app vede quando immetti in rete. Il tuo IoTaWatt ha una password? Allora l’app per ora non può leggerlo. Tieni la password.";
  @override
  String get koppelStapEchonet =>
      "Scrivi qui l’indirizzo IP del tuo controller HEMS, della tua batteria domestica o del tuo inverter; lo trovi nel router. L’app chiede tramite ECHONET Lite cosa fanno ora i tuoi pannelli, la tua batteria domestica e il tuo contatore. Non comanda nulla.";
  @override
  String get koppelStapAmsReader =>
      "Dai al tuo AMS reader un indirizzo fisso nel router e scrivi qui quell’indirizzo IP. L’app legge la potenza direttamente dal lettore, senza cloud. Una password sul lettore può restare attiva.";
  @override
  String get koppelShellyKanalen =>
      "Somma tutti i canali";
  @override
  String get koppelShellyKanalenHulp =>
      "Il tuo Shelly ha più canali. Insieme misurano tutta la casa? Attiva questa opzione. Un canale misura solo i pannelli o un solo apparecchio? Lasciala disattivata.";
  @override
  String get koppelTekenOm =>
      "Inverti più e meno";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "L’acquisto è legato al tuo Account Apple. Un familiare con un proprio account deve fare un acquisto a parte.";
  @override
  String get koopAccountGoogle =>
      "L’acquisto è legato al tuo account Google. Un familiare con un proprio account deve fare un acquisto a parte.";
  @override
  String get geldTerugIos =>
      "Non ti convince? Puoi chiedere il rimborso ad Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Prova non ancora iniziata · apri SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Collega il tuo contatore o inverter (sperimentale)';
  @override
  String get koppelProefUitleg =>
      'Novità: l’app legge soltanto, nella tua rete Wi-Fi. Un rapporto di prova ci aiuta.';
  @override
  String get koppelStuurVerslag =>
      'Invia rapporto di prova';
  @override
  String get koppelVerslagVraag =>
      'Funziona. Vuoi aiutarci? Invia il breve rapporto di prova. Non contiene indirizzi né numeri di serie.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (stimato)';
  @override
  String get heleDagUren => 'tutto il giorno';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "La tua elettricità costa meno in orari fissi. Senza l’app, un elettrodomestico spesso va proprio in quelle ore economiche. Per questo qui non c’è un importo. Inserisci in $instellingen → $stroomEnPrijs i prezzi al kWh delle tue fasce; così l’app calcola l’importo.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Pannelli sotto la neve";
  @override
  String get sneeuwUitleg =>
      "Oggi l’app non conta sul sole e non userà questo giorno per imparare quanto producono i tuoi pannelli.";
  @override
  String get sneeuwGezet =>
      "Pannelli sotto la neve: oggi l’app non conta sul sole.";
  @override
  String get buurDelen => "Dillo a un vicino con i pannelli";
  @override
  String get buurTekst =>
      "SunMoment ti dice quando far andare lavatrice e lavastoviglie con la tua energia solare.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Ora $kw\u00A0kW in più.";
  @override
  String vorigeWeekOpZon(int n) =>
      "La settimana scorsa: ${_plural(n, one: 'una volta', other: '$n volte')} con il tuo sole.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Contatore";
  @override
  String get koppelGroepOmvormer =>
      "Inverter";
  @override
  String get koppelGroepBatterij =>
      "Batteria";
  @override
  String get koppelBatterijViaOmvormer =>
      "La tua batteria è collegata all’inverter (per esempio BYD)? Allora collega l’inverter. Mostra anche la batteria.";
  @override
  String get koppelIpNakijken =>
      "Controlla anche che l’indirizzo IP sia giusto. Lo trovi nel router o nell’app del dispositivo.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Non risponde, mentre l’altro tuo dispositivo risponde. È acceso, o il router gli ha dato un altro indirizzo IP?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Attenzione: secondo il suo orologio questa misura è delle $tijd. Il dispositivo riceve ancora dati, e il suo orologio è giusto?";
  @override
  String get koppelPoortDicht =>
      "Il dispositivo c’è, ma non fa entrare l’app. Probabilmente il collegamento è ancora spento.";
  @override
  String get koppelNacht =>
      "Ora è buio. Alcuni inverter dormono e non rispondono. Riprova di giorno.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Per un contatore P1 con la nuova API (v2). Tocca Prova. Poi premi il pulsante sul contatore P1 quando l’app lo chiede.";
  @override
  String get koppelDrukKnop =>
      "Ora premi brevemente il pulsante sul tuo contatore P1. L’app sta aspettando.";
  @override
  String get koppelKnopTeLaat =>
      "Il pulsante non è stato premuto. Tocca di nuovo Prova.";
  @override
  String get koppelCertFout =>
      "Questo dispositivo non riesce a dimostrare di essere un vero contatore HomeWizard. L’app non ci parla.";
  @override
  String get koppelSleutelWeg =>
      "L’app non può più leggere il tuo contatore. Tocca Prova e premi di nuovo il pulsante.";
  @override
  String get koppelStapKostal =>
      "Chiedi al tuo installatore di attivare Modbus/SunSpec (TCP) nel tuo inverter KOSTAL. Scrivi qui l’indirizzo IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Altro sull’acquisto";
  @override
  String get liveMinderZon =>
      "Ora i tuoi pannelli producono meno del previsto.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Il tuo inverter segnala un guasto. Guarda nella sua app o chiama il tuo installatore.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Cosa farebbe una batteria domestica?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Con una batteria da $size\u00A0kWh: circa ${oneOrRange(low, high)}\u00A0kWh al giorno dalla batteria per la tua casa, nei prossimi $n giorni.";
  @override
  String get batterijCheckGeen =>
      "Nei prossimi giorni avanza troppo poco sole per caricare una batteria.";
  @override
  String get batterijCheckUitleg =>
      "Una stima dalle previsioni meteo e dai consumi con cui calcola l’app (90% utilizzabile, 89% di rendimento). Non è un consiglio d’acquisto e non dice nulla sul rientro dell’investimento.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Dai chilometri";
  @override
  String get autoKmVeld =>
      "Chilometri tra due ricariche";
  @override
  String get autoVerbruikVeld =>
      "Consumo della tua auto (kWh per 100\u00A0km, sul display dell’auto)";
  @override
  String get autoTweeAutos =>
      "Due auto su una sola wallbox? Somma quello che caricano.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Ecco come appare una giornata (esempio)";
  @override
  String get voorbeeldLabel =>
      "Esempio, non la tua casa";
  @override
  String voorbeeldDag(String from, String to) =>
      "Una giornata di sole. Il momento migliore per i tuoi apparecchi è tra le $from e le $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: accendila alle $at";
  @override
  String get voorbeeldUitleg =>
      "Ecco come appare Oggi. Dopo la configurazione l’app calcola con il tuo luogo, i tuoi pannelli e i tuoi apparecchi. Gli importi compaiono solo con i tuoi dati.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Presa smart (Shelly)";
  @override
  String get stekkerUitleg =>
      "Accendi un apparecchio con una presa Shelly nella tua rete Wi-Fi. Solo quando premi il pulsante, mai da sola. Non per l’asciugatrice. Fai funzionare un apparecchio solo se è sicuro. Funziona solo con un apparecchio che dopo un’interruzione di corrente riprende da solo il programma già scelto. Provalo prima.";
  @override
  String stekkerAdres(String name) =>
      "Indirizzo della presa per $name";
  @override
  String get stekkerKnop =>
      "Accendi con la presa";
  @override
  String get stekkerFout =>
      "La presa non ha risposto. Accendi tu l’apparecchio.";
  @override
  String get stekkerWachtwoord =>
      "Password della presa (solo se ne hai impostata una)";
  @override
  String get stekkerFoutWachtwoord =>
      "La presa chiede una password, oppure la password è sbagliata. Accendi tu l’apparecchio.";
  @override
  String get stekkerFoutGeweigerd =>
      "La presa non si accende: si è protetta da sola (troppa potenza, troppo calore o un guasto di tensione). L’apparecchio non è acceso.";
  @override
  String stekkerTimer(int minutes) =>
      "La presa è accesa, ma un timer sulla presa la spegnerà da sola tra $minutes min. Se il tuo programma dura di più, disattiva quel timer nell’app Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Questa presa comunica solo in modo protetto (HTTPS, come le nuove Shelly). L’app non può ancora farlo su iPhone e iPad. Accendi tu l’apparecchio.";
  @override
  String get stekkerFoutAnder =>
      "A questo indirizzo risponde un dispositivo diverso da prima. Non è stato acceso nulla. Se è la tua nuova presa, inserisci di nuovo l’indirizzo.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Altro inverter SunSpec";
  @override
  String get koppelStapSma =>
      "Chiedi al tuo installatore di attivare Modbus nel tuo inverter SMA. Dopo, l’app legge senza password. Scrivi qui l’indirizzo IP.";
  @override
  String get koppelStapSolarEdge =>
      "Chiedi al tuo installatore di attivare Modbus TCP nel tuo inverter SolarEdge; funziona solo con un cavo di rete. Può collegarsi un solo dispositivo alla volta. L’app prova da sola le porte 1502 e 502.";
  @override
  String get koppelStapSunSpec =>
      "Chiedi all’installatore di attivare Modbus TCP (SunSpec). Digli che l’app legge soltanto.";
  @override
  String get koppelStapVictron =>
      "Sullo schermo del tuo Victron GX: Settings → Integrations → Modbus TCP Server → attivo. Scegli sola lettura se puoi sceglierla.";
  @override
  String get koppelStapZendure =>
      "Nell’app Zendure aggiungi HEMS e poi chiudilo. Così si attiva l’API locale.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Fatto: la batteria ora è carica ${_art('al', pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "La batteria sarà piena verso le $tijd; accendi gli apparecchi dopo.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Collega il contatore o l’inverter";
  @override
  String get koppelIntro =>
      "Hai un contatore intelligente o un inverter sulla rete Wi-Fi? Allora l’app mostra quanto produci davvero adesso. Solo lettura, solo a casa.";
  @override
  String get koppelZoeken =>
      "Ricerca dei contatori che si annunciano nella rete Wi-Fi…";
  @override
  String get koppelZoekOpnieuw =>
      "Cerca di nuovo";
  @override
  String get koppelNietsGevonden =>
      "Nessun contatore si annuncia nella rete Wi-Fi. La maggior parte delle marche non lo fa: scegli la marca qui sotto.";
  @override
  String get koppelKiesMerk =>
      "Oppure scegli la marca";
  @override
  String get koppelIpAdres =>
      "Indirizzo IP";
  @override
  String get koppelIpHulp =>
      "Lo trovi nell’app del router o sul piccolo schermo dell’apparecchio. Ha questo aspetto: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Prova";
  @override
  String get koppelBewaar =>
      "Salva";
  @override
  String get koppelOntkoppel =>
      "Scollega";
  @override
  String koppelLaatstGezien(String tijd) =>
      "visto l’ultima volta alle $tijd";
  @override
  String get koppelNogNietGezien =>
      "non ancora visto";
  @override
  String koppelGeluktTerug(String kw) =>
      "Fatto: il contatore dice che ora immetti $kw\u00A0kW in rete.";
  @override
  String get koppelStapHomeAssistant =>
      "In Home Assistant, crea un token di accesso a lunga durata nel tuo profilo → Sicurezza e incollalo qui sotto. Scrivi l’indirizzo IP del tuo Home Assistant (porta 8123). L’app legge la rete, i pannelli e la batteria come li conosce la tua dashboard Energia. Meglio creare per questo un utente a parte senza diritti di amministratore.";
  @override
  String get koppelStapYouless =>
      "Scrivi l’indirizzo IP del tuo YouLess; lo trovi nel router. L’app legge la potenza direttamente dal YouLess, senza cloud. C’è una password? Allora l’app non può leggerlo, perché non fa il login. Lascia attiva la password.";
  @override
  String get koppelStapEsphome =>
      "Scrivi l’indirizzo IP del tuo SlimmeLezer o di un altro lettore P1 ESPHome. Il web server di ESPHome deve essere attivo; sullo SlimmeLezer lo è di serie. L’app legge solo la potenza.";
  @override
  String get koppelStapPowerfox =>
      "Scrivi l’indirizzo IP del tuo poweropti e, qui sotto, l’ID del dispositivo che trovi sull’etichetta. Il collegamento locale funziona solo con il servizio a pagamento powerfox PRO e il firmware v2.02.07 o successivo.";
  @override
  String get koppelStapWattwaechter =>
      "Scrivi l’indirizzo IP del tuo WattWächter. Hai attivato la sicurezza dell’API? Allora incolla qui sotto il token di lettura da Einstellungen → API-Sicherheit. Se non dà potenza, sblocca prima il PIN del tuo contatore.";
  @override
  String get koppelStapSmaMeter =>
      "Scrivi l’indirizzo IP del tuo SMA Energy Meter o Sunny Home Manager. Il contatore invia da solo le sue misure nella tua rete; il router deve lasciar passare il multicast.";
  @override
  String get koppelStapFritz =>
      "Scrivi l’indirizzo IP del tuo FRITZ!Box (di solito 192.168.178.1) e un utente FRITZ!Box con il permesso Smart Home; meglio crearne uno a parte. L’app legge solo quello che misura il tuo FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Scrivi l’indirizzo IP del tuo dispositivo Tasmota. Per una presa, lascia vuoto Valore. Per un lettore IR sul contatore, scrivi il nome dal tuo script, per esempio SML.Power_curr. Se c’è una password web, inseriscila.";
  @override
  String get koppelStapGoodwe =>
      "Attiva Modbus TCP nell’app SEMS+; l’inverter deve essere connesso a internet. Se non funziona, chiedi al tuo installatore. Scrivi qui l’indirizzo IP del tuo inverter. L’app legge soltanto.";
  @override
  String get koppelStapAnker =>
      "Nell’app Anker, attiva Modbus TCP nelle impostazioni per terze parti (Three-Party Control). Scrivi qui l’indirizzo IP della tua Solarbank o del tuo Smart Meter. Funziona con Solarbank Max, XE e 4 E5000 Pro, non con Solarbank 1, 2 o 3.";
  @override
  String get koppelStapPeblar =>
      "Nella pagina web della tua Peblar, crea un token per l’API locale nelle impostazioni avanzate e incollalo qui sotto. Scrivi qui l’indirizzo IP della wallbox. Firmware 1.6 o successivo.";
  @override
  String get koppelStapGoE =>
      "Nell’app go-e, attiva l’API HTTP locale v2. Scrivi qui l’indirizzo IP della tua wallbox. L’app legge solo se l’auto sta caricando e a che velocità.";
  @override
  String get koppelStapNrgkick =>
      "Nell’app NRGkick, attiva l’API locale. Scrivi qui l’indirizzo IP. Se hai impostato un nome utente e una password per l’API, inseriscili.";
  @override
  String get koppelStapKebaP30 =>
      "Chiedi al tuo installatore di attivare l’interfaccia UDP con il DIP switch DSW1.3 nella wallbox. Scrivi qui l’indirizzo IP. Non usare Modbus allo stesso tempo.";
  @override
  String get koppelStapKebaP40 =>
      "Nell’app KEBA eMobility, attiva Modbus TCP. Scrivi qui l’indirizzo IP della tua wallbox. Non usare l’interfaccia UDP allo stesso tempo.";
  @override
  String get koppelStapCfos =>
      "Scrivi l’indirizzo IP del tuo cFos Power Brain. Se la pagina web ha una password, inserisci utente e password.";
  @override
  String get koppelStapWarp =>
      "Scrivi l’indirizzo IP della tua wallbox WARP. L’app legge il contatore integrato; una WARP senza contatore non dà potenza.";
  @override
  String get koppelStapSessy =>
      "Scrivi l’indirizzo IP del tuo Sessy e il nome utente e la password stampati sul dongle. L’app legge la carica e la potenza della batteria.";
  @override
  String get koppelStapSessyP1 =>
      "Scrivi l’indirizzo IP del tuo dongle Sessy P1 e il nome utente e la password stampati sul dongle. L’app legge quanto prelevi dalla rete e quanto immetti.";
  @override
  String get koppelStapFenecon =>
      "Scrivi l’indirizzo IP del tuo FEMS. L’interfaccia di lettura è inclusa in FEMS. Hai cambiato la password ospite? Allora inserisci quella nuova qui sotto.";
  @override
  String get koppelStapIndevolt =>
      "Nell’app Indevolt, attiva l’interfaccia locale (HTTP). Scrivi qui l’indirizzo IP della tua batteria.";
  @override
  String get koppelStapEcoflow =>
      "Attiva Modbus TCP per il tuo EcoFlow STREAM, come descrive EcoFlow. Scrivi qui l’indirizzo IP dell’unità principale del tuo sistema. L’app legge soltanto.";
  @override
  String get koppelStapBluetti =>
      "Attiva Modbus TCP nella pagina web del tuo BLUETTI. Scrivi qui l’indirizzo IP. L’app legge soltanto.";
  @override
  String get koppelStapBluettiMeter =>
      "Attiva Modbus TCP nella pagina web del tuo BLUETTI S Meter. Scrivi qui l’indirizzo IP. L’app legge soltanto.";
  @override
  String get koppelStapHomevolt =>
      "Chiedi all’assistenza Tibber di attivare l’interfaccia locale del tuo Homevolt. Poi scrivi qui l’indirizzo IP e la password della pagina web del tuo Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Perché tramite il tuo installatore?";
  @override
  String get koppelWaaromZo =>
      "Perché serve?";
  @override
  String get koppelWaaromSma =>
      "Su SMA, Modbus è disattivato di fabbrica. Si può attivare solo con un accesso da installatore, nello stesso menu delle impostazioni di rete, che SMA protegge in più con il codice Grid Guard. Per questo lo fa il tuo installatore. Dopo, l’app legge senza password.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec si trova nelle impostazioni avanzate del tuo KOSTAL. Non sono aperte al proprietario: l’accesso come installatore richiede il codice di servizio dell’installatore. Dopo, l’app legge senza password.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP è disattivato di fabbrica. Si attiva in SolarEdge Go, l’app per installatori, nel menu di messa in servizio dell’inverter. Per questo lo chiedi al tuo installatore.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Buono a sapersi: un inverter SolarEdge accetta una sola connessione Modbus alla volta, e solo via cavo di rete. Se una batteria domestica, un gestore di energia, evcc o un’altra app la usa già, può collegarsi solo uno dei due: l’app o quel sistema. L’app dirà allora che non raggiunge l’inverter. In quel caso collega piuttosto quel sistema (l’app legge anche evcc e Home Assistant) o un contatore separato, per esempio P1 o Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "La porta 502 per Modbus TCP è disattivata di fabbrica sul WiNet-S, e Sungrow consiglia di attivare solo ciò che serve. Sungrow non dice se il proprietario può farlo da solo; il tuo installatore sì.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP si attiva nell’app SEMS+. GoodWe non dice se si può con un normale account da proprietario. Se non ci riesci, può farlo il tuo installatore. L’app legge soltanto.";
  @override
  String get koppelWaaromKebaP30 =>
      "Il DIP switch è dentro la wallbox. Per raggiungerlo bisogna aprire l’involucro, e dietro c’è la tensione di rete. È un lavoro da elettricista: non aprire la wallbox per conto tuo.";
  @override
  String get koppelWaaromHomevolt =>
      "L’interfaccia locale di Homevolt è disattivata di fabbrica. Solo l’assistenza Tibber può attivarla; prima verifica se è possibile per la tua batteria. Poi scegli tu una password per la pagina web del tuo Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox apre l’interfaccia locale del poweropti solo con il servizio a pagamento PRO. Senza PRO l’app non può leggere il tuo poweropti, nemmeno con l’ID dispositivo giusto.";
  @override
  String get koppelWaaromHomeAssistant =>
      "L’app legge soltanto. Con un token di un utente a parte senza diritti di amministratore, l’app non ha più accesso del necessario. Se vuoi smettere, elimina quel token o quell’utente in Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Dice all’app quanto immetti in rete o prelevi dalla rete in questo momento.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Dice all’app quanto producono ora i tuoi pannelli.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Dice all’app quanto è carica la tua batteria.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Dice all’app se la tua auto sta caricando.";
  @override
  String get koppelZoekMerk =>
      "Cerca la tua marca";
  @override
  String get koppelZoekGeen =>
      "Nessuna marca trovata.";
  @override
  String get koppelZoekViaHub =>
      "La tua marca non c’è? Se usi evcc o Home Assistant, collega piuttosto quello: leggono molte altre marche.";
  @override
  String get koppelGHomeWizardVraag =>
      "Hai un contatore HomeWizard o una Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "L’app non può leggere direttamente i dispositivi HomeWizard. Leggi già il tuo HomeWizard nel tuo Home Assistant o in evcc? Allora collega quello: l’app legge lì il tuo contatore.";
  @override
  String get koppelGHomeWizardAndere =>
      "Oppure collega un altro lettore P1 che l’app conosce:";
  @override
  String get koppelKlaarToken =>
      "Tieni pronti: l’indirizzo IP e un token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Tieni pronti: l’indirizzo IP e la password.";
  @override
  String get koppelKlaarLogin =>
      "Tieni pronti: l’indirizzo IP, il nome utente e la password.";
  @override
  String get koppelKlaarApparaatId =>
      "Tieni pronti: l’indirizzo IP e l’ID dispositivo dell’etichetta.";
  @override
  String get koppelVraagModbusAan =>
      "Chiedi al tuo installatore se Modbus TCP è attivo.";
  @override
  String get koppelSolarEdgeBezet =>
      "Un altro sistema usa già la connessione Modbus? Il tuo SolarEdge ne accetta una sola alla volta, e solo via cavo di rete.";
  @override
  String get koppelStapKostalKsem =>
      "Nella pagina web del tuo KOSTAL Smart Energy Meter, attiva «TCP Slave» per Modbus e salva le impostazioni. Se non ci riesci, chiedi al tuo installatore. Scrivi qui l’indirizzo IP del tuo KSEM. L’app legge soltanto. Lascia disattivata la crittografia (TLS) di Modbus; l’app legge sulla porta 502.";
  @override
  String get koppelStapNeurio =>
      "Scrivi l’indirizzo IP del tuo sensore Neurio o Generac PWRview; lo trovi nel router. L’app legge il sensore nella tua rete, senza account.";
  @override
  String get koppelStapSolakon =>
      "Il tuo Solakon ONE deve essere nella tua rete, con Modbus TCP attivo. Scrivi qui il suo indirizzo IP; lo trovi nel router. L’app vede la rete elettrica solo se è collegato un contatore Solakon. L’app legge soltanto.";
  @override
  String get koppelStapSunEnergyXt =>
      "Nell’app SunEnergyXT, attiva la modalità locale della tua batteria. Scrivi qui l’indirizzo IP della tua batteria; lo trovi nell’app SunEnergyXT. L’app ascolta soltanto e non invia nulla alla batteria. Una prova può durare fino a 11 secondi. Finché la modalità locale è attiva, l’app SunEnergyXT non può comandare la batteria e le modifiche della strategia tramite il cloud sono bloccate. Disattiva di nuovo la modalità locale per annullare.";
  @override
  String get koppelLoginFout =>
      "Il dispositivo non accetta la password o il token. Controllalo, scrivilo di nuovo e tocca Prova.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Dopo una password sbagliata il tuo FRITZ!Box blocca gli accessi per un po’. Aspetta qualche minuto, controlla la password e tocca Prova.";
  @override
  String get koppelFritzStrooilicht =>
      "Il FRITZ!Smart Energy 250 vede luce diffusa. Controlla che sia dritto e ben fissato sulla porta ottica del contatore.";
  @override
  String get koppelFritzGeenWaarden =>
      "Il FRITZ!Smart Energy 250 in questo momento non riceve valori dal tuo contatore. È sulla porta ottica del contatore? Riprova tra un minuto.";
  @override
  String get koppelSolakonMeter =>
      "Contatore Solakon o pinza amperometrica collegati";
  @override
  String get koppelStekkerVraag =>
      "Che cosa c’è dietro questa presa? L’app usa una presa solo per pannelli da balcone, mai come tuo allacciamento alla rete.";
  @override
  String get koppelStekkerBalkon =>
      "Pannelli da balcone";
  @override
  String get koppelStekkerAnders =>
      "Altro";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Buono a sapersi: finché la modalità locale è attiva, non puoi più comandare la batteria con l’app SunEnergyXT. Se disattivi di nuovo la modalità locale, puoi farlo di nuovo, ma allora questa app non può più leggere la batteria.";
  @override
  String get koppelStapMennekes =>
      "Chiedi al tuo installatore di attivare nella tua wallbox il server Modbus TCP per i sistemi di gestione dell’energia. Scrivi qui l’indirizzo IP della tua wallbox. Funziona con AMTRON 4You 500 e 4Business 700. L’app legge soltanto.";
  @override
  String get koppelWaaromMennekes =>
      "Secondo la guida rapida di MENNEKES, solo un elettricista qualificato può attivare il server Modbus TCP nella wallbox. Per questo lo chiedi al tuo installatore.";
  @override
  String get koppelStapSolarAssistant =>
      "L’API locale di SolarAssistant richiede una password locale: impostala in «Configuration → Configure local access». Scrivi qui l’indirizzo IP del tuo SolarAssistant e incolla qui sotto un token del tuo SolarAssistant. L’app legge soltanto.";
  @override
  String get koppelStapSunStrong =>
      "Scrivi qui l’indirizzo IP del tuo PVS5 o PVS6; lo trovi nel router. Scrivi qui sotto il numero di serie del tuo PVS; è nell’app SunStrong Connect o sull’etichetta. Serve il firmware 2025.06 o successivo su un PVS6, 2025.11 o successivo su un PVS5. L’app legge soltanto.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong ricava la password dell’API locale del tuo PVS dal numero di serie. L’app la calcola da sola dal numero di serie e non la mostra mai. Solo quella password resta su questo telefono, nella sua memoria protetta; il numero di serie no.";
  @override
  String get koppelStapBosch =>
      "Funziona con il K 40 RF (MX400) di Bosch, Buderus e IVT, firmware 15.00.01 o successivo. Scrivi qui l’indirizzo IP del gateway; lo trovi nel router. Scrivi qui sotto Login e Pass dell’etichetta del gateway. Premi insieme per 1 secondo i pulsanti WLAN e Wireless del gateway (le spie lampeggiano in blu) e tocca Prova entro 5 minuti. L’app legge soltanto.";
  @override
  String get koppelWaaromBosch =>
      "Bosch chiede una sola volta Login e Pass dell’etichetta e una pressione dei pulsanti: così dimostri di poter raggiungere il gateway. L’app usa la password dell’etichetta una sola volta per ottenere un token e non la conserva. Solo il token resta su questo telefono, nella sua memoria protetta.";
  @override
  String get koppelKlaarSerienummer =>
      "Tieni pronti: l’indirizzo IP e il numero di serie del tuo PVS.";
  @override
  String get koppelKlaarLabel =>
      "Tieni pronti: l’indirizzo IP e Login e Pass dell’etichetta del gateway. Premerai anche due pulsanti del gateway.";
  @override
  String get koppelSerienummer =>
      "Numero di serie";
  @override
  String get koppelLabelLogin =>
      "Login (etichetta)";
  @override
  String get koppelLabelPass =>
      "Pass (etichetta)";
  @override
  String get koppelDrukKnoppen =>
      "Ora premi insieme per 1 secondo i pulsanti WLAN e Wireless del tuo gateway. L’app sta aspettando.";
  @override
  String get koppelKnoppenTeLaat =>
      "I pulsanti non sono stati premuti. Tocca di nuovo Prova.";
  @override
  String get koppelCertAnders =>
      "Questo dispositivo mostra un certificato diverso dalla prima volta. Per questo l’app non si collega. Hai sostituito il dispositivo? Scollegalo e collegalo di nuovo.";
  @override
  String get koppelGroepWarmtepomp =>
      "Pompa di calore";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Dice all’app quanto consuma ora la tua pompa di calore e quanto è calda l’acqua dello scaldabagno.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Fatto: la tua pompa di calore ora consuma $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Fatto: l’acqua dello scaldabagno ora è a $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Via internet, con la tua chiave";
  @override
  String get koppelGroepCloudUitleg =>
      "Per le marche che l’app non può leggere nella tua rete Wi-Fi, o quando non funziona. La chiave la crei tu nel tuo account presso la marca.";
  @override
  String get koppelWerktViaInternet =>
      "Funziona via internet: l’app legge il server della marca, non il dispositivo nella tua rete Wi-Fi.";
  @override
  String get koppelStapFoxEss =>
      "Accedi a Fox ESS Cloud. Nel tuo centro personale, in gestione API, genera una chiave API. Scegli qui sotto il server su cui accedi e incolla la chiave. L’app legge soltanto, al massimo una volta al minuto.";
  @override
  String get koppelStapSenec =>
      "Accedi a developer.senec.com con il tuo account SENEC. Lì abbonati a un prodotto: così ricevi una chiave di abbonamento. Incollala qui sotto. L’app legge soltanto, al massimo una volta al minuto.";
  @override
  String get koppelStapVictronVrm =>
      "Il collegamento con il tuo GX nella rete Wi-Fi non funziona, o non sei a casa? Allora crea un access token in VRM e incollalo qui sotto. L’app legge soltanto, al massimo una volta al minuto.";
  @override
  String koppelWaaromCloud(String merk) =>
      "I dati vanno dal server di $merk direttamente a questo telefono, con la tua chiave. Non c’è nessun nostro server in mezzo. La chiave resta solo su questo telefono, nella sua memoria protetta. Vuoi smettere? Scollega qui, o elimina la chiave nel tuo account presso $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Tieni pronta: una chiave che crei tu nel tuo account presso $merk.";
  @override
  String get koppelCloudSleutel =>
      "La tua chiave";
  @override
  String get koppelKiesInstallatie =>
      "Hai più di un impianto in VRM. Scegli qui sotto quale legge l’app; viene provato subito.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "La chiave non funziona (più). Creane una nuova nel tuo account presso $merk, incollala qui e tocca Prova.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud viene sostituito da $nieuw. L’app legge un apparecchio per tipo.";
  @override
  String get koppelAdresKloptNiet =>
      "Questo indirizzo non è corretto. Assomiglia a 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "La tua chiave funziona, ma nel tuo account presso $merk non c’è nessun impianto. Crea la chiave nell’account a cui è collegato il tuo impianto.";
  @override
  String get koppelFoxServerNakijken =>
      "Hai scelto qui sopra il server su cui accedi?";
  @override
  String get koppelViaInternetKort =>
      "via internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "La chiave è stata cancellata da questo telefono. Eliminala anche nel tuo account presso $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Scollegare?";
  @override
  String get koppelOntkoppelUitleg =>
      "L’app smette di leggere e cancella la chiave o la password da questo telefono. Puoi collegare di nuovo più tardi.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "L’app smette di leggere. Puoi collegare di nuovo più tardi.";
  @override
  String get koppelToonSleutel =>
      "Mostra il testo";
  @override
  String get koppelVerbergSleutel =>
      "Nascondi il testo";
  @override
  String get koppelOpslaanVraag =>
      "La prova è riuscita. Vuoi salvare questo apparecchio prima di tornare indietro?";
  @override
  String koppelGekoppeld(String label) =>
      "Collegato: $label. Ora l’app mostra le tue misure reali.";
  @override
  String get koppelTestBezig =>
      "Prova in corso…";
  @override
  String get koppelNietOpIphone =>
      "Questa marca non funziona ancora su iPhone. Qui l’app non la legge.";
  @override
  String get koppelIntroCloud =>
      "Collega contatore, inverter, batteria, wallbox o pompa di calore. Allora l’app mostra quanto produci e consumi davvero adesso. L’app legge soltanto: la maggior parte delle marche nella tua rete Wi-Fi, alcune via internet con la tua chiave.";
  @override
  String get koppelProefUitlegCloud =>
      "Novità: l’app legge soltanto, nella tua rete Wi-Fi o via internet con la tua chiave. Un rapporto di prova ci aiuta.";
  @override
  String get koppelSerienummerKort =>
      "Scrivi il numero di serie completo del tuo PVS, come sull’etichetta.";
  @override
  String get koppelGekoppeldKort =>
      "collegato";
  @override
  String koppelGeluktWatt(String w) =>
      "Fatto: il contatore ora indica $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Marche trovate: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Il server della marca ora non risponde. Hai internet? Riprova tra qualche minuto.";
  @override
  String get onlineApparaatCloud =>
      "Il tuo dispositivo collegato, tramite il server della marca";
  @override
  String get onlineStuurtSleutel =>
      "Inviato: la tua chiave per quella marca. In risposta: le misure del tuo dispositivo.";
  @override
  String get eigenPrijsTitel =>
      "Il tuo prezzo dell’elettricità";
  @override
  String get eigenPrijsNiet =>
      "Con il tuo account Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Hai un contratto dinamico con Tibber? Allora accedi con il tuo account Tibber. L’app pianifica poi con il tuo prezzo per ogni quarto d’ora, tutto incluso. È una beta, solo nelle versioni di prova.";
  @override
  String get eigenPrijsWaarom =>
      "Perché?";
  @override
  String get eigenPrijsWaaromTekst =>
      "I prezzi vanno da Tibber direttamente a questo telefono. Non c’è nessun nostro server in mezzo. Il tuo accesso resta cifrato su questo telefono. Vuoi smettere? Tocca qui Scollega: l’app cancella allora il tuo accesso e i tuoi prezzi. Se attivi il backup cifrato delle chiavi dei dispositivi, il tuo accesso va nel backup, cifrato con la tua passphrase. Per revocare del tutto il permesso, fallo nel tuo account Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Accedi a Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Dopo l’accesso arrivi su una pagina di SunMoment. Copia l’indirizzo di quella pagina e incollalo qui.";
  @override
  String get eigenPrijsPlakVeld =>
      "Indirizzo dopo l’accesso";
  @override
  String get eigenPrijsKoppel =>
      "Collega";
  @override
  String get eigenPrijsGekoppeld =>
      "Collegato. L’app pianifica con il tuo prezzo.";
  @override
  String get eigenPrijsBron =>
      "Fonte: Tibber (il tuo contratto)";
  @override
  String get eigenPrijsOntkoppel =>
      "Scollega";
  @override
  String get eigenPrijsOpnieuw =>
      "Accedi di nuovo a Tibber per continuare a usare il tuo prezzo.";
  @override
  String get eigenPrijsFout =>
      "Il collegamento non è riuscito. Accedi di nuovo e incolla il nuovo indirizzo.";
  @override
  String get eigenPrijsKiesHuis =>
      "Quale casa?";
  @override
  String get eigenPrijsGeenHuis =>
      "Nel tuo account Tibber non c’è nessuna casa.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Oggi" : "Domani"} dalle $van alle $tot il tuo prezzo è sotto zero: ricevi soldi per la corrente che usi. Quello che deve andare comunque, fallo andare in quelle ore.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Il tuo prezzo è sotto zero adesso, fino alle $tot: ricevi soldi per la corrente che usi. Quello che deve andare comunque, fallo andare adesso.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "I tuoi prezzi sono noti fino a $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "I tuoi prezzi di oggi sono noti. Quelli di domani di solito arrivano nel corso del pomeriggio.";
  @override
  String get eigenPrijsBekendMorgen =>
      "I tuoi prezzi di oggi e di domani sono noti.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Non sono ancora arrivati prezzi da Tibber. L’app riproverà più tardi.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Il tuo prezzo Tibber è in $munt. L’app non gestisce ancora questa valuta, quindi pianifica senza il tuo prezzo.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Il tuo prezzo Tibber è in $munt, ma qui l’app calcola in $hier. Per questo pianifica senza il tuo prezzo.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Questo non è l’indirizzo dopo l’accesso. Copia l’indirizzo della pagina di SunMoment e incollalo qui.";
  @override
  String get eigenPrijsGeweigerd =>
      "Non hai dato il permesso a Tibber. Non è stato collegato nulla.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber non è raggiungibile in questo momento. Riprova tra poco con lo stesso indirizzo.";
  @override
  String get eigenPrijsPlakken =>
      "Incolla";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Scollegare?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "L’app cancella il tuo accesso a Tibber e i tuoi prezzi su questo telefono. Poi pianifica di nuovo senza il tuo prezzo.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Con i prezzi di $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Fonte: $bron (a casa tua)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Pianifica con i prezzi di $bron";
  @override
  String get thuisPrijsVoor =>
      "L’app pianifica allora con questi prezzi, non con i prezzi orari che scarica da sola.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "L’app legge i tuoi prezzi dell’elettricità sul tuo wifi, direttamente da $bron. Restano su questo telefono. L’app prende il prezzo così come lo dà $bron. Tasse e ricarico non sono inclusi? Allora mancano anche negli importi dell’app.";
  @override
  String thuisPrijsLezen(String bron) =>
      "L’app sta chiedendo i prezzi a $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron non dà prezzi. Imposta prima lì il tuo prezzo dell’elettricità.";
  @override
  String thuisPrijsVast(String bron) =>
      "In $bron il prezzo è uguale tutto il giorno. Per il prezzo non importa quindi quando accendi qualcosa.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron chiede una password. Così l’app non può leggere i prezzi.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron non è raggiungibile in questo momento. L’app può leggere i prezzi solo a casa, sul tuo wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "L’app non riesce a leggere la risposta di $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron dà i prezzi in $munt. L’app non può pianificare con questa valuta.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron dà i prezzi in $munt, ma qui l’app calcola in $hier. Controlla che la valuta in $bron sia giusta.";
  @override
  String get thuisPrijsDagNiet =>
      "I prezzi di questo giorno non sono ancora su questo telefono.";
  @override
  String get thuisPrijsOpen =>
      "Apri l’app a casa, sul tuo wifi. Allora li scarica.";
  @override
  String get onlineEigenPrijs =>
      "Il tuo prezzo dell’elettricità, da Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Inviato: il tuo accesso Tibber. Ricevuto: i tuoi prezzi.";
  @override
  String get onlineViaInternet =>
      "Un dispositivo collegato via internet, con la tua chiave, compare invece in questo elenco.";
  @override
  String get koppelGroepLaadpaal =>
      "Wallbox";
  @override
  String koppelGeluktLaden(String kw) =>
      "Fatto: la tua wallbox ora carica a $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Resta solo su questo telefono, nella sua memoria protetta.";
  @override
  String get koppelApparaatId =>
      "ID dispositivo";
  @override
  String get koppelWachtwoord =>
      "Password";
  @override
  String get koppelWachtwoordAlsAan =>
      "Password (solo se è attiva)";
  @override
  String get koppelGebruiker =>
      "Nome utente";
  @override
  String get koppelMeetwaarde =>
      "Valore";
  @override
  String get koppelMeetwaardeHulp =>
      "Vuoto per una presa. Per un lettore del contatore, per esempio SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Inserisci prima la chiave o la password.";
  @override
  String koppelGeluktAf(String kw) =>
      "Fatto: il contatore dice che ora prelevi $kw\u00A0kW dalla rete.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Fatto: l’inverter dice che i pannelli ora danno $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Fatto: l’apparecchio risponde.";
  @override
  String get koppelStapHomeWizard =>
      "Attiva l’API locale del contatore P1 nell’app HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Hai un Fronius GEN24? Apri la pagina web dell’inverter, vai su Comunicazione → Solar API e attivala. Se non ci riesci, chiedi all’installatore.";
  @override
  String get koppelApiUit =>
      "L’API locale è ancora spenta.";
  @override
  String get koppelNietBereikbaar =>
      "Non raggiungibile. Sei a casa sulla tua rete Wi-Fi?";
  @override
  String get koppelToestemming =>
      "L’app può usare la tua rete di casa? Attiva Rete locale in Impostazioni → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Questo apparecchio dà una risposta che l’app non conosce. La marca che hai scelto è giusta? Allora inviaci il rapporto di prova qui sotto.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Questo dispositivo chiede una password. L’app non effettua l’accesso, quindi per ora non può leggerlo.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Questo dispositivo chiede una password o un token. Inseriscilo qui sotto e tocca di nuovo Prova.';
  @override
  String get amKoppelBezet =>
      'Il dispositivo risponde, ma altre app lo stanno leggendo in questo momento. Riprova tra un minuto.';
  @override
  String get amKoppelMeterPin =>
      'Il tuo WattWächter non riceve ancora il valore di potenza dal contatore. È sulla porta ottica del contatore? Se non dà ancora nulla, sblocca prima il PIN del contatore.';
  @override
  String get amKoppelEsphomeNamen =>
      'Il tuo lettore ESPHome non ha sensori con i nomi «Power Consumed» e «Power Produced». L’app legge solo questi nomi, come li ha lo SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Con il nome non funziona? Allora scrivi l’indirizzo IP; lo trovi nel tuo router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Questo Shelly non ha un misuratore di energia che l’app possa leggere. L’app legge uno Shelly EM, 3EM, Pro 3EM, Pro EM o EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Il dispositivo risponde, ma in questo momento non riceve dati dal contatore. È collegato bene alla porta del contatore? Riprova tra un minuto.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant risponde, ma la tua dashboard Energia non conosce ancora rete, pannelli o batteria. Configurali lì e tocca di nuovo Prova.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'L’app non trova quel valore nel tuo dispositivo Tasmota. Fornisce invece: $paden. Scrivine uno in Valore.';
  @override
  String get koppelGeenThuisAdres =>
      "Questo non è un indirizzo della tua rete Wi-Fi. L’app non invia niente a quell’indirizzo.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Elettrodomestici con Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Per Bosch, Siemens, Neff, Gaggenau e Constructa. L’app vede quando la tua lavatrice, asciugatrice o lavastoviglie ha finito.";
  @override
  String get hcWaarom =>
      "Accedi sulla pagina di Home Connect, nel tuo browser. L’app non vede mai la tua password. La chiave resta su questo telefono. Solo se attivi il backup cifrato delle chiavi dei dispositivi, va nel backup, cifrata con la tua passphrase. L’app avvia qualcosa solo quando tocchi tu.";
  @override
  String get hcKoppel =>
      "Collega Home Connect";
  @override
  String get hcCodeUitleg =>
      "Accedi sulla pagina di Home Connect. Chiede un codice? Allora scrivi questo codice:";
  @override
  String get hcOpenPagina =>
      "Apri la pagina";
  @override
  String get hcKopieerCode =>
      "Copia il codice";
  @override
  String get hcWachten =>
      "In attesa del tuo accesso…";
  @override
  String get hcVerlopen =>
      "Il codice è scaduto. Riprova.";
  @override
  String get hcGeweigerd =>
      "Non hai dato il permesso. Nulla è collegato.";
  @override
  String get hcGekoppeld =>
      "Collegato a Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect non mostra lavatrici, asciugatrici o lavastoviglie.";
  @override
  String get hcKiesMachine =>
      "Quale macchina è questa?";
  @override
  String get hcNietGekozen =>
      "Non ancora scelta. Tocca per scegliere.";
  @override
  String get hcOntkoppelVraag =>
      "La chiave di Home Connect lascia questo telefono. Le tue macchine non notano nulla. Il permesso che hai dato resta valido presso Home Connect finché non lo revochi lì.";
  @override
  String hcKlaarOm(String tijd) =>
      "Finisce alle $tijd (secondo la tua macchina)";
  @override
  String hcStartOm(String tijd) =>
      "Parte alle $tijd (secondo la tua macchina)";
  @override
  String hcNaAdvies(String duur) =>
      "Cioè $duur più tardi di quanto consigliato.";
  @override
  String hcVoorAdvies(String duur) =>
      "Cioè $duur prima del consiglio.";
  @override
  String get hcZoalsAdvies =>
      "È proprio il consiglio.";
  @override
  String get hcGeenEindtijd =>
      "La tua macchina non ha ancora un’ora di fine.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Imposta l’ora di fine alle $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Imposta l’ora di avvio alle $tijd";
  @override
  String get hcBevestigTitel =>
      "Impostare la macchina?";
  @override
  String hcBevestigEind(String tijd) =>
      "La tua macchina avvia più tardi il programma scelto e finisce alle $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "La tua lavastoviglie avvia il programma scelto alle $tijd.";
  @override
  String get hcInstellen =>
      "Imposta";
  @override
  String get hcNietVerbonden =>
      "La tua macchina ora non è connessa a Home Connect.";
  @override
  String get hcBedieningUit =>
      "Attiva il controllo remoto sulla macchina.";
  @override
  String get hcStartUit =>
      "Attiva l’avvio remoto sulla macchina. Resta attivo per circa 24\u00A0ore.";
  @override
  String get hcLokaalBezig =>
      "Qualcuno sta usando i tasti della macchina. Riprova tra poco.";
  @override
  String get hcNietKlaar =>
      "La tua macchina non è pronta a partire. Accendila e chiudi lo sportello.";
  @override
  String get hcGeenProgramma =>
      "Prima scegli un programma sulla macchina.";
  @override
  String get hcGelukt =>
      "Fatto. La tua macchina è impostata.";
  @override
  String hcFout(String tekst) =>
      "Home Connect segnala: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect ora non è raggiungibile. Riprova più tardi.";
  @override
  String get hcOpnieuwKoppelen =>
      "Il collegamento non funziona più. Collega di nuovo Home Connect.";
  @override
  String get hcVernieuw =>
      "Leggi di nuovo";
  @override
  String get hcStaatWacht =>
      "La tua macchina ora aspetta l’ora di avvio.";
  @override
  String get hcStaatDraait =>
      "La tua macchina ora è in funzione.";
  @override
  String get hcGeenStarttijd =>
      "La tua macchina non indica ancora un’ora di avvio. Controlla sulla macchina che l’ora sia impostata.";
  @override
  String get hcNietInAccount =>
      "Questa macchina non è più nel tuo account Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "In Home Connect: $machines. Aggiungili prima ai tuoi apparecchi nell’app.";
  @override
  String get hcOpslagSlot =>
      "Al momento non si riesce a leggere la memoria protetta del telefono. Sblocca il telefono e riprova.";
  @override
  String get hcOntkoppelTitel =>
      "Scollegare?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: la tua lavatrice, asciugatrice o lavastoviglie (solo versione di prova)";
  @override
  String get onlineStuurtHomeConnect =>
      "Inviato: la tua chiave di Home Connect, e l’ora quando la imposti.";
  @override
  String liveOver(String kw) =>
      "Ora $kw\u00A0kW in più: buon momento per accendere qualcosa.";
  @override
  String liveVanNet(String kw) =>
      "Ora prelevi $kw\u00A0kW dalla rete.";
  @override
  String livePanelen(String kw) =>
      "I pannelli ora danno $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "La tua auto si sta ricaricando a $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Le tue auto si stanno ricaricando insieme a $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Questa ricarica arriva ora dalla rete, in un’ora cara.";
  @override
  String get liveWachtAlsHetKan =>
      "Ora i tuoi pannelli producono molto meno del previsto. Aspetta, se puoi.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Misurato ora: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "La batteria è carica ${_art('al', pct)}.";
  @override
  String get liveBatterijVol =>
      "Batteria piena: quello che accendi ora viene dal sole.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafici";
  @override
  String get grafiekStroom =>
      "Corrente";
  @override
  String get grafiekGisteren =>
      "Ieri";
  @override
  String get grafiekZon =>
      "Sole, misurato";
  @override
  String get grafiekZonVerwacht =>
      "Sole, previsto";
  @override
  String get grafiekVanNet =>
      "Dalla rete";
  @override
  String get grafiekNaarNet =>
      "Verso la rete";
  @override
  String get grafiekHuis =>
      "Casa";
  @override
  String get grafiekHuisUitleg =>
      "La casa è calcolata: rete più sole più batteria.";
  @override
  String get grafiekBesteUren =>
      "Ore migliori";
  @override
  String get grafiekPrijzen =>
      "Prezzi della corrente";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Più alto vuol dire più caro. Vedi gli importi quando inserisci il tuo prezzo per kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Sotto la linea il prezzo è sotto zero.";
  @override
  String get grafiekBatterij =>
      "Batteria";
  @override
  String get grafiekApparaten =>
      "Apparecchi";
  @override
  String get grafiekAuto =>
      "Ricarica auto";
  @override
  String get grafiekWarmtepomp =>
      "Pompa di calore";
  @override
  String get grafiekPerDag =>
      "Al giorno";
  @override
  String get grafiek7Dagen =>
      "7 giorni";
  @override
  String get grafiek30Dagen =>
      "30 giorni";
  @override
  String get grafiekAlleenOpen =>
      "Misurato mentre l’app era aperta.";
  @override
  String get grafiekGeenMeting =>
      "I grafici misurati arrivano quando colleghi un contatore, un inverter o una batteria.";
  @override
  String get grafiekNogNiets =>
      "Non c’è ancora niente da mostrare.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sole: massimo $kw alle $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Dalla rete $vanNet, verso la rete $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batteria ora $nu, minimo $laag, massimo $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: massimo $kw, oggi $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sole $zon, dalla rete $vanNet, verso la rete $naarNet.";
  @override
  String get grafiekNu =>
      "Adesso";
  @override
  String get grafiekGoedkoopsteUur =>
      "Ora più economica";
  @override
  String get grafiekDeelsGemeten =>
      "Misurato in parte";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct autoconsumato";
  @override
  String get grafiekGemiddeldPerDag =>
      "Media al giorno";
  @override
  String get grafiekGemiddeld =>
      "Media";
  @override
  String get grafiekSamenVandaag =>
      "Totale oggi";
  @override
  String get grafiekTotNu =>
      "Finora";
  @override
  String get grafiekNietGemeten =>
      "Non misurato";
  @override
  String get grafiekToonTabel =>
      "Mostra come tabella";
  @override
  String get grafiekVerbergTabel =>
      "Nascondi tabella";
  @override
  String get grafiekKTijd =>
      "Ora";
  @override
  String get grafiekKDag =>
      "Giorno";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Misurato dal tuo $bron alle $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Finché hai lo scambio sul posto, l’orario non fa risparmiare denaro."
        : "Finché hai lo scambio sul posto, usare in casa la tua energia solare vale solo i costi di immissione: ${approx(kosten)} per kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Dal $vanaf, usarla in casa vale ${approx(later)} per kWh in più rispetto a immetterla in rete.";
  }
  @override
  String opDag(int weekday) => const ['lunedì', 'martedì', 'mercoledì', 'giovedì', 'venerdì', 'sabato', 'domenica'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Il tuo telefono blocca le notifiche di SunMoment.";
  @override
  String get betalingNogVerwerkt => "Il pagamento è ancora in elaborazione. Può volerci un po’.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Non devi pagare di nuovo. Più tardi, tocca «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "Controlla di nuovo";
  @override
  String get winkelBezig => "In corso, un momento…";
  @override
  String get terugbetaaldTekst => "La versione completa è disattivata: lo store non mostra più il tuo acquisto. Succede dopo un rimborso o se nello store è attivo un altro account.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Oggi l’orario non conta più.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Domani conviene: $venster.";
  @override
  String get geenWeerbericht => "Nessuna previsione";
  @override
  String get geenWeerberichtTekst => "Quando torna a funzionare, vedrai il tuo momento.";
  @override
  String get meldTochThuistijd => "Avvisami lo stesso, all’ora di casa";
  @override
  String meldingenTijdThuis(String plaats) => "Le notifiche arrivano all’ora di $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Da domani la batteria sarà scarsa. Meglio fare il bucato oggi." : "Da domani la batteria sarà scarsa.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Da domani: $woord fino a ${weekdagLang(weekday)} compreso.";
  @override
  String get zonKomtNietOp => "In questi giorni qui il sole non sorge.";
  @override
  String get gebruikGoedkopeUren => "Usa le ore economiche.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Aspetta domani." : "Aspetta ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Deve essere oggi? $venster." : "Deve essere domani? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen giorni gratis, poi un solo pagamento se vuoi.";
  @override
  String get kiesEerstPlaats => "Scegli prima la tua località.";
  @override
  String get kiesPlaatsUitLijst => "Tocca la tua località nell’elenco.";
  @override
  String get zonVoorbijVandaag => "Per oggi il sole è finito.";
  @override
  String get zonnigsteUrenVoorbij => "Le ore più soleggiate di oggi sono passate.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Ancora $days giorno gratis', other: 'Ancora $days giorni gratis');
  @override
  String get weerKort => "Meteo: servizio meteorologico tedesco (DWD)";
  @override
  String get prijsRedenMinstDuur => "Il momento meno caro che va bene.";
  @override
  String get jaMeldHetMe => "Sì, avvisami";
  @override
  String get eenPrijsAnders =>
      "Un altro contratto? Modificalo qui.";
  @override
  String get alElders => "Usi già SunMoment altrove?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Meno caro";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Hai questa tariffa: $naam? Conviene: $uren.";
  @override
  String get landVraagDureUren =>
      "L’elettricità ti costa di più in orari fissi?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Domani meno sole.";
  @override
  String get rekenhulpTitel => "Quanto vale la tua energia?";
  @override
  String get rekenhulpUitleg => "Inserisci quanto costa un kWh dalla rete e quanto ricevi per un kWh immesso. Così vedi quanto vale un kWh del tuo tetto.";
  @override
  String get zelfGebruikGeenWinst => "Con la tua tariffa, autoconsumare non fa risparmiare. L’orario non conta.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Qui la tua energia solare rende di più se la immetti in rete. Per questo i tuoi elettrodomestici sono nelle ore più economiche, non al sole.";
  @override
  String get boilerOpPrijs =>
      "Scaldabagno: lascialo scaldare nelle ore più economiche, non al sole. La tua energia solare rende di più se la immetti in rete.";
  @override
  String get zonGelijkPrijsTelt =>
      "Qui la tua energia solare rende almeno lo stesso se la immetti in rete. Per questo i tuoi elettrodomestici sono nelle ore più economiche, non al sole.";
  @override
  String get boilerOpPrijsGelijk =>
      "Scaldabagno: lascialo scaldare nelle ore più economiche, non al sole. La tua energia solare rende almeno lo stesso se la immetti in rete.";
  @override
  String get zonAllesVerkocht =>
      "Tutta la tua energia solare viene venduta. Quello che usi in casa arriva dalla rete. L’orario non conta per la tua bolletta.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Qui la corrente che immetti in rete rende più di quanto costa quella della rete. Meglio accendere i tuoi elettrodomestici quando il sole non è sui tuoi pannelli, per esempio dopo il tramonto${rond == null ? '' : ' (verso le $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Meglio dopo il tramonto';
  @override
  String autoMorgenZon(String kwh) =>
      "Domani il tuo tetto darà all’auto circa $kwh\u00A0kWh. Stanotte ricarica solo quello che ti serve domattina.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "e-bike", 'laptop' => "portatile", 'phone' => "telefono o power bank", 'tools' => "batterie degli attrezzi", 'mower' => "robot tagliaerba", _ => id };
  @override
  String get kleineApparatenVraag => "Cosa ti piace ricaricare con l’energia solare?";
  @override
  String get kleineApparatenUitleg => "La schermata Oggi ti dirà quando i tuoi pannelli ne danno abbastanza. La potenza di ogni caricatore è una stima.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Dalle $van alle $tot i tuoi pannelli danno abbastanza per: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit da balcone";
  @override
  String get salderenKlopt => "Esatto";
  @override
  String get salderenAnders => "Per me è diverso";
  @override
  String get salderenToch => "Vuoi comunque usare il tuo sole?";
  @override
  String get salderenDagzinAan => "Mostra il momento migliore";
  @override
  String get huisgenootVraag => "Vivi con altre persone? Collega chi vive con te: così entrambi vedete cosa è già acceso.";
  @override
  String get autoThuisVraag => "Quando è a casa l’auto durante il giorno?";
  @override
  String get autoAlleenWeekend => "Solo nel fine settimana";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Poco sole oggi. Aspetta $dag." : "Poco sole domani. Aspetta $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calcolato senza batteria domestica. Ne hai una? Aggiungila in $waar.";
  @override
  String salderenZin(String plaats) =>
      "A $plaats di solito hai lo scambio sul posto: ciò che immetti viene compensato con ciò che prelevi. L’orario cambia quindi poco in bolletta.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Quando vuoi saperlo?';
  @override
  String get wanneerOchtend => 'Al mattino';
  @override
  String get wanneerAvond => 'La sera prima';
  @override
  String get wanneerMoment => 'Quando è il momento';
  @override
  String get wanneerAllebei => 'Al mattino e la sera prima';
  @override
  String get wanneerMomentUitleg => 'La notifica arriva quando l’apparecchio va acceso.';
  @override
  String get kanaalDag => 'Notifica del giorno';
  @override
  String get kanaalDagUitleg => 'Il momento migliore per i tuoi elettrodomestici';
  @override
  String get stilVraag => 'L’app è rimasta in silenzio per un po’, perché non la aprivi. Eri via?';
  @override
  String get stilTerug => 'Sì, sono di nuovo qui';
  @override
  String get stilGeen => 'Meglio niente notifiche';
  @override
  String get ietsAnders => 'Altro?';
  @override
  String get balkonsetTelt => 'Conta anche un kit da balcone.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Poco sole oggi. Conveniente: $venster.' : 'Poco sole domani. Conveniente: $venster.';
  @override
  String get proefVoorbijGrijs => 'La prova è finita. Oggi non perdi nulla: c’è poco sole.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Sole $window.';
  @override
  String redenWisselend(String window) => 'Sole e nuvole: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Accendi più tardi? Scegli l’impostazione che fa partire il ciclo verso le $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Fai partire il programma verso le $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Non sai che timer ha la tua macchina. L’app indica l’ora in cui deve partire.';
  @override
  String regelTimerAanname(String uren) =>
      'L’app presume un timer che arriva al massimo a $uren.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Altro';
  @override
  String get grpPlaatsPanelen => 'Luogo e pannelli';
  @override
  String get grpMeldingenThuis => 'Notifiche e casa';
  @override
  String get tipsTitel => 'Consigli';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Qui la tua energia solare ti viene pagata più di quanto costa la corrente della rete. Usarla tu, allora, non fa guadagnare nulla. Per questo l’app non mostra un importo.';
  @override
  String get maandBlokken =>
      'Qui il tuo prezzo dipende da quanta corrente usi al mese, non dall’ora.';
  @override
  String get gratisTot24Kwh =>
      'In queste ore sono gratis al massimo 24\u00A0kWh al giorno. Oltre paghi la tariffa più bassa delle altre ore. Controlla il tuo contratto.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Hai ancora lo scambio sul posto fino al $jaar. Fino ad allora l’orario cambia poco la bolletta. Dopo: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Hai ancora lo scambio sul posto fino al $jaar. In «$tariefTerugKort» scrivi quanto ti paga il fornitore per ogni kWh che immetti in rete. Conta dal $jaar. Non lo sai? Lascia il campo vuoto.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} consumati";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Di cui $kwh in più grazie all’orario";
  @override
  String waaromGebruikt(String kwh) =>
      "Questo ciclo consuma $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Se lo accendi ora, va interamente col sole."
      : pct >= 50
          ? "Se lo accendi ora, va per lo più col sole."
          : "Se lo accendi ora, va in parte col sole.";
  @override
  String get faqTitel =>
      "Domande frequenti";
  @override
  String get faqNietErbij =>
      "La tua domanda non c’è? Mandaci un messaggio.";
  @override
  String get faqAlleenEngels =>
      "Per ora queste risposte sono in inglese.";
  @override
  String get aannameThuis =>
      "L’app presume che di giorno ci sia qualcuno in casa.";
  @override
  String kloptNietPad(String a, String b) =>
      "Non è così? Cambialo in $a → $b.";
  @override
  String get perWeekAanname =>
      "Sono numeri abituali; non li hai inseriti tu. Non è così? Tocca «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "Con questi numeri l’app sceglie per ogni apparecchio i giorni più soleggiati della settimana. Il piano di oggi non cambia. Un trattino (–) significa: ancora nessun numero, quindi nessuna proposta settimanale per quell’apparecchio.";
  @override
  String get tijdAanpassen =>
      "Cambia l’ora";
  @override
  String get anderMoment =>
      "Avviato in un altro momento";
  @override
  String get anderMomentUitleg =>
      "Scegli l’ora. L’app conta il sole di quel momento.";
  @override
  String dagMeesteZon(String venster) =>
      "Più sole verso le $venster.";
  @override
  String get dagPlanKomt =>
      "Il piano con gli orari arriva il giorno prima, in «$morgen».";
  @override
  String get zonKaartWaarom =>
      "Senza pannelli il sole non cambia nulla in bolletta. L’app non sa se pioverà.";
  @override
  String get plaatsGeenPostcode =>
      "Non si può cercare per CAP. Scrivi il nome del tuo comune o di uno più grande nelle vicinanze.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: su un tetto piano, inclinati su una struttura. $dakPlatLiggend: i pannelli sono davvero stesi in piano.";
  @override
  String widgetStart(String tijd) =>
      "inizio $tijd";
  @override
  String get eenHuisgenoot =>
      "qualcuno di casa";
  @override
  String get terugOpDieTelefoon =>
      "Si può annullare solo su quel telefono.";
  @override
  String get zelfInvullen =>
      "No, compilo io";
  @override
  String get proefAppleVraagt =>
      "Poi Apple ti chiede di confermare un acquisto gratuito. Non paghi nulla.";
  @override
  String proefStartIosLater(int dagen) =>
      "Su iPhone e iPad avvii tu la prova, con il pulsante «${proefStartKnop(dagen)}» in $instellingen → $volledigTitel. Non ti verrà mai addebitato nulla in automatico.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Scrivici da $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Vedi la versione completa";
  @override
  String get typJePlaats =>
      "Scrivi la tua località";
  @override
  String get geenGpsRegel =>
      "L’app non chiede la tua posizione. Scrivi solo la tua località.";
  @override
  String get huisgenootStart =>
      "Qualcuno in famiglia usa già SunMoment? Scansiona o incolla il codice";
  @override
  String get huisgenootStartGeen =>
      "Collegamento riuscito. Le impostazioni della tua famiglia non sono ancora arrivate. Rispondi qui alle domande.";
  @override
  String get huisgenootStartOffline =>
      "Nessuna connessione a internet. Riprova più tardi, oppure rispondi tu alle domande.";
  @override
  String herinnerMeOm(String tijd) =>
      "Ricordamelo alle $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Riceverai una notifica alle $tijd.";
  @override
  String get gewoneDagLabel =>
      "Nessuna previsione meteo: questa è una giornata normale in questo periodo dell’anno.";
  @override
  String get verwachtingTeOud =>
      "La tua ultima previsione ha più di tre giorni, quindi non viene più usata.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer su $uren · finisce verso le $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer su $uren · parte verso le $tijd";
  @override
  String get andersMenu =>
      "Altro orario";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Oggi nessuna notifica: è giusto così. In un giorno con abbastanza sole l’app si farà di nuovo sentire."
          : "Oggi nessuna notifica: è giusto così. L’app si farà di nuovo sentire il primo giorno con abbastanza sole. Previsto: $dag.";
  @override
  String get exportWeetJe =>
      "Sai quanta elettricità hai immesso in rete l’anno scorso? Così l’app calcola con più precisione.";
  @override
  String get invullen =>
      "Inserisci";
  @override
  String get welkomKlein =>
      "Nessun account · poche domande brevi";
  @override
  String get instellingenBewaard =>
      "Le tue impostazioni sono salvate.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Verso quest’ora sui tuoi pannelli arriva molto sole. Così questo ciclo va ${bijnaAlles ? 'quasi del tutto' : 'in gran parte'} con la tua corrente.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Mi manca (metti una x tra le parentesi):\n[ ] prezzi orari nel mio Paese\n[ ] caricare la batteria domestica dalla rete\n[ ] altro:\n";
  @override
  String get huisNogEenTelefoon =>
      "Collega un altro telefono";
  @override
  String get huisWatGedeeld =>
      "Che cosa viene condiviso?";
  @override
  String get huisTelefoonNaam =>
      "Come si chiama questo telefono?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Solo la tua famiglia vede questo nome. Per esempio: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Collegato con: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Ancora da fare su questo telefono";
  @override
  String get nieuweTelefoonUitleg =>
      "Alcune cose non sono nel file. Puoi sistemarle qui.";
  @override
  String get nieuweTelefoonHuis =>
      "La tua famiglia era collegata? Se puoi ancora, scollega prima il vecchio telefono. Poi collega di nuovo questo telefono.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Collega questo telefono";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "${_prep('Dal', datumKort(eind))} ricevi meno per l’energia che immetti in rete. È allora che questa app ti aiuta di più.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Oggi' : 'Domani'} $venster la corrente costa molto più del solito.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Oggi' : 'Domani'} l’orario cambia poco.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Tra le $van e le $tot immettere in rete ti costa soldi. In quelle ore usa in casa quanta più energia puoi.";
  @override
  String get uurWilIk =>
      "Facci sapere che lo vuoi";
  @override
  String get contractCheckAuto =>
      "L’auto non è inclusa nel calcolo. Nel tuo caso è probabilmente quella che fa la differenza maggiore.";
  @override
  String get contractCheckGroot =>
      "La batteria domestica e la pompa di calore non sono contate. Il risultato riguarda solo lavatrice, lavastoviglie e asciugatrice.";
  @override
  String get tariefStaatOp =>
      "Lo trovi nel conguaglio annuale.";
  @override
  String tariefResultaat(String gap) =>
      "Usare in casa la tua energia solare ora vale ${approx(gap)} per kWh in più rispetto a immetterla in rete.";
  @override
  String get exportPerUur =>
      "Per l’energia che immetto ricevo un prezzo diverso ogni ora";
  @override
  String get exportPerUurUitleg =>
      "L’app allora calcola ora per ora con il prezzo di borsa. Non conosce costi o maggiorazioni del tuo fornitore: l’importo è una stima. Ricevi un prezzo fisso per l’energia che immetti? Allora lascia questa opzione spenta.";
  @override
  String get uurTerugGeenBedrag =>
      "Per l’energia che immetti ricevi un prezzo diverso ogni ora. L’app può calcolare l’importo solo per oggi, con i prezzi di oggi e il tuo prezzo per kWh. Per questo qui vedi i kWh e non un importo.";
  @override
  String somUurTerug(String gap) =>
      "Per l’energia che immetti ricevi un prezzo diverso ogni ora. L’app confronta con un momento qualsiasi della giornata: il tuo prezzo, in media sulla giornata, meno il prezzo di borsa nelle ore di sole, pesato in base al sole di quelle ore. Oggi fa $gap per kWh. L’app non conosce i costi del tuo fornitore per l’immissione.";
  @override
  String get tariefKostenHoe =>
      "Come paghi i costi di immissione?";
  @override
  String get tariefKostenPerKwh =>
      "Per kWh";
  @override
  String get tariefKostenVast =>
      "Importo fisso al mese o a scaglioni";
  @override
  String get tariefKostenVastUitleg =>
      "Un importo fisso l’app non lo conta per ogni ciclo: un lavaggio con il sole non lo cambia. Immettere meno può però portarti in uno scaglione più basso.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Il resto (${approxKwh(kwh)}) viene dalla rete." : "Il resto (${approxKwh(kwh)}): dalle $from alle $to.";
  @override
  String get autoOp1FaseMeer =>
      "Su 1 fase arriva più energia dal tuo tetto.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'oggi' : 'domani'} avanza poco sole. Devi ricaricare comunque? Le ore con più sole vanno dalle $from alle $to.";
  @override
  String get ampMinUitleg =>
      "Non puoi abbassare la corrente di ricarica? Scegli allora la stessa di sopra.";
  @override
  String get autoDeelsNet =>
      "Una parte viene dalla rete.";
  @override
  String get autoZelf =>
      "Sì, ci pensa la mia wallbox";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Acqua calda: imposta il programma acqua calda della pompa di calore su $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Scelto dall’app: in un giorno con previsioni conta la temperatura. Da 18\u00A0°C l’app non conta nulla, con il gelo tutta la potenza, in mezzo una parte.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "L’auto è a casa lo stesso? Allora dalle $from alle $to a $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "La tua batteria: stasera ${approxKwh(kwh)}${ochtend ? ', basta fino al mattino' : tot == null ? '' : ', basta fino alle $tot circa'}";
  @override
  String accuVolRond(String tijd) =>
      "La tua batteria è piena verso le $tijd. Dopo, il tuo sole va in rete: è il momento migliore per i tuoi elettrodomestici.";
  @override
  String get accuVangtAlles =>
      "La tua batteria non si riempie e assorbe tutto. Allora l’orario conta poco.";
  @override
  String accuNietVol(String kwh) =>
      "La tua batteria non si riempie: il tuo sole la carica di ${approxKwh(kwh)}. Quello che usi di giorno arriva direttamente dal tetto.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "L’auto e lo scaldabagno assorbono per primi ${approxKwh(kwh)} di sole, che quindi non vanno nella tua batteria."
          : car
              ? "L’auto assorbe per prima ${approxKwh(kwh)} di sole, che quindi non vanno nella tua batteria."
              : "Lo scaldabagno assorbe per primo ${approxKwh(kwh)} di sole, che quindi non vanno nella tua batteria.";
  @override
  String get omvormerGrens =>
      "Il tuo inverter eroga al massimo";
  @override
  String get omvormerGrensUitleg =>
      "Vuoto = nessun limite. La potenza è scritta sull’inverter o nella sua app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "È molto di più dei tuoi pannelli insieme ($panels). Il numero è giusto? Un errore di battitura conta in ogni previsione.";
  @override
  String omvormerVeelMinder(String panels) =>
      "È molto di meno dei tuoi pannelli insieme ($panels). Il numero è giusto? L’app non conterà mai di più in una giornata di sole.";
  @override
  String get basisVerbruik =>
      "La tua casa consuma sempre circa";
  @override
  String leegIsAanname(String v) =>
      "Vuoto = $v (scelto dall’app).";
  @override
  String get avondVerbruik =>
      "La tua casa consuma di sera circa";
  @override
  String get boilerVermogen =>
      "Potenza del tuo scaldabagno";
  @override
  String get ogWegVerbruik =>
      "Quando sono via, al giorno";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Tra le $van e le $tot il tuo kit dà ${approx(watt)} in più di quanto consuma la casa. Buon momento per: ricaricare o usare un apparecchio fino a $watt.";
  @override
  String get balkonAllesZelf =>
      "Quello che il tuo kit dà oggi lo usa già la casa da sola (frigo, router). Non devi pianificare nulla.";
  @override
  String get aannamesTitel =>
      "Con cosa calcola l’app?";
  @override
  String get aannameEigen =>
      "Scelto dall’app";
  @override
  String get aannameZelf =>
      "Inserito";
  @override
  String aannameHuis(String thuis, String weg) =>
      "La tua casa senza apparecchi: $thuis quando c’è qualcuno, $weg quando non c’è nessuno e di notte.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverter: nessun limite inserito. L’app calcola con la potenza dei tuoi pannelli." : "Inverter: al massimo $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Dell’energia dei tuoi pannelli, ${_art('il', pct)} si perde in cavi, inverter e sporco sui pannelli. È il valore standard di PVGIS (Commissione europea).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Scaldabagno: $kw kW, $duur al giorno.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit da balcone: nessuna potenza inserita. L’app calcola con $watt. È il limite per i kit da balcone, non la potenza del tuo kit."
          : "Kit da balcone: al massimo $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Qui il tuo kit può fornire in tutto al massimo $watts watt.";
  @override
  String get stekkerRegelsVerschilt =>
      "Quanti watt sono ammessi e se puoi collegarlo per conto tuo cambia da Paese a Paese.";
  @override
  String get stekkerRegelsKnop =>
      "Vedi le regole dove vivi";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit da balcone: nessuna potenza inserita. L’app calcola con $watt${usual ? ', la taglia usuale' : ''}. Quanti watt sono permessi cambia da Paese a Paese.";
  @override
  String get aannameBron =>
      "Numero con fonte";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "A casa di giorno: ${overdag == null ? 'cambia da giorno a giorno' : overdag ? 'sì' : 'no'}.${terug == null ? '' : " Di nuovo a casa verso le $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "L’app conta un lavaggio della lavastoviglie come circa $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "L’app conta un ciclo dell’asciugatrice come circa $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Il link non si è aperto. L’indirizzo ora è negli appunti.";
  @override
  String get controleTitel =>
      "Come controllarlo da te";
  @override
  String get controleOpbrengst =>
      "Produzione del giorno: confrontala con l’app del tuo inverter.";
  @override
  String get controleNet =>
      "Meno immissione in rete: guarda la lettura del contatore.";
  @override
  String get controleBesparing =>
      "Risparmio: è una stima. Non si può misurare.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Quello che cambi qui viene salvato subito.';
  @override
  String get planVerandertVraag =>
      'Il tuo piano cambia. Continuare?';
  @override
  String get doorgaanKnop =>
      'Continua';
  @override
  String gewijzigd(String wat) =>
      'Modificato: $wat';
  @override
  String get ongedaanGemaakt =>
      'Annullato.';
  @override
  String get paneelMinder =>
      'Un pannello in meno';
  @override
  String get paneelMeer =>
      'Un pannello in più';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: una volta in meno a settimana';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: una volta in più a settimana';
  @override
  String get anderDakVraag =>
      'Anche un altro tetto?';
  @override
  String get anderDakJa =>
      'Sì, altro tetto';
  @override
  String get zelfdePanelen =>
      'No, stessi pannelli';
  @override
  String get vorigeInstellingenTerug =>
      'Ripristina le impostazioni precedenti';
  @override
  String get vorigeInstellingenUitleg =>
      'Riavrai le impostazioni di prima della copia. Puoi farlo per 24 ore.';
  @override
  String get terugzetten =>
      'Ripristina';
  @override
  String get allesWissen =>
      'Cancella tutto e ricomincia';
  @override
  String get nietAllesGewist =>
      'Non è stato possibile cancellare tutto. Riprova.';
  @override
  String get allesWissenUitleg =>
      'Le tue impostazioni e il tuo risparmio su questo telefono vengono cancellati. Il tuo acquisto resta.';
  @override
  String get wissenKnop =>
      'Cancella';
  @override
  String get nlVoorlichting =>
      'informazione olandese per i consumatori';
  @override
  String get woordenlijstTitel =>
      'Glossario';
  @override
  String get paarDagenWeg =>
      'Sono via qualche giorno…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Scambio sul posto',
            'La corrente che immetti viene compensata con quella che prendi dalla rete.'),
        ('Costi di immissione',
            'Quello che il tuo fornitore fa pagare per la corrente che immetti in rete.'),
        ('Wp e kWp',
            'Watt di picco: quello che un pannello solare dà in una prova standard con sole forte (1000\u00A0W/m², 25\u00A0°C). All’aperto di solito è un po’ meno, in una giornata fredda e limpida a volte di più. 1 kWp sono 1000 Wp.'),
        ('Inverter',
            'L’apparecchio che converte la corrente dei tuoi pannelli in corrente adatta alla casa.'),
        ('Tariffa di capacità',
            'Paghi anche per il tuo consumo più alto in un momento, non solo per il totale.'),
        ('Contratto dinamico',
            'Il prezzo della tua corrente cambia ogni ora o quarto d’ora, con il prezzo di borsa.'),
        ('Compenso per l’immissione',
            'Quello che ricevi per ogni kWh che immetti in rete.'),
        ('Ciclo',
            'Una volta che un elettrodomestico è in funzione, per esempio un bucato.'),
        ('Il tuo sole',
            'La corrente dei tuoi pannelli che usi subito in casa.'),
        ('Prezzo di borsa',
            'Il prezzo della corrente in borsa, senza tasse e senza i costi del tuo fornitore.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'È tornato il sole';
  @override
  String get meldingenUit => 'Le notifiche sono disattivate';
  @override
  String get hulpTandwiel =>
      'Qui «Impostazioni» indica le impostazioni del telefono (l’ingranaggio), non quelle di SunMoment.';
  @override
  String get hulpLaatZien =>
      'Non ci riesci? Mostra questa schermata a qualcuno che possa aiutarti.';
  @override
  String get hulpAndereTelefoons => 'Altri telefoni';
  @override
  String get testNietGezien => 'Non l’hai vista?';
  @override
  String get watTeldeMee => 'Che cosa è stato contato';
  @override
  String get weggehaald => 'Rimosso';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ${balkon ? 'dal tuo kit da balcone' : 'dal tuo tetto'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} in più ${balkon ? 'dal tuo kit da balcone' : 'dal tuo tetto'} grazie a questo orario";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Questo ciclo riceve ${approxKwh(kwh)} ${balkon ? 'dal tuo kit da balcone' : 'dal tuo tetto'}: $approxPrefix${_art('il', pct)} di quanto consuma.";
  @override
  String waaromTijdstip(String kwh) =>
      "La differenza, ${approxKwh(kwh)}, è in più grazie all’orario. Conta come risparmio.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Questi cicli usano ${approxKwh(kwh)} dei ${withKwh(over)} che avanzano.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Previsti ${isToday ? 'oggi' : 'domani'}: ${approxKwh(kwh)} dal tuo kit da balcone";
  @override
  String get batterijNietOplost =>
      "Cosa la batteria non risolve: quando è piena, il resto va in rete. In una giornata grigia non si riempie; allora conta il sole diretto. E un ciclo pesante la sera la svuota prima della notte.";
  @override
  String get batterijNetLaden =>
      "L’app non calcola ancora la ricarica dalla rete.";
  @override
  String get batterijNetLadenStand =>
      "Si carica dalla rete di notte? Allora indica al mattino quanto è carica, in «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "Nell’app della tua batteria questo si chiama spesso riserva. Riserva del ${percent(10)}? Scegli ${percent(90)}. La capacità è già la parte utilizzabile? Scegli ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Altro sulla tua batteria";
  @override
  String get onlineThuisnetwerk =>
      "L’app legge i tuoi dispositivi collegati nella tua rete di casa, mentre l’app è aperta. Questo non passa da internet. Per questo non è in questo elenco.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batteria" : "batteria ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "scarica";
  @override
  String ogTegelLaagst(int pct) =>
      "minimo ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "verso le $tijd";
  @override
  String ogRendement(int pct) =>
      "Di ciò che entra nella batteria, torna circa ${_art('il', pct)}. Il dato è di un solo produttore di batterie al litio (Tesla Powerwall 3, scheda tecnica 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Di ciò che entra nella tua batteria al piombo, torna circa ${_art('il', pct)}. Il dato viene da uno studio per il Dipartimento dell’Energia degli Stati Uniti (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Scelto dall’app: senza sole la casa usa $avondKw\u00A0kW la sera e $nachtKw\u00A0kW la notte.${warmtepompKw == null ? '' : " La tua pompa di calore si aggiunge anche dopo il sole: circa $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Con la batteria domestica conta come risparmio quanto la casa preleva in meno dalla rete rispetto allo stesso ciclo in un momento qualsiasi (avvio tra le $van e le $tot). L’app lo calcola ogni mezz’ora, batteria compresa.";
  @override
  String get geldBatterijOnbekend =>
      "Hai una batteria domestica, ma l’app non sa quanto è grande. Per questo qui non c’è un importo. Inserisci la capacità in $instellingen → $grpPlaatsPanelen → $grpDak; così l’app calcola con la tua batteria.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Non serve";
  @override
  String timerZetVanaf(String tijd) =>
      "Imposta il timer dalle $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Ora non devi fare nulla. Alle $tijd ricevi una notifica.";
  @override
  String get landGewijzigdPrijzen =>
      "Paese cambiato. I tuoi prezzi sono stati cancellati.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Questa traduzione non è ancora stata controllata. Hai visto un errore? Segnalalo.';
  @override
  String get nogNietNagekeken => 'non ancora controllata';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Tutto compreso, allora paghi in media $prijs al kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Tutto compreso, allora ricevi soldi: in media $prijs al kWh.";
  @override
  String get autoNaApparaten =>
      "Avvia la ricarica quando gli altri elettrodomestici hanno finito, non insieme.";
  @override
  String get uurprijsGeenBedrag =>
      "Con i prezzi orari un kWh vale qualcosa di diverso ogni ora. L’app non conosce ancora quei prezzi per la tua zona. Per questo vedi i kWh e nessun importo.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Il tuo prezzo durante il ciclo, tutto compreso: in media $prijs al kWh. In un momento qualsiasi ($van–$tot) quel giorno: in media $gewoon.";
  @override
  String get tipEigenDroger =>
      "Calcolato con la tua asciugatrice (vedi $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Con i pannelli l’app pianifica sul tuo sole: nelle ore di sole la tua corrente è la più economica. Nei giorni grigi guarda nell’app del tuo fornitore.";
  @override
  String get uurGeenLeverancier =>
      "Per le ore economiche guarda nell’app del tuo fornitore.";
  @override
  String get uurKiesZelf =>
      "Scegli tu le ore economiche";
  @override
  String get salderenGestoptTitel =>
      "Lo scambio sul posto è finito";
  @override
  String get salderenGestoptTekst =>
      "L’energia solare che usi in casa ora vale più di quella che immetti. Inserisci il nuovo compenso e i costi di immissione, così l’importo è giusto.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Giorni della tua prova in cui l’app aveva un piano per te: $dagen. Non hai ancora segnato nessun ciclo. Per questo non è stato contato alcun risparmio.";
  @override
  String get nooitVanzelf =>
      "Non devi fare nulla. Non ti verrà mai addebitato nulla in automatico.";
  @override
  String get koopGratisDal =>
      "Resta gratis: le ore economiche di oggi.";
  @override
  String koopVia(String winkel) =>
      "Paghi una sola volta, tramite $winkel. Nessun rinnovo automatico.";
  @override
  String get proefWinkelWeg =>
      "L’App Store ora non risponde. Per questo la prova non può ancora partire. Controlla la connessione a Internet e di aver effettuato l’accesso all’App Store.";
  @override
  String get herstelNogNiets =>
      "Nessun acquisto trovato per ora. Riprova tra un minuto. Controlla anche di aver effettuato l’accesso con l’account con cui hai comprato.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Quali elettrodomestici, e quale timer?";
  @override
  String get toonMijnPlan =>
      "Mostra il mio piano";
  @override
  String get timerKlaarOverUitleg =>
      "Scegli tra quante ore il programma finisce.";
  @override
  String get timerStartOverUitleg =>
      "Scegli tra quante ore il programma inizia (partenza ritardata).";
  @override
  String get timerEindtijdUitleg =>
      "Scegli l’ora in cui il programma finisce.";
  @override
  String get timerGeenUitleg =>
      "Accendi tu la macchina. L’app ti dice a che ora.";
  @override
  String get timerHulpKnop =>
      "Come lo vedo sulla mia macchina?";
  @override
  String get timerHulpTitel =>
      "Come imposto il timer?";
  @override
  List<String> get timerHulpStappen => [
        "Carica la macchina e scegli il programma.",
        "Premi il tasto con il piccolo orologio finché il numero corrisponde a quello che dice l’app.",
        "Premi avvio. La macchina aspetta e parte da sola. Poi tocca «$timerGezet» nell’app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Come riconoscerlo: non puoi scegliere meno tempo della durata del programma. Se scegli 3 ore, finisce tra 3 ore.";
  @override
  String get timerHerkenStartOver =>
      "Come riconoscerlo: puoi scegliere meno tempo della durata del programma, per esempio 1 ora? Allora è questo tipo. Se scegli 3 ore, inizia tra 3 ore.";
  @override
  String get timerHulpMerk =>
      "Ogni marca lo chiama a modo suo: partenza ritardata, ora di fine, fine tra. Hai un dubbio? Guarda il libretto della macchina.";
  @override
  String get zoLaten =>
      "Lascia così";
  @override
  String get geenMeldingen =>
      "No, nessuna notifica";
  @override
  String get meldingenLaterAan =>
      "Puoi sempre attivarle in $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Vuoi una notifica al mattino per questo?";
  @override
  String get plaatsTypHint =>
      "Scrivi le prime lettere";
  @override
  String get plaatsNietGevonden =>
      "La tua località non è nell’elenco? Scegli la località più grande lì vicino. È abbastanza preciso.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: stasera non serve fare nulla. Imposta il timer domani mattina.';
  @override
  String get testMeldingKnop => 'Invia una notifica di prova';
  @override
  String testMeldingTitel(String titel) => 'Esempio: $titel';
  @override
  String get testMeldingUitleg =>
      'Questa è una prova: ecco come appare la tua notifica del mattino.';
  @override
  String get testMeldingGestuurd =>
      'Notifica di prova inviata. Non la vedi? Guarda in «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Non è stato possibile inviare la notifica di prova.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "A casa e fuori";
  @override
  String get stilleUrenTitel =>
      "Non pianificare mentre dormi";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Dalle $from alle $to.";
  @override
  String get thuisKortIemand =>
      "Qualcuno in casa di giorno";
  @override
  String get thuisKortWeg =>
      "Nessuno in casa di giorno";
  @override
  String thuisKortVanaf(String tijd) =>
      "A casa dalle $tijd";
  @override
  String get thuisKortPerDag =>
      "Diverso per giorno della settimana";
  @override
  String get stilleUrenAanKort =>
      "non mentre dormi";
  @override
  String wegKort(String datum) =>
      "fuori fino ${_prep('al', datum)}";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · immissione $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · immissione $back · costi $cost";
  @override
  String warmtepompKort(String kw) =>
      "Pompa di calore: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "In Danimarca l’app aggiunge da sola la tariffa di rete del tuo gestore per ogni ora. Non inserirla qui.";
  @override
  String get allInNettariefKies =>
      "In Danimarca l’app aggiunge la tariffa di rete del tuo gestore per ogni ora. Scegli prima il tuo gestore di rete in $instellingen → $stroomEnPrijs. Fino ad allora non vedi importi.";
  @override
  String get meldingOplossen =>
      "Risolvi";
  @override
  String get batterijVooraf =>
      "Il tuo telefono limita l’uso della batteria di questa app. Una notifica può allora arrivare tardi o non arrivare. Imposta l’uso della batteria dell’app su «Senza restrizioni».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Puoi anche iniziare la prova più tardi, quando torna il sole.${zon ? ' Fino ad allora il momento più soleggiato di oggi resta gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Nella tua prova di $dagen giorni non è stato ancora contato nessun ciclo né consiglio: c’era poco sole.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Nella tua prova di $dagen giorni non è stato ancora contato nessun ciclo né consiglio.";
  @override
  String get thuisWisselt =>
      "Dipende dal giorno";
  @override
  String get thuisWisseltDagen =>
      "Tocca i giorni in cui di giorno c’è qualcuno a casa.";
  @override
  String get thuisWisseltMeer =>
      "Un orario per ogni giorno lo scegli in $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Meglio non di notte?";
  @override
  String get nieuwTijden =>
      "L’app ora sceglie gli orari di avvio con più precisione. Possono quindi essere diversi da quelli di prima.";
  @override
  String get nieuwOverdagWeg =>
      "Di giorno non c’è nessuno in casa? L’app ora ti dice che cosa conviene fare prima di uscire e che cosa quando torni.";
  @override
  String get nieuwAutoZon =>
      "La tua auto ora riceve più spesso un orario di ricarica con il tuo sole.";
  @override
  String get nieuwLangApparaat =>
      "Una pompa della piscina, o un altro apparecchio che va per ore, ora riceve le ore più soleggiate.";
  @override
  String get nieuwTimerStap =>
      "Il tuo timer avanza a passi di 2 o 3 ore? Ora puoi indicarlo tra i tuoi apparecchi. Così il consiglio è adatto al tuo timer.";
  @override
  String get nieuwKoppelenZon =>
      "Novità: collega il contatore, l’inverter o la batteria domestica, di solito sulla tua rete Wi-Fi. Allora l’app mostra quanto danno davvero adesso i pannelli e quanto avanza.";
  @override
  String get nieuwKoppelenAccu =>
      "Novità: collega l’inverter o la batteria, di solito sulla tua rete Wi-Fi. Allora l’app mostra quanto è davvero carica adesso la batteria e quanto danno i pannelli.";
  @override
  String get nieuwKoppelenMeter =>
      "Novità: collega il contatore intelligente sulla tua rete Wi-Fi. Allora l’app mostra quanto prende adesso la casa dalla rete. Solo lettura, solo a casa.";
  @override
  String get nieuwGrafieken =>
      "Novità in «$meerKnop»: $grafiekTitel. Lì vedi cosa hanno misurato i dispositivi collegati, anche giorno per giorno.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Novità in «$meerKnop»: $grafiekTitel. Lì vedi i prezzi della corrente di oggi, e quelli di domani appena si conoscono.";
  @override
  String get nieuwHuisgenoten =>
      "La famiglia ora si collega con un invito valido 10 minuti. Un telefono già collegato approva quello nuovo. Poi condividete anche i dispositivi collegati e ciò che misurano.";
  @override
  String get nieuwSleutels =>
      "Novità: le chiavi dei dispositivi possono andare nel backup, cifrate con una passphrase che conosci solo tu. Così sul nuovo telefono non devi collegare di nuovo i tuoi dispositivi.";
  @override
  String get nieuwJapan =>
      "Novità in Giappone: l’app ora conosce i prezzi della corrente JEPX per la tua zona. Il tuo prezzo cambia ogni ora? Allora scegli «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Quanto è grande la tua batteria domestica?";
  @override
  String get accuWeetNiet =>
      "Non lo so";
  @override
  String get accuZonderGrootte =>
      "Senza la capacità, l’app non stima la sera. La trovi nell’app o nel manuale della batteria.";
  @override
  String get accuHint =>
      "Inserisci la capacità e l’app stimerà la sera.";
  @override
  String get accuBruikbaar =>
      "Parte utilizzabile";
  @override
  String get accuRendement => "Efficienza di carica e scarica (dalla scheda tecnica)";
  @override
  String get accuVermogen =>
      "Carica e scarica, fino a";
  @override
  String accuStandaard(String v) =>
      "Non lo sai? Lascia così: l’app calcola allora con $v.";
  @override
  String get accuStandVraag =>
      "Quanto è carica ora?";
  @override
  String accuStand(int pct, String tijd) =>
      "Livello: ${percent(pct)} (alle $tijd). L’app calcola da lì.";
  @override
  String get accuUitlegTitel =>
      "Come l’app stima la tua batteria";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "L’app calcola ogni mezz’ora.\n\nLa batteria si carica solo con il sole che la casa e gli elettrodomestici previsti non usano, e non più in fretta di quanto imposti. Senza sole dà corrente alla casa: la sera $avondKw\u00A0kW, la notte $nachtKw\u00A0kW (scelto dall’app). Di ciò che entra, torna indietro circa ${_art('il', rt)}. Il dato è di un produttore (Tesla Powerwall 3, scheda tecnica 2023); la tua batteria può essere diversa. Se l’app non sa quanto è carica, usa la stima di ieri, altrimenti: vuota a mezzanotte. È tutto una stima.";
  @override
  String accuTot(String tijd) =>
      "Basta fino alle $tijd circa.";
  @override
  String get accuTotOchtend =>
      "Basta fino al mattino.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: stasera con la batteria, dalle $tijd";
  @override
  String accuAuto(String kwh) =>
      "Stima: circa $kwh\u00A0kWh dalla batteria. Quello che prende l’auto, la casa non lo ha più di notte.";
  @override
  String accuWhyStartStand(String kwh) =>
      "A mezzanotte conteneva circa $kwh\u00A0kWh: dal livello che hai indicato.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "A mezzanotte conteneva circa $kwh\u00A0kWh: la stima di ieri.";
  @override
  String get accuWhyStartLeeg =>
      "Non sappiamo quanto fosse carica: supponiamo che a mezzanotte fosse vuota.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "La tua batteria: $kwh\u00A0kWh, ${percent(pct)} utilizzabile, carica e scarica fino a $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Oggi il sole la carica con circa $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Dopo il sole, la casa ne usa circa $kwh\u00A0kWh (frigorifero, luci).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: circa $kwh\u00A0kWh dalla batteria.";
  @override
  String accuOverzicht(String kwh) =>
      "Dalla batteria per i tuoi elettrodomestici: circa $kwh\u00A0kWh del tuo sole (stima).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Oggi resta fuori dal piano e dalle notifiche.';
  @override
  String get alGedaanUitleg =>
      'Non conta come risparmio.';
  @override
  String get alGedaan =>
      'Già fatto';
  @override
  String get alGedaanNietGeteld =>
      'Già fatto. Non conta come risparmio.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: oggi non ci sta. Hai scelto di non pianificare nulla tra le $van e le $tot.'
          : '$naam: domani non ci sta. Hai scelto di non pianificare nulla tra le $van e le $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: oggi non c’è nessuno a casa per accendere l’elettrodomestico.'
          : '$naam: domani non c’è nessuno a casa per accendere l’elettrodomestico.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: oggi di giorno non rientra nelle ore economiche. Accendi quando ti è comodo."
          : "$naam: domani di giorno non rientra nelle ore economiche. Accendi quando ti è comodo.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: oggi nessun momento fuori dalle ore più care.'
          : '$naam: domani nessun momento fuori dalle ore più care.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Su 3 fasi oggi avanza troppo poco sole: servono almeno $kw.'
          : 'Su 3 fasi domani avanza troppo poco sole: servono almeno $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Su 1 fase si può dalle $van alle $tot, se la wallbox o l’auto lo consente.';
  @override
  String widgetKlaar(String tijd) =>
      'finisce $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: tanto può far risparmiare. Quanto fa risparmiare a te lo vedi in «$overzichtTitel» dopo qualche settimana.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'La tua prova è iniziata';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      "Ora l’app può davvero aiutarti. Per questo la tua prova gratuita di $dagen giorni parte da oggi. Volevi solo dare un’occhiata? Ripristina le impostazioni precedenti ($pad) entro ${_plural(proberen, one: '$proberen giorno', other: '$proberen giorni')} e questa prova non verrà conteggiata. Puoi farlo una sola volta.";
  @override
  String avondNachtStil(String van, String tot) =>
      "«$stilleUrenTitel» è attivo ($van\u2060–\u2060$tot). Per questo la notifica non arriva: di notte l’app non pianifica nulla.";
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      "«$stilleUrenTitel» è attivo ($van\u2060–\u2060$tot). La notifica arriva solo per una notte economica fuori da quelle ore.";
  @override
  String get stilleUrenAuto => "Non vale per l’auto: si ricarica in silenzio.";
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, acqua calda e pompa di calore';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Oggi la tua pompa di calore usa il sole da sola (${approx('$kw\u00A0kW')}). Per i tuoi elettrodomestici ne resta troppo poco.'
          : 'Domani la tua pompa di calore usa il sole da sola (${approx('$kw\u00A0kW')}). Per i tuoi elettrodomestici ne resta troppo poco.')
      : 'La tua pompa di calore usa di giorno ${approx('$kw\u00A0kW')} del sole. Gli orari ne tengono conto.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Non aggiornato: ora è in uso un’altra casa.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Questo collegamento appartiene a «$naam». L’app condivide cicli e impostazioni solo mentre quella casa è in uso.";
  @override
  String get huisAlleenZon =>
      "Contano solo i cicli col sole. Anche la tua famiglia vede «Già fatto», solo per oggi. «Oggi no» resta tuo. Vede anche a che ora hai avviato un elettrodomestico.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Copia le impostazioni dal telefono $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Copia le impostazioni dal telefono: $name";
  @override
  String get huisgenootVeranderd =>
      "Qualcuno in famiglia ha cambiato qualcosa. Vuoi copiare la modifica?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Impostato in modo diverso su questo telefono: $wat. Copiando la modifica, cambia anche questo.';
  @override
  String get huisgenootBekijken =>
      "Vedi";
  @override
  String get pauzeSamenTitel =>
      "Pausa";
  @override
  String get pauzeSamenUitleg =>
      "Niente notifiche per un po’. Sei via? Allora anche niente piano e widget. L’ultima sera arriva comunque la notifica per il giorno dopo.";
  @override
  String get pauzeOokPlan =>
      "Niente piano né widget (sono via)";
  @override
  String get huisToevoegenNog =>
      "Aggiungi un’altra casa";
  @override
  String get jeGegevens =>
      "Nuovo telefono";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Le regole di calcolo sono pubbliche';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Case";
  @override
  String get huisToevoegen =>
      "Aggiungi una seconda casa";
  @override
  String get huisToevoegenUitleg =>
      "Per esempio una casa vacanze. Ogni casa ha il suo luogo, i suoi pannelli, apparecchi e registro.";
  @override
  String get huisToevoegenKnop =>
      "Aggiungi";
  @override
  String get huisNaamDit =>
      "Nome di questa casa";
  @override
  String get huisNaamNieuw =>
      "Nome della nuova casa";
  @override
  String get huisNaamThuis =>
      "Casa";
  @override
  String get huisNaamVakantie =>
      "Casa vacanze";
  @override
  String get huisNieuwStart =>
      "La nuova casa parte con le stesse impostazioni, senza registro. Poi scegli nelle Impostazioni ($grpPlaatsPanelen) il luogo e i pannelli di quella casa.";
  @override
  String huisWisselMislukt(String name) =>
      "Il cambio non è riuscito. Resti in $name. Riprova più tardi.";
  @override
  String huisWisselVraag(String name) =>
      "Passare a $name? L’app riparte con le impostazioni e il registro di quella casa.";
  @override
  String get huisWisselen =>
      "Cambia";
  @override
  String get huisInGebruik =>
      "In uso";
  @override
  String get huisHernoemen =>
      "Rinomina";
  @override
  String get huisVerwijderen =>
      "Rimuovi casa";
  @override
  String huisVerwijderVraag(String name) =>
      "Rimuovere $name? Le impostazioni e il registro di quella casa verranno cancellati. Non si può annullare.";
  @override
  String huisOpties(String naam) =>
      "Opzioni per $naam";
  @override
  String get huisAppBreed =>
      "Lingua, notifiche e il tuo acquisto valgono per tutte le case. La famiglia è legata a una sola casa. Un file per un nuovo telefono contiene tutte le case.";
  @override
  String batterijAvond(String kwh) =>
      "Stima: dopo il sole, la batteria fornisce circa $kwh\u00A0kWh per la sera.";
  @override
  String get batterijWhyTitel =>
      "Come stimiamo la tua batteria";
  @override
  String get batterijWhyRendement =>
      "Del sole che entra, torna fuori circa l’89%: una parte si perde in carica, una parte in scarica. Il dato è di un produttore (Tesla Powerwall 3, scheda tecnica 2023). La tua batteria può essere diversa.";
  @override
  String get batterijWhyOnzeker =>
      "È una stima: il sole, il tuo consumo reale e il livello della batteria possono essere diversi.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Pompa della piscina";
  @override
  String get ogGeneratorKnop =>
      "Generatore";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Faccio andare il generatore per $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Per quanto?";
  @override
  String get ogGeneratorKw =>
      "Quanti kW vanno nella batteria?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Conta quel giorno come +$kwh\u00A0kWh, nel momento in cui la batteria è più scarica. Sono numeri tuoi.";
  @override
  String ogGenerator(String kwh) =>
      "Generatore: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "In %";
  @override
  String get ogInVolt =>
      "In volt";
  @override
  String get ogVoltUitleg =>
      "Misura la tensione quando la batteria non ha caricato né fornito corrente da 6 ore. Per esempio al mattino presto, prima che il sole arrivi sui pannelli, con il più possibile spento. Sotto carico la batteria sembra più scarica di quanto sia. La tabella è di Trojan, per batterie al piombo a liquido a 25\u00A0°C. Per AGM o gel è una stima.";
  @override
  String get inAgenda =>
      "Aggiungi al calendario";
  @override
  String agendaTitel(String apparaat) =>
      "Accendi: $apparaat";
  @override
  String get agendaMislukt =>
      "Nessun calendario trovato su questo telefono.";
  @override
  String get csvKnop =>
      "Registro come foglio di calcolo (CSV)";
  @override
  String get fooiUitleg =>
      "Una mancia aiuta a pagare i server per il meteo, i prezzi dell’elettricità e la condivisione con chi vive con te, e i costi dello sviluppo stesso, come GitHub. Così SunMoment resta senza pubblicità e senza account, e gratuita per chi non può pagare. La mancia è facoltativa e non sblocca nulla in più.";
  @override
  String fooiKnop(String prijs) =>
      "Mancia $prijs";
  @override
  String get fooiDank =>
      "Grazie per la mancia.";
  @override
  String get fooiMinder =>
      "Una in meno";
  @override
  String get fooiMeer =>
      "Una in più";
  @override
  String get fooiAantal =>
      "Numero di mance";
  @override
  String get fooiAantalInPlay =>
      "Più di una? Scegli la quantità nella schermata di pagamento di Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Il tuo prezzo per kWh";
  @override
  String get allInUitleg =>
      "Con i prezzi orari paghi più del prezzo di borsa. Scrivi quello che si aggiunge per kWh, come risulta dalla bolletta o dal contratto: imposte e oneri, e il margine del tuo fornitore, entrambi senza IVA. Così vedi quanto costa ogni ciclo, in centesimi. Senza questi numeri vedi solo economico e caro. Svuota i campi per cancellare il tuo prezzo.";
  @override
  String get allInBelasting =>
      "Imposte e oneri per kWh (senza IVA)";
  @override
  String get allInOpslag =>
      "Margine del fornitore per kWh (senza IVA)";
  @override
  String get allInBtw =>
      "IVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Esempio: con un prezzo di borsa di $beurs per kWh paghi $prijs per kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag con il tuo prezzo";
  @override
  String get vergelijkFormule =>
      "Calcola la media con il tuo prezzo";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Media delle $uren ore che l’app conosce, ogni ora conta allo stesso modo. La bolletta annuale è più precisa: tiene conto di quando hai davvero usato la corrente.";
  @override
  String get voorproefTitel =>
      "Immissione in rete all’anno";
  @override
  String get voorproefVeld =>
      "kWh immessi in rete l’anno scorso (dalla bolletta annuale)";
  @override
  String voorproefTekst(String kwh) =>
      "Immetti in rete ${approxKwh(kwh)} all’anno.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Con ${_plural(n, one: '$n ciclo', other: '$n cicli')} a settimana con il tuo sole immetti in rete ${approxKwh(kwh)} in meno all’anno. È una stima.";
  @override
  String get voorproefStaffels =>
      "Alcuni fornitori addebitano i costi di immissione a scaglioni: oltre un certo numero di kWh paghi un importo più alto. Il tuo fornitore ti può dire come funziona nel tuo caso.";
  @override
  String balkonTitel(int watt) =>
      "Quanto darebbero $watt W sul mio balcone?";
  @override
  String get balkonUitleg =>
      "Solo una prova: le tue impostazioni non cambiano. L’app calcola con normali pannelli solari da 430\u00A0Wp l’uno. Scegli qui sotto quanto è potente il tuo kit.";
  @override
  String get balkonRechtop =>
      "Verticale (sulla ringhiera del balcone)";
  @override
  String get balkonSchuin =>
      "Inclinato (a terra o su un tetto piano)";
  @override
  String balkonJaar(String kwh) =>
      "In un anno normale ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Oggi, con il meteo attuale: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Questo è ciò che producono i pannelli. Risparmi solo su ciò che la casa usa in quel momento; il resto va spesso in rete senza compenso.";
  @override
  String get balkonNietOpgeslagen =>
      "È una stima in kWh. Non è stato salvato nulla. L’app calcola con un balcone senza ombra. Se c’è ombra, sarà meno.";
  @override
  String get stroomkaartTitel =>
      "Prezzo ora per ora";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Prezzo ora per ora. Economico: $goedkoop. Caro: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Con il tuo prezzo: da ${approx(laag)} a ${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "A casa, giorno per giorno";
  @override
  String get weekroosterUitleg =>
      "Per esempio a casa il lunedì e al lavoro il mercoledì. L’asciugatrice e gli apparecchi senza timer aspettano allora che qualcuno sia a casa.";
  @override
  String get weekroosterThuis =>
      "A casa";
  @override
  String get weekroosterWegWisselt =>
      "Fuori, l’orario varia";
  @override
  String weekroosterWegTot(String tijd) =>
      "Fuori, a casa dalle $tijd";
  @override
  String get weekroosterGelijk =>
      "Uguale ogni giorno";
  @override
  String get huisInstellingenOvernemen =>
      "Copia le impostazioni dalla famiglia";
  @override
  String get huisInstellingenVraag =>
      "Copiare le impostazioni della tua famiglia?";
  @override
  String get huisInstellingenUitleg =>
      "Il tuo luogo, tetto, apparecchi, timer, contratto e prezzi, gestore di rete e auto diventano quelli dell’altro telefono. Le tue notifiche, la lingua, «$grpThuisWeg», l’acquisto e il collegamento restano tuoi.";
  @override
  String get huisInstellingenKnop =>
      "Copia";
  @override
  String get huisInstellingenKlaar =>
      "Impostazioni copiate";
  @override
  String get huisInstellingenFout =>
      "Non è riuscito. Riprova più tardi.";
  @override
  String get huisInstellingenDelen =>
      "La tua famiglia riceve anche il tuo luogo, tetto, apparecchi, timer, contratto, prezzi e auto, cifrati, per poterli prendere. Non succede mai da solo. Vede anche il nome di questo telefono.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Condividi le mie impostazioni con la famiglia";
  @override
  String wegVanTot(String van, String tot) =>
      "Via ${_prep('dal', van)} ${_prep('al', tot)}";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Sei via fino ${_prep('al', tot)}. Fino ad allora niente piano e niente notifiche.${offGrid ? " L’app segue solo la batteria." : ""}";
  @override
  String get wegTerug =>
      "Sono di nuovo a casa";
  @override
  String get wegWidget =>
      "Sei via";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Domani sei via";
  @override
  String get dakPlatLiggend =>
      'Steso in piano (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Tetto piano con est e ovest? Dividilo in due parti';
  @override
  String get warmtepompVraag =>
      'Pompa di calore per il riscaldamento';
  @override
  String warmtepompKw(String kw) =>
      'Di giorno in inverno: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Una stima. In inverno una pompa di calore usa corrente anche di giorno. Quella corrente va prima alla pompa di calore, quindi resta meno sole per i tuoi elettrodomestici. Nei giorni più miti l’app conta di meno, nei giorni caldi niente. Forse l’app della tua pompa di calore mostra quanto usa di giorno. Non contare qui l’acqua calda. Quella la indichi alla voce dello scaldabagno.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Stanotte corrente economica: $venster';
  @override
  String get avondmeldingNacht =>
      'Notifica della sera: notte a costo minore';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Cosa invia l’app";
  @override
  String get privacyKopWeer =>
      "Meteo";
  @override
  String get privacyKopHuisgenoten =>
      "Famiglia";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Nessun account. L’app non ci manda niente che possiamo leggere.",
        "Riceviamo solo i messaggi di feedback che ci mandi tu.",
        "Tutte le tue impostazioni restano sul telefono, a meno che tu non colleghi la tua famiglia. Con un contratto dinamico il telefono scarica da Bunny.net anche il file dei prezzi della tua zona di prezzo.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "È il telefono stesso a chiedere la previsione (dati di servizi meteorologici come il tedesco DWD). Come per ogni richiesta su Internet, la fonte meteo vede il tuo indirizzo IP.",
        "La tua previsione è fatta per il tuo punto. Il telefono scarica una regione ampia dai nostri file meteo su Bunny.net e sceglie da solo il tuo punto. Così nessuno sa dove abiti. Come per ogni richiesta su Internet, Bunny.net vede il tuo indirizzo IP, ma non il tuo punto né le tue impostazioni.",
        "Bright Sky è solo una riserva: se i nostri file meteo non rispondono, un telefono Android chiede il meteo a Bright Sky. Bright Sky riceve allora la tua posizione, arrotondata a una zona di circa 10 km. Non su iPhone e iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Solo se colleghi la tua famiglia.",
        "In quel caso l’elenco di quale elettrodomestico hai avviato e quando e le impostazioni della tua casa (località, tetto, elettrodomestici, contratto) passano cifrati attraverso il nostro piccolo script su Bunny.net. Viene trasmesso anche quale elettrodomestico hai segnato oggi come «Già fatto». Non conta mai come risparmio.",
        "Noi non possiamo leggere questi dati. Un familiare riprende le tue impostazioni solo toccando un pulsante, mai in automatico.",
      ];
  @override
  String get privacyAllesLezen =>
      "Leggi tutto";
  @override
  String get beloftesKop =>
      "Promesse che puoi verificare";
  @override
  String get belofteAccount =>
      "Nessun account";
  @override
  String get belofteAccountCheck =>
      "Non crei nessun account da noi e non accedi mai da noi.";
  @override
  String get belofteTracking =>
      "Nessun tracciamento";
  @override
  String belofteTrackingCheck(String online) =>
      "In «$online» vedi le ultime richieste dell’app e dove sono andate.";
  @override
  String get belofteData =>
      "I tuoi dati sono tuoi";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: tutti i tuoi dati in un solo file.";
  @override
  String get belofteSom =>
      "Ogni risparmio ha il suo calcolo";
  @override
  String get belofteSomCheck =>
      "Tocca la (i) accanto a un risparmio.";
  @override
  String get belofteOnafhankelijk =>
      "Indipendente";
  @override
  String get belofteOnafhankelijkCheck =>
      "Nessun accordo con fornitori di energia. Niente pubblicità, niente abbonamento.";
  @override
  String get helpVerbeterenTitel =>
      "Aiuta a migliorare SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Invia alcuni numeri che leggi prima tu";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment non ha software di tracciamento. Vuoi aiutare? Allora invia questi numeri. Li vedi qui sotto, esattamente come finiranno nell’e-mail. Non viene inviato nulla in automatico: l’e-mail la invii tu, e prima puoi cancellare quello che vuoi.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'circa\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Per te è tutto gratis";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Non hai pannelli solari e paghi lo stesso prezzo tutto il giorno. Quindi non c’è nulla di bloccato: nell’app resta tutto gratis. Se aggiungi pannelli, ore economiche o prezzi orari, potrai avviare qui la prova gratuita di $dagen giorni quando vuoi."
      : "Non hai pannelli solari e paghi lo stesso prezzo tutto il giorno. Quindi non c’è nulla di bloccato: nell’app resta tutto gratis. Se aggiungi pannelli, ore economiche o prezzi orari, da quel momento inizierà la prova gratuita di $dagen giorni.";
  @override
  String get koopMens =>
      "Il tuo acquisto paga le previsioni meteo e mantiene l’app senza pubblicità e senza account SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Paghi lo stesso prezzo tutto il giorno. Un contratto con ore economiche ti farebbe risparmiare? Inserisci i prezzi di un’offerta che hai trovato tu.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Il tuo prezzo ora: $prijs per kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Prezzo nelle ore economiche, tutto compreso";
  @override
  String get vergelijkDuur =>
      "Prezzo nelle ore più care, tutto compreso";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Prima inserisci il tuo prezzo per kWh. Poi l’app può confrontare.";
  @override
  String get vergelijkEenAltijd =>
      "Con questi prezzi il tuo prezzo è sempre più conveniente.";
  @override
  String get vergelijkUrenAltijd =>
      "Con questi prezzi un contratto con ore economiche è sempre più conveniente. Anche il suo prezzo nelle ore più care è più basso del tuo prezzo.";
  @override
  String vergelijkDrempel(int procent) =>
      "Le ore economiche fanno risparmiare solo se usi più ${_art('del', procent)} della tua elettricità nelle ore economiche.";
  @override
  String get vergelijkUurUitleg =>
      "Hai un contratto con prezzi orari. Confronta quanto hai pagato in media con un prezzo fisso.";
  @override
  String get vergelijkGemiddeld =>
      "Pagato in media per kWh, tutto compreso (dalla bolletta)";
  @override
  String get vergelijkVast =>
      "Prezzo fisso da confrontare, tutto compreso";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Con i prezzi orari hai pagato circa $verschil in meno per kWh rispetto a questo prezzo fisso.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Questo prezzo fisso è circa $verschil per kWh più basso di quanto hai pagato con i prezzi orari.";
  @override
  String get vergelijkGelijk =>
      "Con questi prezzi costa più o meno lo stesso.";
  @override
  String get vergelijkZonderPrijzen =>
      "Inserisci entrambi i prezzi qui sopra, poi l’app li confronta.";
  @override
  String get vergelijkGrens =>
      "Qui conta solo il prezzo per kWh. Quote fisse mensili e sconti non sono inclusi; confrontali tu. L’app non nomina fornitori.";
  @override
  String get prijzenVeranderdTitel =>
      "I tuoi prezzi sono cambiati?";
  @override
  String get prijzenVeranderdTekst =>
      "I prezzi possono cambiare, per esempio con un nuovo anno o un nuovo contratto. Dai un’occhiata all’ultima bolletta. Con i prezzi giusti, gli importi nell’app sono giusti.";
  @override
  String get prijzenNakijken =>
      "Controlla i prezzi";
  @override
  String get prijzenKloppen =>
      "Ancora giusti";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regole e importi del tuo Paese controllati l’ultima volta ${_prep('il', datumEind(datumMetJaar(d)))}";
  @override
  String get stroomEnPrijs =>
      'Elettricità e prezzo';
  @override
  String get zonnepanelenGeen =>
      'Pannelli solari: nessuno';
  @override
  String get geenAuto =>
      'Nessuna auto';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases fase, $amps\u00A0A', other: 'Auto: $phases fasi, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 auto';
  @override
  String get kwhPerBeurtVraag =>
      'Quanta elettricità usa un ciclo?';
  @override
  String kwhStandaard(String v) =>
      'Non lo sai? Lascia $v.';
  @override
  String get drogerSoortVraag =>
      'Che tipo di asciugatrice hai?';
  @override
  String get drogerCondens =>
      'Asciugatrice a condensazione o a evacuazione';
  @override
  String get drogerWarmtepomp =>
      'Asciugatrice a pompa di calore';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Un’asciugatrice a pompa di calore usa molta meno elettricità. Contiamo circa $kwh per ciclo. È una stima: se conosci il valore esatto, cambialo qui sotto.';
  @override
  String get stilleUrenUitleg =>
      'L’app non pianifica nessun ciclo in queste ore, anche se l’elettricità costa meno. Utile se hai dei vicini.';
  @override
  String get stilleUrenVan =>
      'Dalle';
  @override
  String get wakkerUrenTitel =>
      'In quali ore non dormi?';
  @override
  String get stilleUren2Titel =>
      'Anche un riposo durante il giorno';
  @override
  String get stilleUrenTot =>
      'Alle';
  @override
  String get resetTitel =>
      'Un’impostazione è stata ripristinata';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'All’avvio l’app non è riuscita a leggere un’impostazione. È tornata come all’inizio. Controlla nelle Impostazioni che sia tutto giusto.' : 'All’avvio l’app non è riuscita a leggere un’impostazione in «$groep». È tornata come all’inizio. Controlla lì nelle Impostazioni che sia tutto giusto.';
  // r4-c
  @override
  String get crashKaartTitel => 'Qualcosa è andato storto';
  @override
  String get crashKaartTekst =>
      'Vuoi inviare un rapporto? Prima vedi cosa contiene. Non viene inviato nulla da solo.';
  @override
  String get crashKaartKnop => 'Vedi il rapporto';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Oggi no';
  @override
  String get vandaagNietAlle => 'Tutti: oggi no';
  @override
  String get alGedaanNietOpZon => 'Già fatto (non col sole)';
  @override
  String get alGedaanTeltNiet => 'Già fatto, non col sole. Non conta come risparmio.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: oggi no o già fatto';
  @override
  String drogerMorgen(String tijd) => 'Domani alle $tijd c’è abbastanza sole per l’asciugatrice.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'In inverno: la domenica sera il giorno migliore della settimana per il bucato, se c’è. E in una giornata di sole una notifica al mattino.';
  @override
  String get meldingAvondSub =>
      'La sera prima di una giornata di sole: cosa preparare per domani.';
  @override
  String meldingGemist(int n) =>
      'La notifica del mattino non è arrivata ${_plural(n, one: 'una volta', other: '$n volte')} negli ultimi giorni. Spesso il telefono ferma l’app per risparmiare batteria.';
  @override
  String get balkUitlegKnop => 'Cosa significano le barre?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sole e temperatura';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Oggi il sole è più forte tra le $from e le $to.'
          : 'Domani il sole è più forte tra le $from e le $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Oggi poco sole.' : 'Domani poco sole.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Fino a $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'fino a $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Stendi il bucato fuori? Sole e caldo aiutano. L’app non sa se pioverà.';
  @override
  String somInJaar(int jaar, String som) => 'Nel $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'I tuoi dati in un unico file';
  @override
  String get verhuisUitleg =>
      'Metti le impostazioni e il registro in un unico file. Invialo a te stesso, per esempio via e-mail o nel tuo cloud. Poi aprilo qui sul nuovo telefono. Il file è anche una copia leggibile dei tuoi dati.\n\nIl file contiene la tua località: condividilo solo con te stesso. La chiave della tua famiglia non c’è: collega di nuovo il nuovo telefono. L’acquisto lo recuperi con «$herstelKnop» in $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Crea e condividi il file';
  @override
  String get verhuisOpenen =>
      'Apri file';
  @override
  String get verhuisVervangVraag =>
      'Trasferire i dati?';
  @override
  String get verhuisOverzetten =>
      'Trasferisci';
  @override
  String get verhuisKlaar =>
      'Fatto: i tuoi dati ora sono su questo telefono.';
  @override
  String get verhuisFoutGeenBestand =>
      'Questo non è un file di SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Questo file viene da una versione più recente di SunMoment. Aggiorna prima l’app.';
  @override
  String get verhuisFoutKapot =>
      'Questo file è danneggiato. Scegli un altro file di SunMoment, per esempio un backup più vecchio, oppure crea un nuovo file.';
  @override
  String get verhuisGeenDeelscherm =>
      'La condivisione non funziona su questo telefono.';
  @override
  String get verhuisHuizenOntbreken =>
      "Attenzione: questo file contiene solo la casa in uso.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: i miei dati';
  @override
  String get verhuisNotitie =>
      'Le tue impostazioni e il tuo registro di SunMoment. Apri SunMoment sul nuovo telefono e tocca «$alElders → $verhuisStart» nella prima schermata. Oppure più tardi: $instellingen → $grpApp → $jeGegevens. Contiene la tua località: condividilo solo con te stesso.';
  @override
  String get verhuisStart =>
      'Nuovo telefono o un backup? Ripristina i dati';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Ombra sul tuo pannello da balcone?'
      : 'Ombra sul tetto?';
  @override
  String get schaduwUitleg =>
      'C’è un albero o una casa davanti al sole? Scegli fino a che ora o da che ora i tuoi pannelli sono all’ombra. In quelle ore l’app conta solo la luce del cielo, non il sole diretto. L’ombra cambia con le stagioni, quindi è una stima.';
  @override
  String get schaduwTot =>
      'Ombra fino a circa';
  @override
  String get schaduwVanaf =>
      'Ombra da circa';
  @override
  String get schaduwGeen =>
      'Nessuna';
  @override
  String ampSpoken(int amps) => '$amps ampere';
  @override
  String kwhSpoken(int kwh) => '$kwh chilowattora';
  @override
  String get autoKlaarVraag =>
      'A che ora deve essere carica l’auto?';
  @override
  String get autoKwhVraag =>
      'Quanto ricarichi di solito?';
  @override
  String get autoKwhUitleg =>
      'Più o meno quanti kWh aggiunge alla batteria una ricarica abituale. Molte auto e wallbox lo mostrano dopo la ricarica. Se non lo sai, l’app indica tutta la fascia economica.';
  @override
  String get autoKwhWeetNiet =>
      'Non lo so';
  @override
  String get autoKwhAnders =>
      "Altra quantità";
  @override
  String get autoZelfZetten =>
      'L’app non avvia la ricarica da sola. Imposta questo orario nell’app dell’auto o sulla wallbox.';
  @override
  String get autoTijdMaaktNietUit =>
      "Auto: i prezzi cambiano appena da un’ora all’altra. L’orario non cambia (quasi) nulla in bolletta.";
  @override
  String get autoPrijzenNogNiet =>
      "Auto: i prezzi orari fino all’ora in cui l’auto deve essere carica non ci sono ancora. Di solito arrivano nel corso del pomeriggio o della sera.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Le impostazioni e il registro di questo telefono saranno sostituiti da quelli del file.'
      : 'Le impostazioni e il registro di questo telefono saranno sostituiti da quelli del file ${_prep('del', datumEind(datum))}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Chi vive con te se ne accorgerà: i cicli di questo telefono vengono sostituiti.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Viene sostituita solo la casa $naam. Le tue altre case restano come sono.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Le altre case del file non vengono aggiunte: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Vengono aggiunte le altre case del file: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: ricarica dalle $from alle $to. È quando la corrente costa meno.'
          : 'Auto: ricarica dalle $from alle $to ($kwh\u00A0kWh). È quando la corrente costa meno.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: fino alle $to la corrente è ugualmente economica a ogni ora. Ricarica quando ti è comodo.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: ricarica dalle $from alle $to ($kwh\u00A0kWh). Le ore economiche da sole non bastano.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: fino alle $to non c’è abbastanza tempo per $kwh\u00A0kWh. Ricarica dalle $from alle $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'In questo tempo entrano circa $fits\u00A0kWh. Vuoi di più? In $waar, sposta più avanti l’ora in cui l’auto deve essere carica.';
  // top10-c
  @override
  String get feedbackZin =>
      'Questa frase è sbagliata';
  @override
  String get feedbackZinUitleg =>
      'C’è una frase nell’app sbagliata o che suona strana? Copiala qui sotto e scrivi come sarebbe meglio. Inviamo anche la tua lingua e i nomi delle ultime schermate; li vedi qui sotto.';
  @override
  String get feedbackZinSjabloon =>
      'La frase nell’app:\n\nMeglio così:\n';
  @override
  String get maandDelenTip =>
      'Condividi come immagine';
  @override
  String get deelPlaatjeUitleg =>
      'Questa è l’immagine che condividi. Non mostra nomi né località.';
  @override
  String get deelOpPlay =>
      'SunMoment · su Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · sull’App Store';
  @override
  String get weerdataKortZonder =>
      'Meteo: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Da ${weekdagLang(weekday)} la tua batteria sarà scarsa.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Da ${weekdagLang(weekday)} la tua batteria sarà scarsa. Meglio fare il bucato ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Un kWh costa allora $at, in un momento qualsiasi $normal. Non è più economico, quindi qui l’app non conta alcun risparmio.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Inverno: poco sole';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Il tuo kit da balcone riceve poco sole fino a circa ${maandNaam(maand)}. In una giornata di sole qui vedi comunque il momento migliore.'
      : 'I tuoi pannelli ricevono poco sole fino a circa ${maandNaam(maand)}. In una giornata di sole qui vedi comunque il momento migliore.';
  @override
  String netTip(String van, String tot) =>
      "Utile per la rete: tra le $van e le $tot usa meno corrente che puoi. Luci, TV e portatile non sono un problema.";
  @override
  String get netTipBron =>
      'Fonte: governo olandese (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Si apre nel browser';
  @override
  String get nieuwTitel =>
      'Novità';
  @override
  String get nieuwTekst =>
      "Ora puoi collegare il contatore, l’inverter o la batteria domestica, di solito sulla tua rete Wi-Fi. Così vedi cosa succede davvero adesso, anche nei grafici in «$meerKnop».";
  @override
  String get onlineTitel =>
      'Cosa ha fatto l’app online?';
  @override
  String get onlineUitleg =>
      'Le ultime 50 volte che l’app ha scaricato o inviato qualcosa via internet. Questo elenco resta sul tuo telefono. C’è scritto «Non riuscito»? È normale se per un po’ non avevi internet. L’app riprova più tardi. Bunny.net e Bright Sky sono i server da cui l’app scarica il meteo e i prezzi. Non sono in questo elenco: acquisti, mance e recensioni. Li gestisce il telefono stesso con Google Play o l’App Store.';
  @override
  String get onlineLeeg =>
      'Ancora niente.';
  @override
  String get onlineWissen =>
      "Cancella l’elenco";
  @override
  String get onlineVaakGelezen =>
      "Ciò che l’app legge online ogni minuto, come un apparecchio via internet, compare qui solo per le ultime 10 volte.";
  @override
  String get onlineWeerBestanden =>
      'Meteo (file meteo propri, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Meteo (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Prezzi dell’elettricità (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tariffa di rete (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Inviato: una grande area intorno alla tua località (grande più o meno come un Paese). Non dove abiti.';
  @override
  String get onlineStuurtPlaats =>
      'Inviato: la tua località, arrotondata a circa 10\u00A0km, e la data';
  @override
  String get onlineStuurtZone =>
      'Inviato: la tua zona di prezzo e la data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Inviato: il tuo gestore di rete';
  @override
  String get onlineStuurtNiets =>
      'Inviato: niente su di te';
  @override
  String get onlineStuurtHuis =>
      'Inviato: un codice casuale per la tua famiglia e uno per questo telefono (non il tuo numero di telefono), e un numero di controllo. Il resto è cifrato.';
  @override
  String get onlineGelukt =>
      'Riuscito';
  @override
  String get onlineNietNieuw =>
      'Riuscito, niente di nuovo';
  @override
  String get onlineMislukt =>
      'Non riuscito';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Costi di immissione per kWh';
  @override
  String get tariefKostenVraag =>
      'Quanto paghi per ogni kWh che immetti in rete? Se non paghi niente, lascia vuoto.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'È più del tuo prezzo della corrente. Intendevi $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Finché hai lo scambio sul posto, ogni kWh che usi tu ti fa risparmiare i costi di immissione: circa $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Finché hai lo scambio sul posto, scegliere l’ora fa risparmiare poco. Paghi costi di immissione? Inseriscili in «Il tuo prezzo della corrente».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Con la tua tariffa ogni kWh che usi tu fa risparmiare ora $now (costi di immissione), e dal $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Con la tua tariffa: comprare energia costa $prijs al kWh, immetterla rende $terug e costa $kosten. Ogni kWh che usi tu fa quindi risparmiare $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Finché hai lo scambio sul posto, ciò che immetti viene compensato con ciò che prelevi. Ma i costi di immissione si pagano su tutto ciò che immetti. Ogni kWh che usi tu fa quindi risparmiare $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Costi di immissione: l’importo che hai inserito tu, dalla bolletta annuale o dal listino prezzi.';
  @override
  String get waarom =>
      'Perché?';
  @override
  String get waaromMoment =>
      'Perché questo momento?';
  @override
  String waaromVan(String naam) =>
      '$naam: perché questo momento?';
  @override
  String get zoRekenenWe =>
      'Come calcoliamo';
  @override
  String get bronnenKop =>
      'Fonti';
  @override
  String get weerBronHint => 'Mostra la fonte meteo';
  @override
  String get alleBronnen =>
      'Tutte le fonti';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'In un momento qualsiasi (partenza tra le $van e le $tot) è in media ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'L’app confronta orari di partenza a distanza di mezz’ora e sceglie la partenza in cui il sole copre meglio i cicli.';
  @override
  String get regelNaWas =>
      'L’asciugatrice parte solo quando la lavatrice ha finito.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Non ci sta più nella parte più soleggiata della giornata. Dopo, il sole copre ancora $approxPrefix${_art('il', pct)}; a partire ${_art('dal', min)} l’app lo pianifica comunque.';
  @override
  String get regelNaElkaar =>
      'Due elettrodomestici non scaldano mai insieme: il successivo parte dopo che il precedente ha scaldato.';
  @override
  String regelTimerPast(String uren) =>
      'Il tuo timer arriva al massimo a $uren in avanti; questo momento rientra.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Il tuo timer arriva al massimo a $uren in avanti. Quindi lo imposti dalle $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Hai detto che di giorno c’è qualcuno a casa.'
      : 'Hai detto che di giorno non c’è nessuno a casa. Allora il timer avvia il ciclo, e l’asciugatrice va solo quando c’è qualcuno.';
  @override
  String regelThuiskomst(String tijd) =>
      'Rientri verso le $tijd: il ciclo è appena finito.';
  @override
  String get regelOffGrid =>
      'Off-grid: l’app pianifica solo ciò che la batteria e l’inverter reggono.';
  @override
  String waaromSchatting(String tijd) =>
      'Stima dalle previsioni meteo delle $tijd. Più il giorno è lontano, meno la previsione è sicura.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Nel momento migliore i tuoi pannelli danno solo ${approxKwh(kwh)} di sole in più rispetto a un momento qualsiasi. Sotto $grens\u00A0kWh l’app non indica un orario.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag un lavaggio può avere ${approxKwh(kwhDag)} di sole, ${isToday ? 'oggi' : 'domani'} ${approxKwh(kwhNu)}. L’app dice «rimanda» solo se un giorno successivo dà almeno $grens\u00A0kWh in più.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Con la tua tariffa: comprare energia costa $prijs al kWh, immetterla rende $terug. Ogni kWh che usi tu fa quindi risparmiare $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Non hai inserito la tua tariffa. L’app usa la stima per il tuo Paese: un kWh che usi tu fa risparmiare $bereik. Prendiamo il valore basso: $laag.';
  @override
  String get bronSchatting =>
      'Stima per il tuo Paese: ricerca di SunMoment su prezzi dell’energia e compensi per l’immissione (ottobre–novembre 2026).';
  @override
  String get somNietGeteld =>
      'Non contati: il resto dei tuoi consumi e ciò che fa una batteria domestica.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Contano solo i cicli segnati con «$aan» o «$timer».';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n ciclo: in tutto ${approxKwh(kwh)} di sole in più.', other: '$n cicli: in tutto ${approxKwh(kwh)} di sole in più.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Momento qualsiasi ($van–$tot): in media $prijs al kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'La tua abitudine ($uren): in media $prijs al kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam al momento previsto: in media $prijs al kWh.';
  @override
  String get somPrijzenEigen =>
      'Prezzi: quelli che hai inserito.';
  @override
  String somPrijzenVast(String bron) =>
      'Prezzi: i prezzi fissi di queste fasce ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Oggi" : "Domani"} dalle $van alle $tot il prezzo potrebbe essere negativo. È una stima, quindi non è sicuro. Quello che deve andare comunque, fallo andare in quelle ore.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Il prezzo potrebbe essere negativo adesso, fino alle $tot. È una stima, quindi non è sicuro. Quello che deve andare comunque, fallo andare adesso.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Tra le $van e le $tot il prezzo potrebbe essere negativo: immettere in rete potrebbe costarti soldi. In quelle ore usa in casa quanta più energia puoi.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Prezzo stimato durante il ciclo: in media $prijs al kWh, probabilmente tra $lo e $hi. In un momento qualsiasi ($van–$tot) quel giorno: in media $gewoon. Una stima, non il prezzo di borsa.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Prezzo di borsa durante il ciclo: in media $prijs al kWh. In un momento qualsiasi ($van–$tot) quel giorno: in media $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Con la tariffa di rete del tuo gestore di rete, senza imposte, oneri e margine del fornitore.'
      : 'Senza imposte, oneri, tariffa di rete e margine del fornitore.';
  @override
  String regelWakker(String van, String tot) =>
      'Ciò che accendi a mano, e l’asciugatrice, l’app li pianifica solo tra le $van e le $tot.';
  @override
  String get regelGoedkoopst =>
      'L’app sceglie il momento più economico ancora possibile.';
  @override
  String get somGoedkoopBeurt =>
      'Per ogni ciclo guardiamo la differenza di prezzo: il prezzo di confronto meno il prezzo in quel momento. Questa differenza per i kWh del ciclo è il tuo risparmio. Contiamo con i tuoi prezzi del momento in cui l’hai segnato.';
  @override
  String get somTip =>
      'Per consiglio: i kWh della fonte × il tuo prezzo.';
  @override
  String somMetUren(String som) =>
      'Con le tue ore economiche: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Con un solo prezzo: $som';
  @override
  String somOpZon(String som) =>
      'Con il tuo sole: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Ore economiche e consigli: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sole: ${approxKwh(zon)}. Consumo fisso: ${approxKwh(vast)}. Cicli previsti: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batteria: ${approxKwh(begin)} a inizio giornata, ${approxKwh(eind)} alla fine.';
  @override
  String ogSomKrap(String reserve) =>
      'Scarsa vuol dire: a fine giornata la batteria è sotto ${approxKwh(reserve)}, oppure si scarica. È quanto l’app tiene da parte come riserva.';
  @override
  String get taalLandWijzig => 'Modifica';
  @override
  String get beveiligingMail =>
      'Problema di sicurezza? Scrivici un’e-mail.';
  @override
  String get meldingAanzetten => 'Attiva';
  @override
  String get urenOntbreken =>
      'Manca ancora una cosa: scegli quali ore costano meno. Fino ad allora l’app calcola con un solo prezzo.';
  @override
  String urenVerlopen(String naam) =>
      'L’app non è sicura che le tue ore ($naam) siano ancora giuste. Aggiorna l’app, oppure inserisci tu le tue ore economiche. Fino ad allora l’app calcola con un solo prezzo.';
  @override
  String get urenKiezen =>
      'Scegli le tue ore economiche';
  @override
  String get uurprijzenNogNiet =>
      "I prezzi orari di questo giorno non ci sono ancora. Quelli di domani di solito arrivano nel corso del pomeriggio o della sera.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Manca la connessione, quindi i prezzi orari di questo giorno non sono arrivati.";
  @override
  String dektMetZon(int pct) => 'Il sole copre $approxPrefix${_art('il', pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} di sole';
  @override
  String morgenTijd(String tijd) => 'domani $tijd';
  @override
  String startMorgenRond(String tijd) => 'Parte domani verso le $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Il tuo gestore di rete è nella Danimarca orientale (DK2), la tua località in quella occidentale (DK1). L’app usa i prezzi del tuo gestore di rete.'
      : 'Il tuo gestore di rete è nella Danimarca occidentale (DK1), la tua località in quella orientale (DK2). L’app usa i prezzi del tuo gestore di rete.';
  @override
  String get teWeinigZonKort =>
      'I tuoi pannelli producono troppo poco per i tuoi elettrodomestici.';
  @override
  String get huisOnder16 =>
      'Hai meno di 16 anni? Chiedi prima a un genitore.';
  @override
  String get huisQrUitleg =>
      'Siete insieme? Scansiona questo codice con l’altro telefono: $huisHebCode, poi $huisScan.';
  @override
  String get huisQrLabel =>
      'Codice QR. Scansionalo con l’altro telefono';
  @override
  String get huisScan =>
      'Scansiona il codice';
  @override
  String get huisScanUitleg =>
      'Inquadra con la fotocamera il codice QR sull’altro telefono.';
  @override
  String get huisGeenCamera =>
      'La fotocamera qui non funziona. Incolla o scrivi il codice.';
  @override
  String get kwhWatIs =>
      'Che cos’è un kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'Il kWh è una quantità di elettricità. L’app conta un lavaggio come circa $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Più lunga è la barra, più sole c’è quel giorno.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'I tuoi pannelli ${isToday ? 'oggi' : 'domani'} producono troppo poco per i tuoi elettrodomestici. Accendili quando ti fa comodo.';
  @override
  String get zonVergelijk =>
      clockTexts('Rispetto a un momento qualsiasi tra le 07:00 e le 22:00: conta come risparmio solo l’energia in più dal tuo sole.');
  @override
  String get checkMeldingKlaar => 'La prossima notifica è programmata';
  @override
  String get checkMeldingGeen =>
      'Al momento nessuna notifica programmata. È normale se non è in arrivo un buon momento, o se non è uno dei tuoi giorni di notifica.';
  @override
  String get checkGeplandGeenPanelen =>
      'Nessuna notifica del mattino programmata. È normale se oggi non c’è più un momento economico, o se oggi non è uno dei tuoi giorni di notifica.';
  @override
  String proefStartKort(int dagen) =>
      'La prova parte quando tocchi il pulsante e dura $dagen giorni.';
  @override
  String get plaatsVraag =>
      'Dove abiti?';
  @override
  String get apparatenVraag =>
      'Quali elettrodomestici usi?';
  @override
  String get meldingGoedkoop =>
      'Avvisami delle ore economiche';
  @override
  String get ogOpHetNet =>
      'Collegato alla rete';
  @override
  String get koopGeeftJe =>
      'Con un solo acquisto hai:';
  @override
  String get netbedrijfGeen =>
      'Nessun gestore di rete con questo nome.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Rispetto alla tua abitudine: il prezzo medio delle $uren di quel giorno.';
  @override
  String planScheeltGewoonte(String money) =>
      'Rispetto alla tua abitudine, questo piano ti fa risparmiare circa $money';
  @override
  String get netbedrijfVraag =>
      'Il tuo gestore di rete';
  @override
  String get netbedrijfHint =>
      'Il nome è sulla bolletta.';
  @override
  String get netbedrijfZoek =>
      'Cerca';
  @override
  String get netbedrijfNietGeladen =>
      'Impossibile caricare l’elenco. Controlla la connessione a Internet e riprova.';
  @override
  String get contractCheckTitel =>
      'Il tuo contratto fa per te?';
  @override
  String get contractCheckKanNiet =>
      'Il tuo contratto fa per te? Per questo contratto l’app non sa ancora calcolarlo.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Cicli il mese scorso: $beurten. Con le tue ore economiche sono costati ${approx(eigen)}, con un prezzo unico ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Cicli ${_prep('dal', sinds)}: $beurten. Con le tue ore economiche sono costati ${approx(eigen)}, con un prezzo unico ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Cicli il mese scorso: $beurten su $nodig. Il controllo del contratto compare da $nodig cicli.';
  @override
  String get contractCheckPast =>
      'Per questi elettrodomestici il tuo contratto va bene.';
  @override
  String get contractCheckNiet =>
      'Per questi elettrodomestici un prezzo unico sarebbe costato meno.';
  @override
  String get contractCheckScope =>
      'Solo per lavatrice, lavastoviglie e asciugatrice. Il resto della tua elettricità non conta.';
  @override
  String get prijsEenVergelijk =>
      'Un prezzo unico tutto il giorno (per confrontare)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notifica quando diventa economico';
  @override
  String get nuGoedkoopUitleg =>
      'Quando iniziano le ore economiche e non hai ancora segnalato che la tua macchina è accesa.';
  @override
  String get nuGoedkoopTitel =>
      'Ora conviene';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Buon momento per: $apparaten. Conviene fino alle $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Prova SunMoment gratis per $dagen giorni';
  @override
  String proefStartUitleg(int dagen) =>
      'La prova parte quando tocchi il pulsante e dura $dagen giorni. Dopo resta gratis solo il momento più soleggiato di oggi.';
  @override
  String get proefStartDicht =>
      'Dopo la prova queste funzioni restano bloccate finché non acquisti:';
  @override
  String proefStartPrijs(String prijs) =>
      'La versione completa costa $prijs, una sola volta. Nessun abbonamento.';
  @override
  String proefStartKnop(int dagen) =>
      'Inizia $dagen giorni gratis';
  @override
  String proefGestart(int dagen) =>
      'La prova è iniziata: hai accesso a tutte le funzioni per $dagen giorni.';
  @override
  String proefUitlegVast(int dagen) =>
      'La prova dura $dagen giorni dal giorno in cui l’hai iniziata.';
  @override
  String get winkelWegIos =>
      'L’App Store al momento non è raggiungibile. Apri l’App Store, controlla di aver effettuato l’accesso e riprova.';
  @override
  String get geenAankoopIos =>
      'Nessun acquisto trovato su questo Account Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Ultimo aggiornamento automatico: $tijd. Apri SunMoment ogni tanto, così le notifiche restano giuste.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'La notifica delle $tijd non è ancora arrivata.';
  @override
  String get hulpIntroIos =>
      'Ecco come continuare a ricevere le tue notifiche:';
  @override
  List<String> get hulpStappenIos => const [
        'Apri SunMoment ogni tanto. Così l’app prepara le notifiche per i prossimi giorni.',
        'Controlla che le notifiche siano attive: Impostazioni → Notifiche → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Attiva Aggiorna app in background: Impostazioni → Generali → Aggiorna app in background → SunMoment. La modalità Risparmio energetico la sospende.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Tieni premuto un punto vuoto della schermata Home. Poi aggiungi il widget di SunMoment.';
  @override
  String get vooruitTitel =>
      'Forse sole oggi';
  @override
  String get vooruitTekst =>
      'Le previsioni meteo sono vecchie. Apri SunMoment per vedere il piano di oggi.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Nel tuo periodo di prova: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten ciclo', other: '$beurten cicli'),
        if (tips > 0) _plural(tips, one: '$tips consiglio', other: '$tips consigli'),
      ].join(' e ')}, ${approxKwh(kwh)} consumati${geld == null ? '' : '. Ti ha fatto risparmiare circa $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Ancora $approxPrefix${_plural(beurten, one: '$beurten ciclo', other: '$beurten cicli')} e avrai recuperato $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Secondo la stima, è già più dei $prijs che costa SunMoment.';
  @override
  String get terugverdiendTitel =>
      'SunMoment si è ripagato (stima)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Da quando hai iniziato ti ha fatto risparmiare ${approx(bespaard)}. SunMoment è costato $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Come funziona: l’app sceglie i giorni più soleggiati, circa 2 o 3 a settimana, ${timer ? 'e ti dice su quante ore impostare il timer' : 'e ti dice a che ora accendere l’elettrodomestico'}. Giornata grigia? Allora ti dice se conviene aspettare.${knop ? ' Tocca «${timer ? timerGezet : gedaan}» quando lo fai; non devi ricordare altro.' : ''}'
      : 'Come funziona: ogni giorno vedi cosa puoi fare oggi per risparmiare. Tocca il pulsante quando lo fai: così l’app conta quanto risparmi.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Oggi corrente economica' : 'Domani corrente economica'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'L’ora non conta';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batteria stasera: ${approxPercent(pct)}' : 'Batteria domani sera: ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Con il tuo prezzo dell’elettricità l’ora non conta. Per questo l’app non invia notifiche.';
  @override
  String get ritmeElkeDag => 'Ogni giorno';
  @override
  String get panelenOngeveer => 'Quanti pannelli, più o meno?';
  @override
  String panelenGeschat(String panelen) =>
      'L’app allora calcola con $panelen. Il piano è quindi una stima.';
  @override
  String get meerDetails => 'Più dettagli';
  @override
  String get meesteZon => 'più sole';
  @override
  String get panelenVraag =>
      'Hai pannelli solari?';
  @override
  String get contractVraag =>
      'Come paghi la corrente?';
  @override
  String get contractEen =>
      'Stesso prezzo tutto il giorno';
  @override
  String get contractVast =>
      'Prezzo più basso in orari fissi';
  @override
  String get contractUur =>
      'Un prezzo diverso ogni ora o quarto d’ora';
  @override
  String get contractHint =>
      'Guarda la bolletta. Due o più prezzi diversi per kWh: prezzo più basso in orari fissi. Un prezzo, o due volte lo stesso prezzo: stesso prezzo tutto il giorno.';
  @override
  String get contractDk =>
      clockTexts('Quasi ogni gestore di rete fa pagare di più dalle 17:00 alle 21:00. L’app ne tiene conto.');
  @override
  String get contractUurGeen =>
      "L’app non può mostrare i prezzi orari per la tua zona. Guardali nell’app del tuo fornitore.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Per ora l’app qui non mostra più i prezzi orari: non possiamo più usare quei prezzi. Guardali nell’app del tuo fornitore.";
  @override
  String get welkeUren =>
      'Quali ore costano meno?';
  @override
  String get eigenUren =>
      'I miei orari';
  @override
  String get goedkoopVan =>
      'Economico dalle';
  @override
  String get goedkoopTot =>
      'alle';
  @override
  String get weekendGoedkoop =>
      'Economico tutto il fine settimana';
  @override
  String get extraBlok =>
      'Un’altra fascia economica';
  @override
  String get weekendEigenUren =>
      'Altre ore economiche nel fine settimana';
  @override
  String get seizoenEigenUren =>
      'Altre ore economiche in estate o in inverno';
  @override
  String get seizoenUitleg =>
      'Scegli i mesi con altri orari. Negli altri mesi valgono gli orari qui sopra.';
  @override
  String get seizoenMaanden =>
      'In quali mesi?';
  @override
  String get seizoenGeenMaand =>
      'Scegli almeno un mese. Senza un mese questi orari non valgono mai.';
  @override
  String get seizoenWeekendVoorrang =>
      'Nel fine settimana vale ciò che hai scelto per il fine settimana, anche in questi mesi.';
  @override
  String get nlVoorstel =>
      'Di solito è così. In alcune regioni è diverso: guarda il contratto.';
  @override
  String get prijzenVraag =>
      'Quanto costa un kWh? Puoi lasciare vuoto.';
  @override
  String get bandLaag =>
      'Gratis o molto economico';
  @override
  String get bandDal =>
      'Ore economiche';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Una parte del programma gira nelle ore economiche ($tijd).";
  @override
  String get bandMidden =>
      'Ore normali';
  @override
  String get bandPiek =>
      'Ore care';
  @override
  String get prijsPerKwh =>
      'Prezzo per kWh';
  @override
  String get geenGoedkoopMoment =>
      'Oggi non c’è più un momento economico adatto.';
  @override
  String get heleDagGoedkoop =>
      'Oggi la tua tariffa bassa vale tutto il giorno. L’ora non conta.';
  @override
  String get eenPrijs =>
      'Paghi lo stesso prezzo tutto il giorno. Quindi l’ora non conta.';
  @override
  String get prijsUitnodiging =>
      'Inserisci i tuoi prezzi e vedrai quanto risparmi.';
  @override
  String get prijzenInvullen =>
      'Inserisci i prezzi';
  @override
  String get goedkoopTitel =>
      'Ore economiche e consigli';
  @override
  String get goedkoopUitleg =>
      clockTexts('Rispetto al prezzo medio dalle 07:00 alle 22:00 di quel giorno.');
  @override
  String get tipKop =>
      'Consiglio';
  @override
  String get tipWas30 =>
      'Lava a 30 °C invece che a 40 °C. Così consumi solo da un terzo alla metà della corrente.';
  @override
  String get tipWasEco =>
      'Scegli il programma Eco 40-60. Usa in media il 25% di corrente in meno del programma Cotone.';
  @override
  String get tipWasVol =>
      'Lava sempre a pieno carico.';
  @override
  String get tipVaatEco =>
      'Metti la lavastoviglie su eco. Risparmia più del 25% di corrente.';
  @override
  String get tipVaatVol =>
      'Avvia la lavastoviglie solo quando è completamente piena. Così parte meno spesso: sempre piena invece che piena per tre quarti fa risparmiare quasi il 20% di corrente.';
  @override
  String get tipVoorspoelen =>
      'Non sciacquare prima i piatti con acqua calda.';
  @override
  String get tipLijn =>
      'Oggi c’è il sole. Stendi il bucato fuori invece di usare l’asciugatrice.';
  @override
  String get tipWarmtepomp =>
      'Un’asciugatrice a pompa di calore usa circa il 70% di corrente in meno di una normale.';
  @override
  String get doeIk =>
      'Lo faccio';
  @override
  String get nietVoorMij =>
      'Non fa per me';
  @override
  String get tipGeteld =>
      'Contato';
  @override
  String contractHintLand(String naam) =>
      'In bolletta si chiama: $naam.';
  @override
  String bron(String b) =>
      'Fonte: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} nelle ore economiche';
  @override
  String tipScheelt(String x) =>
      'Risparmi ${approx(x)} ogni volta.';
  @override
  String goedkoopWeek(int n) =>
      _plural(n, one: 'Questa settimana $n ciclo nelle ore economiche', other: 'Questa settimana $n cicli nelle ore economiche');
  @override
  String tipsAantal(int n) =>
      'Consigli seguiti: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Economico: $uren${weekend ? ', tutto il fine settimana' : ''}${zondag ? ', tutta la domenica' : ''}${feestdagen ? ' e nei giorni festivi' : ''}';
  @override
  String get huisNieuweCode =>
      'Crea un nuovo codice di collegamento';
  @override
  String get huisNieuweCodeVraag =>
      'Fallo se qualcuno ha il codice e non dovrebbe vedere i tuoi cicli, per esempio su un vecchio telefono. Poi questo telefono usa solo il nuovo codice. Chiedi agli altri della famiglia di inserire presto il nuovo codice: fino ad allora chi ha il vecchio codice può ancora vedere quello che condividono.';
  @override
  String get huisNieuweCodeKnop =>
      'Crea nuovo codice';
  @override
  String get huisNieuweCodeGemaakt =>
      'Nuovo codice creato. Mandalo agli altri della famiglia.';
  @override
  String get huisVerhuisd =>
      'Qualcuno della tua famiglia ha creato un nuovo codice. Chiedi il nuovo codice e inseriscilo qui sotto.';
  @override
  String get huisOpnieuwKoppelen =>
      'Dopo il ripristino di un backup questo telefono non è più collegato. Collegalo di nuovo.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notifica programmata per le $tijd.',
        DayNote.sent => 'Notifica inviata alle $tijd.',
        DayNote.heldBack => 'La notifica delle $tijd non è ancora arrivata: Android la trattiene.',
        DayNote.off => 'Nessuna notifica: la notifica del mattino è disattivata.',
        DayNote.quiet => 'Nessuna notifica: le notifiche sono in pausa.',
        DayNote.noForecast => 'Nessuna notifica: non c’erano ancora previsioni.',
        DayNote.trialOver => 'Nessuna notifica: la prova è finita.',
        DayNote.trialNotStarted => 'Nessuna notifica: la prova non è ancora iniziata.',
        DayNote.otherZone => 'Nessuna notifica: il telefono era in un altro fuso orario.',
        DayNote.noGoodMoment => 'Nessuna notifica: nessun buon momento con il sole.',
        DayNote.rhythm => 'Nessuna notifica: non è uno dei tuoi giorni più soleggiati.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Nessuna notifica: lo stesso sole dei giorni prima, quando ne hai già ricevuta una.',
        DayNote.notRun => 'Nessuna notifica: l’app non ha potuto pianificare.',
      };
  @override
  String get meldingPerDag => 'Giorno per giorno';
  @override
  String get checkAllesGoed => 'Su questo telefono è tutto pronto per la notifica.';
  @override
  String get fixMeldingen => 'Attiva le notifiche';
  @override
  String get fixBatterij => 'Apri le impostazioni della batteria';
  @override
  String fixUitleg(String merk) => 'Aiuto per $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} del tuo sole';
  @override
  String planScheelt(String money) => 'Questo piano ti fa risparmiare circa $money';
  @override
  String get overzichtTitel =>
      "Il tuo risparmio";
  @override
  String get dezeWeek => 'Questa settimana';
  @override
  String get dezeMaand => 'Questo mese';
  @override
  String get sindsBegin => 'Dall’inizio';
  @override
  String waardVanaf(String money, int year) =>
      'Quando lo scambio sul posto finisce ($year), la stessa quantità del tuo sole vale ${approx(money)}. Ciò che fai fino ad allora rientra ancora nello scambio sul posto.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Stima: quanto consuma circa ogni ciclo. Soldi: l’energia in più dal tuo sole, per quanto vale di più un suo kWh rispetto a uno immesso in rete.'
      : 'Stima: quanto consuma circa ogni ciclo.';
  @override
  String get overzichtSamen =>
      'Settimana e mese contano tutta la famiglia. Dall’inizio: solo i tuoi cicli.';
  @override
  String get voorwaarden => 'Termini';
  @override
  String get koopGeldTerug =>
      "Non ti convince? Entro 14 giorni dall’acquisto ti rimborsiamo.";
  @override
  String get ogVraag =>
      "Nessun allaccio alla rete elettrica (casa, baita, barca, camper)";
  @override
  String get ogVraagUitleg =>
      'Per una baita, una barca, un camper o una casa con solo pannelli e batteria. L’app conta allora in kWh e batteria, non in soldi.';
  @override
  String get ogTitel =>
      'Off-grid e batteria';
  @override
  String ogKort(String kwh, int pct) =>
      'Batteria $kwh\u00A0kWh, ${percent(pct)} utilizzabile';
  @override
  String get ogBatterijKwh =>
      'Quanto è grande la tua batteria?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Per esempio 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Tipo di batteria';
  @override
  String get ogLithium =>
      'Litio (LiFePO4)';
  @override
  String get ogLood =>
      'Piombo-acido, AGM o gel';
  @override
  String ogBruikbaar(int pct) =>
      'Usi al massimo ${_art('il', pct)} della batteria';
  @override
  String get ogBruikbaarUitleg =>
      'Una batteria al piombo dura molto meno se la scarichi sotto la metà. Si consuma anche se resta a lungo senza caricarsi del tutto. Ogni tanto caricala quindi fino in fondo.';
  @override
  String get ogVerbruik =>
      'Consumo al giorno senza grandi elettrodomestici';
  @override
  String get ogVerbruikUitleg =>
      'Frigo, luci, pompa, ricariche e il tuo inverter stesso. Non la lavatrice: quella la pianifica l’app.';
  @override
  String get ogSchatten =>
      'Aiutami a stimare';
  @override
  String ogApparaat(int n) =>
      'Apparecchio $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Ore al giorno';
  @override
  String ogSchatting(String kwh) =>
      'In tutto ${approxKwh(kwh)} al giorno';
  @override
  String get ogOmvormer =>
      'Quanti watt può erogare il tuo inverter?';
  @override
  String get ogOmvormerUitleg =>
      'È sulla targhetta. Lascia vuoto se non lo sai.';
  @override
  String get ogWaarschuw =>
      'Avvisami la sera prima se la batteria sarà scarsa';
  @override
  String get ogKaartTitel =>
      'La tua batteria';
  @override
  String ogNu(int pct) =>
      'Ora ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Stasera ${approxPercent(pct)}' : 'Domani sera ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Avanza oggi: ${approxKwh(kwh)} per il bucato.' : 'Avanza domani: ${approxKwh(kwh)} per il bucato.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Oggi basta per il consumo fisso, resta poco per i grandi elettrodomestici.' : 'Domani basta per il consumo fisso, resta poco per i grandi elettrodomestici.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Oggi manca energia: limita i consumi o tieni pronto il generatore.' : 'Domani manca energia: limita i consumi o tieni pronto il generatore.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Da ${weekdagLang(weekday)} la batteria sarà scarsa. Meglio fare il bucato prima.';
  @override
  String get ogGeschat =>
      'Stima: l’app non sa quanto è carica la tua batteria.';
  @override
  String get ogStandKnop =>
      'Quanto è carica ora?';
  @override
  String get ogStandVraag =>
      'Quanto è carica ora la tua batteria?';
  @override
  String get ogStandUitleg =>
      'Guarda il monitor della batteria o l’inverter.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Oggi non entra nella batteria: $names.' : 'Domani non entra nella batteria: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Troppo potente per il tuo inverter: $names.';
  @override
  String get ogKoudeWas =>
      "Un lavaggio a freddo non scalda l’acqua e richiede molta meno corrente.";
  @override
  String get ogMeldingTitel =>
      'Domani la batteria sarà scarsa';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Domani verso le $tijd la batteria probabilmente si scaricherà. Limita i consumi o tieni pronto il generatore.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Domani la batteria probabilmente si scaricherà. Limita i consumi o tieni pronto il generatore.' : 'Domani la batteria scende ${_art('al', pct)} circa. Meglio limitare i consumi.';
  @override
  String get prijsKop => 'Contratto dinamico';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Momento più economico${nacht ? ' (stanotte)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'La corrente è cara ${isToday ? 'oggi' : 'domani'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Oggi" : "Domani"} dalle $van alle $tot il prezzo di borsa è sotto zero: la corrente costa meno che in qualsiasi altro momento della giornata. Quello che deve andare comunque, fallo andare in quelle ore.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Il prezzo di borsa è sotto zero adesso, fino alle $tot: la corrente costa meno che in qualsiasi altro momento della giornata. Quello che deve andare comunque, fallo andare adesso.";
  @override
  String get prijsBron =>
      'Prezzi di borsa (contratto dinamico): Energinet (www.energidataservice.dk), CC BY 4.0. L’app li ordina per giorno.';
  @override
  String get schattingLabel =>
      "Stima";
  @override
  String get schattingLabelUitleg =>
      "Stima, non il prezzo di borsa. Tocca per una spiegazione.";
  @override
  String get schattingUitlegTitel =>
      "Come facciamo questa stima";
  @override
  String get schattingKopEigen =>
      "Un calcolo nostro";
  @override
  String get schattingKopHoe =>
      "Come calcoliamo";
  @override
  String get schattingKopGoed =>
      "Quanto è buona la stima?";
  @override
  String get schattingKopBronnen =>
      "Fonti";
  @override
  String get schattingKopNiet =>
      "Cosa non usiamo";
  @override
  String get schattingEigen =>
      "I prezzi orari nell’app sono una stima fatta da SunMoment. Non è il vero prezzo di borsa, e il prezzo vero può essere diverso. Per questo, con una stima, non vedi un importo di quanto ti costa un kWh.";
  @override
  String get schattingMethodeNu =>
      "La borsa elettrica pubblica ogni giorno i prezzi orari di domani. L’app non ha questi prezzi per il tuo Paese, quindi li calcoliamo noi. Partiamo dai prezzi di borsa dei Paesi vicini, così come Energinet li pubblica con una licenza aperta, e li correggiamo con le previsioni di vento, sole e consumo di elettricità in Germania e Danimarca.";
  @override
  String get schattingMethodeVooruit =>
      "Per i giorni che non hanno ancora un prezzo, calcoliamo in anticipo. Guardiamo solo i prezzi veri degli ultimi giorni in quella zona, e il giorno e l’ora. Qui non usiamo previsioni meteo. Più è lontano, meno è sicuro.";
  @override
  String schattingFout(String cent) =>
      "In media la stima si è scostata dal prezzo vero di circa $cent centesimi per kWh.";
  @override
  String schattingTop3(int n) =>
      "Se guardi le 3 ore più economiche di un giorno, la stima ne ha azzeccate in media $n su 10.";
  @override
  String schattingBand(int n) =>
      "A volte vedi un intervallo: «probabilmente tra … e …». In $n casi su 10 il prezzo vero era dentro questo intervallo.";
  @override
  String get schattingNietTeMeten =>
      "Per il tuo Paese non possiamo misurarlo, perché non abbiamo il prezzo vero. Per questo misuriamo in zone simili, dove conosciamo il prezzo vero. Nel tuo Paese la stima può scostarsi di più.";
  @override
  String get schattingAchterafGemeten =>
      "Lo misuriamo confrontando poi la stima con il prezzo vero.";
  @override
  String schattingGemetenOp(String waar) =>
      "Misurato su: $waar.";
  @override
  String get schattingZekerHoog =>
      "Affidabilità: alta.";
  @override
  String get schattingZekerMiddel =>
      "Affidabilità: media. Usa la stima come indicazione, non come promessa.";
  @override
  String get schattingZekerLaag =>
      "Affidabilità: bassa. Usa la stima solo come indicazione approssimativa.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Questi numeri sono stati aggiornati ${_prep('il', datum)}.";
  @override
  String get schattingBronnenUitleg =>
      "La stima è un nostro lavoro, fatto con dati aperti. Abbiamo elaborato questi dati. Chi ha creato i dati non ha fatto né approvato la stima.";
  @override
  String get schattingNiet =>
      "Non viene inviato nulla su di te: l’app scarica solo il file della tua zona di prezzo, uguale per tutti in quella zona. Come per ogni richiesta, il server vede il tuo indirizzo IP (vedi l’informativa sulla privacy). Non usiamo dati a pagamento della borsa elettrica, solo dati aperti con una licenza o con un permesso scritto.";
  @override
  String get schattingTwijfel =>
      "Hai dubbi? Guarda l’app del tuo fornitore: lì c’è il tuo prezzo vero.";
  @override
  String get schattingWebsite =>
      "Altre spiegazioni sul nostro sito";
  @override
  String get schattingNietBeschikbaar =>
      "Per la tua zona ora non c’è una stima del prezzo orario. L’app allora non usa prezzi orari.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "In zone simili alla tua, la stima si è scostata in media di circa $cent centesimi per kWh dal vero prezzo di borsa.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Quali ore saranno esattamente le più economiche è difficile dirlo con qualche giorno di anticipo. Delle 3 ore più economiche di un giorno, la stima ne ha azzeccate in media solo $n su 10, più o meno come guardare semplicemente la settimana prima. La stima dice soprattutto se un giorno sarà economico o caro.";
  @override
  String get schattingAchtervoegsel =>
      " (stima)";
  @override
  String get uurprijzenNzOpDeDag =>
      "In Nuova Zelanda i prezzi orari arrivano solo il giorno stesso, di solito nel corso della mattina.";
  @override
  String get prijsBronNz =>
      "Prezzi orari in Nuova Zelanda: previsione dell’Electricity Authority, CC BY 4.0. L’app li ordina per giorno.";
  @override
  String prijsBronPse(String dag) =>
      "Prezzi orari in Polonia: RCE di PSE S.A. (raporty.pse.pl), scaricati il $dag. L’app ha elaborato i dati e li ordina per giorno.";
  @override
  String get prijsOntarioRpp =>
      "La maggior parte delle famiglie in Ontario paga una tariffa fissa per fasce orarie. Scegli questa opzione solo se il tuo prezzo dell’elettricità segue il mercato ora per ora.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Previsto economico${nacht ? ' (stanotte)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "${isToday ? "Oggi" : "Domani"} dalle $van alle $tot il prezzo all’ingrosso previsto è sotto zero: la corrente probabilmente costa meno che in qualsiasi altro momento della giornata. Quello che deve andare comunque, fallo andare in quelle ore.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Il prezzo all’ingrosso previsto è sotto zero adesso, fino alle $tot: la corrente probabilmente costa meno che in qualsiasi altro momento della giornata. Quello che deve andare comunque, fallo andare adesso.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Prezzo all’ingrosso previsto durante il ciclo: in media $prijs al kWh. In un momento qualsiasi ($van–$tot) quel giorno: in media $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Prezzo all’ingrosso previsto sotto 0: $venster";
  @override
  String get prijsBronIeso =>
      "Prezzi orari in Ontario: IESO. © Independent Electricity System Operator; vedi le condizioni d’uso su www.ieso.ca. L’app li ordina per giorno.";
  @override
  String get prijsSchattingBron =>
      'Prezzi orari stimati: una nostra stima, non il prezzo di borsa. Ricavata dai prezzi di borsa dei Paesi vicini (Fonte: Energinet, www.energidataservice.dk) e da previsioni tedesche (Fonte: Bundesnetzagentur | SMARD.de), CC BY 4.0, modificati. Il prezzo reale può essere diverso.';
  @override
  String get prijsBronAemo =>
      'Prezzi di borsa (contratto dinamico) in Australia. Fonte: AEMO. L’app li ordina per giorno.';
  @override
  String tariefBedoelJe(String amount) =>
      'È troppo per 1 kWh. Intendevi $amount?';
  @override
  String get tariefTitel =>
      'Il tuo prezzo della corrente';
  @override
  String get tariefPrijsKort =>
      'Prezzo per kWh';
  @override
  String get tariefPrijsVraag =>
      'Quanto paghi per kWh? Tasse e IVA comprese. Lo trovi in bolletta.';
  @override
  String get tariefTerugKort =>
      'Compenso per kWh immesso';
  @override
  String get tariefTerugVraag =>
      'Quanto ricevi per ogni kWh immesso in rete? Se non ricevi nulla, scrivi 0.';
  @override
  String get tariefSaldeerVraag =>
      'Ho lo scambio sul posto / il mio contatore gira all’indietro';
  @override
  String get tariefSaldeerUitleg =>
      'La corrente che immetti in rete viene compensata con quella che prelevi.';
  @override
  String get tariefSaldeerTot =>
      'Fino alla fine di quale anno?';
  @override
  String get tariefWeetNiet =>
      'Non lo so';
  @override
  String get btwFout =>
      "Inserisci una percentuale da 0 a 50, per esempio 22 o 5,5.";
  @override
  String get tariefFout =>
      'Scrivi un importo per kWh, con la virgola o il punto.';
  @override
  String tariefSchatting(String gap) =>
      'Stima per il tuo Paese: un kWh usato da te vale circa $gap in più di uno immesso in rete.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Ricevi comunque un compenso per la corrente immessa in rete? Allora inserisci la tua tariffa.';
  @override
  String get tariefUitnodiging =>
      'Inserisci il prezzo della corrente e vedi quanto rende.';
  @override
  String get tariefInvullen =>
      'Inserisci il prezzo';
  @override
  String get metJouwTarief =>
      'con la tua tariffa';
  @override
  String get tariefSaldeert =>
      'Finché hai lo scambio sul posto, scegliere l’ora fa risparmiare poco in bolletta.';
  @override
  String get tariefGeenVerschil =>
      'Con la tua tariffa usare in casa la corrente non vale più che immetterla. Scegliere l’ora rende quindi poco.';
  @override
  String maandBespaard(String money) =>
      'Ti ha fatto risparmiare ${approx(money)}';
  @override
  String get tariefWissen =>
      'Cancella';
  @override
  String maandNaam(int month) => const [
        'gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno',
        'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} con il tuo sole';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Insieme: ' : ''}${_plural(runs, one: '$runs ciclo', other: '$runs cicli')} con il tuo sole, '
      'in ${_plural(days, one: '$days giorno', other: '$days giorni')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Circa $kwh\u00A0kWh usati in un buon momento (stima)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Insieme: ' : ''}${_plural(runs, one: '$runs ciclo', other: '$runs cicli')} con il tuo sole questa settimana, '
      'in ${_plural(days, one: '$days giorno', other: '$days giorni')}';
  @override
  String get kaartSluiten => 'Chiudi';
  @override
  String datumKort(DateTime d) => '${d.day == 1 ? '1º' : d.day} ${const [
        'gen', 'feb', 'mar', 'apr', 'mag', 'giu', 'lug', 'ago', 'set',
        'ott', 'nov', 'dic'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 giorni';
  @override
  String get pauzeWeek => '1 settimana';
  @override
  String get pauze2Weken => '2 settimane';
  @override
  String get pauzeDatum => 'Scegli una data…';
  @override
  String pauzeTot(String datum) => 'In pausa fino a $datum';
  @override
  String pauzeKort(String datum) => 'in pausa fino ${_prep('al', datum)}';
  @override
  String pauzeVandaag(String datum) => 'Notifiche in pausa fino a $datum';
  @override
  String pauzeCheck(String datum) =>
      'Le tue notifiche sono in pausa fino a ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Riattiva';
  @override
  String get snelMorgenKort => 'Domani';
  @override
  String get snelMorgenLang => 'Piano di domani';
  @override
  String get snelDelenKort => 'Condividi';
  @override
  String get snelDelenLang => 'Condividi il piano';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) {
    final dal =
        _prep('dal', '${d.day == 1 ? '1º' : d.day} ${maandNaam(d.month)}');
    return balkon
        ? 'Sul tuo kit da balcone non c’era così tanto sole $dal.'
        : 'Sul tuo tetto non c’era così tanto sole $dal.';
  }
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Sul tuo kit da balcone non c’era così tanto sole da $maanden mesi.'
      : 'Sul tuo tetto non c’era così tanto sole da $maanden mesi.';
  @override
  String get perWeekKop => 'A settimana';
  @override
  String get perWeekGeleerd => 'Sono le volte che li hai accesi.';
  @override
  String get kloptGisteren => 'Ieri era giusto?';
  @override
  String get weetJePrecies => 'Conosci il valore esatto? Inserisci i kWh';
  @override
  String get nietPerWeek => 'mai';
  @override
  String zetTimerOp(String uren) => 'Imposta il timer su $uren';
  @override
  String klaarRondZin(String tijd) => 'Finisce verso le $tijd.';
  @override
  String startZelfRond(String tijd) => 'Si avvia da sé verso le $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Imposta ${_plural(n, one: 'il timer', other: 'i timer')} '
      '${vanaf == null ? 'domani mattina' : 'domani, dalle $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Il tuo piano per ${isToday ? 'oggi' : 'domani'}';
  @override
  String get kiesEerstTimer => 'Prima scegli il tuo timer';
  @override
  String voorstelLabel(String namen) => 'proposta: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Salvato. Ancora ${_plural(n, one: '$n giorno', other: '$n giorni')} e la previsione si adatta ai tuoi pannelli.';
  @override
  String get opbrengstLeert =>
      'Salvato. La previsione si adatta ai tuoi pannelli.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'L’app ora prevede ${_art('il', pct)} ${lager ? 'in meno' : 'in più'}. Lo ha ricavato dai dati di ${_plural(dagen, one: '$dagen giorno', other: '$dagen giorni')} che hai inserito.';
  // begin il
  @override
  String get ilTitel =>
      'Imparare dal tuo inverter';
  @override
  String get ilUitleg =>
      'La sera l’app legge quanta corrente hanno prodotto i tuoi pannelli quel giorno. Così la previsione si adatta sempre meglio al tuo tetto. Il dispositivo deve misurare tutti i tuoi pannelli.';
  @override
  String get ilWacht =>
      'Ancora nessun giorno intero misurato. Apri l’app due sere di fila, dopo il tramonto e a casa.';
  @override
  String ilControle(int n) =>
      'Giorni misurati: $n su 5. Poi l’app impara da questi giorni.';
  @override
  String ilAnders(String paneel) =>
      'La misura è molto lontana da quello che l’app prevede. Per questo l’app non ne impara nulla. Il dispositivo misura tutti i tuoi pannelli? I tuoi dati in «$paneel» sono giusti?';
  @override
  String ilLeert(int n) =>
      'L’app impara dai tuoi pannelli. Giorni misurati: $n.';
  @override
  String get ilWeg =>
      'I giorni misurati sono stati tolti. Quello che hai inserito resta.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'L’app ora prevede ${_art('il', pct)} ${lager ? 'in meno' : 'in più'}. Lo ha ricavato dalla tua produzione misurata.';
  @override
  String get ilFactorGoed =>
      'La previsione corrisponde alla tua produzione misurata.';
  @override
  String ilMarge(int pct) =>
      'In 4 giorni su 5 i tuoi pannelli hanno prodotto al massimo ${_art('il', pct)} in più o in meno del previsto.';
  @override
  String ilWaakhond(String titel) =>
      '«$titel» è attivo? Allora conta anche quello che misura l’app. Quello che inserisci ha la precedenza.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'La previsione corrisponde a quello che hai inserito (${_plural(dagen, one: '$dagen giorno', other: '$dagen giorni')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Approfitta di ${isToday ? 'oggi' : 'domani'}: dopo, probabilmente '
      '${switch (n) { 2 => 'due', 3 => 'tre', _ => 'alcuni' }} giorni con molto meno sole.';
  @override
  String get grijsNa => ' Poi meno sole.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'A settimana: $lijst.${geleerd ? ' Sono le volte che li hai accesi.' : ''}';
  @override
  String get voorstelAanpassen => 'Modifica';
  @override
  String get hoeVaakPerWeek =>
      'Quante volte a settimana va ogni elettrodomestico?';
  @override
  String get geenVoorstel => 'Nessuna proposta';
  @override
  String heroTimerNu(String namen) => 'Imposta ora il timer: $namen';
  @override
  String heroAanNu(String namen) => 'Accendi ora: $namen';
  @override
  String get statusTimerNu => 'Imposta il timer ora';
  @override
  String get statusAanNu => 'Accendi ora';
  @override
  String get timerGezet => 'Timer impostato';
  @override
  String timerGezetRond(String tijd) =>
      'Timer impostato · parte verso le $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: timer impostato';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Previsti ${isToday ? 'oggi' : 'domani'}: ${approxKwh(kwh)} dal tuo tetto';

  @override
  String get koopGratis => 'Resta gratis: il momento più soleggiato di oggi.';
  @override
  String get koopOok => 'Con un solo acquisto hai anche:';
  @override
  List<String> get koopPunten => const [
        'Il tuo piano con le impostazioni del timer',
        'Le notifiche',
        'Domani e i prossimi giorni',
        'Il widget',
        'Auto e scaldabagno',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: in funzione';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Preso nota.'
          : '${actieAangezet(apparaat)}. Preso nota.';
  @override
  String aangezetOm(String tijd) => 'Avviato alle $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: in funzione';
  @override
  String get opbrengstFout => 'Inserisci un numero, per esempio 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Ieri l’app prevedeva $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "È più di quanto i tuoi pannelli possono dare in un giorno. C’è scritto Wh? Allora dividi per 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Orari di $plaats. Le notifiche sono in pausa finché il telefono è in un altro fuso orario.';
  @override
  String zonweekBespaard(String money) => 'Risparmiato dall’inizio: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Dal $year ti fa risparmiare circa $money';
  @override
  String get waakhond => 'Controllo produzione';
  @override
  String get waakhondUnknown =>
      'Non ci sono ancora abbastanza dati. Inserisci ogni tanto la produzione del giorno, e l’app controlla se i tuoi pannelli producono quello che dovrebbero.';
  @override
  String waakhondHealthy(int pct) =>
      'I tuoi pannelli producono circa ${_art('il', pct)} di quanto prevede l’app. Sembra tutto a posto.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'I tuoi pannelli producono circa ${_art('il', pct)} di quanto prevede l’app, un po’ meno del solito. Tienili d’occhio (ombra, sporco?).';
  @override
  String waakhondCheck(int pct) =>
      'Da un po’ i tuoi pannelli producono solo circa ${_art('il', pct)} di quanto prevede l’app. Controlla il tuo impianto: guarda l’app dell’inverter e chiama l’installatore finché c’è la garanzia.';
  @override
  String get voerOpbrengstIn => 'Inserisci la produzione di ieri';
  @override
  String get opbrengstVraag =>
      'Quanti kWh indicava ieri l’app del tuo inverter?';
  @override
  String get opbrengstVeld => 'Produzione di ieri';
  @override
  String get waakhondUitlegTitel => 'A cosa serve il controllo?';
  @override
  String get waakhondUitleg =>
      'Ogni giorno l’app calcola quanta energia dovrebbero produrre i tuoi pannelli.\n\nOgni tanto inserisci quello che indica l’app del tuo inverter. Il controllo confronta allora i due numeri. Contano solo i giorni con abbastanza sole.\n\nAppena hai inserito almeno 5 di questi giorni, il controllo confronta la media degli ultimi giorni inseriti (al massimo 20) con quanto era previsto. Vedi il risultato qui, nella schermata Oggi. Se è molto più basso, forse c’è un problema: un inverter che si spegne spesso, un pannello rotto, sporco o una nuova ombra.\n\nQuello che inserisci serve anche a correggere la previsione. I giorni recenti contano di più.\n\nSe non inserisci niente, il controllo non fa niente.';
  @override
  String get begrepen => 'Ho capito';
  @override
  String get opslaan => 'Salva';
  @override
  String get annuleren => 'Annulla';
  @override
  String get opbrengstBedankt => 'Salvato. Il controllo ne terrà conto.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Oggi' : 'Domani';
    final dayLower = isToday ? 'oggi' : 'domani';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} in meno per il caldo sul tuo kit da balcone (stima).'
          : '$day ${approxPercent(pct)} in meno per il caldo sul tuo tetto (stima).',
      ExplanationKind.heavyClouds =>
        'Nuvole spesse $dayLower: i tuoi pannelli producono poco.',
      ExplanationKind.mixedClouds =>
        '$day probabilmente nuvoloso a tratti: il sole va e viene.',
      ExplanationKind.evenGrey =>
        '$day probabilmente grigio uniforme (nebbia o un sottile strato di nubi): i tuoi pannelli rendono meno tutto il giorno.',
      ExplanationKind.clearCool =>
        'Cielo sereno e abbastanza fresco: condizioni ideali per i tuoi pannelli.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: cielo sereno, ma in questo periodo dell’anno il sole è troppo basso per il tuo kit da balcone.'
          : '$day: cielo sereno, ma in questo periodo dell’anno il sole è troppo basso per il tuo tetto.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Oggi soleggiato' : 'Oggi sole e nuvole'}: $window';
  @override
  String get tikVoorPlan => ' Tocca per vedere tutto il piano.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Domani soleggiato' : 'Domani sole e nuvole'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: imposta il timer su $uren stasera. Così finisce domani verso le $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: imposta il timer su $uren stasera. Così parte domani verso le $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: stasera imposta l’ora di fine alle $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: accendi domani alle $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: è ancora troppo presto per il timer. Impostalo domani mattina.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: è ancora troppo presto per il timer. Impostalo dalle $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Poco sole oggi' : 'Poco sole domani';
  @override
  String get widgetOud => 'Apri SunMoment per un nuovo piano';
  @override
  String widgetBijgewerkt(String tijd) => 'aggiornato: $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'aggiornato ${opDag(weekday)} alle $tijd';
  @override
  String get widgetPinTitel => 'Aggiungi SunMoment alla schermata Home';
  @override
  String get widgetPinUitleg => 'Vedi il piano di oggi senza aprire l’app.';
  @override
  String get widgetPinKnop => 'Aggiungi il widget';
  @override
  String get nietNu => 'Non ora';

  @override
  String get feedbackTitel => 'Feedback e aiuto';
  @override
  String get feedbackRij => 'Inviaci un messaggio';
  @override
  String feedbackNaar(String email) => 'Il nostro indirizzo e-mail: $email';
  @override
  String get feedbackUitleg =>
      'Qualcosa non va, o hai un’idea? Il messaggio parte dalla tua app di e-mail o di messaggi. Scrivi pure in italiano.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Qualcosa non va',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idea',
    FeedbackKind.melding => 'La notifica non arriva',
    FeedbackKind.anders => 'Altro',
  };
  @override
  String get feedbackBericht => 'Il tuo messaggio';
  @override
  String get feedbackTechInfo => 'Allega le info tecniche';
  @override
  String get feedbackTechUitleg =>
      'Aiuta a risolvere i problemi. Niente nome né indirizzo, ma il tuo luogo e le tue impostazioni: qui sotto vedi esattamente cosa viene allegato. La tua app di posta però invia il tuo indirizzo e-mail.';
  @override
  String get feedbackVersturen => 'Invia';
  @override
  String get feedbackKopieer => 'Copia';
  @override
  String get feedbackGekopieerd =>
      'Copiato. Incollalo in un’e-mail o in un messaggio.';
  @override
  String get feedbackGeenApp =>
      'Nessuna app trovata per inviarlo. Il testo è copiato: incollalo in un’e-mail o in un messaggio.';
  @override
  String get feedbackGeenAppVraag =>
      'Nessuna app trovata per inviarlo. Copiare il testo per incollarlo tu in un’e-mail o in un messaggio?';
  @override
  String get techInfoKop => 'Info tecniche (puoi cancellarle)';
  @override
  String get beoordeel => 'Valuta SunMoment';
  @override
  String get checkTitel => 'Controlla le notifiche';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Le notifiche sono attive per SunMoment'
      : 'Le notifiche sono disattivate per SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'La categoria «$naam» è attiva'
      : 'La categoria «$naam» è disattivata in Android';
  @override
  String get checkBatterijOfStop =>
      "Il risparmio batteria può bloccare la notifica. Oppure hai forzato l’arresto di SunMoment nelle impostazioni del telefono? Allora le notifiche previste sono sparite finché non riapri l’app.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batteria: senza restrizioni'
      : 'Il risparmio batteria può bloccare la notifica';
  @override
  String checkGepland(bool ok) => ok
      ? 'La prossima notifica del mattino è programmata'
      : 'Nessuna notifica del mattino programmata. È normale se c’è poco sole, o se non è uno dei tuoi giorni più soleggiati.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'L’app non si è ancora aggiornata da sola. Succede entro un giorno.'
      : 'Ultimo aggiornamento automatico: $tijd';
  @override
  String get openAppInstellingen => 'Apri le impostazioni dell’app';

  @override
  String weetjesTitel(Country c) => 'Da sapere';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Accendi gli elettrodomestici uno dopo l’altro', 'Lavatrice e lavastoviglie consumano di più quando scaldano. Uno dopo l’altro, una parte più grande viene coperta dalla tua energia solare.');
  static const _weetje2 = ('Batteria domestica: prima fai i conti', 'Una batteria spesso impiega molti anni a ripagarsi. Fai i conti con i tuoi consumi.');
  static const _weetje3 = ('Asciugatrice solo quando c’è qualcuno in casa', 'Gli esperti di sicurezza consigliano di non far andare l’asciugatrice quando non c’è nessuno in casa. Metti un rilevatore di fumo nella stanza dove si trova.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Lo scambio sul posto finisce di colpo il 1º gennaio 2027',
        'Non c’è una riduzione graduale. Dopo, la corrente che usi tu vale molto di più di quella che immetti in rete.',
      ),
      (
        'Un contratto fisso di solito non mantiene lo scambio sul posto',
        'Dal 2027 paghi l’imposta sull’energia e l’IVA su tutta la corrente presa dalla rete, anche con un contratto fisso. Può essere diverso solo se il contratto promette lo scambio sul posto per iscritto. Leggilo.',
      ),
      (
        'Dal 2027 usare la propria corrente vale circa 0,22⁠–⁠0,30 € per kWh',
        'Immettere in rete non rende quasi nulla al netto con la maggior parte dei contratti fissi: da 0 a 3 centesimi per kWh.',
      ),
      (
        'Non spegnere i pannelli',
        'Con un contratto fisso non ti fa guadagnare niente. Serve solo con un contratto dinamico, quando i prezzi sono negativi.',
      ),
      (
        'Una batteria domestica di solito non conviene (ancora)',
        'Spesso dura circa 10 anni, ma ripagarla può richiedere 15 anni o più. Non ci sono incentivi.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'La rete è più carica dalle 16:00 alle 21:00',
        'Il governo chiede di usare meno corrente in quelle ore. Luci, portatile, TV e cucinare non sono un problema.',
      ),
      (
        'Pannelli sul tetto: di solito niente permesso',
        'I pannelli devono avere la stessa pendenza del tetto. A volte serve comunque un permesso, per esempio se il piano locale non lo consente. Il tuo comune lo sa.',
      ),
      (
        'Registra i tuoi pannelli solari',
        'È obbligatorio per legge e si fa su energieleveren.nl. Il gestore di rete ha bisogno di questa informazione.',
      ),
      (
        'Registra anche la batteria domestica',
        'La tua batteria è collegata alla rete e ha una potenza di 0,8\u00A0kW o più? Allora registrala per conto tuo su energieleveren.nl.',
      ),
      (
        'Pannelli solari sulla casa: IVA allo 0%',
        'Anche l’installazione è senza IVA. I pannelli con più funzioni, come i pannelli PVT, i collettori solari o i pannelli nelle finestre, hanno invece l’IVA al 21%.',
      ),
      (
        'IVA sulla corrente immessa: di solito niente da fare',
        'Chi immette corrente in rete è ufficialmente soggetto IVA. Senza partita IVA e con al massimo 15.000 watt di picco di pannelli, non devi fare niente.',
      ),
      (
        'Maggio è il mese più soleggiato',
        'A maggio nei Paesi Bassi il sole splende in media 223 ore, più che in qualsiasi altro mese.',
      ),
      (
        'A dicembre dieci volte meno sole che a giugno',
        'Nell’arco di un giorno, la radiazione solare di dicembre è solo un decimo di quella di giugno. In inverno i pannelli producono quindi molto meno.',
      ),
      (
        'Sulla costa ovest il sole splende di più',
        'Anche sulle isole Frisone occidentali. Con vento dal mare, l’acqua fredda fa formare meno cumuli.',
      ),
      (
        'D’estate il sole è più forte verso l’una e mezza',
        'Non a mezzogiorno: nei Paesi Bassi d’estate il sole è più alto verso l’una e mezza. È allora che è più forte.',
      ),
      (
        'Nel 2025 la corrente ha avuto un prezzo negativo per 581 ore',
        'Era sulla borsa elettrica, circa il 7% dell’anno. La causa: più corrente solare ed eolica del necessario, nei giorni di sole e vento in primavera ed estate.',
      ),
      (
        'Lavastoviglie: scegli il programma eco',
        'Dura di più, ma usa oltre il 25% di corrente in meno del programma standard. Farla sempre piena invece che a tre quarti fa risparmiare quasi un altro 20%.',
      ),
    ],
    Country.be => const [
      (
        'Immettere in rete rende poco',
        'Ricevi solo pochi centesimi per ogni kWh immesso in rete. La corrente dalla rete costa facilmente 25 centesimi o più. Usare la tua energia solare fa risparmiare di più.',
      ),
      (
        'Tariffa di capacità: evita i picchi alti',
        'Ogni mese il gestore di rete misura il quarto d’ora in cui prelevi più corrente dalla rete. Paghi in base alla media di questi picchi mensili su 12 mesi, almeno 2,5 kW. Accendi gli elettrodomestici uno dopo l’altro, non insieme.',
      ),
      (
        'Ore di rete economiche dalle 11:00 alle 17:00',
        'Dal 2026 la tariffa giorno/notte ha ore economiche ogni giorno dalle 11:00 alle 17:00, oltre alla notte. Coincidono con le ore di sole.',
      ),
      (
        'Impianti vecchi: contatore che gira all’indietro fino al 2030',
        'Gli impianti fino a 10\u00A0kW di prima del 2024 lo mantengono fino alla fine del 2030, anche con un contatore digitale. Per loro il tempismo per ora rende poco. Gli impianti più nuovi o più grandi non lo hanno.',
      ),
      (
        'Pannelli plug-in: resta sotto gli 800 W',
        'Sotto gli 800 W, con un contatore digitale non devi dichiararli. Con un contatore vecchio devi avvisare Fluvius entro 30 giorni.',
      ),
      (
        'Segui i tuoi consumi in Mijn Fluvius',
        'Con un contatore digitale lì vedi ogni quarto d’ora quanto prendi dalla rete e quanto immetti.',
      ),
      (
        'Bruxelles: nuove tariffe di rete nel 2028 e nel 2030',
        'Dal 1º gennaio 2028 una parte della tariffa di rete dipende dalla potenza a disposizione della casa, non da quando usi la corrente. Dal 1º gennaio 2030 ci sono tre fasce: punta 17:00\u2060–\u206022:00, giorno 07:00\u2060–\u206017:00, notte 22:00\u2060–\u206007:00.',
      ),
      (
        'La tariffa notturna esclusiva finisce il 1º gennaio 2028',
        'Allora finisce del tutto la tariffa notturna esclusiva per scaldabagno o riscaldamento ad accumulo, e anche il segnale che li accende. Fino ad allora è la rete ad accendere quello scaldabagno: non serve un timer.',
      ),
      _weetje2,
      (
        'Asciugatrice solo quando sei in casa',
        'Lo consigliano i vigili del fuoco. Tieni un rilevatore di fumo funzionante.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Luglio è il mese più soleggiato, non giugno',
        'A giugno le giornate sono le più lunghe, ma a luglio il sole splende di più in media. Lo misura l’istituto meteorologico belga (KMI) a Uccle.',
      ),
      (
        'Contratto dinamico: un prezzo ogni quarto d’ora',
        'Con un contratto dinamico il prezzo della tua corrente cambia ogni quarto d’ora. I prezzi di domani si conoscono un giorno prima. Ti serve un contatore digitale.',
      ),
      (
        'Scaldacqua a pompa di calore: acqua calda dal sole',
        'Uno scaldacqua a pompa di calore usa molta meno corrente di uno elettrico normale. Fallo scaldare quando i tuoi pannelli producono, verso mezzogiorno.',
      ),
      (
        'Immettere in rete non conta per il tuo picco',
        'Per la tariffa di capacità conta solo la corrente che prendi dalla rete. Se i tuoi pannelli immettono molta corrente, il tuo picco non sale.',
      ),
      (
        'Tariffe di rete 2027: circa 498\u00A0€ all’anno',
        'Nel 2027 una famiglia media nelle Fiandre paga circa 498\u00A0€ di tariffe di rete per la corrente, IVA inclusa. Sono 35\u00A0€ in più che nel 2026.',
      ),
      (
        'Un contatore digitale per tutti entro luglio 2029',
        'Entro il 1º\u00A0luglio 2029 tutti i vecchi contatori delle Fiandre devono essere sostituiti da un contatore digitale.',
      ),
      (
        'Lo Stroomvoorspeller mostra sole e vento vicino a te',
        'Questo sito del governo fiammingo stima ogni ora quanta corrente arriva da sole e vento, anche per comune. C’è anche una previsione per domani.',
      ),
      (
        'Tarif Impact: tre prezzi al giorno',
        'Con un contatore digitale puoi chiedere al tuo fornitore la tarif Impact. La rete costa meno dalle 01:00 alle 07:00 e dalle 11:00 alle 17:00, e di più dalle 17:00 alle 22:00.',
      ),
      (
        'Anche nel weekend ci sono ore care',
        'Dal 2026 il weekend non è più tutto a basso costo con la tariffa giorno/notte. Anche sabato e domenica la corrente costa di più dalle 07:00 alle 11:00 e dalle 17:00 alle 22:00.',
      ),
      (
        'Contatore digitale: gratis, per tutti entro fine 2029',
        'Sostituire un vecchio contatore con uno digitale è gratis. Entro il 31\u00A0dicembre 2029 tutti i contatori della Vallonia dovrebbero essere digitali.',
      ),
      (
        'Bruxelles: contatore intelligente a richiesta, gratis',
        'Ogni famiglia di Bruxelles può chiedere a Sibelga di installare un contatore intelligente senza costi extra. Paghi solo per un nuovo allacciamento o un contatore in più.',
      ),
      (
        'Bruxelles: tutto il weekend a tariffa bassa',
        'Con un contatore giorno/notte a Bruxelles paghi la tariffa bassa di notte, tutto il weekend e nei giorni festivi. La tariffa alta vale solo nei giorni feriali, di giorno.',
      ),
    ],
    Country.de => const [
      (
        'Usare la tua corrente rende di più',
        'I nuovi piccoli impianti ricevono circa 7,7 centesimi per kWh immesso in rete (2026). La corrente dalla rete costa in media circa 37 centesimi. Ogni kWh che usi tu vale quindi molto di più.',
      ),
      (
        'Legge sui picchi solari: usa la corrente a mezzogiorno',
        'Dal 25 febbraio 2025 i nuovi impianti senza contatore intelligente possono immettere in rete al massimo il 60% della loro potenza di picco. Con un contatore intelligente non si riceve niente quando i prezzi in borsa sono negativi.',
      ),
      (
        'Pannelli plug-in: la corrente immessa non rende quasi niente',
        'Questi impianti da balcone possono avere fino a 800 W di inverter e 2000 W di pannelli. Registrali nel Marktstammdatenregister. La corrente che va in rete non viene quasi mai pagata.',
      ),
      _weetje1,
      (
        'Batteria domestica: prima fai i conti',
        'Una batteria non conviene in ogni casa. Dipende dal prezzo della tua corrente, dal compenso per l’immissione e dai tuoi consumi la sera.',
      ),
      (
        'Asciugatrice solo quando c’è qualcuno in casa',
        'Stiftung Warentest consiglia di non far andare l’asciugatrice senza sorveglianza, per esempio quando sei fuori. Metti un rilevatore di fumo nella stanza dove si trova.',
      ),
      (
        'Wallbox o pompa di calore: la rete può ridurla',
        'Il gestore di rete può ridurre la potenza di nuove wallbox, pompe di calore e batterie domestiche, ma non spegnerle mai del tutto. Una tariffa di rete per fascia oraria c’è solo con un tale apparecchio e vale per tutto il contatore.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Niente IVA su pannelli solari e batteria',
        'Sui pannelli solari sopra o vicino alla tua casa non paghi l’IVA. Vale anche per l’inverter, il montaggio e una batteria domestica.',
      ),
      (
        'Affitto o condominio: puoi chiedere i pannelli da balcone',
        'Il proprietario deve in linea di principio permettere un impianto da balcone; un aspetto diverso da solo non basta per dire no, ha deciso la Corte federale di giustizia. In condominio anche i proprietari devono permetterlo, ma decidono come.',
      ),
      (
        'Niente imposta sul reddito sulla tua corrente solare',
        'Quello che rendono pannelli fino a 30\u00A0kWp su una casa unifamiliare è esente dall’imposta sul reddito. Vale anche per il compenso per la corrente immessa in rete.',
      ),
      (
        'Ogni fornitore deve offrire una tariffa dinamica',
        'Dal 2025 ogni fornitore di corrente deve offrire una tariffa dinamica. Ti serve un contatore intelligente. Puoi chiederlo tu; un importo unico fino a 100 euro è considerato giusto.',
      ),
      (
        'Il prezzo di borsa cambia ogni quarto d’ora',
        'Da ottobre 2025 la borsa elettrica fissa un prezzo per ogni quarto d’ora. Le offerte per il giorno dopo devono arrivare entro le 12:00, quindi nel pomeriggio i prezzi di domani sono noti.',
      ),
      (
        '573 ore con prezzo negativo',
        'Nel 2025 il prezzo di borsa della corrente è stato negativo per 573 ore, più che nel 2024 (457 ore). Con una tariffa dinamica quelle ore sono il momento più economico per fare il bucato.',
      ),
      (
        'In inverno molto meno sole',
        'A giugno e luglio cadono in media più di 160 kWh di luce solare su ogni metro quadrato, a dicembre meno di 20 kWh. In inverno i tuoi pannelli producono quindi molto meno.',
      ),
      (
        'Le giornate fredde e soleggiate fanno bene ai pannelli',
        'I pannelli solari rendono di più quando fa freddo. Una giornata limpida e fredda dà quindi parecchia corrente.',
      ),
      (
        'Un lavaggio breve non risparmia corrente',
        'Un programma breve fa risparmiare tempo, non energia. La temperatura conta molto più della durata. Per il bucato normale scegli il programma Eco.',
      ),
      (
        'Lavastoviglie: non sciacquare prima',
        'Una lavastoviglie piena nel programma Eco consuma meno che lavare a mano. Non sciacquare i piatti prima, soprattutto non con acqua calda.',
      ),
      (
        '2025: anno record per il solare',
        'Nel 2025 il 16% della corrente prodotta in Germania è venuto dal fotovoltaico: 70,1 miliardi di kWh. È il valore più alto in un anno intero da quando si conta, cioè dal 2018.',
      ),
      (
        'Condividere la tua energia solare',
        'Dal 1º\u00A0giugno 2026 il tuo gestore di rete deve permettere di condividere l’energia del tuo impianto con altri nella sua area di rete (energy sharing). Il resto dell’energia lo comprano ancora da un fornitore.',
      ),
    ],
    Country.at => const [
      (
        'L’autoconsumo di solito vale di più',
        'Molti fornitori pagano solo circa 2⁠–⁠6 centesimi per kWh immesso (2026). OeMAG paga il prezzo di mercato, fissato di nuovo ogni mese. La corrente dalla rete costa molto di più.',
      ),
      (
        'Nuovi impianti: immissione limitabile al 70%',
        'Per impianti nuovi o ampliati il gestore di rete può limitare l’immissione al 70% della potenza dei pannelli. Una casa immette così solo circa il 2% in meno all’anno. Nelle ore centrali dei giorni di sole usa di più in casa.',
      ),
      _weetje1,
      (
        'Batteria domestica: prima fai i conti',
        'Una batteria spesso impiega molti anni a ripagarsi. Alcuni Länder danno un contributo, per esempio il Burgenland. Fai i conti con i tuoi consumi.',
      ),
      _weetje3,
      (
        'Estate: rete più economica dalle 10:00 alle 16:00',
        'Dal 1º aprile al 30 settembre la tariffa di rete per kWh è più bassa del 20% ogni giorno dalle 10:00 alle 16:00 (2026). Questa fascia oraria torna nel 2027. Serve un contatore intelligente che misuri i consumi ogni quarto d’ora.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Condividere energia solare senza associazione',
        'Con la nuova legge sull’elettricità (ElWG) puoi condividere l’energia solare anche con un contratto peer-to-peer. Non serve più fondare un’associazione. Il prezzo lo concordate voi, anche gratis.',
      ),
      (
        'Comunità energetica: meno oneri sull’energia condivisa',
        'In una comunità di energia rinnovabile (EEG) sull’energia condivisa non paghi l’imposta sull’elettricità né il contributo per le rinnovabili. Nella zona locale o regionale anche la tariffa di rete è più bassa.',
      ),
      (
        'Un picco breve all’accensione non conta da solo',
        'Per il nuovo prezzo del tuo picco più alto conta la media di un intero quarto d’ora. Pochi minuti di alta potenza all’accensione di un apparecchio non rendono da soli caro quel quarto d’ora.',
      ),
      (
        'Da ottobre 2027: rete più economica nelle notti d’inverno',
        'Dal 1º ottobre al 31 marzo la tariffa di rete sarà più bassa ogni notte dalle 23:00 alle 05:00, per la prima volta a ottobre 2027. Il gestore di rete deve poter leggere il tuo contatore intelligente ogni quarto d’ora.',
      ),
      (
        'Misura al quarto d’ora: spesso la attivi tu',
        'Per la tariffa di rete più bassa d’estate serve un contatore intelligente che misuri ogni quarto d’ora. Di solito puoi attivarlo per conto tuo nel portale clienti.',
      ),
      (
        'Un contratto dinamico non va bene per tutti',
        'Con un contratto dinamico il prezzo cambia ogni ora o anche ogni quarto d’ora, e i prezzi li sai solo il giorno prima. Se usi corrente soprattutto la mattina presto e la sera, secondo il ministero una tariffa fissa è probabilmente migliore.',
      ),
      (
        'Tariffa sociale: 6 centesimi per kWh di energia',
        'Se sei esente dal canone ORF (non come studente), per l’energia paghi solo 6 centesimi per kWh, per al massimo 2.900 kWh all’anno. Rete, imposte e oneri si aggiungono.',
      ),
      (
        'Pompa di calore: fino a 5.000\u00A0€ di contributo nel 2027',
        'Se sostituisci un riscaldamento a gasolio, gas, carbone o stufe ad accumulo elettriche con una pompa di calore, nel 2027 ricevi fino a 5.000\u00A0€, fino a esaurimento fondi. Fai domanda prima di ordinare: i lavori fatti prima non contano.',
      ),
      (
        'Il sole cambia molto da zona a zona',
        'A Neusiedl am See il sole splende in media circa 2.100 ore all’anno, a Krimml solo circa 1.360 ore. Quanta energia solare produci dipende molto da dove vivi.',
      ),
      (
        'Circa 11 GW di pannelli solari',
        'A fine 2025 l’Austria aveva circa 11 GW di pannelli solari. Solo nel 2025 se ne sono aggiunti circa 1,8 GW.',
      ),
      (
        'Più auto elettriche che a benzina e diesel insieme',
        'A ottobre 2026 in Austria sono state immatricolate 8.434 auto elettriche nuove. Per il secondo mese di fila erano più delle auto nuove a benzina e diesel insieme.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pannelli plug-in: meno di 800 W',
        'Sotto gli 800 watt non serve un contratto di accesso alla rete. Avvisa il gestore di rete due settimane prima di metterlo in funzione.',
      ),
      (
        'Dal 2027: conterà il tuo quarto d’ora più alto',
        'Dal 2027 il gestore di rete fattura anche in base al tuo quarto d’ora più alto del mese. La data di avvio cambia da zona di rete a zona di rete. Al più tardi dal 1º luglio 2028 vale per tutti. Usa i grandi elettrodomestici uno dopo l’altro: così il picco resta basso.',
      ),
    ],
    Country.ch => const [
      (
        'Usare la tua corrente rende circa 15⁠–⁠20\u00A0ct. in più per kWh che immetterla',
        'Nel 2026 la corrente dalla rete costa circa 27.7\u00A0ct. per kWh (mediana). La corrente solare immessa rende 6⁠–⁠13\u00A0ct., secondo il fornitore.',
      ),
      (
        'Usare la tua corrente rende di più',
        'Dal 1º gennaio 2027 la corrente dalla rete costa circa 26.5\u00A0ct. per kWh (mediana). La corrente immessa rende molto meno, quindi usarla tu fa risparmiare di più.',
      ),
      (
        "Molti gestori di rete: immissione al massimo del 70%",
        "Molti gestori di rete (come CKW e WWZ) consentono ai nuovi impianti, e a quelli con un nuovo inverter, di immettere in rete al massimo il 70% della potenza dei pannelli. Dal 1º gennaio 2026 la legge permette loro di tagliare così al massimo il 3% della produzione annua. Nelle ore centrali dei giorni di sole usa di più in casa.",
      ),
      (
        'Dal 2027 l’immissione può essere pagata a prezzo di mercato',
        'Dal 1º gennaio 2027 il tuo fornitore può pagare il prezzo del momento in cui immetti. A mezzogiorno con il bel tempo questo prezzo è spesso basso. I piccoli impianti mantengono un minimo per legge.',
      ),
      (
        'Controlla la tua tariffa notturna e di mezzogiorno',
        'Molti fornitori tolgono la tariffa notturna economica. Alcuni ora rendono invece più economico il mezzogiorno. Guarda il tuo foglio tariffe prima di far andare gli elettrodomestici di notte.',
      ),
      (
        'Pannelli plug-in: fino a 600 W',
        'I piccoli impianti solari plug-in sono permessi fino a 600 watt. Avvisa il gestore di rete prima di metterli in funzione.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Condividere il solare con i vicini: 40% in meno sulla rete",
        "Dal 1º gennaio 2026 puoi formare con i vicini nella stessa area di rete una comunità elettrica locale (CEL). Per la corrente solare condivisa paghi il 40% in meno di tariffa di rete, o il 20% se deve passare da un trasformatore.",
      ),
      (
        "Piccoli impianti: almeno 6\u00A0ct. per kWh",
        "Gli impianti sotto i 30 kW ricevono per legge almeno 6\u00A0ct. per kWh per la corrente solare immessa. Se il prezzo di mercato è più basso, il gestore di rete paga la differenza ogni trimestre.",
      ),
      (
        "Pannelli molto inclinati: un bonus",
        "I tuoi pannelli sono inclinati di almeno 75 gradi, come su una facciata? Allora Pronovo aggiunge un bonus alla rimunerazione unica: 400 CHF per kW se sono integrati nella facciata, 200 CHF per kW se sono montati sopra.",
      ),
      (
        "Rimunerazione unica da 2 kW",
        "La rimunerazione unica di Pronovo spetta solo agli impianti di almeno 2 kW in un luogo fisso. Un piccolo pannello plug-in non ne ha diritto.",
      ),
      (
        "2027: energia e rete costano quasi uguale",
        "Nel 2027 un’economia domestica tipica paga circa 11.35\u00A0ct. per kWh per l’energia e 10.94\u00A0ct. per la rete (mediana). La tariffa del tuo comune è su strompreis.elcom.admin.ch.",
      ),
      (
        "Le tariffe di rete dinamiche ora sono permesse",
        "Dal 2026 il gestore di rete può applicare una tariffa di rete dinamica che premia il consumo quando la rete è tranquilla. Se è la sua tariffa standard, deve offrire anche una tariffa senza parte dinamica.",
      ),
      (
        "Lavatrice: circa il 10% della tua corrente",
        "Una lavatrice usa in media circa il 10% della corrente di un’economia domestica. Scegli il programma eco a 20\u2060–\u206030 gradi: dura di più, ma il programma breve usa molta più corrente e acqua.",
      ),
      (
        "La lavastoviglie batte il lavaggio a mano",
        "Una lavastoviglie moderna usa metà dell’acqua e un quarto di corrente in meno rispetto al lavaggio a mano delle stesse stoviglie. Avviala solo quando è piena e non sciacquare prima.",
      ),
      (
        "Il solare copre quasi il 14% del consumo",
        "Nel 2025 i pannelli solari in Svizzera hanno prodotto 7948 GWh. È il 13.7% di tutta la corrente consumata nel Paese quell’anno.",
      ),
      (
        "Ad aprile il solare valeva solo 2.3\u00A0ct.",
        "Ad aprile 2026 la corrente solare valeva sul mercato in media solo 2.3\u00A0ct. per kWh (IVA esclusa). La corrente dalla rete costa più di dieci volte tanto. In primavera usarla tu conviene ancora di più.",
      ),
      (
        "Scopri quanto sole riceve il tuo tetto",
        "Su sonnendach.ch la Confederazione mostra per ogni tetto quanta corrente e calore può produrre. C’è anche una versione per le facciate.",
      ),
      (
        "Un’auto sta ferma 23 ore al giorno",
        "Secondo SvizzeraEnergia, un’automobile sta ferma in media 23 ore al giorno. C’è quindi spesso tempo per caricare un’auto elettrica quando c’è il sole.",
      ),
    ],
    Country.li => const [
      (
        'Chiedi quanto rende la corrente immessa',
        'Confronta quanto ricevi per la corrente immessa con il prezzo della tua corrente. Se la corrente dalla rete costa di più, usarla tu fa risparmiare di più.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Dal 2027: conta il tuo quarto d’ora più alto',
        'Dal 1º gennaio 2027 Liechtensteinische Kraftwerke (LKW) fa pagare CHF 2.10 per kW per il tuo quarto d’ora più alto del mese, più 2.10\u00A0ct. per kWh dalle 17:00 alle 22:00. Accendi gli apparecchi uno dopo l’altro.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Immissione: il prezzo di borsa di ogni quarto d’ora',
        'Con la rimunerazione a prezzo di mercato di LKW, la corrente immessa riceve il prezzo di borsa di ogni quarto d’ora, ma mai meno di zero. Nei pomeriggi di sole il prezzo è spesso basso: allora usarla tu rende di più.',
      ),
      (
        '303 ore con un prezzo sotto zero',
        'Nel 2025 il prezzo alla borsa elettrica è stato sotto zero per 303 ore. Con tanti pannelli solari succede sempre più spesso. Il minimo è stato l’11 maggio tra le 13:00 e le 14:00.',
      ),
      (
        'La rete costa meno in estate',
        'Nel 2027 la rete di LKW costa 6.70\u00A0ct. per kWh dal 1º aprile al 30 settembre. Da ottobre a marzo costa 8.80\u00A0ct. per kWh (IVA esclusa).',
      ),
      (
        'LKWfree: dal 2027 un prezzo per quarto d’ora',
        'Dal 2027 la tariffa dinamica LKWfree segue il prezzo di borsa di ogni quarto d’ora, più 1.40\u00A0ct. per kWh. I prezzi di domani li vedi un giorno prima.',
      ),
      (
        'Cambiare tariffa? Solo al 1º gennaio o al 1º luglio',
        'Con LKW puoi cambiare tariffa solo al 1º gennaio o al 1º luglio. Avvisa due mesi prima: per il 1º luglio entro fine aprile.',
      ),
      (
        'Pannelli solari: 650 CHF per kWp dallo Stato',
        'Su un tetto esistente lo Stato dà 650 CHF per kWp, quindi 6500 CHF per 10 kWp. Il Comune di solito aggiunge fino allo stesso importo. Chiedi al tuo Comune.',
      ),
      (
        'Contributo? Prima l’approvazione, poi i lavori',
        'Inizia con i pannelli solari o la pompa di calore solo quando il contributo è approvato. Se inizi prima, perdi il diritto al contributo.',
      ),
      (
        'Boiler a pompa di calore: 750 CHF di contributo',
        'Per un boiler a pompa di calore per l’acqua calda lo Stato dà 750 CHF. Per ogni abitazione si finanzia un solo boiler.',
      ),
      (
        'Un edificio su tre produce corrente solare',
        'A fine 2025 il Liechtenstein contava 3852 impianti solari, per 87.1 MWp in tutto. Così circa un terzo degli edifici produce la propria corrente solare.',
      ),
      (
        'Lava a 20 gradi',
        'La biancheria poco sporca viene pulita bene a 20 gradi, dice LKW. Così risparmi fino al 70% di energia rispetto a un lavaggio a 60 gradi.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pannelli plug-in: fino a 600 W',
        'I piccoli impianti solari plug-in sono permessi fino a 600 watt. Registra il tuo impianto presso LKW. LKW adatta il contatore gratis.',
      ),
    ],
    Country.lu => const [
      (
        'Immettere in rete o usare tu la corrente?',
        'Controlla quanto ricevi per la corrente immessa e confrontalo con il prezzo della tua corrente. Se la corrente dalla rete costa di più, usarla tu rende di più.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Compenso fisso per impianti dal 2027',
        'Se il tuo impianto fino a 10 kWp inizia a immettere in rete nel 2027, il compenso fisso è di 0,1293 euro per kWh. Da 10 a 30 kWp è di 0,1215 euro.',
      ),
      (
        'Klimabonus o compenso fisso',
        'Se ricevi il Klimabonus per pannelli solari nuovi, rinunci a un compenso fisso per la corrente immessa in rete. L’eccedenza puoi comunque venderla a prezzo di mercato.',
      ),
      (
        'Klimabonus scalato dalla fattura',
        'Dal 1º gennaio 2027 il Klimabonus per pannelli solari nuovi, con o senza batteria, può essere scalato direttamente dalla fattura. L’azienda deve passarti l’intero importo come sconto.',
      ),
      (
        'Batteria domestica: fino a 2.250 euro di Klimabonus',
        'Per una batteria domestica con i tuoi pannelli solari ricevi il Klimabonus. Deve avere almeno 2 kWh; da 9 kWh ricevi il massimo di 2.250 euro.',
      ),
      (
        'Pompa di calore: Klimabonus più alto fino a fine giugno 2027',
        'Se ordini una pompa di calore per un’abitazione esistente entro il 30 giugno 2027, il Klimabonus è più alto. La fattura deve poi essere emessa entro il 31 dicembre 2028.',
      ),
      (
        'Il tuo contatore intelligente misura ogni quarto d’ora',
        'Il contatore Smarty di Creos registra i tuoi consumi ogni quarto d’ora. Ha una presa per un display separato o un sistema smart home.',
      ),
      (
        'Luglio: sei volte più sole di dicembre',
        'Secondo MeteoLux, a luglio il sole splende in media circa sei volte più a lungo che a dicembre. In inverno i tuoi pannelli producono quindi molto meno.',
      ),
      (
        'Il sole è la prima fonte di elettricità',
        'Nel 2025 il 34% dell’elettricità prodotta in Lussemburgo veniva dal sole. Per la prima volta il solare ha superato l’eolico.',
      ),
      (
        'Impianto vecchio? Passa gratis all’autoconsumo',
        'Il tuo impianto più vecchio immette tutta la corrente in rete? Puoi passare a usarla tu senza costi aggiuntivi. Contatta per questo il tuo gestore di rete.',
      ),
      (
        'Asciugatrice: scegli «pronto stiro»',
        'Il programma «pronto stiro» consuma meno energia di «pronto armadio». Ancora meglio: stendi il bucato all’aperto e prima centrifugalo bene.',
      ),
      (
        'Aiuto sul prezzo della corrente anche nel 2027',
        'Il governo ha concordato di continuare a pagare 4 centesimi per kWh (IVA inclusa) del tuo prezzo della corrente nel 2027. Vale per le famiglie che consumano meno di 25.000 kWh all’anno.',
      ),
      (
        'Costi di rete: attenzione alla potenza',
        'Dal 1º gennaio 2025 ogni famiglia ha una potenza di riferimento. Se usi più corrente nello stesso momento, quella parte in più costa di più per kWh. Per la maggior parte delle famiglie per ora cambia poco. Aiuta usare gli elettrodomestici uno dopo l’altro.',
      ),
    ],
    Country.gb => const [
      (
        'La tua energia solare vale più dell’export',
        'Ogni unità (kWh) che usi tu fa risparmiare circa 33p con il tetto ai prezzi (price cap) di gennaio⁠–⁠marzo 2027. La maggior parte delle tariffe di export paga tra 3p e 15p per unità.',
      ),
      (
        'Controlla quanto paga la tua tariffa di export',
        'I grandi fornitori devono pagarti più di 0p per ogni unità esportata. Alcuni pagano solo circa 3p; le tariffe per i propri clienti pagano spesso da 12p a 15p. Il fornitore per l’export non deve per forza essere il tuo fornitore di corrente.',
      ),
      (
        'Vecchia Feed-in Tariff? Ogni unità usata conta',
        'Con una vecchia Feed-in Tariff e senza contatore di export, il tuo export di solito viene contato come metà di quello che producono i pannelli. Usare più corrente in casa non riduce questo pagamento.',
      ),
      (
        'I kit solari plug-in sono permessi dal 27 agosto 2026',
        'In Inghilterra, Scozia e Galles puoi usare un kit solare plug-in omologato fino a 800 W per abitazione. Compra un kit completo. In Irlanda del Nord non è ancora permesso.',
      ),
      (
        'Niente IVA sulla corrente fino al 31 marzo 2027',
        'Non c’è IVA sulla corrente delle abitazioni dal 1º ottobre 2026 al 31 marzo 2027. Anche pannelli solari e batterie montati da un installatore hanno IVA allo 0% fino ad allora.',
      ),
      (
        'Irlanda del Nord: usare la tua corrente rende di più',
        'Power NI fa pagare circa 34p per unità IVA inclusa da luglio 2026. Per l’export paga 11,88p per unità dal 1º ottobre 2026 al 30 settembre 2027, una volta l’anno.',
      ),
      (
        'Auto elettrica: la wallbox può partire più tardi',
        'Le nuove wallbox di casa evitano di base le ore più cariche dei giorni feriali. Puoi cambiarlo. Possono anche partire fino a mezz’ora dopo l’orario impostato. La ricarica può quindi iniziare dopo l’ora mostrata.',
      ),
      (
        'Asciugatrice solo quando c’è qualcuno in casa',
        'I vigili del fuoco della Cornovaglia consigliano di non lasciare mai lavatrice o asciugatrice in funzione di notte o senza sorveglianza. I vigili del fuoco di Londra consigliano di pulire il filtro dell’asciugatrice dopo ogni ciclo.',
      ),
      (
        'Asciugatrice a pompa di calore? Controlla il richiamo',
        'I vigili del fuoco di Londra chiedono di non usare più alcune asciugatrici a pompa di calore Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona e Montpellier. Controlla la tua e falla modificare.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: le ore economiche sono di solito di notte',
        'Con Economy 7 hai sette ore più economiche ogni notte, di solito dalle 00:00 alle 07:00. Le ore esatte dipendono dal fornitore e dal contatore. Controlla la bolletta.',
      ),
      (
        'La corrente costa di più nel tardo pomeriggio',
        'Sul mercato all’ingrosso la corrente costa di solito di più nel picco serale e di meno di notte. Ofgem indica le 16:00–19:00 come picco serale.',
      ),
      (
        'Pagati per usare meno corrente nelle ore di punta',
        'Con il Demand Flexibility Service di NESO, che gestisce il sistema elettrico, il tuo fornitore può premiarti se usi meno corrente nelle ore di punta. Serve un contatore intelligente. Saltare un turno non costa nulla.',
      ),
      (
        'Quanto è pulita la tua corrente? Guarda giorni prima',
        'NESO prevede per ogni regione della Gran Bretagna quanto è pulita la corrente, con più di quattro giorni di anticipo, su carbonintensity.org.uk. Usa gli elettrodomestici quando la corrente è più pulita.',
      ),
      (
        'Partenza ritardata: al massimo un giorno prima',
        'Per legge la partenza ritardata di una lavatrice, lavasciuga o lavastoviglie nuova non si può impostare per più di un giorno. Programmala quindi al più presto il giorno prima delle ore di sole.',
      ),
      (
        'Solare plug-in in Inghilterra: non sul legno',
        'Senza permesso edilizio, un kit solare plug-in in Inghilterra non può essere fissato a un muro, balcone, recinto o cancello di legno, né a un rivestimento in legno. Scegli un punto che non sia di legno.',
      ),
      (
        'Niente imposta sul reddito per la corrente solare venduta',
        'Non paghi l’imposta sul reddito sulla corrente che vendi dai pannelli di casa tua. Condizione: non prevedi di produrre molta più corrente di quanta ne usa la casa.',
      ),
      (
        'Shetland: maggio è più soleggiato di giugno',
        'A Lerwick, nelle Shetland, il sole splende in media circa 192 ore a maggio, più che a giugno (148 ore). A dicembre sono solo circa 21 ore.',
      ),
      (
        'Irlanda del Nord: Economy 7 segue il cambio d’ora',
        'Con Power NI le sette ore economiche vanno dalle 01:00 alle 08:00 con l’ora solare e dalle 02:00 alle 09:00 con l’ora legale. Si spostano quando cambia l’ora.',
      ),
      (
        'Irlanda del Nord: maggio è il mese più soleggiato',
        'In Irlanda del Nord il sole splende di più a maggio e di meno a dicembre. Luglio e agosto hanno spesso meno sole di quanto pensi, con più nuvole e vento da ovest.',
      ),
    ],
    Country.fr => const [
      (
        'La tua energia solare vale circa 0,19 € per kWh',
        'La corrente dalla rete costa circa 0,20 € per kWh (tariffa Bleu Base dal 1º agosto 2026). I nuovi impianti (dal 5 giugno 2026) ricevono solo 0,011 € per kWh immesso in rete.',
      ),
      (
        'Niente più premio solare per i nuovi impianti',
        'Dal 5 giugno 2026 i nuovi impianti non ricevono più la «prime à l’autoconsommation», e la tariffa di ritiro dell’eccedenza è scesa a 0,011 € per kWh. I vecchi contratti mantengono la loro tariffa per 20 anni.',
      ),
      (
        'Le ore vuote si spostano in parte al pomeriggio',
        'Enedis sposta una parte delle ore vuote (heures creuses) al pomeriggio, secondo la stagione. Guarda la bolletta: i tuoi orari forse sono cambiati.',
      ),
      (
        'Kit solare plug-in: prima dichiaralo a Enedis',
        'Un kit solare «plug and play» va dichiarato a Enedis con la convenzione CACSI, gratuita. La corrente che manda in rete non viene pagata. Quindi fai andare gli elettrodomestici mentre il kit produce.',
      ),
      (
        'Tempo: tieni il sole per i giorni rossi',
        'Con l’opzione Tempo, nelle ore di punta dei 22 giorni rossi la corrente costa più di 0,70 € per kWh. In un giorno rosso fai andare gli elettrodomestici con l’energia solare, o aspetta un giorno blu.',
      ),
      (
        'Asciugatrice solo quando sei in casa',
        'Un vigile del fuoco consiglia di non far andare l’asciugatrice quando sei fuori o dormi. Pulisci il filtro per i pelucchi dopo ogni uso. Ogni abitazione deve avere un rilevatore di fumo.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Pannelli sul tetto? Prima il comune',
        'Per mettere pannelli solari su un tetto presenti prima una «déclaration préalable» alla mairie. Con la pratica completa, il comune ha 1 mese per rispondere. Senza risposta in tempo, di solito è un sì.',
      ),
      (
        'IVA al 5,5% sui piccoli impianti solari',
        'I pannelli fino a 9 kW su un’abitazione hanno l’IVA al 5,5% invece del 20%. L’installatore deve essere certificato e la corrente va usata sul posto. Una batteria non è inclusa.',
      ),
      (
        'Fino a 3 kWp: niente tasse sulla corrente venduta',
        'I soldi per la corrente di un impianto fino a 3 kWp sono esenti da imposta sul reddito e contributi sociali. Vale per la vendita totale o del solo surplus, se l’impianto non serve al lavoro.',
      ),
      (
        'Tempo: il colore di domani alle 10:30',
        'Ogni giorno alle 10:30 RTE pubblica il colore Tempo del giorno dopo. Così sai in tempo se far andare la lavatrice oggi o domani.',
      ),
      (
        'Il 24 e il 31 dicembre non sono mai rossi',
        'Dal 1º novembre 2026 il 24 e il 31 dicembre non possono più essere giorni Tempo rossi. Possono ancora essere blu o bianchi.',
      ),
      (
        'Sempre almeno 5 ore economiche di notte',
        'Anche con ore economiche nel pomeriggio, di notte tieni almeno 5 ore economiche di fila, tra le 23:00 e le 07:00.',
      ),
      (
        'Boiler con timer? Regolalo tu',
        'Un boiler collegato al contatore segue da solo le nuove ore economiche. Se usi un timer manuale, ricordati di cambiarlo quando cambiano le tue ore.',
      ),
      (
        'La tariffa regolata cambia a febbraio e ad agosto',
        'La tariffa Bleu cambia due volte l’anno, a febbraio e ad agosto. Controlla allora se spostare i consumi fa ancora risparmiare come prima.',
      ),
      (
        'A mezzogiorno la corrente a volte costa meno di niente',
        'Nel 2025 il prezzo all’ingrosso è stato negativo per 513 ore, soprattutto verso mezzogiorno da aprile ad agosto. Con un prezzo fisso non lo vedi in bolletta.',
      ),
      (
        'Il sud ha quasi il doppio del sole',
        'Brest e Rouen hanno circa 1.500 ore di sole l’anno, Marsiglia circa 2.800. Più vivi a sud, più corrente producono i tuoi pannelli.',
      ),
      (
        'EcoWatt: il meteo della corrente',
        'EcoWatt di RTE e ADEME mostra quanto è carica la rete. Verde: nessuna allerta. Arancione: la rete è tesa. Rosso: molto tesa, e senza meno consumi ci saranno interruzioni.',
      ),
      (
        'Batteria di casa: raramente conviene in Francia',
        'Secondo photovoltaique.info, una batteria per la tua corrente solare conviene raramente in Francia, perché costa molto. Meglio far andare gli apparecchi quando c’è il sole.',
      ),
    ],
    Country.dk => const [
      (
        'Meglio usare la tua energia solare che venderla',
        'L’eccedenza viene pagata al prezzo di mercato ora per ora, spesso solo circa 20 øre per kWh verso mezzogiorno in primavera. Comprare corrente costa molto di più, perché si aggiungono tariffe di rete e IVA.',
      ),
      (
        'In inverno evita le 17:00⁠–⁠21:00',
        'Dal 1º ottobre al 31 marzo la maggior parte dei gestori di rete applica la tariffa più alta dalle 17:00 alle 21:00. Da Radius nell’inverno 2026\u2060–\u206027 è circa 100 øre per kWh, contro circa 11 øre di notte.',
      ),
      (
        'L’imposta sull’elettricità è quasi zero nel 2026 e nel 2027',
        'L’elafgift è di circa 1 øre per kWh dal 1º gennaio 2026 al 31 dicembre 2027. Prima era di circa 90 øre. La corrente costa meno, quindi spostare i consumi verso il sole fa risparmiare un po’ meno.',
      ),
      (
        'Pannelli plug-in: non in una presa normale',
        'In Danimarca i pannelli solari non possono essere collegati con una spina a una presa normale. I pannelli da balcone sono permessi solo se un elettricista autorizzato li collega come un impianto normale.',
      ),
      (
        'Asciugatrice: rilevatore di fumo e filtro pulito',
        'Secondo Bolius, un rilevatore di fumo funzionante può salvare vite in caso di incendio: provalo spesso. Pulisci il filtro dell’asciugatrice dopo ogni ciclo.',
      ),
      (
        'La tariffa di rete cambia durante il giorno',
        'Secondo Forbrugerrådet Tænk, la tariffa di rete cambia durante il giorno, con prezzo fisso o variabile. In inverno di solito è più alta dalle 17:00 alle 21:00. Sposta quello che puoi nelle ore più economiche.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Non spegnere il congelatore nelle ore care',
        'Lo dice l’agenzia danese dell’energia: non spegnere il congelatore per risparmiare qualche corona. Il cibo si conserva peggio, e dopo il congelatore usa più corrente per tornare freddo.',
      ),
      (
        'Un lungo programma eco consuma meno',
        'Un programma breve della lavastoviglie spesso consuma più energia di un lungo programma eco, dice Sparenergi. Scegli eco e lascialo andare con calma quando c’è il sole.',
      ),
      (
        'La partenza ritardata non costa quasi nulla',
        'Una lavatrice che aspetta l’ora di partenza consuma solo pochi watt, dice Sparenergi. Partire più tardi conviene anche con un prezzo fisso al kWh: il trasporto della corrente costa meno di notte.',
      ),
      (
        'Più sole intorno al Kattegat e a Bornholm',
        'In Danimarca il sole splende in media circa 1.669 ore all’anno (1991–2020). La regione del Kattegat e Bornholm ne hanno di più, lo Jutland centrale di meno.',
      ),
      (
        'A giugno cinque volte più sole che a dicembre',
        'Di norma il sole splende circa 227 ore a giugno e solo circa 43 ore a dicembre (DMI, 1991–2020). In inverno i pannelli producono quindi molta meno corrente.',
      ),
      (
        'I pannelli funzionano anche senza sole visibile',
        'La Danimarca non è il Paese con più ore di sole. Eppure lì il solare funziona bene, dice l’Energistyrelsen: il sole non deve essere visibile perché i pannelli producano.',
      ),
      (
        'Il primo parco eolico in mare al mondo',
        'Il primo parco eolico in mare al mondo è danese: Vindeby, al largo di Lolland, del 1991. Oggi oltre il 40% della corrente danese viene dal vento.',
      ),
      (
        'Circa 175.000 impianti solari',
        'Al 30 settembre 2026 in Danimarca c’erano 175.455 impianti solari collegati alla rete, in tutto circa 5.468\u00A0MW.',
      ),
      (
        'Un’auto su quattro è elettrica',
        'A fine ottobre 2026 in Danimarca c’erano 741.200 auto elettriche: il 24,9% di tutte le auto. Quasi 9 su 10 sono di famiglie.',
      ),
      (
        'Auto su una presa: al massimo 6\u00A0A',
        'Una normale presa danese regge a lungo solo 6\u00A0A, dice Sikkerhedsstyrelsen. Meglio: un circuito di ricarica con il suo differenziale, posato da un elettricista autorizzato (Bolius).',
      ),
      (
        'Detrazione per installare pannelli o pompa di calore',
        'La manodopera per pannelli solari (anche con batteria) o una pompa di calore vale per il håndværkerfradrag: fino a 9.200\u00A0kr. a persona nel 2027 (9.000\u00A0kr. nel 2026). Il materiale non conta, e non pagare in contanti.',
      ),
      (
        'Vendere corrente solare: esente fino a 7.000\u00A0kr.',
        'La corrente dei tuoi pannelli che usi in casa è esente da imposte. Se vendi per più di 7.000\u00A0kr. all’anno, di solito il 60% della parte in più conta come reddito (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Usare la tua energia solare spesso rende di più',
        'Guarda quanto ricevi per la corrente immessa e quanto paghi per quella dalla rete. Comprare costa di più? Allora usa la tua corrente quando c’è il sole.',
      ),
      (
        'Le regole cambiano da Paese a Paese',
        'Scambio sul posto, tariffe di immissione, pannelli plug-in e tariffe di rete cambiano da Paese a Paese, a volte da regione a regione. Chiedi al gestore di rete o al fornitore cosa vale per te.',
      ),
      (
        'Pannelli plug-in: prima controlla le regole',
        'In alcuni Paesi puoi collegare piccoli pannelli a una presa. In altri solo un elettricista può collegarli.',
      ),
      (
        'Asciugatrice: solo quando sei in casa',
        'Fai andare l’asciugatrice solo quando sei in casa e non dormi. Pulisci il filtro per i pelucchi dopo ogni uso. Tieni un rilevatore di fumo funzionante.',
      ),
      (
        'Qui la previsione può essere meno precisa',
        'Qui la previsione viene da un modello meteo, non da misure vicine. Una nuvola può arrivare prima o dopo di quanto mostra il modello. Guarda anche tu il cielo.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Emisfero sud: estate verso dicembre',
        'Vivi a sud dell’equatore? Lì l’estate arriva verso dicembre e l’inverno verso giugno. I mesi più soleggiati cadono intorno a Capodanno.',
      ),
      (
        'A gennaio la Terra è più vicina al sole',
        'Eppure al nord è inverno. Le stagioni dipendono dall’inclinazione della Terra, non dalla sua distanza dal sole.',
      ),
      (
        'Il mezzogiorno solare si sposta nell’anno',
        'Il momento in cui il sole è più alto si chiama mezzogiorno solare. Si sposta durante l’anno, quindi non cade ogni giorno alla stessa ora.',
      ),
      (
        'I pannelli solari amano il freddo',
        'Le celle solari di solito funzionano meglio a basse temperature. Una giornata soleggiata e fresca è quindi buona per i tuoi pannelli.',
      ),
      (
        'Lavatrice: quasi tutta l’energia scalda l’acqua',
        'Circa il 90% dell’energia di una lavatrice serve a scaldare l’acqua. Un lavaggio più freddo usa molta meno corrente.',
      ),
      (
        'Lavastoviglie: piena e senza prelavaggio',
        'Una lavastoviglie usa più o meno la stessa corrente e acqua mezza piena o piena. Sciacquare prima aggiunge acqua ed energia: togli solo i residui.',
      ),
      (
        'Asciugatrice a pompa di calore: molto meno consumo',
        'Un’asciugatrice a pompa di calore usa circa il 70% di energia in meno di un’asciugatrice tradizionale.',
      ),
      (
        'La prima vera cella solare è del 1954',
        'Ricercatori della Bell Telephone negli Stati Uniti crearono nel 1954 la prima cella solare davvero utilizzabile. I tuoi pannelli nascono da lì.',
      ),
      (
        'Nel 2025 il solare ha superato l’eolico',
        'Nel 2025 i pannelli solari hanno prodotto per la prima volta nel mondo più corrente delle pale eoliche: 2778 TWh, il 30% in più del 2024.',
      ),
      (
        'Quasi ovunque da 3 a 5 kWh al giorno',
        'Il 93% delle persone vive in un Paese dove 1 kWp di pannelli dà in media da 3 a 5 kWh al giorno. Nei Paesi soleggiati la resa cambia spesso poco durante l’anno.',
      ),
      (
        'Spagna: tutto il fine settimana è fascia bassa',
        'Con la tariffa spagnola 2.0TD, sabato, domenica e festivi nazionali a data fissa sono fascia economica tutto il giorno. Nei feriali la corrente costa di più dalle 10:00 alle 14:00 e dalle 18:00 alle 22:00 (Ceuta e Melilla: un’ora dopo).',
      ),
      (
        'Ontario: corrente molto economica di notte',
        'Con la tariffa Ultra-Low Overnight in Ontario (Canada), la corrente costa 3,7 centesimi per kWh ogni notte dalle 23:00 alle 07:00. Nei feriali dalle 16:00 alle 21:00 costa 37,7 centesimi. Prezzi in centesimi canadesi, fissati dall’OEB dal 1º novembre 2026.',
      ),
      (
        'Stati Uniti: niente più credito d’imposta solare',
        'Negli Stati Uniti il credito d’imposta federale del 30% non vale per pannelli solari o batterie domestiche messi in servizio dopo il 31 dicembre 2025.',
      ),
      (
        'Eclissi totale di sole il 2 agosto 2027',
        'Il 2 agosto 2027 il sole è coperto del tutto fino a 6 minuti e 23 secondi, tra l’altro in Marocco, Spagna, Egitto e Arabia Saudita. I tuoi pannelli producono allora molto meno per un po’.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'La notifica non arriva?';
  @override
  String get hulpIntro =>
      'Android limita le app che non apri da un po’. '
      'Ecco come continuare a ricevere le tue notifiche:';
  @override
  String get hulpAlleTelefoons => 'Tutti i telefoni';
  @override
  List<String> get hulpAlleStappen => const [
    'Apri SunMoment ogni tanto: così per Android l’app resta «attiva».',
    'Impostazioni → App → SunMoment → Batteria → scegli «Senza restrizioni», oppure disattiva «Sospendi attività app se inutilizzata».',
    'Controlla che le notifiche siano attive: Impostazioni → App → SunMoment → Notifiche.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Impostazioni → Batteria → Limiti utilizzo in background → togli SunMoment da «App sospese» e «App in sospensione profonda».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Impostazioni → App → SunMoment → Risparmio energetico → «Nessuna restrizione».',
    'Attiva l’«Avvio automatico» per SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Impostazioni → Batteria → Impostazioni avanzate → disattiva l’ottimizzazione per SunMoment.',
    'Attiva l’«Avvio automatico» per SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Ancora nessuna notifica? Allora apri tu l’app: lì vedi sempre il piano più recente.';
  @override
  String get grpPlaats => 'Luogo';
  @override
  String get grpDak => "Pannelli e batteria";
  @override
  String get grpApparaten => 'Elettrodomestici';
  @override
  String get grpHulp => 'Aiuto e info';
  @override
  String get gekochtKort => 'Acquistato';
  @override
  String get gratisHierKort => 'Gratis su questo telefono';
  @override
  String get gratisHier =>
      'Google Play non può vendere quest’app sul tuo telefono. Qui quindi è tutto gratis.';
  @override
  String get geenApparatenKort => 'Ancora nessun elettrodomestico';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Disattivate'
          : [
              if (ochtend != null) 'mattino $ochtend',
              if (avond != null) 'sera $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'ora';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sole',
        DayVerdict.wisselend => 'sole e nuvole',
        DayVerdict.weinigZon => 'poco sole',
      };
  @override
  String get programmaDuurVraag =>
      'Quanto dura il programma che scegli di solito? (lo vedi sul display)';
  @override
  String get programmaDuurEco =>
      'Un programma eco dura spesso dalle 3 alle 4\u00A0ore.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Non c’è più posto al sole ${isToday ? 'oggi' : 'domani'} per: $names.';
  @override
  String get timerStapVraag =>
      "Di quanto avanza il timer a ogni passo?";
  @override
  String timerStapHint(String uur) =>
      "Prima mezz’ore e poi ore intere? Scegli «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Oltre $grens il timer di questa macchina va a ore intere. Per i passi scegli «$uur».";
  @override
  String timerMerkStapVan(String uren) =>
      "Il timer di questa macchina va a passi di $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Il massimo cambia da modello a modello.";
  @override
  String get timerLetOpKop =>
      "La macchina fa qualcos’altro?";
  @override
  String get timerLetOpStart =>
      "Il conto alla rovescia non parte? Controlla che lo sportello sia chiuso bene e di aver premuto avvio.";
  @override
  String get timerLetOpMeteen =>
      "Parte subito? Il tempo scelto è più corto del programma. Scegli un tempo più lungo.";
  @override
  String get timerLetOpUit =>
      "L’hai spenta o è mancata la corrente? Spesso il timer si cancella. Impostalo di nuovo.";
  @override
  String get timerLetOpSlot =>
      "I tasti non rispondono? Forse è attivo il blocco bambini. Di solito si toglie tenendo premuto per qualche secondo il tasto con il lucchetto.";
  @override
  String get timerLetOpWasmiddel =>
      "Il bucato deve aspettare a lungo? Meglio il detersivo in polvere di quello liquido.";
  @override
  String get accuVeilig =>
      "Carica la batteria di una bici, di un monopattino o di uno scooter solo quando sei a casa e non dormi. Staccala quando è piena.";
  @override
  String get voorbeeldAirco =>
      "Clima portatile";
  @override
  String get voorbeeldBroodbakmachine =>
      "Macchina del pane";
  @override
  String get voorbeeldStep =>
      "Monopattino elettr.";
  @override
  String get voorbeeldScooter =>
      "Scooter elettrico";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Lavasciuga";
  @override
  String get timerMerkStopUit =>
      "Vuoi annullare? Spegni la macchina.";
  @override
  String get timerMerkStopNul =>
      "Vuoi annullare? Premi il tasto del timer finché non compare più nessun tempo.";
  @override
  String get timerMerkStopPauze =>
      "Vuoi annullare? Premi prima avvio/pausa, poi porta il tempo a zero.";
  @override
  String get timerMerkStopStart =>
      "Vuoi annullare? Tieni premuto il tasto di avvio per qualche secondo.";
  @override
  String get timerMerkStopTimer =>
      "Vuoi annullare? Tieni premuto il tasto del timer per qualche secondo.";
  @override
  String get timerMerkStopProgramma =>
      "Vuoi annullare? Scegli un altro programma.";
  @override
  String get timerMerkStopMeteen =>
      "Se poi premi ancora una volta il tasto del timer, il programma parte subito.";
  @override
  String get timerMerkStroomWeg =>
      "È mancata la corrente o la spina era staccata? Il timer si è cancellato. Impostalo di nuovo.";
  @override
  String get timerMerkStroomKlok =>
      "È mancata la corrente? Regola di nuovo l’orologio e il timer.";
  @override
  String get timerMerkStroomBlijft =>
      "L’orologio continua a funzionare anche se manca la corrente.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Non mettere un programmatore orario o un altro interruttore tra la presa e questa macchina. Il manuale lo vieta.";
  @override
  String get timerMerkTeKort =>
      "Il tempo è più corto del programma? Allora parte subito.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: con passi di $stap il timer non rientra nelle ore di sole. Puoi accendere tu l’apparecchio alle $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Scegli sull’orologio solo un’ora di inizio. Copiala dall’app.";
  @override
  String get timerMerkVensterUren =>
      "Scegli sull’orologio un’ora di inizio e poi un numero di ore. Conta le ore dall’inizio alla fine nell’app.";
  @override
  String get timerMerkStopKnop =>
      "Vuoi annullare? Premi ancora una volta il tasto del timer.";
  @override
  String get timerMerkSlotOpen =>
      "La wallbox è bloccata? Allora la ricarica non parte. Prima sbloccala.";
  @override
  String get timerMerkLaadklep =>
      "Collega il cavo e blocca l’auto. Poi premi entro un minuto il pulsante nello sportello di ricarica. Solo allora l’auto aspetta.";
  @override
  String get timerMerkVenster =>
      "Scegli sull’orologio un’ora di inizio e un’ora di fine. Copiale dall’app.";
  @override
  String get timerLetOpSchakelklok =>
      "Non collegare lavatrice, asciugatrice o lavastoviglie a un programmatore orario o a una presa smart. Molti produttori lo vietano. Usa il timer della macchina stessa.";
  @override
  String timerMerkFout(String modellen) =>
      "Hai la $modellen, prodotta da agosto a novembre 2024? Per un difetto può partire subito. Il produttore la ripara gratis.";
  @override
  String get timerMerkStap10 =>
      "Questa macchina si regola a passi di dieci minuti.";
  @override
  String get timerMerkEenSchema =>
      "Anche la tua colonnina ha un programma orario? Attivane solo uno, altrimenti l’auto potrebbe non caricarsi.";
  @override
  String get apparaatRijstkoker =>
      "Cuociriso";
  @override
  String get apparaatAirco =>
      "Climatizzatore";
  @override
  String get timerMerkAlle =>
      "Tutto";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Ancora $days giorno di prova', other: 'Ancora $days giorni di prova')
      : 'La tua prova gratuita finisce presto';
  @override
  String get ongedaanMaken => 'Annulla';
  @override
  String get apparatenKiezen => 'Scegli gli elettrodomestici';
  @override
  String get kiesMinstensEen => 'Scegli almeno un elettrodomestico.';
  @override
  String get apparaatWeg => 'Elettrodomestico rimosso.';
  @override
  String get naamNodig => 'Prima inserisci un nome';
  @override
  String get prijzenWissen => 'Cancella i prezzi';
  @override
  String get ogBatterijPerDag => 'Batteria giorno per giorno';
  @override
  String get nachtMagWel => 'Di notte va bene';
  @override
  String get faqNietGevonden => 'Nessuna domanda trovata.';
  @override
  String get faqZoeken => 'Cerca nelle domande';
  @override
  String get accuInvullen => 'Inserisci batteria domestica';
  @override
  String get feedbackEerstBericht => 'Prima scrivi il tuo messaggio';
  @override
  String get widgetHandmatig =>
      'Non funziona? Tieni premuto sulla schermata Home e scegli Widget → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Non prima delle $tijd: la notifica della sera riguarda domani.';
  @override
  String get huisNietBijgewerkt => 'Non ancora aggiornato. Riprova più tardi.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Nessuna connessione a internet. I dati della famiglia verranno aggiornati appena torna la connessione.';
  @override
  String get aiSyncHalf =>
      'Quello che hanno fatto gli altri in famiglia è arrivato. Quello che ha fatto questo telefono partirà la prossima volta.';
  @override
  String get aiWachttijdVoorbij =>
      'L’attesa è finita. Riprova adesso.';
  @override
  String get aiNieuweCodeLater =>
      'Gli altri telefoni lo sapranno appena torna la connessione.';
  @override
  String get huisNuBijwerken => 'Aggiorna';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Backup automatico';
  @override
  String get backupUitleg =>
      'L’app salva da sola una copia dei tuoi dati in una cartella che scegli tu, per esempio Documenti o la scheda SD. Lo fa quando apri l’app: una volta alla settimana e, dopo una modifica, al massimo una volta al giorno. Restano le 2 copie più recenti. Prima che tu apra un file, l’app ci mette anche una copia. Resta finché non la cancelli tu. Non serve un account e l’app non ci invia nulla. La cartella è solo su questo telefono? Allora perdi la copia se il telefono si perde o si rompe. Meglio quindi scegliere la scheda SD, oppure ogni tanto copiare i file anche altrove.';
  @override
  String backupMap(String map) => 'Cartella: $map';
  @override
  String backupLaatste(String datum) => 'Ultimo backup: $datum';
  @override
  String get backupNogGeen =>
      'Ancora nessun backup.';
  @override
  String get backupNu =>
      'Fai un backup ora';
  @override
  String get backupAndereMap =>
      'Scegli un’altra cartella';
  @override
  String get backupGeenToegang =>
      'L’app non riesce più ad accedere alla cartella. Scegli di nuovo la cartella.';
  @override
  String get backupMislukt =>
      'L’ultimo backup non è riuscito. L’app riproverà più tardi.';
  @override
  String get backupNietNodig =>
      "Ora non è stato fatto un nuovo backup. L’ultimo backup è ancora nella tua cartella.";
  @override
  String get backupNuNiet =>
      "Al momento non è stato creato nessun backup. Riprova più tardi.";
  @override
  String get backupTerugzetten =>
      'Ripristinare? Tocca «$verhuisOpenen» e scegli il file più recente in quella cartella.';
  @override
  String get backupIphone =>
      'Su iPhone o iPad i tuoi dati sono nel backup del dispositivo stesso (iCloud o il computer), se è attivo.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Oggi invece c’è qualcuno in casa"
      : "Domani invece c’è qualcuno in casa";
  @override
  String nogEenWas(String van, String tot) =>
      "Hai un altro bucato? Avvialo tra le $van e le $tot: anche quello andrà per lo più col sole.";
  @override
  String nogTeKomen(String kwh) => "Ancora in arrivo: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Va bene anche: accendere alle $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Una traduzione migliore? Faccelo sapere';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Un kWh che usi tu vale circa $bedrag in più di un kWh che immetti in rete.";
  @override
  String get regelWaardeSchatting =>
      "È una stima prudente. L’abbiamo calcolata noi con la fonte qui sotto.";
  @override
  String regelTotEnMet(String datum) =>
      "Vale fino ${_prep('al', datum)} compreso";
  @override
  String get regelAlleenOnderzoek =>
      "Nessuna fonte ufficiale trovata. Viene dalla nostra ricerca.";
  @override
  String get regelSalderenUitleg =>
      "Puoi sottrarre l’energia che immetti in rete da quella che prelevi dalla rete.";
  @override
  String get regelIedereenSaldeert =>
      "Qui tutti quelli con pannelli solari hanno lo scambio sul posto.";
  @override
  String get regelPiekKwartier =>
      "Una parte dei costi di rete dipende dal quarto d’ora con il tuo consumo più alto del mese. Molti grandi apparecchi insieme la fanno salire.";
  @override
  String get regelPiekVermogen =>
      "Usi più energia insieme della tua potenza di riferimento? Allora quella parte in più costa di più al kWh. Per la maggior parte delle famiglie per ora cambia poco.";
  @override
  String regelStekkerTot(int watts) =>
      "Un kit di pannelli plug-in può fornire in tutto al massimo $watts watt.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Solo per chi ha ancora il vecchio regime: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Niente più scambio sul posto";
  @override
  String get regelFeitSalderen =>
      "Lo scambio sul posto non c’è più. Paghi l’imposta sull’energia e l’IVA su tutta l’energia che prelevi dalla rete. L’energia che immetti non si sottrae più.";
  @override
  String get regelFeitMinimumTitel =>
      "Compenso minimo per l’energia immessa";
  @override
  String get regelFeitMinimum =>
      "Hai un solo fornitore per prelievo e immissione e un normale allacciamento domestico? Allora per l’energia immessa ricevi almeno la metà del prezzo dell’energia che hai concordato (senza imposta sull’energia e IVA). Questa regola vale nel 2027, 2028 e 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Costi di immissione";
  @override
  String get regelFeitKosten =>
      "Il tuo fornitore ti chiede dei costi per l’energia che immetti in rete? Dal 2027 questi costi sono in bolletta per kWh. Nel contratto è scritto come il fornitore li calcola.";
  @override
  String get regelFeitBatterijTitel =>
      "Doppia imposta sull’energia con la batteria";
  @override
  String get regelFeitBatterij =>
      "Hai una batteria domestica? Dal 2027 il tuo fornitore può evitare che paghi due volte l’imposta sull’energia per l’energia che accumuli e poi immetti in rete. Non è obbligato a farlo. Chiedi al tuo fornitore.";
  @override
  String get regelFeitTijdTitel =>
      "Offerta con prezzi a ore";
  @override
  String get regelFeitTijd =>
      "I grandi fornitori devono offrirti un’offerta il cui prezzo cambia con l’ora del giorno, se hai un contatore intelligente. Chiedila al tuo fornitore.";
  @override
  String get regelFeitOverschotTitel =>
      "Immissione compensata ogni mese";
  @override
  String get regelFeitOverschot =>
      "Con la compensazione semplificata, l’energia che immetti viene compensata ogni mese e non vale mai più dell’energia che prelevi dalla rete in quel mese. Quello che avanza si perde.";
  @override
  String get regelFeitNegatiefTitel =>
      "Nessun compenso con prezzi negativi";
  @override
  String get regelFeitNegatief =>
      "I pannelli solari più recenti possono non ricevere alcun compenso per l’energia immessa finché il prezzo di borsa è sotto zero. In quei momenti usa la tua energia solare, ad esempio per la lavatrice.";
  @override
  String get regelFeitExportgrensTitel =>
      "Al massimo il 60% immesso";
  @override
  String get regelFeitExportgrens =>
      "Finché non c’è un contatore intelligente, i pannelli entrati in funzione prima del 2027 con tariffa di immissione possono essere limitati a immettere il 60% della loro potenza. Il resto va perso: nelle ore centrali dei giorni di sole usalo tu, per esempio per l’auto, lo scaldabagno o la batteria.";
  @override
  String get regelFeitExportHelftTitel =>
      "Pannelli dal 2027: immettere al massimo il 50%";
  @override
  String get regelFeitExportHelft =>
      "I pannelli che entrano in funzione nel 2027 o dopo possono essere limitati a immettere il 50% della loro potenza finché non c’è un contatore intelligente con unità di controllo. Da 20\u00A0kWp in su il limite può restare anche dopo. Fino a 2\u00A0kWp non vale. Nelle ore centrali dei giorni di sole usa tu il resto.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tariffa di rete secondo l’ora";
  @override
  String get regelFeitNettariefTijd =>
      "Con una pompa di calore, una wallbox o una batteria domestica che il gestore di rete può controllare (§ 14a) e un contatore intelligente, puoi scegliere una tariffa di rete che cambia con l’ora. Il tuo gestore di rete fissa gli orari ogni anno.";
  @override
  String get regelFeitExportVastTitel =>
      "Un po’ di più per l’energia immessa, per nove anni";
  @override
  String get regelFeitExportVast =>
      "I clienti di PG&E e SCE che chiedono di collegare nuovi pannelli prima della fine del 2027 ricevono per nove anni crediti un po’ più alti per l’energia che immettono.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemi con il tuo fornitore?";
  @override
  String regelFeitHulp(String naam) =>
      "Prima fai reclamo all’azienda. Nessuna soluzione? $naam ti aiuta gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Il contributo per la batteria domestica cala";
  @override
  String get regelFeitAccusubsidie =>
      "Il contributo dello Stato per una batteria domestica scende a tappe. Conta il giorno in cui la batteria viene installata, non quello dell’ordine.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Niente tasse sull’energia immessa";
  @override
  String get regelFeitBelastingvrij =>
      "Non paghi l’imposta sul reddito su quanto ricevi per l’energia che immetti in rete da casa, fino a un limite all’anno.";
  @override
  String get regelFeitKortingWegTitel =>
      "Fine dello sconto fiscale per l’energia immessa";
  @override
  String get regelFeitKortingWeg =>
      "Per l’energia che immetti dal 2026 non c’è più lo sconto fiscale. Usare in casa la tua energia solare vale quindi più di prima.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Il prezzo fisso finisce dopo 10 anni";
  @override
  String get regelFeitTienJaarPrijs =>
      "Per 10 anni ricevi un prezzo fisso per la tua energia solare. Dopo, scegli un nuovo acquirente o usane di più tu. Senza un nuovo contratto non ricevi più nulla.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Il vecchio sistema dura 10 anni";
  @override
  String get regelFeitTienJaarOud =>
      "Hai ancora il vecchio sistema, in cui l’energia immessa viene tolta dai tuoi consumi? Finisce 10 anni dopo l’avvio dei tuoi pannelli. Cerca quella data. Dopo conviene usare in casa l’energia solare.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Contributo per i pannelli solari a casa";
  @override
  String get regelFeitSubsidiePanelen =>
      "Puoi ricevere un contributo dello Stato per i pannelli solari sulla tua casa. Chiedilo sul sito ufficiale, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Ora niente IVA su pannelli e batterie";
  @override
  String get regelFeitGeenBtw =>
      "Fai installare pannelli solari o una batteria domestica? Ora non paghi l’IVA. Dopo sarà del 5%. Se li compri senza installazione, l’IVA la paghi.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Un extra per l’energia nelle ore di punta";
  @override
  String get regelFeitPiekVergoeding =>
      "I gestori di rete devono pagare l’energia che le case immettono nelle ore di punta. Chiedi al tuo fornitore quali sono le ore e quanto ricevi.";
  @override
  String get regelFeitUurprijsTitel =>
      "Scegliere i prezzi orari";
  @override
  String get regelFeitUurprijs =>
      "Ricevi ancora un prezzo mensile per l’energia immessa? Puoi chiedere al tuo fornitore i prezzi orari. Così ti può essere pagata una parte più grande del credito rimasto. Non si può tornare al prezzo mensile.";
  @override
  String get regelFeitAftrekTitel =>
      "Detrazione per i pannelli del 2026";
  @override
  String get regelFeitAftrek =>
      "Nel 2026 hai fatto installare e pagato pannelli solari a casa? Puoi detrarre una parte dall’imposta sul reddito. Inseriscila nella dichiarazione per il 2026 e conserva le fatture.";
  @override
  String get regelFeitDelenTitel =>
      "Condividere l’energia solare";
  @override
  String get regelFeitDelen =>
      "L’energia solare che non usi puoi condividerla tramite la rete con altri indirizzi, per esempio familiari o vicini. Prima devi registrarti. Le regole sono nella fonte.";
  @override
  String get regelFeitVerlooptTitel =>
      "Il tuo credito scade";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Il credito per l’energia immessa vale $maanden mesi. Dopo non viene più tolto dalla bolletta. Usalo in tempo.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Usa il credito per un’altra casa";
  @override
  String get regelFeitAnderHuis =>
      "Ti resta del credito per l’energia immessa? Puoi usarlo anche per un’altra casa a tuo nome, con lo stesso gestore di rete o fornitore. Chiedi informazioni.";
  @override
  String get regelFeitPerMaandTitel =>
      "Conteggio mese per mese";
  @override
  String get regelFeitPerMaand =>
      "L’energia immessa viene compensata solo con quella che prelevi dalla rete nello stesso mese. Nei mesi di sole usane quindi il più possibile tu.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registra i tuoi pannelli solari";
  @override
  String get regelFeitAanmelden =>
      "I pannelli solari collegati alla rete vanno registrati presso Eskom o il tuo comune. Ricevi l’energia direttamente da Eskom? Allora per ora la registrazione è gratis per impianti fino a 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Vuoi soldi per la tua energia? Serve un contratto";
  @override
  String get regelFeitContract =>
      "Ricevi soldi per l’energia immessa solo se hai un contratto con un acquirente. Senza contratto la tua energia va in rete gratis.";
  @override
  String get regelFeitHelftTitel =>
      "Vendi fino alla metà";
  @override
  String get regelFeitHelft =>
      "Di norma puoi vendere alla rete fino alla metà dell’energia del tuo tetto. Come famiglia non devi registrare un’impresa per farlo.";
  @override
  String get regelFeitKortingOverTitel =>
      "Ti resta un credito d’imposta?";
  @override
  String get regelFeitKortingOver =>
      "Per i pannelli solari installati dopo il 2025 non c’è più il credito d’imposta federale. Ti resta una parte di un credito precedente? Puoi riportarla nella prossima dichiarazione.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Il vecchio sistema finisce in una data fissa";
  @override
  String get regelFeitOudeDatum =>
      "Hai ancora il vecchio sistema, in cui l’energia immessa viene tolta dai tuoi consumi? Finisce per tutti nella data indicata qui. Dopo conviene usare in casa l’energia solare.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nuovi pannelli solari? Registrali";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registra i nuovi pannelli solari: $naam. Se lo fai entro quattro settimane dall’avvio, sei in tempo.";
  @override
  String get regelNetbeheerderDno =>
      "presso il tuo gestore di rete regionale (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Prima registrare, poi accendere";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registra i pannelli solari prima che producano energia: $naam. Spesso lo fa l’azienda che li installa. Chiedilo.";
  @override
  String get regelFeitNulBtwTitel =>
      "Niente IVA sui pannelli solari a casa";
  @override
  String get regelFeitNulBtw =>
      "Fai installare pannelli solari sulla tua casa? Non paghi l’IVA sui pannelli e sull’installazione.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Impianto piccolo? Niente imposta sul reddito";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Vendi l’energia dei pannelli solari della tua casa? Con un impianto piccolo non paghi l’imposta sul reddito su questo. La fonte indica fino a quale dimensione.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Il compenso dura 20 anni";
  @override
  String get regelFeitTwintigJaar =>
      "Il compenso previsto dalla legge per l’energia immessa dura 20 anni. Cerca quando finisce il tuo. Così puoi scegliere in tempo qualcosa di nuovo.";
  @override
  String get regelFeitUurMarktTitel =>
      "Il compenso segue il prezzo del momento";
  @override
  String get regelFeitUurMarkt =>
      "Non hai altri accordi con il tuo gestore di rete? Allora il compenso per l’energia immessa segue il prezzo di mercato di quel momento. Nelle ore di sole può essere basso. Per gli impianti piccoli resta un compenso minimo.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Pannelli ridotti a distanza in emergenza";
  @override
  String get regelFeitOpAfstand =>
      "I nuovi pannelli solari devono poter essere ridotti o spenti a distanza. Succede solo in un’emergenza sulla rete, come ultima risorsa. A volte vale solo da una certa dimensione.";
  @override
  String get regelFeitStopcontactTitel =>
      "Energia solare durante un blackout";
  @override
  String get regelFeitStopcontact =>
      "È andata via la corrente? Molti impianti solari hanno una modalità di emergenza con una presa propria. Cerca già ora dov’è quella presa e come si attiva la modalità.";
  @override
  String get regelFeitSteunTitel =>
      "Aiuto per i pannelli solari a casa";
  @override
  String regelFeitSteun(String naam) =>
      "C’è un aiuto per i pannelli solari sulla tua casa: $naam. Controlla alla fonte se puoi riceverlo. Fallo prima di ordinare qualcosa.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Vista semplice';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Mostra solo cosa devi fare adesso, a caratteri grandi.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Più contrasto';
  @override
  String get meerContrastUitleg =>
      'Testo più scuro e bordi più netti, anche se il telefono non lo chiede.';
  @override
  String get planAlleTijden =>
      'Tutti gli orari e spunta';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Orario di avvio, pulsante e perché', other: '$n elettrodomestici · orari di avvio, pulsanti e perché');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day == 1 ? '1º' : d.day} ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'L’app non sa ancora come paghi la corrente. Per questo non dà ancora un orario. Guarda la bolletta: se ci sono due prezzi diversi per kWh, hai fasce più economiche.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'È giusto? Sulla batteria spesso c’è scritto Ah. $ah\u00A0Ah a $volt\u00A0V sono $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'I vigili del fuoco della Cornovaglia sconsigliano di far funzionare lavatrice o asciugatrice di notte. Meglio non di notte?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: ricarica dalle $from alle $to a $amps\u00A0A per fase. Ricaricare piano tiene basso il tuo picco più alto del mese.';
  @override
  String get ampMinVraag =>
      "Qual è la corrente di ricarica più bassa della tua auto?";
  @override
  String get autoTraagVerlies =>
      'La ricarica lenta perde un po’ più di energia nel caricatore dell’auto.';
  @override
  String get frTempoNoot =>
      'Tempo: l’app non conosce ancora il colore del giorno. Conta ogni giorno come un giorno blu. Nei giorni rossi le ore care costano molto di più.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Scegli prima una risposta.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Pannelli: $dak, $wp per pannello'
      '${hoek == null ? '' : ', inclinazione $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Gli orari sono cambiati.'
      '${clockChanged ? ' L’ora legale o solare è cambiata.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Località trovate: $n';
  @override
  String plaatsGekozen(String naam) => 'Scelta: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Hai traslocato nella stessa località?';
  @override
  String get helpGetallenFout =>
      'L’app ora non riesce a leggere i numeri. Riprova. Non funziona? Mandaci semplicemente un messaggio normale.';
  @override
  String get checkGetallenFout => 'L’app ora non riesce a leggere i numeri. Riprova.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Orari all’ora di $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Per i prezzi dell’elettricità e le ore economiche della tua zona, e per il meteo. Niente indirizzo, niente GPS: basta una località vicina.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Giorni di sole: ogni giorno tra le $van e le $tot. Ti avvisiamo se cambia.';
  @override
  String get nieuweTelefoonBackup =>
      'Il backup automatico è disattivato su questo telefono.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen giorni con tutte le funzioni. Poi il momento più soleggiato di oggi resta gratis; per il resto paghi una volta sola, se vuoi.";
  @override
  String get welkomAuto =>
      "Funziona anche per la tua auto elettrica.";
  @override
  String get boilerKlokSeizoenDal =>
      "Scaldabagno: troppo poco sole in queste settimane. Lascialo scaldare nelle tue ore economiche.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Scaldabagno: troppo poco sole in queste settimane. L’orario non cambia la bolletta.";
  @override
  String get boilerVoetDal =>
      "Poca acqua calda in inverno? Aggiungi una seconda fascia nelle tue ore economiche. Non impostare lo scaldabagno sotto i 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "Poca acqua calda in inverno? Aggiungi una seconda fascia. Non impostare lo scaldabagno sotto i 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Anche un altro balcone?";
  @override
  String get anderBalkonJa =>
      "Sì, altro posto";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Il tuo nuovo luogo: $name. Il tuo kit da balcone ora è montato in modo diverso? Allora l’app cancella l’ombra, la potenza del tuo inverter e la produzione dell’anno scorso. Anche ciò che l’app ha imparato sul tuo kit da balcone va perso. Il registro e il risparmio restano."
      : "Il tuo nuovo luogo: $name. Un altro tetto o altri pannelli? Allora l’app cancella l’ombra, la potenza del tuo inverter e la produzione dell’anno scorso. Anche ciò che l’app ha imparato sui tuoi pannelli va perso. Il registro e il risparmio restano.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'meno di $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Hai un backup? Allora ripristinalo.';
  @override
  String get onleesbaarBackupKnop => 'Ripristina il backup';
  @override
  String allesWissenBackupMap(String map) =>
      'I tuoi backup nella cartella «$map» restano lì. Puoi eliminarli tu.';
  @override
  String get toegankelijkheid => 'Accessibilità';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam ha creato un nuovo codice. Chiedi il nuovo codice a $naam e inseriscilo qui sotto.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Qualcuno della tua famiglia ha creato un nuovo codice. Chiedi il nuovo codice e inseriscilo.'
      : '$naam ha creato un nuovo codice. Chiedi il nuovo codice a $naam e inseriscilo.';
  @override
  String get huisNieuweCodeTitel => 'Nuovo codice di collegamento';
  @override
  String get huisCodeInvullen => 'Inserisci il codice';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Non mostrare più';
  @override
  String get tegelLabel => 'Quando accendere?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Davanti alla macchina';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: parte verso le $aan, finisce verso le $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Per questo periodo dell’anno, oggi è una buona giornata.';
  @override
  String get maandZonMinder =>
      'C’è stato meno sole del solito per questo periodo dell’anno. È stato il tempo, non tu.';
  @override
  String get maandZonMeer =>
      'C’è stato più sole del solito per questo periodo dell’anno.';
  @override
  String get maandZonGewoon =>
      'C’è stato più o meno il sole solito per questo periodo dell’anno.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "L’orario conta poco: accendere tra le $van e le $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: l’orario conta poco, accendere tra le $van e le $tot";
  @override
  String get heelGoedMoment => "Ottimo momento";
  @override
  String get goedMoment => "Buon momento";
  @override
  String get prijsVastZonSchatting =>
      "I prezzi di domani sono fissi. Quanto sole ci sarà è ancora una stima.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Ultimo backup: ${datumEind(datum)} Controllato: il file si legge bene.';
  @override
  String get backupNietLeesbaar =>
      'Il nuovo backup non si è potuto rileggere correttamente. I tuoi backup precedenti restano. L’app riproverà più tardi.';
  @override
  String verhuisInhoud(int beurten) =>
      'Voci nel registro di questo file: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Tutto ciò che l’app ha controllato';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Nessuna previsione scaricata finora.'
      : 'Previsioni scaricate l’ultima volta: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'L’app presume:';
  @override
  String aannameChipHoek(int hoek) =>
      'inclinazione $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt per pannello';
  @override
  String get aannameChipsKlopt =>
      'Giusto';
  @override
  String get aannameChipsHint =>
      'Tocca per cambiarlo nelle Impostazioni.';
  @override
  String get snelVragen =>
      'Adesso o più tardi?';
  @override
  String get snelVragenUitleg =>
      'Quanto sole hai se parti in un altro momento.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Parti alle $tijd, come previsto? Allora $approxPrefix${_art('il', pct)} della corrente viene dal tuo sole.';
  @override
  String snelNu(int pct) =>
      'Parti adesso? Allora è $approxPrefix${_art('il', pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Meglio più tardi? Allora parti al più tardi alle $tijd. È quasi altrettanto buono.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Deve essere entro $duur? Allora parti alle $tijd. Così $approxPrefix${_art('il', pct)} viene dal tuo sole.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nuova previsione: ora si parte alle $nu (prima $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Eclissi di sole $venster: qui la luna copre fino a circa ${_art('il', procent)} del sole. I tuoi pannelli producono allora meno.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Ore speciali oggi';
  @override
  String get specialTitel =>
      'Ore speciali, solo oggi';
  @override
  String get specialUitleg =>
      'Il tuo fornitore o gestore di rete ti ha mandato un messaggio per oggi? Inserisci qui le ore. Oggi l’app pianifica tenendone conto. Domani spariscono.';
  @override
  String get specialLieverNiet =>
      'Meglio non usare corrente allora';
  @override
  String get specialJuist =>
      'Usare corrente proprio allora (gratis o molto economica)';
  @override
  String get specialVan =>
      'Da che ora?';
  @override
  String get specialTot =>
      'Fino a che ora?';
  @override
  String get specialFout =>
      'L’ora di fine deve essere dopo l’ora di inizio.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Hai chiesto di non usare corrente oggi dalle $from alle $to. L’app non pianifica nulla in quelle ore.'
      : 'Hai indicato che oggi la corrente è gratis o molto economica dalle $from alle $to. L’app sceglie quelle ore se può.';
  @override
  String get prijsVanafKnop =>
      'Nuovo prezzo da una data';
  @override
  String get prijsVanafUitleg =>
      'Per esempio un nuovo contratto dal 1º gennaio. Il giorno può essere anche già passato. Fino a quel giorno l’app calcola con il tuo prezzo attuale, poi con quello nuovo. Quello che hai risparmiato negli anni precedenti resta con il prezzo vecchio. Ma quello che hai risparmiato in quell’anno prima di quel giorno si calcola poi con il prezzo nuovo.';
  @override
  String get prijsVanafDag =>
      'Dal';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      '${_prep('Dal', datum)}: $bedragen';
  @override
  String margeRand(int min) =>
      'L’app resta a $min minuti dall’inizio e dalla fine delle ore economiche, se il programma ci sta ancora. L’orologio del tuo contatore può essere un po’ sfasato. Questi $min minuti sono una scelta dell’app.';
  @override
  String margeRandPastNiet(int min) =>
      'Con $min minuti di distanza dall’inizio o dalla fine delle ore economiche, questo programma non ci sta. Per questo è vicino al limite delle ore economiche. Conviene quindi rispettare esattamente questo orario.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "C’è un albero o una casa davanti al sole? Scegli fino a che ora o da che ora i tuoi pannelli sono all’ombra. In quelle ore l’app conta solo la luce del cielo, non il sole diretto. L’app ricorda il giorno in cui lo scegli. Negli altri mesi il sole sta in un altro punto; allora l’app ricalcola l’ora da sola. Un albero che perde le foglie non segue questa regola.";
  @override
  String get terugleverGrens =>
      "Il tuo inverter può immettere al massimo";
  @override
  String get terugleverGrensUitleg =>
      "Vuoto = nessun limite. Lo sa il tuo gestore di rete o il tuo installatore. L’app lo usa solo per l’ora di carica della tua batteria.";
  @override
  String accuLaadPas(String tijd) =>
      "Oggi fai caricare la batteria solo dalle $tijd circa. Così ha ancora spazio quando il tuo sole supera il tuo limite. Non tutte le app della batteria permettono di impostare un’ora di inizio.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Domani fai caricare la batteria solo dalle $tijd circa. Così ha ancora spazio quando il tuo sole supera il tuo limite. Non tutte le app della batteria permettono di impostare un’ora di inizio.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Se il sole arriva come previsto, così conservi circa $kwh\u00A0kWh di sole che altrimenti andrebbero persi oltre il tuo limite di immissione di $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment non può ancora usare la fotocamera. Attiva la fotocamera nelle impostazioni del telefono. Oppure incolla o scrivi il codice.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "In Germania e in Lussemburgo paghi anche una tariffa di rete per kWh (Netzentgelt). È sulla tua bolletta. Aggiungila a «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "L’app non aggiunge la tariffa di rete e la tariffa di sistema di Energinet. Sono voci a parte sulla tua bolletta. Aggiungile a «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "Hai Norgespris? Allora scegli «$contractEen». Con Norgespris il prezzo della corrente è uguale ogni ora.";
  @override
  String get tariefPrijzenGelijk =>
      "I tuoi prezzi sono uguali. Allora l’ora non cambia nulla sulla bolletta. Meglio scegliere «$contractEen».";
  @override
  String get blokGelijk =>
      'Inizio e fine sono uguali. Scegli un’altra ora di fine.';
  @override
  String get alNetUrenAlEr =>
      "Queste ore sono già nell’elenco.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Arrotondato ai quarti d’ora: $uren.";
  @override
  String get blokHalf =>
      'Scegli un orario di inizio e uno di fine. Altrimenti questa fascia non conta.';
  @override
  String get prijsAndereOok =>
      'Inserisci anche l’altro prezzo.';
  @override
  String contractLiepKop(String datum) =>
      "Il tuo contratto scadeva ${_prep('il', datum)}. Le tue ore economiche e il prezzo sono ancora giusti?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Con i prezzi orari che l’app conosce ora, pagheresti circa $verschil in meno per kWh rispetto a questo prezzo fisso. Uno o due giorni dicono poco su un anno intero.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Con i prezzi orari che l’app conosce ora, questo prezzo fisso sarebbe circa $verschil per kWh più basso. Uno o due giorni dicono poco su un anno intero.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Lo imposti più tardi? Nell’app vedrai allora l’impostazione giusta.';
  @override
  String get gisterenAlGezet => 'Hai già impostato il timer ieri sera? Lascialo così.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Lo imposti più tardi? Scegli l’impostazione che lo fa finire verso le $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: avvio domani verso le $tijd.';
  @override
  String get prijsVanafKosten =>
      'Cambiano anche i costi di immissione? Modificali tu quel giorno.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'L’orario cambia poco in bolletta';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'La tua pompa di calore usa il sole da sola. Per i tuoi apparecchi ne resta troppo poco.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "nessuna";
  @override
  String stroomkaartGoedkoop(String tijden) => "Economico: $tijden";
  @override
  String get stroomkaartTikHint => "Tocca un’ora per vedere di più.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Resta gratis: le ore economiche di oggi e, appena i prezzi sono noti, quelle di domani.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag un ciclo di un elettrodomestico può avere ${approxKwh(kwhDag)} di sole, ${isToday ? 'oggi' : 'domani'} ${approxKwh(kwhNu)}. L’app dice «rimanda» solo se un giorno successivo dà almeno $grens\u00A0kWh in più.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag un ciclo di un elettrodomestico può avere ${approxKwh(kwhDag)} di sole, ${isToday ? 'oggi' : 'domani'} ${approxKwh(kwhNu)}. ${isToday ? 'Oggi' : 'Domani'} non c’è un buon momento di sole per i tuoi elettrodomestici; quel giorno probabilmente sì.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Stessi pannelli? Allora l’app cancella l’ombra e ciò che ha imparato sui tuoi pannelli. I pannelli${batterij ? ' e la batteria' : ''} restano.";
  @override
  String get verhuisKoppelVraag =>
      "Porti con te i dispositivi collegati?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Collegati: $namen.\n\nSe li porti con te, mantieni i collegamenti. Restano lì? Allora l’app smette di leggerli e cancella le loro chiavi e password da questo telefono. Ne porti solo una parte? Per ora mantienili e scollega gli altri in «$plek».";
  @override
  String get verhuisKoppelHoud => "Mantieni i collegamenti";
  @override
  String get verhuisKoppelWeg => "Cancella i collegamenti";
  @override
  String verhuisOokGewist(String namen) => 'Si cancella anche: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Con «$ja» si cancella anche: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Scegli un numero tra $van e $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Si cancellano anche i tuoi prezzi della corrente e le tue risposte sul contratto.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Questo timer non arriva oltre la durata del programma. Allora l’app ti dà un orario per accenderlo tu.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Hai configurato di nuovo l’app? Allora scegli «$bestand». Lì ci sono i tuoi dati di prima.";
  @override
  String get backupTelefoonKwijt =>
      "La cartella è su questo telefono? Allora la copia sparisce se perdi il telefono o si rompe. Ogni tanto metti il file anche da un’altra parte.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Prima, l’app mette una copia dei tuoi dati attuali nella cartella di backup. La copia ha «voor-overzetten» nel nome.";
  @override
  String get verhuisKopieMislukt =>
      "La copia non è riuscita. Non è cambiato nulla. Vuoi trasferire i dati comunque? Prima disattiva il backup automatico.";
  @override
  String get backupVoorOverzetten =>
      "Vuoi tornare a com’era prima di trasferire un file? Scegli il file con «voor-overzetten» nel nome.";
  @override
  String get backupGemaakt => "Backup fatto.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Hai un contatore digitale e il tuo kit fornisce meno di $watts watt? Allora non devi registrarlo. In tutti gli altri casi registralo presso il tuo gestore di rete.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Qui non abbiamo trovato un limite ufficiale. L’app conta su kit fino a $watts watt.";
  @override
  String get regelStekkerMelden =>
      "Comunica il tuo kit al tuo gestore di rete.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Sotto i $watts watt e con un contatore digitale non devi comunicare il tuo kit. Da $watts watt in su, o con un contatore vecchio, comunicalo al tuo gestore di rete.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Controlla anche se le ore economiche costano davvero meno. Molti fornitori fanno pagare lo stesso prezzo.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tariffa di rete oltre la tua potenza di riferimento";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Hai traslocato. Forse ora hai un altro gestore di rete.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Conta come si ricarica la tua auto, non l’allacciamento di casa. Non lo sai? Scegli 1 fase.";
  @override
  String get ampUitleg =>
      "Lo trovi nell’app o sulla targhetta della tua wallbox. Se l’auto carica con meno corrente, scegli quello che regge l’auto.";
  @override
  String autoGemeten(String kw) =>
      "Misurato dalla tua wallbox: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Usa questo";
  @override
  String get autoZelfUitleg =>
      "L’app allora non ti dà orari di ricarica per l’auto.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Imposta allora la corrente di ricarica su $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "L’app per ora calcola con 1 fase e $amps\u00A0A di corrente di ricarica. Hai 3 fasi o un’altra corrente? Allora cambialo in $where."
      : "L’app per ora calcola con 1 fase e $amps\u00A0A di corrente di ricarica. Ricarichi con un’altra corrente? Cambialo in $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Frigo: kWh all’anno (sull’etichetta energetica)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "È giusto? Sulla batteria spesso c’è scritto Ah. $ah\u00A0Ah sono ${withKwh(kwh12)} a 12\u00A0V, ${withKwh(kwh24)} a 24\u00A0V o ${withKwh(kwh48)} a 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Sei in viaggio? Allora scegli in $instellingen → $grpPlaatsPanelen → $grpPlaats dove ti trovi ora. Controlla anche che la direzione dei tuoi pannelli sia ancora giusta.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} al giorno";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consumo fisso al giorno, senza grandi elettrodomestici: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "La tua batteria scende sotto il ${percent(pct)} della parte utilizzabile? Allora l’app chiama la giornata scarsa. È la tua riserva, nel caso le previsioni del tempo sbaglino.";
  @override
  String get aannameOgStart =>
      "L’app non sa quanto è carica la tua batteria? Allora conta come se la parte utilizzabile fosse carica a metà.";
  @override
  String aannameOgWeg(String kwh) =>
      "Sei via? Allora l’app conta ${withKwh(kwh)} al giorno. Se non inserisci nulla, è un quarto del tuo consumo fisso.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Il prezzo nelle ore economiche è più alto che nelle ore care. È giusto?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Un consiglio conta appena tocchi «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Non hai pannelli solari e l’app non può mostrare i tuoi prezzi orari. Finché è così, nell’app resta tutto gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "Non hai pannelli solari e paghi lo stesso prezzo tutto il giorno. Quindi non c’è nulla di bloccato: nell’app resta tutto gratis. Se aggiungi pannelli, ore economiche o prezzi orari, non inizia una nuova prova gratuita. Vale la prova che hai già iniziato.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Questo file è troppo grande. Un file di SunMoment è molto più piccolo. Scegli il file creato dal vecchio telefono.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Località: GeoNames (CC BY 4.0). Andamento dei consumi degli elettrodomestici: REFIT, University of Strathclyde (CC BY 4.0). Anno solare per località: PVGIS, © Unione europea. L’app ha elaborato questi dati.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Vuoto = nessun limite. Il tuo gestore di rete o il tuo installatore lo sa. L’app mette allora di preferenza gli apparecchi pesanti nelle ore in cui il tuo sole supera quel limite.";
  @override
  String get eigenGrens =>
      "Potenza massima della tua utenza";
  @override
  String get eigenGrensUitleg =>
      "Vuoto = nessun limite. Per esempio il tuo interruttore generale o la potenza del contratto. L’app ti avvisa quando il tuo piano in tutto supera il limite. Solo l’auto riceve allora un altro orario o una corrente di ricarica più bassa; il resto non cambia. In kW: 3 × 25\u00A0A sono circa 17 kW, 1 × 40\u00A0A circa 9 kW.";
  @override
  String get eigenGrensIt =>
      "In Italia la maggior parte delle case ha 3\u00A0kW impegnati; il contatore ne lascia prelevare almeno il 10% in più, circa 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Uno dopo l’altro, non insieme: così è più facile restare sotto il tuo limite di $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Verso le $tijd il tuo piano preleva in tutto circa $kw. È più del tuo limite di $grens. Avvia un apparecchio più tardi.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Insieme: $lijst. L’app aggiunge una stima di quanto consuma il resto della casa.";
  @override
  String get eigenGrensDeAuto => "l’auto";
  @override
  String get eigenGrensDeBoiler => "lo scaldabagno";
  @override
  String eigenGrensAuto(String pad) =>
      "L’auto è in carica in quel momento? Scegli una corrente di ricarica più bassa ($pad) o ricarica più tardi.";
  @override
  String get klaarVoor =>
      "Pronto entro";
  @override
  String get klaarVoorUitleg =>
      "Deve finire in tempo? Allora l’app sceglie il momento migliore che finisce prima.";
  @override
  String get klaarVoorGeen =>
      "Nessun orario fisso";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, per finire entro le $tijd: circa $kwh del tuo sole in meno rispetto al momento migliore.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, per finire entro le $tijd: oggi non ci sta nel tuo sole.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Domani il sole non riempirà la tua batteria. Vuoi caricarla stanotte nelle ore economiche ($van–$tot)? Allora bastano circa $lo–$hi\u00A0kWh. Solo una stima: l’app non è collegata alla tua batteria, non conosce il livello reale e non comanda nulla.";
  @override
  String get accuNetDynamisch =>
      "Con prezzi che cambiano ogni ora, l’app non dà consigli sul caricare la batteria dalla rete stanotte: servono fasce economiche fisse.";
  @override
  String get accuNetNiet =>
      "Domani il sole riempie la tua batteria. Caricarla dalla rete stanotte allora non serve. Solo una stima: l’app non è collegata alla tua batteria, non conosce il livello reale e non comanda nulla.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Domani il sole non riempirà la tua batteria. Vuoi caricarla stanotte nelle ore economiche ($van–$tot)? Allora bastano circa $lo–$hi\u00A0kWh. Una stima dal livello attuale della tua batteria collegata. L’app non comanda nulla.";
  @override
  String get accuNetNietGemeten =>
      "Domani il sole riempie la tua batteria. Caricarla dalla rete stanotte allora non serve. Una stima dal livello attuale della tua batteria collegata. L’app non comanda nulla.";
  @override
  String get accuZonderPanelen =>
      "Senza pannelli, la tua batteria si carica solo dalla rete.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Sono circa il $lo–$hi% della tua batteria.";
  @override
  String get accuNetPiek =>
      "Carica piano, distribuendo sulle stesse ore, non a piena potenza: così la ricarica non crea un nuovo picco mensile.";
  @override
  String get accuNetGrens =>
      "Carica piano, distribuendo su quelle ore, non a piena potenza: così la tua casa, con l’auto e gli altri apparecchi, resta più facilmente sotto il tuo limite.";
  @override
  String get vergelijkMetPanelen =>
      "Con i pannelli questo calcolo riguarda solo l’energia che prendi dalla rete.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Qui lo scambio si calcola per fascia oraria: la corrente solare immessa di giorno di solito vale meno se consumi la sera. Usarla in casa di giorno quindi conviene.";
  @override
  String get regelPiekPerDag =>
      "Una parte dei costi di rete dipende dal quarto d’ora con il tuo consumo più alto di ogni giorno. Questi picchi giornalieri si sommano su tutta la bolletta. Molti grandi apparecchi insieme la fanno salire.";
  @override
  String get regelPiekAfschakelen =>
      "Hai una potenza contrattuale. Se usi di più insieme, il contatore stacca la corrente e devi riattaccarla. Molti grandi elettrodomestici insieme possono farlo scattare.";
  @override
  String get piekNotitieAfschakelen =>
      "Uno dopo l’altro, non insieme: così resti sotto la tua potenza contrattuale e il contatore non stacca la corrente.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contratto fino al";
  @override
  String get contractTotUitleg =>
      "Inserisci la data di fine? Circa sei settimane prima vedrai una sola scheda, tranquilla, per ricontrollare il contratto.";
  @override
  String get nietIngevuld =>
      "Non compilato";
  @override
  String contractEindeKop(String datum) =>
      "Il tuo contratto scade ${_prep('il', datum)}. Un buon momento per ricontrollare con calma:";
  @override
  String get contractKijkUren =>
      "se ci sono ore economiche, e quali";
  @override
  String get contractKijkTerug =>
      "quanto ti costa o ti rende la corrente immessa";
  @override
  String get contractKijkSoort =>
      "un prezzo fisso o un prezzo orario";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Confronta l’immissione";
  @override
  String get terugVergelijkUitleg =>
      "Quanto ti renderebbe l’immissione con un’altra offerta? Inserisci gli importi di un’offerta che hai trovato tu.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Il tuo compenso ora: $vergoeding per kWh immesso.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "I tuoi costi di immissione ora: $kosten per kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "I tuoi costi di immissione all’anno (importo fisso o a scaglioni)";
  @override
  String get terugVergelijkVergoeding =>
      "Compenso dell’offerta per kWh immesso";
  @override
  String get terugVergelijkKosten =>
      "Costi di immissione dell’offerta per kWh (nessuno: lascia vuoto)";
  @override
  String get terugVergelijkVast =>
      "Costi di immissione dell’offerta all’anno, importo fisso o a scaglioni (nessuno: lascia vuoto)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Se immetti quanto l’anno scorso (${withKwh(kwh)}), questa offerta ti rende ${approx(bedrag)} in più all’anno. È una stima.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Se immetti quanto l’anno scorso (${withKwh(kwh)}), il tuo contratto attuale ti rende ${approx(bedrag)} in più all’anno. È una stima.";
  @override
  String get terugVergelijkNodig =>
      "Inserisci il compenso dell’offerta e i kWh immessi l’anno scorso. Poi l’app confronta.";
  @override
  String get terugVergelijkEigenNodig =>
      "Prima inserisci il tuo compenso per kWh immesso. Poi l’app può confrontare.";
  @override
  String get terugVergelijkGrens =>
      "Come calcoliamo: i tuoi kWh dell’anno scorso per il compenso meno i costi per kWh, meno i costi all’anno. Altri costi e sconti non sono inclusi.";
  @override
  String get terugVergelijkUurprijs =>
      "Ricevi il prezzo di ogni ora per ciò che immetti. Per questo l’app non può confrontare l’immissione con un compenso fisso.";
  @override
  String get slimStekkerKopieer =>
      "Copia gli orari per una presa smart";
  @override
  String get slimStekkerUitleg =>
      "Testo semplice per l’app della presa o dell’auto. Non viene collegato né inviato nulla.";
  @override
  String slimStekkerAuto(String venster) =>
      "Ricarica auto: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copiato. Incollalo nell’app della presa o dell’auto.";
  @override
  String get machineNotitie =>
      "Nota per la macchina";
  @override
  String get machineNotitieUitleg =>
      "Una riga che vedi quando sei davanti alla macchina, per esempio: scegliere il programma Eco 40.";
  @override
  String get systeemTitel =>
      "Il tuo impianto";
  @override
  String get systeemUitleg =>
      "Per dopo: chi l’ha installato e fino a quando dura la garanzia. Tutto può restare vuoto. Fa parte del tuo backup.";
  @override
  String get systeemInstallateur =>
      "Installatore";
  @override
  String get systeemGeplaatst =>
      "Installato il";
  @override
  String get systeemGarantie =>
      "Garanzia fino al";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Livello: ${percent(pct)} ($moment). L’app calcola da lì.";
  @override
  String get boilerOpwarmUren =>
      'Tempo di riscaldamento (da freddo)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Fonte: MeteoSvizzera (ICON-CH), CC BY 4.0, modificato";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generatore: ${isToday ? 'oggi' : 'domani'} non serve. Il sole riempie comunque la batteria.";
  @override
  String ogWeerVoor(String plaats) =>
      "Il meteo è per $plaats. Sei altrove? Scegli il luogo ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Più di $max? Scegli $max. In $pad aggiungi il resto come seconda falda del tetto.";
  @override
  String get aannamePanelenGeschat =>
      "Il numero di pannelli è una stima: alla configurazione non lo sapevi ancora.";
  @override
  String get accuStandHuisUitleg =>
      "Guarda nell’app della batteria o dell’inverter. Inserisci la percentuale che vedi lì.";
  @override
  String get allInZonderNettarief =>
      "A questo si aggiunge la tariffa di rete del tuo gestore di rete. L’app la conta.";
  @override
  String frAchtUren(String duur) =>
      "In Francia un contatore con ore a basso costo ha 8 ore a basso costo al giorno. Ne hai inserite $duur. Manca una fascia, per esempio il pomeriggio?";
  @override
  String totaalBeurten(int runs) =>
      '${_plural(runs, one: '$runs ciclo', other: '$runs cicli')} con il tuo sole';
  @override
  String get hetHelePlan =>
      "Il piano intero";
  @override
  String get gebruiktAanname =>
      "È un ciclo normale: l’app presume questo consumo.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: per l’app un programma dura $duur.";
  @override
  String get timerAndersKop =>
      "Non corrisponde del tutto?";
  @override
  String timerAndersUitleg(String geen) =>
      "La tua macchina permette solo un orario di avvio, come avvio alle 10:00? Allora scegli «$geen» e imposta tu l’orario. L’app pianifica allora solo nei giorni in cui qualcuno è a casa. Il tuo timer non va così corto come dice l’app? Allora accendi la macchina in quel momento.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "La tua batteria plug-in non si riempie: il tuo sole la carica di ${approxKwh(kwh)}. Quello che usi di giorno arriva direttamente dai pannelli.";
  @override
  String kaartSluitenVan(String titel) =>
      "Chiudi: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Contato come $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Ricarichi dalla colonnina in banchina o in marcia? Inserisci qui quelle ore e quei kW.";
  @override
  String get ecoDuurtLanger =>
      "Però dura di più.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, per finire entro le $tijd: costa più che nel momento più economico.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, per finire entro le $tijd: non ci sta. Senza quest’orario di fine ci sarebbe un momento.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Non aggiornato: la casa di questo collegamento è stata eliminata, quindi l’app non condivide più nulla. Per condividere di nuovo, tocca «$huisOntkoppelen». Poi chiedi il codice all’altra persona di casa e tocca «$huisHebCode».';
  @override
  String get uitnodigingUitleg =>
      'Invia questo codice al nuovo telefono o fagli scansionare il codice QR. Quel telefono mostrerà un numero; tocca qui lo stesso numero. Solo allora è collegato.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Valido fino alle $tijd, per un telefono.';
  @override
  String get uitnodigingGeldig =>
      'Il codice funziona una volta, per 10 minuti.';
  @override
  String get uitnodigingMaken =>
      'Creazione dell’invito…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Nessuna connessione al server di collegamento. Riprova.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam vuole collegarsi. Quale numero compare su quel telefono?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Un telefono vuole collegarsi. Quale numero compare su quel telefono?';
  @override
  String get uitnodigingWeigerKnop =>
      'Non lo conosco, rifiuta';
  @override
  String get uitnodigingGeweigerd =>
      'Rifiutato. Non è stato condiviso nulla.';
  @override
  String get uitnodigingKlaar =>
      'Collegato. Ora condividete i dati della casa.';
  @override
  String get uitnodigingMislukt =>
      'Il collegamento non è riuscito. Non è stato condiviso nulla; crea un nuovo codice.';
  @override
  String get uitnodigingFoutGetal =>
      'Quel numero era sbagliato. Non è stato condiviso nulla; crea un nuovo codice.';
  @override
  String get uitnodigingTeVeel =>
      'Due telefoni hanno usato questo codice. Per sicurezza è stato fermato; non è stato condiviso nulla.';
  @override
  String get uitnodigingVerlopen =>
      'Questo codice è scaduto. Non è stato condiviso nulla.';
  @override
  String get uitnodigingNieuw =>
      'Crea un nuovo codice';
  @override
  String get uitnodigingGetalTitel =>
      'Tocca questo numero sul telefono già collegato';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tocca il numero $getal sul telefono già collegato.';
  @override
  String get uitnodigingWachten =>
      'In attesa dell’altro telefono…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'In attesa di $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Questo codice non funziona più. Chiedine uno nuovo.';
  @override
  String get hOntkoppeld =>
      'Scollegato. Questo telefono non condivide più nulla.';
  @override
  String get hOntkoppeldLater =>
      'Scollegato. Il server verrà aggiornato appena torna la connessione.';
  @override
  String get hTeVaakGeprobeerd =>
      'Troppi tentativi di collegamento da questa rete nell’ultima ora. Riprova tra un’ora.';
  @override
  String hTeVaakOver(int m) =>
      'Troppi tentativi di collegamento da questa rete nell’ultima ora. Riprova tra ${_plural(m, one: '1 minuto', other: '$m minuti')}.';
  @override
  String get hScanGeenCode =>
      'Questo codice QR non è un codice di collegamento. Inquadra con la fotocamera il codice QR sull’altro telefono.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Ancora illeggibili. Ripristina il backup o configura di nuovo l’app.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Porta anche le chiavi dei dispositivi (cifrate)";
  @override
  String get backupSleutelsUitleg =>
      "Così sul nuovo telefono non devi collegare di nuovo i tuoi dispositivi. Le chiavi vanno cifrate nel tuo file, con una passphrase che conosci solo tu.";
  @override
  String get backupSleutelsKies =>
      "Scegli una passphrase";
  @override
  String get backupSleutelsWaarschuwing =>
      "Usa almeno 10 caratteri. Senza questa passphrase non puoi ripristinare le chiavi. Non possiamo aiutarti in questo. Annotala in un posto sicuro.";
  @override
  String get backupSleutelsVeld =>
      "Passphrase";
  @override
  String get backupSleutelsNogEens =>
      "Ripeti la passphrase";
  @override
  String get backupSleutelsTeKort =>
      "Usa almeno 10 caratteri.";
  @override
  String get backupSleutelsNietGelijk =>
      "Le due passphrase non sono uguali.";
  @override
  String get backupSleutelsAan =>
      "Attiva";
  @override
  String get backupSleutelsTerugVraag =>
      "Ripristinare le chiavi dei dispositivi?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Questo file contiene le chiavi dei tuoi dispositivi, cifrate. Scrivi la tua passphrase per ripristinarle. Salti questo passo? Allora colleghi di nuovo i tuoi dispositivi.";
  @override
  String get backupSleutelsFout =>
      "Questa passphrase non è giusta. Riprova.";
  @override
  String get backupSleutelsOverslaan =>
      "Salta";
  @override
  String get backupSleutelsKlaar =>
      "Le chiavi dei tuoi dispositivi sono ripristinate.";
  @override
  String get backupSleutelsMislukt =>
      "Il ripristino non è riuscito. Collega di nuovo i tuoi dispositivi.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Accedi di nuovo a questi collegamenti: $namen.";
  @override
  String get huisCodeLabel =>
      'Codice di collegamento. Usa Copia o Condividi.';
  @override
  String get backupSleutelsNietMee =>
      "Le chiavi dei tuoi dispositivi non sono potute entrare nel file questa volta. Riprova più tardi.";
  @override
  String get backupMetSleutels =>
      "Con le chiavi dei tuoi dispositivi, cifrate.";
  @override
  String get backupZonderSleutels =>
      "Senza chiavi dei dispositivi. Fai un nuovo backup.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Usa più caratteri diversi.";
  @override
  String get backupSleutelsToon =>
      "Mostra la passphrase";
  @override
  String get backupSleutelsVerberg =>
      "Nascondi la passphrase";
  @override
  String get backupSleutelsOokHier =>
      "Portale anche su questo telefono";
  @override
  String backupSleutelsDatum(String datum) =>
      "Questo file è ${_prep('del', datumEind(datum))} Usa la passphrase che avevi allora.";
  @override
  String get backupSleutelsInloggen =>
      "Alcuni collegamenti potrebbero comunque chiederti di accedere di nuovo.";
  @override
  String get backupSleutelsUitMelding =>
      "I nuovi backup non contengono più le chiavi dei dispositivi. I file più vecchi sì, cifrate.";
  @override
  String get backupSleutelsVoorstel =>
      "Nei campi qui sotto c’è già una passphrase robusta per te: cinque parole inglesi scelte a caso. Scrivila da qualche parte o conservala nel tuo gestore di password. Puoi anche scriverne una tua.";
  @override
  String get backupSleutelsAndere =>
      "Un’altra passphrase";
  @override
  String get backupSleutelsGekopieerd =>
      "Passphrase copiata. Conservala in un posto sicuro.";
  @override
  String get backupSleutelsTeZwak =>
      "Questa passphrase è troppo facile da indovinare. Allungala con parole che non c’entrano tra loro, oppure usa quella proposta.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "L’elenco delle regole ritirate è scaduto ${_prep('il', datum)}. L’app lo usa ancora, ma non è riuscita a ottenerne uno più recente.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Accedi di nuovo";
  @override
  String get verhuisSleutelsInBestand =>
      "Questo file contiene le chiavi dei tuoi dispositivi, cifrate. Tieni a portata di mano la tua passphrase.";
  @override
  String get nieuweTelefoonSleutels =>
      "Ripristina le chiavi dei dispositivi";
  @override
  String get huisMetingenDelenAan =>
      "Condividi le mie misurazioni con la famiglia";
  @override
  String get uitnodigingGastMislukt =>
      "Questo telefono non è riuscito a salvare il collegamento. Chiedi un nuovo codice.";
  @override
  String get uitnodigingWachtOvername =>
      "In attesa che l’altro telefono lo riceva…";
  @override
  String get uitnodigingNietOvergenomen =>
      "L’altro telefono non l’ha ricevuto. Crea un nuovo codice.";
  @override
  String get uitnodigingGeenGetal =>
      "Non vedi un numero sul nuovo telefono? Allora tocca «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Nessuna connessione. Continuiamo a provare.";
  @override
  String get huisUitlegPrijs =>
      "Collega i telefoni di casa. Così vedi cosa ha già avviato qualcun altro. Tutto è cifrato: noi non possiamo leggerlo.";
  @override
  String get huisAlleenZonPrijs =>
      "La tua famiglia vede cosa hai avviato oggi o ieri e a che ora, anche «$alGedaan». Quanto risparmi conta solo sul tuo telefono. «$vandaagNiet» resta tuo.";
  @override
  String get uitnodigingNieuweApp =>
      "Non hai ancora SunMoment sul telefono? Installa l’app, tocca «$alElders» nella prima schermata e incolla il codice.";
  @override
  String get uitnodigingEerstApp =>
      "L’altro telefono non ha ancora SunMoment? Installa prima l’app lì. Il codice funziona solo per 10 minuti.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "In tutto circa $totaal\u00A0kWp ($wp per pannello)";
  @override
  String get iOntkoppelenMislukt =>
      "Lo scollegamento non è riuscito. Riprova.";
  @override
  String get iOostEnWest =>
      "Est e ovest";
  @override
  String iRichtingGeschat(String richting) =>
      "Finché non lo sai, l’app calcola con il lato più soleggiato: $richting.";
  @override
  String get iKwpWeetIk =>
      "Conosco la potenza totale (kWp)";
  @override
  String get iKwpVeld =>
      "Potenza totale";
  @override
  String get iKwpUitleg =>
      "È nel preventivo o nell’app dell’inverter. L’app calcola il numero di pannelli.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: se serve, meglio alle $tijd";
  @override
  String get lVoorDeZon =>
      "Prima del sole, così l’asciugatrice ha il sole.";
  @override
  String get bwZonEnPrijs =>
      "Scelto in base al sole e al prezzo dell’elettricità.";
  @override
  String get sJaarBedragFout =>
      "Scrivi un importo all’anno, con la virgola o il punto.";
  @override
  String get sGetalGroterDanNul =>
      "Scrivi un numero maggiore di 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Senza sole la casa usa $avondKw\u00A0kW la sera (il tuo numero) e $nachtKw\u00A0kW la notte (scelto dall’app).${warmtepompKw == null ? '' : " La tua pompa di calore si aggiunge anche dopo il sole: circa $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Hai indicato tu che di ciò che entra torna fuori ${_art('il', pct)}. L’app calcola con questo valore.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batteria $nu all’ultima misurazione ($tijd), minimo $laag, massimo $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Misurato mentre l’app era aperta, qui o sul telefono di qualcuno della famiglia.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Avviato alle $aan · finisce verso le $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Avviato alle $aan · finito';
  @override
  String get akAllesKlaar =>
      'Tutto finito.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment è un’app indipendente di Gala Apps. I produttori citati non hanno realizzato, testato né approvato l’app e non offrono assistenza per essa. I marchi appartengono ai rispettivi proprietari e compaiono qui solo per dire quale apparecchio puoi leggere.";
  @override
  String get koppelAlleenEigen =>
      "Collega solo un apparecchio che è tuo o che puoi gestire. Se è del padrone di casa o di un altro, chiedi prima. Non aggirare mai una password o un’altra protezione.";
  @override
  String get koppelGevorderden =>
      "Per utenti esperti";
  @override
  String get koppelGevorderdenUitleg =>
      "Questi apparecchi si leggono tramite Modbus o un’altra interfaccia senza password. La attivi tu o il tuo installatore. Leggi prima l’avviso.";
  @override
  String get koppelOpenWaarschuwing =>
      "Leggi questo prima di attivare questa interfaccia. Non ha password. Finché è attiva, qualsiasi apparecchio della tua rete di casa, anche quello di un ospite o uno infetto, può leggere il tuo apparecchio e a volte anche comandarlo. Non aprire nel router nessuna porta verso questo apparecchio. Disattiva di nuovo l’interfaccia quando non usi più il collegamento: scollegare in SunMoment non lo fa. Hai dubbi? Lasciala spenta; l’app funziona anche senza collegamento.";
  @override
  String get koppelOpenUit =>
      "Disattiva di nuovo l’interfaccia sul tuo apparecchio quando non la usi più.";
  @override
  String get koppelNieuwLabel =>
      "Il collegamento è nuovo e ancora poco testato. La prova mostra subito se funziona da te.";
  @override
  String get koppelNieuwUitleg =>
      "Questo collegamento è stato fatto seguendo la documentazione del produttore, ma non è ancora confermato da un rapporto di prova su un apparecchio vero; la prova qui sotto mostra subito se funziona da te.";
  @override
  String get koppelGarantieAlgemeen =>
      "L’app legge solo misure e non invia impostazioni al tuo apparecchio. Della garanzia si occupa il produttore; in caso di dubbio, guarda le tue condizioni di garanzia.";
  @override
  String get koppelGarantieMaker =>
      "L’app legge soltanto; in caso di dubbio, guarda le tue condizioni di garanzia.";
  @override
  String get koppelGarantieBosch =>
      "L’app crea una sola volta una chiave di accesso sul tuo gateway e non invia altre impostazioni. Scollegare non toglie quella chiave dal gateway. In caso di dubbio, guarda le tue condizioni di garanzia.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL scrive che ogni uso improprio fa cessare la garanzia.";
  @override
  String get koppelGarantieAnker =>
      "Anker scrive che un uso improprio può incidere sulla garanzia o danneggiare l’apparecchio.";
  @override
  String get koppelGarantieVictron =>
      "Victron fornisce Modbus TCP così com’è, gratis e senza garanzia.";
  @override
  String get koppelGarantieFritz =>
      "AVM non dà alcuna garanzia su questa interfaccia e può cambiarla senza preavviso.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong scrive che usi questa interfaccia a tuo rischio e che SunStrong non se ne assume alcuna responsabilità.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber scrive che non garantisce stabilità, assistenza né compatibilità per integrazioni come questa.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU scrive che usi questa interfaccia a tuo rischio e che può cambiare.";
  @override
  String get vKoppelDruk =>
      "Il dispositivo risponde, ma ora non fornisce dati. Forse si sta avviando. Riprova tra un minuto.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Il server di $merk chiede all’app di aspettare. Riprova tra un quarto d’ora.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Il server di $merk dà un errore in questo momento. Non dipende da te. Riprova più tardi.";
  @override
  String get vKoppelKaartOnbekend =>
      "Il dispositivo dà una risposta che l’app non conosce. Tocca qui per provarlo di nuovo.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Questa non è l’unità principale del tuo sistema EcoFlow. Scrivi l’indirizzo IP dell’unità principale.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Il tuo FRITZ!Box risponde, ma ora non vede nessun FRITZ!Smart Energy 250. È acceso e registrato sul tuo FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Il dispositivo risponde, ma ora non ha una misura recente. Controlla nell’app del dispositivo se sta ancora misurando.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Giorni contati: $n su $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Rispetto a quanto prevede l’app, i tuoi pannelli producono circa: ${percent(pct)}. È insolitamente alto. Il numero di pannelli e la potenza per pannello sono giusti?";
  @override
  String get vWaakhondGrens =>
      "Hai indicato un limite per l’energia che puoi immettere in rete. Nei giorni di sole quel limite può frenare i tuoi pannelli. In quel caso una produzione più bassa è normale.";
  @override
  String get vCsvLeeg =>
      "Nel tuo registro non ci sono ancora cicli. Quindi non c’è ancora niente da condividere.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Mese per mese';
  @override
  String get perMaandTelefoon =>
      'Questi sono i cicli di questo telefono.';
  @override
  String perMaandEerder(String sinds) =>
      'Dei cicli più vecchi l’app non conosce più il mese. Contano però in «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'Primo ciclo: $maand';
  @override
  String get balkonOvernemen =>
      'Ho questo kit';
  @override
  String get balkonOvernemenUitleg =>
      'Così l’app pianifica i tuoi elettrodomestici con il sole di questo kit.';
  @override
  String klokVerzetOp(String datum) =>
      'Il $datum cambia l’ora. Riguarda qui quel giorno: l’orario può essere diverso.';
  @override
  String meldTijdTip(String tijd) =>
      'Di solito avvii gli elettrodomestici verso le $tijd. La notifica può arrivare poco prima.';
  @override
  String meldTijdZet(String tijd) =>
      'Imposta la notifica alle $tijd';
  @override
  String get nachtMeten =>
      'Calcolalo con il contatore';
  @override
  String get nachtMetenUitleg =>
      'Leggi il contatore quando vai a dormire e quando ti alzi, con le cifre dopo la virgola. In quelle ore non usare lavatrice o lavastoviglie e non caricare l’auto. Ci sono più valori? Sommali.';
  @override
  String get nachtStandAvond =>
      'Lettura prima di dormire';
  @override
  String get nachtStandOchtend =>
      'Lettura al risveglio';
  @override
  String get nachtUren =>
      'Ore trascorse';
  @override
  String nachtUitkomst(String watt) =>
      'La tua casa consuma allora circa $watt.';
  @override
  String get nachtKanNiet =>
      'Non può essere giusto. Ricontrolla le letture e le ore.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Per questo parte verso le $echt e non nel momento migliore, verso le $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Se imposti il timer quando sono le $tijd, parte proprio nel momento migliore.";
  @override
  String aiMorgenAan(String tijd) =>
      'Accendi domani alle $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Oggi nessun momento per: $namen.' : 'Domani nessun momento per: $namen.'} Hai scelto di non pianificare nulla tra le $van e le $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: oggi con la batteria, dalle $tijd" : "$name: domani con la batteria, dalle $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Ora $kw\u00A0kW in più, abbastanza per: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "I prezzi orari qui sono una previsione (ultimo aggiornamento: $tijd). Al momento non ce n’è una più recente, quindi i prezzi possono essere diversi.";
  @override
  String backupLogBestand(String bestand) =>
      "Mancano voci più vecchie? Allora scegli «$bestand». È di prima che il registro si danneggiasse.";
  @override
  String get logBeschadigd =>
      "Una parte del tuo registro era danneggiata e non si poteva leggere. Per questo qui possono mancare voci più vecchie. Da ora in poi l’app continua a contare come sempre.";
  @override
  String get opbrengstTitelDag =>
      "Inserisci la produzione dei tuoi pannelli";
  @override
  String get opbrengstVraagDag =>
      "Quanti kWh indica l’app del tuo inverter per questo giorno?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Quel giorno l’app prevedeva $verwacht. È una grande differenza. Il numero e il giorno sono giusti? Allora tocca ancora una volta «$knop».";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Ora l’app prevede il ${percent(pct)} in meno. Dipende dalle tue risposte a «$vraag»."
      : "Ora l’app prevede il ${percent(pct)} in più. Dipende dalle tue risposte a «$vraag».";
  @override
  String get tipLijnLijst =>
      "In una giornata calda e soleggiata, stendi il bucato fuori invece di usare l’asciugatrice.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Nelle ore misurate l’app prevedeva $kwh di sole.";
  @override
  String csvBereik(int dagen) =>
      "Il file contiene i tuoi cicli degli ultimi $dagen giorni.";
  @override
  String bespaardBekend(String bedrag) =>
      "Risparmiato nei cicli con un prezzo noto: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Ore fisse senza corrente';
  @override
  String get stroomuitvalHint =>
      'La corrente viene tolta a orari prestabiliti? Indica le ore.';
  @override
  String get stroomuitvalUitleg =>
      'Da te la corrente viene tolta a orari prestabiliti? Indica qui quelle ore. L’app non pianifica nulla in quelle ore, né nel quarto d’ora prima e dopo. Gli orari cambiano? Modificali qui, perché l’app non li recupera da sola.';
  @override
  String get stroomuitvalDagen =>
      'In quali giorni?';
  @override
  String get stroomuitvalNacht =>
      'Continua dopo mezzanotte? Allora scegli il giorno in cui comincia.';
  @override
  String get stroomuitvalGeenDag =>
      'Scegli almeno un giorno.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: la corrente manca prima dell’avvio. Il timer può perdere l’impostazione. Meglio impostarlo dopo le $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Secondo i tuoi orari, la corrente manca nelle ore di sole ($uren). Per questo l’app allora non pianifica nulla.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Oggi nessun momento per: $namen. L’app non pianifica nulla nelle tue ore senza corrente ($uren).'
          : 'Domani nessun momento per: $namen. L’app non pianifica nulla nelle tue ore senza corrente ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Senza corrente secondo i tuoi orari: $uren.';
}
