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

part 'swiss_de.dart';
part 'austrian_de.dart';

/// German plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.de, n, one: one, other: other);

final class StringsDe extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Sonne gibt es nur in den Stunden, in denen die App nichts plant ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'In den nächsten Tagen' : 'Auch danach'} wird es wohl nicht deutlich sonniger.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Warmwasser: Lass es in deinen günstigen Stunden ($hours) aufheizen.";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Warmwasser: Lass es in den günstigsten Stunden ($window) aufheizen.";
  @override
  String get boilerZonderPanelen =>
      "Warmwasser: Lass es in den günstigsten Stunden aufheizen.";
  @override
  String get boilerVoetZonderPanelen =>
      "Stell den Warmwasserspeicher nicht unter 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Der Start hat sich verschoben: Deine Benachrichtigung um $tijd Uhr entfällt.";
  @override
  String get pHerinneringMislukt =>
      "Die Erinnerung konnte nicht eingerichtet werden. Versuch es bitte noch einmal.";
  @override
  String get pHeroAllesGeregeld =>
      "Für heute ist alles erledigt.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Erinnere mich morgen um $tijd Uhr";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Du bekommst morgen um $tijd Uhr eine Benachrichtigung.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: zu weit im Voraus für den Timer – morgen ab $tijd Uhr einstellen.';
  @override
  String get fSpecialAlVoorbij =>
      "Diese Endzeit ist heute schon vorbei. Wähle eine spätere Uhrzeit.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Mit $scheme ist eingespeister Strom ungefähr so viel wert wie selbst verbrauchter. Der Zeitpunkt zählt dann vor allem für die Sonne, nicht für dein Geld. Die Sonnenzeiten bleiben.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Mit $scheme bekommst du für eingespeisten Strom eine feste Vergütung, die höher ist als der Strompreis. Selbst verbrauchen bringt dann kein Geld, bis die Regelung endet.";
  @override
  String get terugleverenLevertNiets =>
      "Hier bekommst du nichts für Strom, den du einspeist. Jede kWh, die du selbst verbrauchst, spart den vollen Strompreis.";
  @override
  String get terugleverenMinder =>
      "Hier bekommst du für eingespeisten Strom weniger, als Strom aus dem Netz kostet. Selbst verbrauchen lohnt sich also.";
  @override
  String get terugkoopEigen =>
      "Hier steht die Vergütung für eingespeisten Strom in deinem eigenen Vertrag mit deinem Anbieter. Trag sie bei deinen Preisen ein ($instellingen → $stroomEnPrijs), dann zeigt die App, was Eigenverbrauch bringt.";
  @override
  String get regelPiekNetbedrijf =>
      "Ein Teil deines Netzentgelts hängt davon ab, wie viel Strom du gleichzeitig nutzt. Wie das gemessen wird, entscheidet dein Netzbetreiber. Viele große Geräte zugleich machen es meist teurer.";
  @override
  String get regelPiekBlokken =>
      "Ein Teil deines Netzentgelts hängt von deiner vereinbarten Leistung je Zeitblock ab. Sie ist der Durchschnitt deiner fünf höchsten Viertelstunden je Zeitblock, gemessen von Oktober bis September. Liegst du darüber, zahlst du für die Mehrleistung extra. Viele große Geräte zugleich machen es teurer. Du kannst deinen Netzbetreiber bitten, die vereinbarte Leistung zu ändern.";
  @override
  String get piekNotitieAlgemeen =>
      "Nacheinander, nicht gleichzeitig: So bleibt dein höchster Verbrauch niedrig, und damit ein Teil deines Netzentgelts.";
  const StringsDe();

  @override
  String get zonnig => 'Sonniger Tag';
  @override
  String get wisselend => 'Teils sonnig';
  @override
  String get weinigZon => 'Wenig Sonne';

  @override
  String get vandaag => 'Heute';
  @override
  String get morgen => 'Morgen';
  @override
  String get besteMoment => 'Sonne auf deinen Modulen';

  @override
  String get deelKnop => 'Mit dem Haushalt teilen';
  @override
  String get deelOnderwerp => 'Sonnenplan von SunMoment';
  @override
  String get deelVoet =>
      'Schätzung auf Basis der Wettervorhersage, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Heute' : 'Morgen'} ${sunny ? 'sonnig' : 'teils sonnig'}, '
      'beste Zeit $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: jetzt einschalten, fertig gegen $klaar.'
      : '$naam: Start $start, fertig gegen $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Heute' : 'Morgen'} keine gute Zeit für große Geräte.';
  @override
  String get geenVerwachting =>
      'Für diesen Tag gibt es noch keine Vorhersage. Schau später noch einmal.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas => 'Muss es sein? Dann vor allem mit Netzstrom. Am besten das Eco-Programm wählen: Es braucht weniger Strom.';

  @override
  String weekdagKort(int weekday) =>
      const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'Montag',
        'Dienstag',
        'Mittwoch',
        'Donnerstag',
        'Freitag',
        'Samstag',
        'Sonntag',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Nächste Tage';
  @override
  String get besteLabel => 'Tipp';
  @override
  String get weekOnzeker => 'Je weiter weg, desto unsicherer.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Warte mit der Wäsche bis ${isTomorrow ? 'morgen' : weekdagLang(weekday)}. '
      'Dann gibt es mehr Sonne, etwa $venster '
      '(${onzeker ? 'noch unsicher' : 'Schätzung'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'In den nächsten Tagen' : 'Auch danach'} wird es wohl nicht '
      'deutlich sonniger. Muss die Wäsche trotzdem sein? Dann ist '
      '${isToday ? 'heute' : 'morgen'} etwa $venster die beste Zeit '
      '(teils eigener Sonnenstrom).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Wäsche lieber am ${weekdagLang(weekday)}${onzeker ? ' (noch unsicher)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Beste Zeit: $venster';
  @override
  String get kanaalWeek => 'Bester Waschtag (Winter)';
  @override
  String get kanaalWeekUitleg =>
      'Sonntagabends der beste Waschtag der Woche, im Winterhalbjahr';
  @override
  String weekTitel(int weekday) =>
      'Bester Waschtag: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Die meiste Sonne etwa $venster. Noch unsicher: Schau dann morgens in die App.';
  @override
  String get weerdata =>
      'Datenbasis: Deutscher Wetterdienst (DWD), ICON-Weltmodell, Lizenz CC BY 4.0, von SunMoment in eigene Wetterdateien umgewandelt (Bunny.net). Auf Android manchmal als Reserve über Bright Sky. Für einen Teil der Orte auch DMI (HARMONIE DINI) und ECMWF (IFS open data), Lizenz CC BY 4.0, und in den USA NOAA (HRRR). Von SunMoment in Solarstrom umgerechnet. Typisches Sonnenjahr je Ort: PVGIS, © Europäische Union.';
  @override
  String get opnieuw => 'Erneut versuchen';
  @override
  String get brandveilig =>
      'Zur Sicherheit: Lass Geräte lieber nicht laufen, während du schläfst oder nicht zu Hause bist. Nutze den Timer nur, wenn das für dein Gerät sicher ist. Sorge für einen funktionierenden Rauchmelder.';
  @override
  String get teZonnig => 'Zu sonnig vorhergesagt';
  @override
  String get klopte => 'Hat gestimmt';
  @override
  String get teSomber => 'Zu trüb vorhergesagt';
  @override
  String get bedanktKalibratie => 'Danke. Die Vorhersage passt sich an.';
  @override
  String get batterijNotitie =>
      'Mit einem Heimspeicher bringt das Timing weniger: Dein Speicher fängt den Überschuss schon auf.';
  @override
  String get stekkerbatterijNotitie =>
      'Mit einem Steckerspeicher lohnt sich das Timing weiterhin: Beim Aufheizen brauchen Waschmaschine und Geschirrspüler viel mehr, als der Speicher liefert.';
  @override
  String get capaciteitNotitie =>
      'Nacheinander statt gleichzeitig: So bleibt deine Spitze für den Kapazitätstarif (Flandern) niedrig.';
  @override
  String get piekNotitie =>
      'Nacheinander, nicht gleichzeitig: So bleibt deine höchste Spitze im Monat niedrig.';
  @override
  String verouderdeData(String tijd) =>
      'Keine Verbindung – das ist die Vorhersage von $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Noch keine neue Vorhersage – das ist die Vorhersage von $tijd.';
  @override
  String get taalEnWeergave => 'Sprache und Darstellung';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Eine Richtung kann höchstens $max\u00A0Module haben. Nimm erst Module von den Dachflächen weg.';
  @override
  String get taalMeertalig => 'Sprache / Language';
  @override
  String get waarPanelen => 'Wo sind deine Module?';
  @override
  String get panelenOpDak => 'Auf dem Dach';
  @override
  String get panelenDakStekker => 'Dach + Balkonkraftwerk';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof auf dem Dach + $plug am Balkon, $richting';
  @override
  String get dakEnkel => 'Dach';
  @override
  String get stekkerDeel => 'Balkonkraftwerk';
  @override
  String deel(int n) => 'Teil $n';
  @override
  String get geenAutoBoiler => 'Kein Auto, kein Warmwasserspeicher';
  @override
  String get omvormerVraag => 'Leistung deines Wechselrichters';
  @override
  String get omvormerUitleg => 'Wie viel Watt darf dein Set liefern? Das '
      'steht auf dem Wechselrichter oder in der Anleitung.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n Modul', other: '$n Module');
  @override
  String get timerBereikHint =>
      'Schau, wie hoch die Zahl gehen kann, z. B. 24 Std.';
  @override
  String get checkGeplandUit =>
      'Kein Morgenhinweis geplant: Er ist aus. Schalte ihn ein unter '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Kein Morgenhinweis geplant: Dein Handy ist in einer anderen '
      'Zeitzone als deine Module.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Zuletzt von selbst aktualisiert: $tijd. Das ist zu '
      'lange her: Android hält die App zurück.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: Timer gestellt';
  @override
  String get alleenStekker => 'Nur Balkonkraftwerk';
  @override
  String get stekkerStand => 'Wie hängen sie?';
  @override
  String get dakRechtop => 'Senkrecht (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Später: $naam um $tijd';
  @override
  String get heroAllesAan => 'Alles gestartet. Der Rest läuft von allein.';
  @override
  String get statusStraks => 'Später';
  @override
  String get statusVoorbij => 'Vorbei';
  @override
  String boilerKlok(String from, String to) =>
      'Warmwasser: Stell die Zeitschaltuhr auf $from⁠–⁠$to. Diese Zeit passt für die nächsten Wochen.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Warmwasser: Stell deine Zeitschaltuhr jetzt auf $from⁠–⁠$to.'
      '${clockChanged ? ' Die Uhr wurde um eine Stunde umgestellt.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Eingestellt';
  @override
  String get boilerKlokSeizoen =>
      'Warmwasser: In diesen Wochen gibt es zu wenig Sonne. Lass es nachts aufheizen.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Heute genug Sonne.' : 'Morgen genug Sonne.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Heute' : 'Morgen'} teils Sonne für den Warmwasserspeicher: Der Rest kommt aus dem Netz.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Heute' : 'Morgen'} bleibt wenig Sonne für den Warmwasserspeicher: Er heizt mit Strom aus dem Netz.';
  @override
  String stapVan(int n, int total) => 'Schritt $n von $total';
  @override
  String besparingKop(String amount) => 'Etwa $amount pro Jahr';
  @override
  String get besparingModelKort =>
      'Ab 2027, wenn Waschmaschine, Geschirrspüler und Trockner mit eigenem '
      'Solarstrom laufen (durchschnittlicher Haushalt).';
  @override
  String get besparingModelExtra =>
      'Mit Boiler oder E-Auto können es 40⁠–⁠370 € pro Jahr '
      'sein.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Waschmaschine, Geschirrspüler und Trockner können zusammen etwa '
      '$kwh kWh pro Jahr in die sonnigen Stunden verschieben. '
      'Selbst genutzt ist eine kWh etwa $gap mehr wert als eingespeist.';
  @override
  String get besparingAlgemeenExtra =>
      'Mit Boiler oder E-Auto kann es deutlich mehr sein.';
  @override
  String get wattPerPaneelKort =>
      'Watt pro Modul (steht im Angebot, z. B. 430)';
  @override
  String get codeGekopieerd => 'Code kopiert.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Das Widget gehört zur Vollversion.";
  @override
  String get beurtenVolledig =>
      "Das Mitzählen gehört zur Vollversion.";
  @override
  String get autoBoilerVolledig =>
      "Auto und Warmwasser gehören zur Vollversion.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Ende des Testzeitraums: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Danach kommen keine Benachrichtigungen mehr.";
  @override
  String get meldingenVolledig => 'Benachrichtigungen gehören zur Vollversion.';
  @override
  String panelenNaar(bool north) => north
      ? 'Die Module zeigen jetzt nach Norden, wie hier üblich.'
      : 'Die Module zeigen jetzt nach Süden, wie hier üblich.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Der Abendhinweis ist jetzt an ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'gestern, $tijd Uhr';

  @override
  String get wasmachine => 'Waschmaschine';
  @override
  String get vaatwasser => 'Geschirrspüler';
  @override
  String get wasdroger => 'Wäschetrockner';

  @override
  String eindtijd(String tijd) => 'Endzeit auf $tijd stellen';
  @override
  String startOm(String tijd) => 'Um $tijd starten';
  @override
  String get momentVoorbij =>
      'Zu spät für einen ganzen Durchgang mit Sonne.';
  @override
  String get zetNuAan => 'Jetzt einschalten';
  @override
  String get geenApparaten =>
      'Wähle unter $instellingen → $grpApparaten, welche Geräte geplant werden sollen.';
  @override
  String get drogerNaThuiskomst =>
      'Den Trockner planen wir nur, wenn jemand zu Hause ist – laut deinen Einstellungen ist während des sonnigsten Teils des Tages niemand zu Hause.';
  @override
  String get alleenAlsThuis =>
      'Diese Geräte planen wir nur, wenn jemand zu Hause ist – laut deinen Einstellungen ist während des sonnigsten Teils des Tages niemand zu Hause.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Noch zu weit im Voraus für deinen Timer. Stell ihn morgen ab $tijd Uhr ein.'
      : 'Noch zu weit im Voraus für deinen Timer. Stell ihn ab $tijd Uhr ein.';
  @override
  String get timerMorgenochtend =>
      'Noch zu weit im Voraus für deinen Timer. Stell ihn morgen früh ein.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0Stunde', other: '$h\u00A0Stunden');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'eine halbe Stunde';
    return '$h,5\u00A0Stunden';
  }

  @override
  String urenKort(int h) => '$h\u00A0Std.';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Der beste Moment für deine Geräte';
  @override
  String get welkomUitleg =>
      "Morgens sagt dir die App, auf wie viele Stunden du den Timer stellst. Mit Modulen läuft dein Gerät an sonnigen Tagen mit eigener Sonne: Strom von deinen eigenen Modulen. Hast du günstige Stunden, zeigt die App auch diese.";
  @override
  String get welkomAutoBoiler => "Die App hilft auch bei deinem Elektroauto und deinem Warmwasser.";
  @override
  String get besparingModel =>
      'Ein durchschnittlicher Haushalt mit Solaranlage spart ab 2027 '
      'geschätzt 10\u2060–\u206070\u00A0€ pro Jahr, wenn Waschmaschine, '
      'Geschirrspüler und Trockner mit eigenem Solarstrom laufen. Mit '
      'Boiler oder E-Auto können es 40\u2060–\u2060370\u00A0€ pro Jahr sein.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Waschmaschine, Geschirrspüler und Trockner können zusammen etwa '
      '50\u2060–\u2060220\u00A0kWh pro Jahr in die sonnigen Stunden verschieben. '
      'Selbst genutzt ist eine kWh etwa $gap mehr wert als eingespeist. Das '
      'sind ungefähr $perYear pro Jahr. Mit Boiler oder E-Auto kann es '
      'deutlich mehr sein.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount\u00A0€',
    Currency.chf => 'CHF\u00A0$amount',
    Currency.gbp => '$amount\u00A0£',
    Currency.dkk => '$amount\u00A0kr.',
  };
  @override
  String get besparingZonderBedrag =>
      'Waschmaschine, Geschirrspüler und Trockner können zusammen etwa '
      '50\u2060–\u2060220\u00A0kWh pro Jahr in die sonnigen Stunden verschieben. '
      'Was das bringt, hängt vom Unterschied zwischen deinem Strompreis und '
      'deiner Einspeisevergütung ab.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Mit $scheme wird dein eingespeister Strom mit deinem Bezug verrechnet. '
      'Verbrauch in den Sonnenstunden spart dann wenig auf der Rechnung, bis '
      'diese Regelung endet.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Hast du noch die alte Regelung ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Sie ist für neue Anlagen geschlossen. Schalte dies ein, wenn deine Anlage noch darunter fällt: Dann rechnet die App damit.';
  @override
  String get oudeRegelingAlleenGeld =>
      'An: Die App gibt keinen Geldtipp mehr, denn mit dieser Regelung ändert die Tageszeit wenig an deiner Rechnung. Die Sonnenstunden bleiben.';
  @override
  String get land => 'Land';
  @override
  String get plaats => 'Ort';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Niederlande',
    Country.be => 'Belgien',
    Country.de => 'Deutschland',
    Country.at => 'Österreich',
    Country.ch => 'Schweiz',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxemburg',
    Country.gb => 'Vereinigtes Königreich',
    Country.fr => 'Frankreich',
    Country.dk => 'Dänemark',
    Country.world => 'Anderes Land',
  };

  @override
  String get stap1Titel => 'Wo sind deine Solarmodule?';
  @override
  String get stap1Uitleg =>
      "Für das Wetter und die Strompreise an deinem Ort. Keine Adresse, kein GPS: Ein Ort in der Nähe reicht.";
  @override
  String get weerdataKort =>
      'Wetter: DWD (CC BY 4.0), von SunMoment in Solarstrom umgerechnet.';
  @override
  String get opbrengstLink =>
      'Stimmt die Schätzung? Trag den Ertrag von gestern ein';
  @override
  String get ritmeVraag => 'Wie oft möchtest du einen Hinweis?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2×')} pro Woche',
        NudgeRhythm.some => '${approxStart('3×')} pro Woche',
        NudgeRhythm.every => 'Jeden sonnigen Tag',
      };
  @override
  String get ritmeUitleg =>
      'Die App wählt die sonnigsten der kommenden Tage. Ein Hinweis gilt für alle deine Geräte.';
  @override
  String get meldingSub => 'An den sonnigsten Tagen.';
  @override
  String startRond(String tijd) => 'Start gegen $tijd';
  @override
  String get thuiskomVraag => 'Wann kommt meist jemand nach Hause?';
  @override
  String get thuiskomWisselt => 'Wechselt';
  @override
  String get thuiskomAnderUur => 'Andere Uhrzeit…';
  @override
  String get thuiskomUitleg =>
      'Dann läuft die Wäsche noch in der Sonne und ist fertig, wenn du heimkommst. Der Trockner läuft erst, wenn jemand da ist.';
  @override
  String proefNog(int days) =>
      _plural(days, one: 'Testzeitraum: noch $days Tag', other: 'Testzeitraum: noch $days Tage');
  @override
  String proefEindigtOm(String tijd) =>
      "Testzeitraum: endet heute um $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Testzeitraum: endet morgen um $tijd";
  @override
  String get proefVoorbijTitel =>
      'Dein Testzeitraum ist vorbei';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Kaufen' : 'Kaufen für $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Schon gekauft? Kauf wiederherstellen.";
  @override
  String get gekocht =>
      'Gekauft. Danke für deine Unterstützung.';
  @override
  String get koopMislukt =>
      'Der Kauf hat nicht geklappt. Versuch es später noch einmal.';
  @override
  String get koopWacht =>
      'Deine Zahlung wird noch bearbeitet. Das kann etwas dauern.';
  @override
  String get winkelWeg =>
      'Der Play Store ist gerade nicht erreichbar. Öffne den Play Store, prüfe, ob du angemeldet bist, und versuch es dann noch einmal.';
  @override
  String get geenAankoop =>
      "Kein Kauf mit diesem Google-Konto gefunden. Mit einem anderen Konto gekauft? Wechsle im Play Store zu dem Konto, mit dem du gekauft hast, und tippe noch einmal.";
  @override
  String get huisTitel =>
      'Haushalt';
  @override
  String get huisUitleg =>
      'Verbinde die Handys in deinem Haushalt. Dann zählt die Wochenkarte die Durchgänge von allen mit eigener Sonne, und du siehst, was jemand schon gestartet hat. Alles ist verschlüsselt; wir können es nicht lesen.';
  @override
  String get huisStart =>
      'Meinen Code zeigen';
  @override
  String get huisCodeUitleg =>
      'Schick diesen Code an das andere Handy und gib ihn dort unter „$instellingen“ → „$grpApp“ → „$huisTitel“ → „$huisHebCode“ ein. Teile ihn mit niemandem sonst: Wer den Code hat, sieht deinen Ort und deine Einstellungen und kann ändern, was ihr teilt.';
  @override
  String get huisCodeDelen =>
      'Code teilen';
  @override
  String get huisHebCode =>
      'Ich habe einen Code';
  @override
  String get huisCodeVeld =>
      'Code aus deinem Haushalt';
  @override
  String get huisCodeFout =>
      'Dieser Code stimmt nicht. Tippe auf „$huisScan“ und richte die Kamera auf den QR-Code auf dem anderen Handy. Oder kopiere den ganzen Code und tippe auf „$huisPlakken“.';
  @override
  String get huisCodeEigen =>
      'Das ist der Code dieses Handys. Gib den Code vom anderen Handy ein.';
  @override
  String get huisKoppelenMislukt =>
      'Das Verbinden hat nicht geklappt. Prüfe die Internetverbindung und versuche es noch einmal.';
  @override
  String get huisGeenCodeOpKlembord =>
      'In der Zwischenablage ist kein Haushaltscode. Kopiere den ganzen Code und füge ihn erneut ein.';
  @override
  String get huisBezigBijwerken =>
      'Wird aktualisiert…';
  @override
  String get huisPlakken =>
      'Einfügen';
  @override
  String get huisKoppelen =>
      'Verbinden';
  @override
  String get huisWelGekoppeld =>
      'Verbunden.';
  @override
  String get huisOntkoppelen =>
      'Trennen';
  @override
  String get huisOntkoppelenVraag =>
      'Trennen? Die anderen Handys sehen deine Durchgänge dann nicht mehr. Was schon da ist, bleibt.';
  @override
  String get huisNietGekoppeld =>
      'Nicht verbunden';
  @override
  String get huisBerichtOnderwerp =>
      'SunMoment: Verbindungscode';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Noch nicht verbunden. Teile den Code mit dem anderen Handy.'
      : 'Verbunden mit $others ${_plural(others, one: 'anderen Handy', other: 'anderen Handys')}';
  @override
  String huisLaatst(String when) => 'Zuletzt aktualisiert: $when';
  @override
  String huisBericht(String code) =>
      'Verbinde dein SunMoment mit meinem: $instellingen, dann $grpApp, dann $huisTitel, dann $huisHebCode. Teile diesen Code mit niemandem sonst.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Diese Woche zusammen $runs× mit eigener Sonne';
  @override
  String get widgetProefVoorbij =>
      'Testzeitraum vorbei · SunMoment öffnen';
  @override
  String get volledigTitel =>
      'SunMoment Vollversion';
  @override
  String get eenmalig =>
      'Einmal zahlen, kein Abo.';
  @override
  String get geenPlaatsGevonden => 'Kein Ort gefunden. Versuch einen größeren Ort in der Nähe.';
  @override
  String get schattingBewolking =>
      'Hier misst unsere Wetterquelle kein Sonnenlicht. Wir schätzen die Sonne aus der Bewölkung. Das ist ungenauer.';
  @override
  String get aantalPanelen => 'Anzahl Module';
  @override
  String get richting => 'In welche Richtung zeigen die Module?';
  @override
  List<String> get compass => const [
    'N',
    'NO',
    'O',
    'SO',
    'S',
    'SW',
    'W',
    'NW',
  ];
  @override
  List<String> get compassLong => const [
    'Nord',
    'Nordost',
    'Ost',
    'Südost',
    'Süd',
    'Südwest',
    'West',
    'Nordwest',
  ];
  @override
  String get tweedeKant => 'In welche Richtung zeigt die zweite Seite?';
  @override
  String get meerDakvlakken =>
      'Module in mehr als eine Richtung';
  @override
  String get meerDakvlakkenUitleg =>
      'Zum Beispiel Ost und West oder ein Flach- und ein Schrägdach.';
  @override
  String dakvlak(int n) => 'Dachfläche $n';
  @override
  String get dakvlakToevoegen => 'Teil hinzufügen';
  @override
  String get dakvlakWeghalen => 'Teil entfernen';
  @override
  String get weergave => 'Darstellung';
  @override
  String get themaSysteem => 'Wie dein Handy';
  @override
  String get themaLicht => 'Hell';
  @override
  String get themaDonker => 'Dunkel';
  @override
  String get verdelingVraag => 'Wie viele Module liegen auf jeder Seite?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1\u00A0${_plural(n1, one: 'Modul', other: 'Module')} · '
      '$kant2: $n2\u00A0${_plural(n2, one: 'Modul', other: 'Module')}';
  @override
  String get soortDak => 'Dachart';
  @override
  String get dakSchuin => 'Schräg (${approx('35°')})';
  @override
  String get dakPlat => 'Flach (${approx('12°')})';
  @override
  String get dakSteil => 'Steil (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Wie viele kWh haben deine Module letztes Jahr erzeugt? Das steht in der App deines Wechselrichters. Trägst du die Zahl ein, rechnet die App genauer mit deinen Modulen.';
  @override
  String get jaarOpbrengstKort => 'Ertrag letztes Jahr (optional)';
  @override
  String get jaarOpbrengstFout => 'Gib bitte eine ganze Zahl ein, zum Beispiel 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Diese Zahl ist für diese Module ungewöhnlich. Prüf die Anzahl der Nullen.';
  @override
  String get batterijVraag =>
      'Hast du einen Speicher für deinen Solarstrom?';
  @override
  String get batterijNee => 'Nein';
  @override
  String get batterijThuis => 'Heimspeicher';
  @override
  String get batterijStekker => 'Steckerspeicher';
  @override
  String get batterijStekkerUitleg =>
      'Hast du beides? Dann wähle beides.';
  @override
  String get stap3Titel => 'Welche Geräte sollen mit Sonnenstrom laufen?';
  @override
  String get timerVraag => 'Welchen Timer hat deine Waschmaschine?';
  @override
  String get timerVraagVaatwasser => 'Welchen Timer hat dein Geschirrspüler?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Geschirrspüler hat denselben Timer wie die Waschmaschine';
  @override
  String get timerVraagDroger => 'Welchen Timer hat dein Trockner?';
  @override
  String get zelfdeTimerDroger => 'Trockner hat denselben Timer wie die Waschmaschine';
  @override
  String get eigenApparaatToevoegen =>
      'Eigenes Gerät hinzufügen';
  @override
  String get eigenApparaatAanpassen =>
      'Eigenes Gerät';
  @override
  String get eigenVoorbeelden =>
      'Schnell wählen:';
  @override
  String get eigenNaam =>
      'Name';
  @override
  String get eigenNaamHint =>
      'Z. B. Brotbackautomat';
  @override
  String get eigenVermogen =>
      'Wie viel Watt? Steht auf dem Typenschild.';
  @override
  String get eigenDuur =>
      'Wie lange läuft es?';
  @override
  String get eigenPiekDuur => 'Wie lange dauert der stromintensive Teil?';
  @override
  String get eigenPiekVraag =>
      'Wann braucht es den meisten Strom?';
  @override
  String get eigenPiekGelijk =>
      'Die ganze Zeit ungefähr gleich viel';
  @override
  String get eigenPiekBegin =>
      'Vor allem am Anfang (Aufheizen)';
  @override
  String get eigenTimerVraag =>
      'Welchen Timer hat es?';
  @override
  String get eigenWegVraag =>
      'Darf es laufen, wenn niemand zu Hause ist?';
  @override
  String get eigenNietVoor =>
      'Nicht für Heizlüfter, Kochfeld, Fritteuse oder Bügeleisen: Die sollten nie ohne Aufsicht laufen.';
  @override
  String get weghalen =>
      'Entfernen';
  @override
  String get wijzigingenBewaren => 'Änderungen speichern?';
  @override
  String get weggooien => 'Verwerfen';
  @override
  String get voorbeeldEbike =>
      'E-Bike-Akku';
  @override
  String get voorbeeldOntvochtiger =>
      'Luftentfeuchter';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w}\u00A0W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0Stunde', other: '$h\u00A0Stunden');
    final ms = _plural(m, one: '$m\u00A0Minute', other: '$m\u00A0Minuten');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs und $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m\u00A0Min.';
    return m == 0 ? '$h\u00A0Std.' : '$h\u00A0Std. $m\u00A0Min.';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Fertig in … Std.';
  @override
  String get timerStartOver => 'Start in … Std.';
  @override
  String get timerEindtijd => clockTexts('Endzeit (z. B. fertig um 14:00)');
  @override
  String get timerGeen => 'Kein Timer';
  @override
  String get timerBereik => 'Wie weit im Voraus lässt sich dein Timer höchstens stellen?';
  @override
  String get thuisVraag =>
      'Ist tagsüber meistens jemand zu Hause, der Geräte einschalten kann?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ja: Die App wählt für jedes Gerät die sonnigste Zeit des Tages. Du '
          'schaltest es selbst ein oder nutzt den Timer. Auch der Trockner kann '
          'dann tagsüber laufen.'
      : 'Nein: Waschmaschine und Geschirrspüler bekommen eine Timer-Einstellung, '
          'damit sie in der Sonne laufen, während du weg bist. Der Trockner '
          'wartet, bis du zu Hause bist: Es ist sicherer, dabei zu sein, wenn '
          'er läuft. Mit dem Abendhinweis weißt du schon am Vorabend, wie du den '
          'Timer stellst.';
  @override
  String get infoStekkerTitel => 'Was ist ein Balkonkraftwerk?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Ein Balkonkraftwerk (Steckersolar) besteht aus ein paar Modulen, die du selbst '
      'in die Steckdose steckst. ${general ? 'Wie viel Watt erlaubt ist, ist je nach Land verschieden.' : 'Der Wechselrichter darf höchstens $watts Watt liefern.'}\n\n'
      'Wähle bei „$omvormerVraag“, wie viel Watt dein Set liefern darf. Hast '
      'du auch Module auf dem Dach? Dann gilt das nur für das '
      'Balkonkraftwerk, nicht für dein Dach.';
  @override
  String get infoBatterijTitel => 'Heimspeicher oder Steckerspeicher?';
  @override
  String get infoBatterij =>
      'Heimspeicher: ein großer Akku (oft 5 bis 15 kWh), den ein '
      'Installateur fest anschließt. Er speichert tagsüber viel Solarstrom.\n\n'
      'Steckerspeicher: ein kleinerer Akku (oft 1 bis 3 kWh), den du selbst '
      'in die Steckdose steckst. Er gibt meist höchstens 800 Watt ab. Wie viel Watt erlaubt ist, ist je nach Land verschieden.\n\n'
      'Du kannst beides haben. Dann wähle beides.\n\n'
      'Was heißt das für die App? Mit einem Heimspeicher bringt das Timing '
      'weniger: Der Speicher fängt den Überschuss schon auf. Mit nur einem '
      'Steckerspeicher lohnt sich das Timing weiterhin: Eine Waschmaschine '
      'braucht beim Aufheizen etwa 2.000 Watt, viel mehr als der Speicher '
      'liefert.\n\n'
      'Stromausfall? Ein Speicher versorgt dein Haus nur, wenn er mit einem Notstromanschluss eingebaut wurde. Frag deinen Installateur.';
  @override
  String get infoThuisTitel => 'Warum diese Frage?';
  @override
  String get infoThuis =>
      'Deine Antwort ändert den Plan so:\n\n'
      '• Ja: Die App wählt für jedes Gerät die sonnigste Zeit. Du schaltest '
      'es selbst ein oder nutzt den Timer.\n\n'
      '• Nein: Waschmaschine und Geschirrspüler bekommen eine Timer-Einstellung, '
      'damit sie in der Sonne laufen, während du weg bist. Den Trockner plant '
      'die App erst, wenn du zu Hause bist: Es ist sicherer, dabei zu sein. '
      'Mit dem Abendhinweis weißt du schon am Vorabend, wie du den Timer '
      'stellst.\n\n'
      '• Tagsüber verbrauchen auch dein Kühlschrank, der Router und andere Geräte Solarstrom. '
      'Dann bleibt weniger für die Waschmaschine. '
      'Ist jemand zu Hause, ist dieser Verbrauch höher: Die App rechnet mit etwa 400\u00A0Watt, sonst mit 250\u00A0Watt. '
      'Darum plant die App dann etwas vorsichtiger.';
  @override
  String get auto2Vraag => "Lädst du zu Hause auch ein zweites Elektroauto?";
  @override
  String get auto2ThuisVraag => "Wann steht das zweite Auto tagsüber zu Hause?";
  @override
  String get auto2Uitleg =>
      "Das zweite Auto bekommt die Sonne, die übrig bleibt, während das erste lädt. Die günstigen Stunden und die Benachrichtigung bleiben beim ersten Auto.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Zweites Auto: Stell den Ladestrom auf $amps\u00A0A, von $from bis $to. Etwa $kwh\u00A0kWh vom Dach.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Zweites Auto: Steht es doch zu Hause? Dann von $from bis $to mit $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Zweites Auto: Heute bleibt nach dem ersten Auto zu wenig Sonne übrig."
      : "Zweites Auto: Morgen bleibt nach dem ersten Auto zu wenig Sonne übrig.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: Stell deine Wallbox oder Auto-App auf $amps\u00A0A (Ladestrom), von $from bis $to. Etwa $kwh\u00A0kWh vom Dach.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Auto und Warmwasser' : (car ? 'Elektroauto' : 'Warmwasser');
  @override
  String get autoNiet =>
      "Auto: Heute bleibt zu wenig Sonne übrig. Lade, wann es dir passt.";
  @override
  String get autoVoorbij =>
      "Auto: Die Sonne ist für heute vorbei. Lade, wann es dir passt.";
  @override
  String get boilerVoet =>
      "Im Winter zu wenig warmes Wasser? Stell eine zweite Schaltzeit in der Nacht dazu. Stell den Warmwasserspeicher nicht unter 60\u00A0°C.";
  @override
  String get autoVraag =>
      "Lädst du zu Hause ein E-Auto?";
  @override
  String get autoGeen =>
      "Nein";
  @override
  String get auto1Fase =>
      "Ja, einphasig (1\u00A0Phase)";
  @override
  String get auto3Fasen =>
      "Ja, dreiphasig (3\u00A0Phasen, Starkstrom)";
  @override
  String get ampVraag =>
      "Mit wie viel Ampere pro Phase lädt dein Auto? Nimm den kleineren Wert von Auto und Wallbox.";
  @override
  String get boilerVraag =>
      "Hast du einen Warmwasserspeicher mit Zeitschaltuhr oder eine Wärmepumpe mit Warmwasserspeicher?";
  @override
  String get boilerGeen =>
      "Nein oder weiß ich nicht";
  @override
  String get boilerElektrisch =>
      "Elektroboiler";
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solarspeicher mit Heizstab';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Wärmepumpe für Warmwasser mit eigenem Zeitprogramm";
  @override
  String get ja => 'Ja';
  @override
  String get nee => 'Nein';
  @override
  String get meldingKnop =>
      'Schick mir an sonnigen Tagen einen Hinweis';
  @override
  String get zonderMelding =>
      'Zeig meinen Plan';
  @override
  String get verder => 'Weiter';
  @override
  String get terug => 'Zurück';
  @override
  String get klaar => 'Fertig';

  @override
  String get instellingen => 'Einstellungen';
  @override
  String get meldingen => 'Benachrichtigungen';
  @override
  String get ochtendmelding => 'Morgenhinweis';
  @override
  String get tijdOchtendmelding => 'Uhrzeit des Morgenhinweises';
  @override
  String get tijdAvondmelding => 'Uhrzeit des Abendhinweises';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Wähle eine Uhrzeit ab 16:00. Er verschwindet um Mitternacht; den Plan findest du dann in der App.');
  @override
  String get avondmelding => 'Abendhinweis: Plan für morgen';
  @override
  String get privacyBronnen => 'Datenschutz und Quellen';
  @override
  String get privacyTekst =>
      'Du brauchst kein Konto. Die App schickt uns keine Daten über dich, die wir lesen können. Lesen können wir nur eine Feedback-Nachricht, die du selbst sendest.\n\nFür das Wetter fragt dein Handy selbst eine Vorhersage ab (Daten von Wetterdiensten wie dem Deutschen Wetterdienst DWD). Die Vorhersage gilt für deinen eigenen Ort, und die App verbindet sie mit deinen eigenen Solarmodulen, deinem Dach und deinen Geräten. In jedem Land fragt die App zuerst bei unseren eigenen Wetterdateien bei Bunny.net (ein europäisches Unternehmen). Damit dein Ort privat bleibt, lädt dein Handy dort das Wetter für ein großes Gebiet. Daraus wählt dein Handy selbst die Vorhersage für deinen eigenen Ort, ein Feld von etwa 10 km. So bekommt niemand deinen genauen Ort, und die Vorhersage ist trotzdem örtlich. Klappt es mit unseren Wetterdateien nicht, fragt ein Android-Handy bei Bright Sky an. Die App schickt dann deinen Ort, gerundet auf ein Gebiet von etwa 10 km. Wie bei jeder Internetanfrage sieht der gefragte Wetterdienst deine IP-Adresse.\n\nAuf einem iPhone oder iPad fragt die App das Wetter nur bei unseren eigenen Wetterdateien bei Bunny.net ab, in jedem Land.\n\nOhne Verbindung bleiben alle deine Einstellungen auf deinem Handy. Verbindest du deinen Haushalt, gehen deine eigenen Durchgänge verschlüsselt über unser kleines Skript bei Bunny.net. Dann gehen auch die Einstellungen deines Hauses verschlüsselt mit, etwa dein Ort, dein Dach, deine Geräte und dein Vertrag. So kann jemand aus dem Haushalt sie mit einem Knopf übernehmen. Wir können das alles nicht lesen. Außerdem geht mit, welches Gerät du heute als „Schon erledigt“ markiert hast. Das zählt nie als Ersparnis.\n\nMit einem dynamischen Tarif holt dein Handy auch die Preisdatei deiner Preiszone bei Bunny.net ab. In Australien (außer Western Australia und dem Northern Territory) ist es die Datei deiner NEM-Region. Wählst du in Dänemark deinen Netzbetreiber, holt es auch dessen Tarifdatei ab. Dein Ort wird nicht mitgeschickt. Bei jeder Anfrage, auch auf Android, sieht der Dienst deine IP-Adresse, wie bei jeder Website.';
  @override
  String get privacyTekstKoppelen =>
      "Verbindest du einen Zähler, Wechselrichter oder eine Batterie, liest dein Handy sie nur aus, solange die App offen ist: meist direkt in deinem eigenen WLAN, bei einigen Marken über den Dienst des Herstellers, mit einem Schlüssel, den du dort selbst erstellst. Dieser Schlüssel geht nur an diesen Hersteller, nicht an uns. Koppelst du auch deinen Haushalt, gehen die Adresse des Geräts (ohne Schlüssel) und seine Messwerte verschlüsselt mit.";
  @override
  String get privacyVerklaring => 'Vollständige Datenschutzerklärung';
  @override
  String get ossLicenties => 'Open-Source-Lizenzen';
  @override
  String get weerdataLicentie => 'Lizenz der Wetterdaten (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Benachrichtigungen sind für SunMoment aus. Schalte sie in den App-Einstellungen ein.';

  @override
  String klaarRond(String tijd) => 'fertig gegen $tijd, wenn du heimkommst';

  @override
  String get gedaan => 'Gestartet';
  @override
  String get widgetMeerApparaten => 'Weitere Geräte';
  @override
  String mijlpaal(int n) =>
      'Meilenstein: dein $n. Mal mit eigenem Sonnenstrom.';
  @override
  String zonweek(int n) => n == 0 ? 'Diese Woche noch nicht mit eigener Sonne' : 'Diese Woche $n× mit eigener Sonne';
  @override
  String get huisVol =>
      'Dieser Haushalt ist voll: Es können höchstens 8 Handys verbunden sein. Alte Handys, die nicht getrennt wurden, zählen noch 90 Tage mit. Willst du nicht warten? Tippe auf „$huisNieuweCode“ und schick den neuen Code an die anderen.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Kannst du es dir gerade nicht leisten? Nutze SunMoment kostenlos.";
  @override
  String get gratisVragenTitel =>
      "SunMoment kostenlos nutzen";
  @override
  String get gratisVragenUitleg =>
      "Jeder verdient es, die eigene Sonne oder günstige Stunden klug zu nutzen, auch wenn das Geld gerade knapp ist. Jede kWh eigenen Solarstrom, die du selbst nutzt, musst du nicht aus dem Netz holen. Darum kannst du SunMoment auch kostenlos nutzen. Du bekommst alles auf diesem Handy, ohne Wenn und Aber.";
  @override
  String get gratisVragenUitleg2 =>
      "Hast du später wieder mehr Spielraum? Dann kannst du die App immer noch kaufen oder ein Trinkgeld geben ($instellingen → $volledigTitel). So hilfst du auch anderen, die es sich nicht leisten können.";
  @override
  String get gratisVragenJa =>
      "Kostenlos nutzen";
  @override
  String get gratisGekozen =>
      "Du nutzt SunMoment kostenlos. Schön, dass du dabei bist.";
  @override
  String get gratisGekozenKort =>
      "Du nutzt SunMoment kostenlos.";
  @override
  String get tochKopen =>
      "Doch kaufen";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kannst du SunMoment jetzt kaufen?";
  @override
  String get gratisVraagTekst =>
      "Du nutzt SunMoment schon eine Weile kostenlos. Kannst du es dir jetzt leisten? Mit einem Kauf hilfst du der App weiter und auch anderen, die nicht zahlen können. Kostenlos weitermachen ist auch in Ordnung; dann ändert sich nichts.";
  @override
  String get gratisDoorgaan =>
      "Kostenlos weiter";
  @override
  String get nietMeerVragen =>
      "Nicht mehr fragen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Wetter: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Wetter: KNMI und Deutscher Wetterdienst (DWD)";
  @override
  String get knmiBron => "Quelle: KNMI, CC BY 4.0, bearbeitet";
  @override
  String bronBewerkt(String bron) =>
      "Quelle: $bron, bearbeitet";
  @override
  String weerKortVan(String namen) => 'Wetter: $namen';
  @override
  String get dmiBron => "Quelle: DMI, CC BY 4.0, bearbeitet";
  @override
  String get ecmwfBron =>
      'Dieser Dienst beruht auf Daten und Produkten des European Centre for Medium-Range Weather Forecasts (ECMWF). Quelle: www.ecmwf.int, Lizenz CC BY 4.0, von SunMoment bearbeitet. Das ECMWF haftet nicht für Fehler oder Lücken in den Daten, für ihre Verfügbarkeit oder für Schäden durch ihre Nutzung.';
  @override
  String get noaaBron => "Quelle: NOAA (HRRR), bearbeitet";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Wähle deine Marke";
  @override
  String get koppelMerkNietInProef =>
      "Diese Marke ist nicht Teil dieses Tests. Die App liest sie nicht aus. Trenne sie hier.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment hat diese Marke aus der Ferne vorübergehend ausgeschaltet. Die App liest dieses Gerät jetzt nicht. Sobald die Marke wieder an ist, geht es von selbst weiter; du musst nichts tun.";
  @override
  String get koppelNieuwereVersie =>
      "Diese Verbindungen stammen aus einer neueren Version der App. Aktualisiere die App, um sie zu ändern.";
  @override
  String get koppelModbusWaarschuwing =>
      "Lies das, bevor du Modbus einschaltest. Modbus hat kein Passwort. Ist es an, kann jedes Gerät in deinem Heimnetz, auch das eines Gastes oder ein infiziertes Gerät, deinen Wechselrichter auslesen und bei vielen Modellen auch Einstellungen ändern. Wähle „nur Lesen“, wenn dein Gerät das hat. Öffne in deinem Router keinen Port zu diesem Gerät. Nutzt eine Wallbox oder ein Energiemanager Modbus schon, frag zuerst deinen Installateur. Schalte Modbus wieder aus, wenn du die Verbindung nicht mehr nutzt: Trennen in SunMoment tut das nicht. Unsicher? Lass es aus; die App funktioniert auch ohne Verbindung.";
  @override
  String get koppelModbusZelfAan =>
      "Ich schalte es selbst ein";
  @override
  String get koppelModbusUit =>
      "Schalte Modbus auf deinem Gerät wieder aus, wenn du es nicht mehr nutzt.";
  @override
  String get koppelTesterMededeling =>
      "Du probierst eine Testversion aus. Diese Marke wurde noch nicht an einem echten Gerät geprüft. Die App liest nur Messwerte und sendet keine Einstellungen. Musst du an deinem Gerät etwas einschalten, lies zuerst die Warnung bei diesem Schritt und schalte es nach dem Test wieder aus, wenn du es nicht behalten willst. Schalte für diesen Test nie ein Passwort aus. Geht etwas schief oder bist du unsicher? Dann hör auf und schreib uns eine Mail. Mitmachen ist kostenlos und freiwillig; aufhören kannst du jederzeit.";
  @override
  String get koppelVerslagUitleg =>
      "Mit „Testbericht senden“ schickst du Gala Apps: Marke, Modell, Firmware, Port und gerundete Messwerte. Keine IP-Adresse und keine Seriennummer. Wir sehen auch den Namen und die E-Mail-Adresse oder Nummer, mit der du ihn schickst. Wir nutzen ihn, um das Verbinden zu verbessern und festzuhalten, dass eine Marke an einem echten Gerät funktioniert. Deine Nachricht löschen wir spätestens nach 12 Monaten; den Bericht behalten wir ohne deinen Namen und deine Adresse. Senden ist freiwillig; mit dem Senden gibst du deine Einwilligung. Widerrufen oder löschen: Schreib uns eine Mail.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Wie nennt es deine Marke?";
  @override
  String get timerMerkIntro =>
      "Aus Anleitungen, die wir gelesen haben. Tippe auf deine Marke.";
  @override
  String timerMerkNaam(String naam) =>
      "In der Anleitung heißt es „$naam“.";
  @override
  String timerMerkKies(String keuze) =>
      "Wähle in der App: „$keuze“.";
  @override
  String get timerMerkStapHalf =>
      "Diese Maschine lässt sich in Halbstundenschritten einstellen.";
  @override
  String get timerMerkStapUur =>
      "Diese Maschine lässt sich in Stundenschritten einstellen.";
  @override
  String timerMerkMax(String uren) =>
      "Du kannst bis zu $uren im Voraus wählen.";
  @override
  String timerMerkMin(String uren) =>
      "Die kürzeste Zeit ist $uren.";
  @override
  String get timerMerkBron =>
      "Das stammt aus der Anleitung oder der Hilfeseite der Marke. Ein anderes Modell kann anders funktionieren. Schau dann in die Anleitung deiner Maschine.";
  @override
  String get timerHulpMerkNiet =>
      "Deine Marke ist nicht dabei? Jede Marke nennt es anders. Schau in die Anleitung deiner Maschine.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Nur wenn jemand zu Hause ist";
  @override
  String get thuisAlleenUit =>
      "Das Gerät darf mit dem Timer laufen, wenn du weg bist.";
  @override
  String get thuisAlleenAan =>
      "Dann planen wir das Gerät nur, wenn jemand zu Hause ist. An einem Tag, an dem du weg bist, wartet es, bis du heimkommst.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: kurz vor dem Weggehen einschalten. Sonne: ${approxPercent(pct)} (nach dem Heimkommen ${approxPercent(later)}). Nur, wenn das für dieses Gerät sicher ist.";
  @override
  String zodraThuis(String name) =>
      "$name: einschalten, sobald du heimkommst. Jede Stunde später gibt es weniger Sonne.";
  @override
  String get avondMaaktNietUit =>
      "Wenn du heimkommst, ist die Sonne fast weg. Dann ist es egal, wann du etwas einschaltest.";
  @override
  String get eerderWegHint =>
      "Gehst du früher aus dem Haus? Dann lass den Hinweis früher kommen.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: Heute ist tagsüber niemand zu Hause."
      : "$names: Morgen ist tagsüber niemand zu Hause.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Morgen ist jemand zu Hause, und es ist Sonne vorhergesagt."
      : "${const ['Am Montag', 'Am Dienstag', 'Am Mittwoch', 'Am Donnerstag', 'Am Freitag', 'Am Samstag', 'Am Sonntag'][weekday - 1]} ist jemand zu Hause, und es ist Sonne vorhergesagt.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Unter „$tegel“ steht, dass ${const ['montags', 'dienstags', 'mittwochs', 'donnerstags', 'freitags', 'samstags', 'sonntags'][weekday - 1]} tagsüber jemand zu Hause ist.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Bist du am Wochenende zu Hause? Trag das unter „$tegel“ ein. Dann planen wir den Wäschetrockner auch an diesen Tagen."
      : "Bist du am Wochenende zu Hause? Trag das unter „$tegel“ ein. Dann planen wir an diesen Tagen auch, was wartet, bis jemand zu Hause ist.";
  @override
  String get weekendInstellen => "Wochenende einstellen";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Dein Steckerspeicher ist gegen $tijd voll. Was du danach einschaltest, läuft mit Sonne, die sonst ins Netz gehen würde.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Von der App gewählt: Dein Steckerspeicher ${kw == null ? '' : 'lädt und entlädt bis $kw kW und '}gibt deinem Haus Strom, wenn es ihn braucht. Gibt er immer gleich viel ab? Dann ist der Moment, nachdem er voll ist, noch wichtiger.";
  @override
  String get accuStekkerGrootteVraag =>
      "Wie groß ist dein Steckerspeicher?";
  @override
  String get accuStekkerZonderGrootte =>
      "Ohne die Größe sagt die App nicht, wann er voll ist. Die Größe steht in der App oder der Anleitung deines Speichers.";
  @override
  String get accuStekkerHint =>
      "Gib die Größe ein, dann sagt die App, wann er voll ist.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Ohne deinen Steckerspeicher gerechnet. Darum steht hier kein Betrag. Trag die Größe ein unter $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Mit deinem Steckerspeicher zählt als Ersparnis: was dein Haus weniger aus dem Netz holt als mit dem Durchgang zu einem normalen Zeitpunkt (Start zwischen $van und $tot). Die App rechnet das pro halbe Stunde aus, mit deinem Speicher.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "An sonnigen Tagen zeigen deine Sonne und die günstigen Stunden meist auf dieselbe Zeit: die Mittagszeit. Dann hilft dir dieser Plan auch mit einem dynamischen Tarif.";
  @override
  String voorproefGeld(String money) =>
      "Mit deinem Tarif ist das ${approx(money)} pro Jahr wert.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Mit deinem Tarif ist das ab $year ${approx(money)} pro Jahr wert.";
  @override
  String get voorproefZonderKosten =>
      "Zahlst du Einspeisekosten? Trag sie ein, dann rechnet die App sie mit.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'An 4 von 5 Tagen hat deine Anlage höchstens ${percent(pct)} mehr oder weniger erzeugt als erwartet. Das zeigen $dagen Tage, die du eingetragen hast.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Lädst du zu Hause ein E-Auto, oder hast du einen Warmwasserspeicher? Die brauchen viel Strom. Dann nennt dir die App auch dafür die günstigsten Stunden.'
      : boiler
      ? 'Lädst du zu Hause ein E-Auto, oder hast du einen Warmwasserspeicher? Die brauchen viel Strom. Dann plant die App sie auch nach deiner Sonne.'
      : 'Lädst du zu Hause ein E-Auto? Dann sagt dir die App auch, wann Laden am günstigsten ist.';
  @override
  String get grootTijdschakelaar =>
      'Du stellst die Zeit einmal ein. Sie passt für die nächsten Wochen.';
  @override
  String kanAltijdBij(String group) =>
      'Ändern geht jederzeit unter $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: Laden möglich von $from bis $to, mit $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Dein Tag wird geladen…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Zieh den Bildschirm nach unten, um es erneut zu versuchen.";
  @override
  String get verouderdOnlineVervolg =>
      "Du musst nichts tun: Die neue Vorhersage kommt von selbst. Bis dahin ist der Plan ungenauer.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Deine Einstellungen lassen sich nicht lesen";
  @override
  String get instellingenOnleesbaarTekst =>
      "Die App kann deine Einstellungen gerade nicht lesen. Versuch es noch einmal. Klappt es nicht? Dann richte die App neu ein. Du kannst uns auch einen Bericht schicken.";
  @override
  String get opnieuwInstellen =>
      "Neu einrichten";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika ist noch nicht dabei. Dort gelten für eingespeisten Strom andere Regeln als auf dem französischen Festland.';
  @override
  String get tariefBandUitleg =>
      'Deine Ersparnis rechnet die App mit deinem Preis für die günstigen Stunden oben aus, nicht mit diesem Preis.';
  @override
  String get tariefBandLeeg =>
      'Trag oben deinen Preis für die günstigen und die teuren Stunden ein.';
  @override
  String get tariefUurUitleg =>
      'Was du im Schnitt pro kWh zahlst, mit Steuern und MwSt. Also nicht nur, was auf den Börsenpreis dazukommt.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Bis einschließlich $jaar hast du noch saldiert. Was du damals gemacht hast, zählt nur für die Einspeisekosten."
      : "Bis einschließlich $jaar hast du noch saldiert. Was du damals gemacht hast, wird nicht als Geldersparnis angerechnet.";
  @override
  String get koopPuntAuto => "Auto laden in den günstigen Stunden";
  @override
  String get koopPuntKlein => "Wann dein Solarstrom für Laden und kleine Geräte reicht";
  @override
  String get proefNietGestartKort => "Kostenloser Testzeitraum noch nicht gestartet";
  @override
  String get proefWachtGoedkeuring =>
      "Der kostenlose Testzeitraum wartet noch auf eine Freigabe. Ist das das Konto eines Kindes? Dann muss zuerst ein Elternteil auf dem eigenen Gerät zustimmen. Du zahlst dafür nichts.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Der Börsenpreis ist ${isToday ? "heute" : "morgen"} von $van bis $tot unter null. Trotzdem ist ein anderer Zeitpunkt günstiger, weil die Netzkosten in diesen Stunden höher sind.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Der Börsenpreis ist jetzt unter null, bis $tot. Trotzdem ist ein anderer Zeitpunkt günstiger, weil die Netzkosten in diesen Stunden höher sind.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "In Deutschland ist der Börsenpreis ${isToday ? "heute" : "morgen"} $uren unter null.";
  @override
  String get deMeestalNl => "In den Niederlanden ist das dann meistens auch so.";
  @override
  String get deMeestalBe => "In Belgien ist das dann meistens auch so.";
  @override
  String get deAdviesDynamisch =>
      "Mit deinem dynamischen Tarif speist du dann besser nicht ein. Schalte bei Bedarf deinen Wechselrichter in seiner App aus. Lass große Geräte in diesen Stunden laufen.";
  @override
  String get deAdviesVast =>
      "Mit einem festen Preis oder Saldierung musst du nichts tun. Nutze einfach deinen eigenen Solarstrom.";
  @override
  String deGoedkoopst(String uren) =>
      "Nach dem deutschen Preis sind die günstigsten drei Stunden $uren. Meistens sind sie bei dir auch am günstigsten.";
  @override
  String get deBron =>
      "Auf Basis des deutschen Börsenpreises, nicht deines eigenen Preises. Quelle: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Quelle: deutscher Börsenpreis, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "In Österreich kann der Börsenpreis dann auch unter null fallen.";
  @override
  String get deKanOokCh =>
      "In der Schweiz kann der Börsenpreis dann auch unter null fallen.";
  @override
  String get deKanOokCz =>
      "In Tschechien kann der Börsenpreis dann auch unter null fallen.";
  @override
  String get de51Nieuw =>
      "Neuere Anlagen bekommen in diesen Stunden möglicherweise kein Geld für eingespeisten Strom. Nutze oder speichere dann deinen eigenen Solarstrom.";
  @override
  String get de51Mogelijk =>
      "Ging deine Anlage am 25. Februar 2025 oder später in Betrieb? Dann bekommst du in diesen Stunden möglicherweise kein Geld für eingespeisten Strom. Nutze oder speichere dann deinen eigenen Solarstrom.";
  @override
  String get deNieuwVraag =>
      "Anlage am 25. Februar 2025 oder später in Betrieb genommen";
  @override
  String get deNieuwUitleg =>
      "Dann bekommst du in Stunden mit einem Börsenpreis unter null möglicherweise kein Geld für eingespeisten Strom.";
  @override
  String de60Voorstel(String watt) =>
      "Vorschlag: 60\u00A0% der Leistung, $watt. Neue Anlagen ohne Smart Meter dürfen oft nicht mehr einspeisen. Ändere es, wenn es bei dir anders ist.";
  @override
  String get deVanaf2027Vraag =>
      "Anlage am 1. Januar 2027 oder später in Betrieb genommen";
  @override
  String get deVanaf2027Uitleg =>
      "Dann darfst du oft höchstens 50\u00A0% der Leistung einspeisen statt 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Vorschlag: 50\u00A0% der Leistung, $watt. Anlagen ab 2027 dürfen oft nicht mehr einspeisen, bis ein Smart Meter mit Steuerbox eingebaut ist. Ändere es, wenn es bei dir anders ist.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Vorschlag: 50\u00A0% der Leistung, $watt. Anlagen ab 2027 mit 20\u00A0kWp oder mehr dürfen oft nicht mehr einspeisen, auch mit Smart Meter. Ändere es, wenn es bei dir anders ist.";
  @override
  String get netUrenTitel =>
      "Günstige Netzstunden (§ 14a, Modul 3)";
  @override
  String get netUrenUitleg =>
      "Hast du bei deinem Netzbetreiber ein zeitvariables Netzentgelt für Wärmepumpe, Wallbox oder Heimspeicher? Wähl deinen Netzbetreiber. Steht er nicht in der Liste, trag die günstigen Stunden aus seinem Preisblatt ein.";
  @override
  String get netUrenOpRekening =>
      'Auf deiner Stromrechnung steht er bei „Netzbetreiber“. Das kann eine andere Firma sein als dein Stromanbieter.';
  @override
  String get netUrenZoek =>
      'Nach Name oder Ort suchen';
  @override
  String get netUrenOmgeving =>
      'In deiner Umgebung';
  @override
  String get netUrenAlle =>
      'Alle Netzbetreiber';
  @override
  String netUrenVanafDag(String datum) =>
      "Ab $datum hängt dein Netzentgelt von der Uhrzeit ab. Dann plant die App in den günstigeren Stunden.";
  @override
  String get netUrenZelf =>
      'Die Stunden dieser Firma stehen nicht in der App. Trag sie aus dem Preisblatt selbst ein.';
  @override
  String get netUrenToevoegen =>
      "Stunden hinzufügen";
  @override
  String get netUrenGeen =>
      "Nicht eingetragen";
  @override
  String get deAdviesEigenApp =>
      "Schau in deine eigene Preis-App. Ist der Preis dort negativ, speist du besser nicht ein.";
  @override
  String get gbMeterOpGmt => 'Mein Zähler bleibt das ganze Jahr auf GMT';
  @override
  String get gbWintertijdUren =>
      "Manche Zähler bleiben das ganze Jahr auf Winterzeit (GMT). Dann beginnen deine günstigen Stunden im Sommer eine Stunde später auf der Uhr. Schau auf deine Rechnung oder frag deinen Anbieter.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Dein Speicher lädt langsamer, als deine Sonne liefert. Ab etwa $tijd geht schon ein Teil deiner Sonne ins Netz: ein guter Moment für deine Geräte.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Warmwasser: In diesen Wochen gibt es zu wenig Sonne. Lass deine Wärmepumpe ihrem eigenen Programm folgen.";
  @override
  String get warmtepompBoilerVoet =>
      "Hat deine Wärmepumpe ein Programm, das das Wasser ab und zu extra heiß macht (gegen Legionellen, das sind Bakterien)? Lass es eingeschaltet.";
  @override
  String get boilerBalkonDal =>
      "Warmwasser: Dein Balkonkraftwerk ist zu klein für das Warmwasser. Lass es in deinen günstigen Stunden aufheizen.";
  @override
  String get boilerBalkonEenPrijs =>
      "Warmwasser: Dein Balkonkraftwerk ist zu klein für das Warmwasser. Die Uhrzeit macht für deine Rechnung keinen Unterschied.";
  @override
  String get boilerBalkonNacht =>
      "Warmwasser: Dein Balkonkraftwerk ist zu klein für das Warmwasser. Lass es nachts aufheizen.";
  @override
  String get uurEenheid => 'Std.';
  @override
  String get ogMeldingSchatting =>
      "Das ist eine Schätzung: Die App weiß nicht, wie voll deine Batterie ist. Schau nach, wie voll sie ist, und trag es in der App ein ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Heute übrig: ${approxKwh(kwh)} für große Geräte.'
      : 'Morgen übrig: ${approxKwh(kwh)} für große Geräte.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Muss es sein? Dann achte auf die Batterie.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Morgen spielt die Uhrzeit keine Rolle';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Dein Speicher bekommt morgen kaum Sonne.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Steht „dynamisch“ in deinem Vertrag, oder zeigt die App deines Anbieters einen Preis pro Stunde oder pro Viertelstunde? Dann wähle „$contractUur“.";
  @override
  String get contractUurWel =>
      "Die App holt jeden Tag die Stundenpreise für deine Gegend und sagt dir, wann deine Geräte am günstigsten laufen.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Die Uhr deines Handys geht falsch. Stell die Uhrzeit in den Einstellungen deines Handys auf automatisch, dann stimmen die Zeiten in der App.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Dein Abendhinweis kam in den letzten Tagen ${_plural(n, one: 'einmal', other: '$n-mal')} nicht. Oft stoppt das Handy die App, um Akku zu sparen.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funktioniert, wenn Benachrichtigungen an sind ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (Geräteuhr noch nicht umgestellt? Dann $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Erklärung: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Diese Zahl gehört zu deinem früheren Wohnort und zählt hier nicht mit. Weißt du später, was deine Module hier in einem Jahr erzeugt haben? Dann trag das ein.";
  @override
  String get wegVervangVraag =>
      "Diese Reise hast du schon geplant. Möchtest du sie durch die neue ersetzen?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Dein Plan konnte gerade nicht erstellt werden. Das liegt nicht an deiner Internetverbindung. Versuch es bitte noch einmal.";
  @override
  String get autoNietMorgen =>
      "Auto: Morgen gibt es zu wenig Sonne zum Laden. Lade, wann es dir passt.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Dein Speicher: morgen Abend ${approxKwh(kwh)}${ochtend ? ', reicht bis zum Morgen' : tot == null ? '' : ', reicht bis ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: morgen Abend aus deinem Speicher, ab $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Morgen gilt den ganzen Tag dein Niedertarif. Die Uhrzeit spielt keine Rolle.';
  @override
  String get frSeizoenUren =>
      'In Frankreich können deine günstigen Stunden im Sommer und im Winter verschieden sein. Prüfe sie auf deiner Rechnung, wenn die Saison wechselt (1. April und 1. November).';
  @override
  String get landVraagPerioden =>
      'Zeigt deine Rechnung einen anderen Preis pro kWh für P1, P2 und P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'heute $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Hoch- und Niedertarif";
  @override
  String get tariefTijdvakken => "Zeitvariabler Tarif";
  @override
  String get tariefNachtLaag => "Besonders günstiger Nachttarif";
  @override
  String get tariefMiddag => "Günstige Mittagsstunden";
  @override
  String get tariefNetUren => "Netzentgelt nach Tageszeit";
  @override
  String get salderenNaam => "Saldierung";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Code einlösen';
  @override
  String get huisTeGroot =>
      'Es gibt zu viel zu teilen. Die anderen in deinem Haushalt sehen neue Durchgänge dieses Handys vorerst nicht. Versuche es später noch einmal.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Um $tijd hast du den Stand angegeben: etwa $kwh\u00A0kWh. Ab dann rechnet die App damit.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Um $tijd zeigte dein verbundener Speicher etwa $kwh\u00A0kWh. Ab dann rechnet die App damit.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Der beste Moment für deine Geräte: mit eigener Sonne oder in den günstigen Stunden."
          : zon
              ? "Der beste Moment für deine Geräte: mit eigener Sonne."
              : "Der beste Moment für deine Geräte: in den günstigen Stunden.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kann eine Wäsche ${approxKwh(kwhDag)} eigene Sonne bekommen, ${isToday ? 'heute' : 'morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'Heute' : 'Morgen'} gibt es keinen guten sonnigen Moment für deine Geräte, an jenem Tag wahrscheinlich schon.";
  @override
  String get regelNaVensterZon =>
      "Er passt nicht mehr in den sonnigsten Teil des Tages. Danach deckt die Sonne noch einen großen Teil des Durchgangs; wie viel, steht oben.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Wann einschalten?";
  @override
  String get inAgendaBestand =>
      "Als Kalenderdatei teilen";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Dieser Vergleich fällt etwas zugunsten deines eigenen Vertrags aus: Die App hat diese Durchgänge genau in dessen günstige Stunden gelegt.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Die Zeiten gelten nach der Uhr zu Hause.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Die Nutzungsbedingungen oder die Datenschutzerklärung haben sich geändert. Du findest sie unter $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Günstige Stunden teilen (z.\u00A0B. zum Ausdrucken)";
  @override
  String get koelkastTitel =>
      "Günstige Stunden für die nächsten 7 Tage";
  @override
  String get koelkastVoet =>
      "Die festen Stunden deines Stromvertrags. Über SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Die Stundenpreise für heute fehlen. Prüfe dein Internet und versuche es noch einmal.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Wähle zuerst dein Land.";
  @override
  String get adStekkerTelt =>
      "Auch ein Steckersolargerät zählt.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Für das Wetter an deinem Ort. Keine Adresse, kein GPS: Ein Ort in der Nähe reicht.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Schaltest du ein Gerät ein? Tippe dann auf „$timer“ oder „$aan“. Dann zählt es hier mit.';
  @override
  String get dagenWeerLanger =>
      'Die Tage werden schon wieder länger.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Diese Zahl gehört zu deinen früheren Modulen und zählt jetzt nicht mit. Weißt du, was deine jetzigen Module in einem Jahr erzeugt haben? Dann trag das ein.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Auch frühere Durchgänge zählen mit deinen heutigen Preisen. Ändern sich deine Preise, ändert sich dieser Betrag mit.";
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
      'Warte mit den Geräten bis ${isTomorrow ? 'morgen' : weekdagLang(weekday)}. '
      'Dann gibt es mehr Sonne, etwa $venster '
      '(${onzeker ? 'noch unsicher' : 'Schätzung'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      '${isToday ? 'In den nächsten Tagen' : 'Auch danach'} wird es wohl nicht '
      'deutlich sonniger. Muss es trotzdem sein? Dann ist '
      '${isToday ? 'heute' : 'morgen'} etwa $venster die beste Zeit '
      '(teils eigener Sonnenstrom).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Lieber bis ${weekdagLang(weekday)} warten${onzeker ? ' (noch unsicher)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Bester Tag für deine Geräte: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Speichern hat nicht geklappt. Ist dein Handy voll? Mach etwas Platz frei und versuch es noch einmal.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'von $van bis $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Danke. Die Vorhersage bleibt, wie sie ist.";
  @override
  String get terugbetaaldBewaard => "Deine Einstellungen und dein Protokoll bleiben erhalten.";
  @override
  String allesWissenBewaar(String knop) =>
      "Das lässt sich nicht rückgängig machen. Willst du deine Daten behalten? Dann tippe zuerst auf „$knop“.";
  @override
  String allesWissenHuizen(String namen) =>
      "Auch deine anderen Häuser werden gelöscht: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Dieses Handy verlässt auch deinen Haushalt. Die anderen im Haushalt behalten ihre eigenen Daten.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Möchtest du weiter Benachrichtigungen bekommen? Tippe hierauf oder öffne die App. Sonst hören die Benachrichtigungen von selbst auf.";
  @override
  String get laatsteVoorStilLente =>
      "Danach kommt höchstens noch eine, wenn die Sonne im Frühling wieder da ist.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Deine Speicher sind zu ${percent(a)} und ${percent(b)} voll.";
  @override
  String get kanaalLopend =>
      "Laufende Geräte";
  @override
  String get kanaalLopendUitleg =>
      "Wann ein Gerät fertig ist, solange es läuft";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam fertig gegen $tijd";
  @override
  String get snelWanneerKort =>
      "Wann?";
  @override
  String get snelWanneerLang =>
      "Wäsche: wann starten?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Einstellungen → Akku → App-Start → SunMoment → „Automatisch verwalten“ ausschalten und alle Schalter einschalten.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Einstellungen → Apps → SunMoment → Akkunutzung der App → „Nicht eingeschränkt“ wählen.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Einstellungen → Akku → Energiespareinstellungen → Akkuverwaltung für Apps → SunMoment → „Hintergrundaktivität zulassen“ einschalten.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Symbol von SunMoment gedrückt halten → App-Info → Akku → Akkuoptimierung → „Nicht optimiert“ wählen.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Was du tun kannst";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Vergleiche deinen Preis mit einem Angebot mit günstigen Stunden. Mit deinen eigenen Zahlen.";
  @override
  String get eenPrijsTipsUitleg =>
      "So verbrauchst du weniger Strom. Mit Quelle.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Nur ein Test: Deine Einstellungen bleiben, wie sie sind.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Die App kann diese Datei nicht lesen. Wähle eine Datei, die SunMoment erstellt hat (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Sonntag: bester Waschtag der Woche";
  @override
  String get weekKeuzeUitleg =>
      "Ein Hinweis am Sonntagabend, nur wenn ein Tag deutlich sonniger ist.";
  @override
  String get kanaalOverzicht =>
      "Übersichten";
  @override
  String get kanaalOverzichtUitleg =>
      "Sonntagabends: der beste Waschtag der Woche. Am Monatsersten: dein vergangener Monat mit eigener Sonne.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Gestern: erwartet $verwacht, tatsächlich $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Gestern erwartete die App $verwacht. Was deine Anlage wirklich erzeugt hat, weiß die App nicht.";
  @override
  String get recordSindsBegin =>
      "Voraussichtlich der sonnigste Tag, seit du die App nutzt.";
  @override
  String recordSinds(String datum) =>
      "Voraussichtlich der sonnigste Tag seit dem ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Hinweis bei niedrigem Preis";
  @override
  String get prijsMeldingUitleg =>
      "Höchstens einer pro Tag, nur tagsüber.";
  @override
  String get prijsMeldingNegatief =>
      "Börsenpreis unter 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Dein Preis unter $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Gib deinen eigenen Preis pro kWh ein, dann kannst du auch eine eigene Grenze wählen.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Börsenpreis unter 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Was du dann zahlst, hängt von deinem Vertrag ab.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Niedriger Preis: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Dein Preis liegt dann unter $grens pro kWh, mit deinen eigenen Steuern und Aufschlägen.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Dein Handy konnte den Schlüssel für deinen Zähler gerade nicht speichern. Versuch es gleich noch einmal.";
  @override
  String get nietBewaard =>
      "Dein Handy konnte das gerade nicht speichern. Versuch es gleich noch einmal.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Dein Speicher bekommt heute kaum Sonne.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Geklappt: Deine Module liefern gerade $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Prüfung: Stimmen die Regeln in der App noch? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Prüfung: Welche Marken zum Verbinden sind vorübergehend aus? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regeln dort, wo du wohnst";
  @override
  String get regelsUitleg =>
      "Diese Regeln gelten für deinen Ort. Bei jeder Regel siehst du die Quelle und wann wir sie geprüft haben.";
  @override
  String get regelsGeen =>
      "Für deinen Ort hat die App keine eigenen Regeln. Sie rechnet mit dem, was du selbst einträgst.";
  @override
  String get regelsVerouderd =>
      "Ein paar Regeln für deinen Ort wurden lange nicht geprüft. Nach einem Update der App sind sie wieder da.";
  @override
  String get regelBesparing =>
      "Was eine kWh eigene Sonne spart";
  @override
  String get regelRegeling =>
      "Regelung für die Einspeisung";
  @override
  String get regelOudeRegeling =>
      "Alte Regelung für die Einspeisung";
  @override
  String get regelPiek =>
      "Netzentgelt für deine höchste Lastspitze";
  @override
  String get regelSpitsuren =>
      "Hochlastzeiten im Netz";
  @override
  String get regelStekker =>
      "Steckersolargeräte";
  @override
  String get regelFeestdagen =>
      "Feiertage mit Niedertarif";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Die Liste für dieses Jahr gibt es noch nicht. Bis dahin zählt die App einen Feiertag als normalen Werktag.";
  @override
  String regelTarief(String naam) =>
      "Tarif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Geprüft am $datum";
  @override
  String get regelStatusGeldt =>
      'Gilt jetzt';
  @override
  String get regelStatusBesloten =>
      'Beschlossen, gilt noch nicht';
  @override
  String regelVanaf(String datum) =>
      "Gilt ab $datum";
  @override
  String get regelKloptNiet =>
      "Stimmt das nicht?";
  @override
  String regelFeedback(String id) =>
      "Regel $id stimmt nicht.\nWas ist anders?\nKennst du die offizielle Quelle? Setz den Link hier ein:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Von deinem Zähler gemessen, in den vorgeschlagenen Stunden: $kwh von deiner eigenen Sonne.";
  @override
  String get gemetenAlleenOpen =>
      "Nur gemessen, während Heute geöffnet war. Die Schätzung oben zählt alle Stunden.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Seit einer Woche wenig Sonne. Kommt ein sonniger Tag, siehst du ihn hier.";
  @override
  String stekkerMinderDan(int watts) =>
      "Hier muss dein Set zusammen weniger als $watts Watt liefern.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Dein Handy konnte den Schlüssel für deinen Zähler gerade nicht lesen. Versuch es gleich noch einmal: Die Verbindung bleibt bestehen.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Hier dürfen Module nicht mit einem Stecker in die Steckdose. Nur eine zugelassene Elektrofachkraft darf sie fest anschließen.";
  @override
  String get stekkerRegelsOnbekend =>
      "Die Regeln für Balkonkraftwerke in deinem Land kennen wir nicht. Wie viel Watt erlaubt sind und ob du das Gerät selbst in die Steckdose stecken darfst, ist in jedem Land anders. Prüfe die Regeln vor Ort, bevor du es anschließt.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Hat dein Shelly ein Passwort? Dann kann die App ihn vorerst nicht auslesen. Lass das Passwort an.";
  @override
  String get koppelStapHuawei =>
      "Bitte deinen Installateur, Modbus TCP in deinem Huawei-Dongle oder Wechselrichter einzuschalten. Die App liest nur.";
  @override
  String get koppelStapSungrow =>
      "Bitte deinen Installateur, Modbus TCP in deinem Sungrow WiNet-S einzuschalten, oder nutze den LAN-Anschluss des Wechselrichters. Gib hier die IP-Adresse ein.";
  @override
  String get koppelStapOpenDtu =>
      "Lass in den Sicherheitseinstellungen von OpenDTU das Lesen ohne Passwort eingeschaltet.";
  @override
  String get koppelStapApsystems =>
      "Schalte in der App AP EasyPower den lokalen Modus ein. Die App liest über Port 8050.";
  @override
  String get koppelStapMarstek =>
      "Schalte in der Marstek-App die Open API ein. Klappt das nicht, frag den Marstek-Support. Gib hier die IP-Adresse deines Speichers ein.";
  @override
  String get koppelStapHomey =>
      "Schalte in der Homey-App in den Einstellungen deines Energy Dongle die lokale API ein. Dort steht auch die IP-Adresse. Die App liest nur einen Zähler ohne Verschlüsselung, wie in den Niederlanden und Belgien.";
  @override
  String get koppelStapSparky =>
      "Die lokale API ist ab Firmware 95 (Flint: 105) eingeschaltet. Prüfen kannst du das in der Chargee-App: Profile → My House → Local API. Die App liest nur einen Zähler ohne Verschlüsselung, wie in den Niederlanden und Belgien.";
  @override
  String get koppelStapSmartGateways =>
      "Verbinde das Gateway mit deinem WLAN, wie es die Anleitung von Smart Gateways beschreibt. Gib hier die IP-Adresse des Gateways ein; du findest sie in deinem Router. Die App liest Port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Gib hier die IP-Adresse deines EcoTracker ein; du findest sie in deinem Router. Keine Verbindung? Prüfe in der everHome-App, ob Lokaler HTTP-Server eingeschaltet ist.";
  @override
  String get aqKoppelStapAdres =>
      "Gib hier die IP-Adresse dieses Geräts ein; du findest sie in deinem Router. Die App liest nur.";
  @override
  String get aqKoppelStapGoEController =>
      "Schalte in der go-e-App die lokale HTTP-API v2 deines Controllers ein. Gib hier die IP-Adresse des Controllers ein. Die App liest nur Netz und Module.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Gib die IP-Adresse deiner SmartEVSE ein. Die App liest den Zähler, der im Menü EV METER heißt; steht er auf Disabled, gibt es keine Leistung zu lesen.";
  @override
  String aqKoppelMenu(String pad) =>
      "Im Menü des Herstellers: $pad. In einer anderen Sprache kann es anders heißen.";
  @override
  String get koppelStapEvcc =>
      "Gib hier die IP-Adresse des Geräts ein, auf dem evcc läuft; du findest sie in deinem Router. Die App liest aus evcc deinen Heimspeicher, deine Module und was deine Wallbox gerade lädt, Port 7070. Sie steuert nichts. Hat evcc einen Netzzähler, liest die App auch, was er misst.";
  @override
  String get koppelStapIammeter =>
      "Verbinde deinen IAMMETER mit deinem WLAN. Gib hier seine IP-Adresse ein; du findest sie in deinem Router. Die App liest nur die Leistung, ohne die Cloud von IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "Nenne in IoTaWatt die Reihe für deinen Netzanschluss Grid und die für deine Module Solar. Schalte bei Grid „Allow negative values“ ein, damit die App sieht, wann du einspeist. Ist ein Passwort auf deinem IoTaWatt? Dann kann die App ihn vorerst nicht auslesen. Lass das Passwort an.";
  @override
  String get koppelStapEchonet =>
      "Gib hier die IP-Adresse deines HEMS-Controllers, Heimspeichers oder Wechselrichters ein; du findest sie in deinem Router. Die App fragt über ECHONET Lite, was deine Module, dein Heimspeicher und dein Zähler gerade tun. Sie steuert nichts.";
  @override
  String get koppelStapAmsReader =>
      "Gib deinem AMS reader in deinem Router eine feste Adresse und gib diese IP-Adresse hier ein. Die App liest die Leistung direkt aus dem Lesegerät, ohne Cloud. Ein Passwort auf dem Lesegerät darf an bleiben.";
  @override
  String get koppelShellyKanalen =>
      "Alle Kanäle zusammenzählen";
  @override
  String get koppelShellyKanalenHulp =>
      "Dein Shelly hat mehrere Kanäle. Messen sie zusammen das ganze Haus? Dann schalte das ein. Misst ein Kanal nur die Module oder ein einzelnes Gerät? Dann lass es aus.";
  @override
  String get koppelTekenOm =>
      "Plus und Minus tauschen";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Ein Kauf gehört zu deinem Apple Account. Wer mit dir zusammenwohnt und einen eigenen Account hat, braucht einen eigenen Kauf.";
  @override
  String get koopAccountGoogle =>
      "Ein Kauf gehört zu deinem Google-Konto. Wer mit dir zusammenwohnt und ein eigenes Konto hat, braucht einen eigenen Kauf.";
  @override
  String get geldTerugIos =>
      "Nicht zufrieden? Du kannst bei Apple eine Rückerstattung beantragen: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Testzeitraum noch nicht gestartet · SunMoment öffnen';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Zähler oder Wechselrichter verbinden (Test)';
  @override
  String get koppelProefUitleg =>
      'Neu: Die App liest nur mit, in deinem eigenen WLAN. Ein Testbericht hilft uns.';
  @override
  String get koppelStuurVerslag =>
      'Testbericht senden';
  @override
  String get koppelVerslagVraag =>
      'Geklappt. Möchtest du uns helfen? Sende den kurzen Testbericht. Er enthält keine Adresse und keine Seriennummer.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (geschätzt)';
  @override
  String get heleDagUren => 'den ganzen Tag';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Dein Strom ist zu festen Zeiten günstiger. Ohne die App läuft ein Gerät oft in diesen günstigen Stunden. Darum steht hier kein Betrag. Gib unter $instellingen → $stroomEnPrijs die Preise pro kWh deiner Zeiten ein; dann rechnet die App den Betrag aus.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Module unter Schnee";
  @override
  String get sneeuwUitleg =>
      "Heute plant die App nicht mit Sonne. Die App lässt diesen Tag weg, wenn sie lernt, wie viel deine Module liefern.";
  @override
  String get sneeuwGezet =>
      "Module unter Schnee: Heute rechnet die App nicht mit der Sonne.";
  @override
  String get buurDelen => "Erzähl es Nachbarn mit Solarmodulen";
  @override
  String get buurTekst =>
      "SunMoment sagt dir, wann Waschmaschine und Geschirrspüler am besten mit deinem eigenen Solarstrom laufen.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Gerade $kw\u00A0kW übrig.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Letzte Woche: ${_plural(n, one: 'einmal', other: '$n-mal')} mit eigener Sonne.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Zähler";
  @override
  String get koppelGroepOmvormer =>
      "Wechselrichter";
  @override
  String get koppelGroepBatterij =>
      "Speicher";
  @override
  String get koppelBatterijViaOmvormer =>
      "Hängt dein Speicher am Wechselrichter (zum Beispiel BYD)? Dann verbinde den Wechselrichter. Er zeigt auch den Speicher.";
  @override
  String get koppelIpNakijken =>
      "Prüfe auch, ob die IP-Adresse stimmt. Du findest sie in deinem Router oder in der App des Geräts.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Antwortet nicht, obwohl dein anderes Gerät antwortet. Ist es eingeschaltet, oder hat dein Router ihm eine andere IP-Adresse gegeben?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Achtung: Laut seiner eigenen Uhr ist diese Messung von $tijd. Bekommt das Gerät noch Daten, und geht seine Uhr richtig?";
  @override
  String get koppelPoortDicht =>
      "Das Gerät ist da, lässt die App aber nicht hinein. Die Schnittstelle ist wahrscheinlich noch aus.";
  @override
  String get koppelNacht =>
      "Es ist jetzt dunkel. Manche Wechselrichter schlafen dann und antworten nicht. Versuch es tagsüber noch einmal.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Für einen P1-Zähler mit der neuen API (v2). Tippe auf Testen. Drücke dann die Taste an deinem P1-Zähler, wenn die App darum bittet.";
  @override
  String get koppelDrukKnop =>
      "Drücke jetzt kurz die Taste an deinem P1-Zähler. Die App wartet.";
  @override
  String get koppelKnopTeLaat =>
      "Die App hat keinen Tastendruck bemerkt. Tippe noch einmal auf Testen.";
  @override
  String get koppelCertFout =>
      "Dieses Gerät kann nicht beweisen, dass es ein echter HomeWizard-Zähler ist. Darum verbindet sich die App nicht mit ihm.";
  @override
  String get koppelSleutelWeg =>
      "Die App darf deinen Zähler nicht mehr lesen. Tippe auf Testen und drücke wieder die Taste.";
  @override
  String get koppelStapKostal =>
      "Bitte deinen Installateur, Modbus/SunSpec (TCP) in deinem KOSTAL-Wechselrichter einzuschalten. Gib hier die IP-Adresse ein.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mehr zum Kauf";
  @override
  String get liveMinderZon =>
      "Deine Module liefern gerade weniger als erwartet.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Dein Wechselrichter meldet eine Störung. Sieh in seiner eigenen App nach oder ruf deinen Installateur an.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Was würde ein Heimspeicher bringen?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Mit einem Speicher von $size\u00A0kWh: etwa ${oneOrRange(low, high)}\u00A0kWh pro Tag aus dem Speicher für deinen Haushalt, an den nächsten $n Tagen.";
  @override
  String get batterijCheckGeen =>
      "In den nächsten Tagen bleibt zu wenig Sonne übrig, um einen Speicher zu laden.";
  @override
  String get batterijCheckUitleg =>
      "Eine Schätzung aus der Wettervorhersage und dem Verbrauch, mit dem die App rechnet (90\u00a0% nutzbar, 89\u00a0% Wirkungsgrad). Keine Kaufempfehlung und keine Aussage zur Amortisation.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Aus Kilometern";
  @override
  String get autoKmVeld =>
      "Kilometer zwischen zwei Ladungen";
  @override
  String get autoVerbruikVeld =>
      "Verbrauch deines Autos (kWh pro 100\u00A0km, steht im Display deines Autos)";
  @override
  String get autoTweeAutos =>
      "Zwei Autos an einer Wallbox? Zähle zusammen, was beide laden.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "So sieht ein Tag aus (Beispiel)";
  @override
  String get voorbeeldLabel =>
      "Beispiel, nicht dein Zuhause";
  @override
  String voorbeeldDag(String from, String to) =>
      "Ein sonniger Tag. Die beste Zeit für deine Geräte ist zwischen $from und $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: um $at einschalten";
  @override
  String get voorbeeldUitleg =>
      "So sieht „Heute“ aus. Nach dem Einrichten rechnet die App mit deinem Ort, deinen Modulen und Geräten. Beträge siehst du erst mit deinen eigenen Angaben.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Smarte Steckdose (Shelly)";
  @override
  String get stekkerUitleg =>
      "Schalte ein Gerät mit einer Shelly-Steckdose in deinem eigenen WLAN ein. Nur wenn du auf den Knopf drückst, nie von selbst. Nicht für den Trockner. Lass ein Gerät nur laufen, wenn das sicher ist. Funktioniert nur mit einem Gerät, das nach einer Stromunterbrechung von selbst mit dem schon gewählten Programm weitermacht. Probiere das zuerst aus.";
  @override
  String stekkerAdres(String name) =>
      "Adresse der Steckdose für $name";
  @override
  String get stekkerKnop =>
      "Über Steckdose an";
  @override
  String get stekkerFout =>
      "Die Steckdose hat nicht reagiert. Schalte das Gerät selbst ein.";
  @override
  String get stekkerWachtwoord =>
      "Passwort der Steckdose (nur wenn du eins gesetzt hast)";
  @override
  String get stekkerFoutWachtwoord =>
      "Die Steckdose verlangt ein Passwort, oder das Passwort stimmt nicht. Schalte das Gerät selbst ein.";
  @override
  String get stekkerFoutGeweigerd =>
      "Die Steckdose schaltet nicht ein: Sie hat sich selbst geschützt (zu viel Leistung, zu warm oder ein Spannungsfehler). Das Gerät ist nicht an.";
  @override
  String stekkerTimer(int minutes) =>
      "Die Steckdose ist an, schaltet sich aber in $minutes Min. durch einen Timer auf der Steckdose selbst aus. Dauert dein Programm länger, schalte diesen Timer in der Shelly-App aus.";
  @override
  String get stekkerFoutHttps =>
      "Diese Steckdose spricht nur verschlüsselt (HTTPS, wie neue Shellys). Das kann die App auf iPhone und iPad noch nicht. Schalte das Gerät selbst ein.";
  @override
  String get stekkerFoutAnder =>
      "Unter dieser Adresse antwortet ein anderes Gerät als vorher. Es wurde nichts eingeschaltet. Ist es deine neue Steckdose, gib die Adresse erneut ein.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Anderer SunSpec-Wechselrichter";
  @override
  String get koppelStapSma =>
      "Bitte deinen Installateur, Modbus in deinem SMA-Wechselrichter einzuschalten. Danach liest die App ohne Passwort. Gib hier die IP-Adresse ein.";
  @override
  String get koppelStapSolarEdge =>
      "Bitte deinen Installateur, Modbus TCP in deinem SolarEdge-Wechselrichter einzuschalten; das geht nur über ein Netzwerkkabel. Es kann sich immer nur ein Gerät gleichzeitig verbinden. Die App probiert selbst Port 1502 und 502.";
  @override
  String get koppelStapSunSpec =>
      "Bitte deinen Installateur, Modbus TCP (SunSpec) einzuschalten. Sag dazu: Die App liest nur.";
  @override
  String get koppelStapVictron =>
      "Auf dem Bildschirm deines Victron GX: Settings → Integrations → Modbus TCP Server → ein. Wähle nur Lesen, wenn du das wählen kannst.";
  @override
  String get koppelStapZendure =>
      "Füge in der Zendure-App HEMS hinzu und schließe es wieder. Damit geht die lokale API an.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Geklappt: Dein Speicher ist jetzt zu ${percent(pct)} voll.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Dein Speicher ist gegen $tijd voll; schalte deine Geräte danach ein.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Zähler oder Wechselrichter verbinden";
  @override
  String get koppelIntro =>
      "Hast du einen Smart Meter oder Wechselrichter im WLAN? Dann zeigt die App, was du gerade wirklich erzeugst. Nur lesen, nur zu Hause.";
  @override
  String get koppelZoeken =>
      "Suche nach Zählern, die sich im WLAN melden…";
  @override
  String get koppelZoekOpnieuw =>
      "Erneut suchen";
  @override
  String get koppelNietsGevonden =>
      "Kein Zähler gefunden, der sich im WLAN meldet. Die meisten Marken tun das nicht: Wähle unten deine Marke.";
  @override
  String get koppelKiesMerk =>
      "Oder wähle deine Marke";
  @override
  String get koppelIpAdres =>
      "IP-Adresse";
  @override
  String get koppelIpHulp =>
      "Du findest sie in der App deines Routers oder auf dem kleinen Display des Geräts. Sie sieht aus wie 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testen";
  @override
  String get koppelBewaar =>
      "Speichern";
  @override
  String get koppelOntkoppel =>
      "Trennen";
  @override
  String koppelLaatstGezien(String tijd) =>
      "zuletzt gesehen $tijd";
  @override
  String get koppelNogNietGezien =>
      "noch nicht gesehen";
  @override
  String koppelGeluktTerug(String kw) =>
      "Geklappt: Dein Zähler sagt, dass du gerade $kw\u00A0kW einspeist.";
  @override
  String get koppelStapHomeAssistant =>
      "Erstelle in Home Assistant unter deinem Profil → Sicherheit einen langlebigen Zugangstoken und füge ihn unten ein. Gib die IP-Adresse deines Home Assistant ein (Port 8123). Die App liest Netz, Module und Speicher so, wie dein Energie-Dashboard sie kennt. Lege dafür am besten einen eigenen Benutzer ohne Admin-Rechte an.";
  @override
  String get koppelStapYouless =>
      "Gib die IP-Adresse deines YouLess ein; du findest sie in deinem Router. Die App liest die Leistung direkt aus dem YouLess, ohne Cloud. Hat er ein Passwort? Dann kann die App ihn nicht auslesen, denn sie meldet sich nicht an. Lass das Passwort an.";
  @override
  String get koppelStapEsphome =>
      "Gib die IP-Adresse deines SlimmeLezer oder eines anderen ESPHome-P1-Lesers ein. Der Webserver von ESPHome muss an sein; beim SlimmeLezer ist er von Haus aus an. Die App liest nur die Leistung.";
  @override
  String get koppelStapPowerfox =>
      "Gib die IP-Adresse deines poweropti ein und darunter die Geräte-ID vom Etikett. Die lokale Verbindung klappt nur mit dem kostenpflichtigen powerfox PRO-Dienst und Firmware v2.02.07 oder neuer.";
  @override
  String get koppelStapWattwaechter =>
      "Gib die IP-Adresse deines WattWächter ein. Hast du die API-Sicherheit eingeschaltet? Dann füge unten den Lese-Token aus Einstellungen → API-Sicherheit ein. Zeigt er keine Leistung, entsperre zuerst die PIN deines Zählers.";
  @override
  String get koppelStapSmaMeter =>
      "Gib die IP-Adresse deines SMA Energy Meter oder Sunny Home Manager ein. Der Zähler sendet seine Messwerte selbst in dein Netzwerk; dein Router muss Multicast durchlassen.";
  @override
  String get koppelStapFritz =>
      "Gib die IP-Adresse deiner FRITZ!Box ein (meist 192.168.178.1) und einen FRITZ!Box-Benutzer mit dem Recht Smart Home; lege dafür am besten einen eigenen Benutzer an. Die App liest nur, was dein FRITZ!Smart Energy 250 misst.";
  @override
  String get koppelStapTasmota =>
      "Gib die IP-Adresse deines Tasmota-Geräts ein. Bei einer Steckdose lässt du Messwert leer. Bei einem IR-Lesekopf am Zähler gibst du den Namen aus deinem Skript ein, zum Beispiel SML.Power_curr. Hat es ein Web-Passwort, trag es ein.";
  @override
  String get koppelStapGoodwe =>
      "Schalte Modbus TCP in der SEMS+-App ein; dein Wechselrichter muss dabei online sein. Klappt das nicht, frag deinen Installateur. Gib hier die IP-Adresse deines Wechselrichters ein. Die App liest nur.";
  @override
  String get koppelStapAnker =>
      "Schalte in der Anker-App bei den Einstellungen für Dritte (Three-Party Control) Modbus TCP ein. Gib hier die IP-Adresse deiner Solarbank oder deines Smart Meter ein. Klappt mit Solarbank Max, XE und 4 E5000 Pro, nicht mit Solarbank 1, 2 oder 3.";
  @override
  String get koppelStapPeblar =>
      "Erstelle auf der Webseite deiner Peblar bei den erweiterten Einstellungen einen Token für die lokale API und füge ihn unten ein. Gib hier die IP-Adresse der Wallbox ein. Firmware 1.6 oder neuer.";
  @override
  String get koppelStapGoE =>
      "Schalte in der go-e-App die lokale HTTP-API v2 ein. Gib hier die IP-Adresse deiner Wallbox ein. Die App liest nur, ob das Auto lädt und wie schnell.";
  @override
  String get koppelStapNrgkick =>
      "Schalte in der NRGkick-App die lokale API ein. Gib hier die IP-Adresse ein. Hast du für die API einen Benutzernamen und ein Passwort festgelegt, trag sie ein.";
  @override
  String get koppelStapKebaP30 =>
      "Bitte deinen Installateur, die UDP-Schnittstelle mit dem DIP-Schalter DSW1.3 in der Wallbox einzuschalten. Gib hier die IP-Adresse ein. Nutze nicht gleichzeitig Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "Schalte in der KEBA eMobility-App Modbus TCP ein. Gib hier die IP-Adresse deiner Wallbox ein. Nutze nicht gleichzeitig die UDP-Schnittstelle.";
  @override
  String get koppelStapCfos =>
      "Gib die IP-Adresse deines cFos Power Brain ein. Hat die Webseite ein Passwort, trag Benutzer und Passwort ein.";
  @override
  String get koppelStapWarp =>
      "Gib die IP-Adresse deiner WARP-Wallbox ein. Die App liest den eingebauten Zähler; eine WARP ohne Zähler liefert keine Leistung.";
  @override
  String get koppelStapSessy =>
      "Gib die IP-Adresse deines Sessy ein und den Benutzernamen und das Passwort, die auf dem Dongle stehen. Die App liest Ladestand und Leistung des Speichers.";
  @override
  String get koppelStapSessyP1 =>
      "Gib die IP-Adresse deines Sessy-P1-Dongles ein und den Benutzernamen und das Passwort, die auf dem Dongle stehen. Die App liest, was du aus dem Netz beziehst und einspeist.";
  @override
  String get koppelStapFenecon =>
      "Gib die IP-Adresse deines FEMS ein. Die Leseschnittstelle gehört zu FEMS. Hast du das Gastpasswort geändert? Dann trag unten das neue ein.";
  @override
  String get koppelStapIndevolt =>
      "Schalte in der Indevolt-App die lokale Schnittstelle (HTTP) ein. Gib hier die IP-Adresse deines Speichers ein.";
  @override
  String get koppelStapEcoflow =>
      "Schalte Modbus TCP für deinen EcoFlow STREAM ein, so wie EcoFlow es beschreibt. Gib hier die IP-Adresse der Haupteinheit deines Systems ein. Die App liest nur.";
  @override
  String get koppelStapBluetti =>
      "Schalte Modbus TCP auf der Webseite deines BLUETTI ein. Gib hier die IP-Adresse ein. Die App liest nur.";
  @override
  String get koppelStapBluettiMeter =>
      "Schalte Modbus TCP auf der Webseite deines BLUETTI S Meter ein. Gib hier die IP-Adresse ein. Die App liest nur.";
  @override
  String get koppelStapHomevolt =>
      "Bitte den Tibber-Support, die lokale Schnittstelle deines Homevolt einzuschalten. Gib danach hier die IP-Adresse und das Passwort der Webseite deines Homevolt ein.";
  @override
  String get koppelWaaromInstallateur =>
      "Warum über deinen Installateur?";
  @override
  String get koppelWaaromZo =>
      "Warum ist das nötig?";
  @override
  String get koppelWaaromSma =>
      "Modbus ist bei SMA ab Werk aus. Einschalten geht nur mit einem Installateur-Login, im selben Menü wie die Netzeinstellungen; die schützt SMA zusätzlich mit dem Grid-Guard-Code. Darum macht das dein Installateur. Danach liest die App ohne Passwort.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec steht in den erweiterten Einstellungen deines KOSTAL. Die sind für Anlagenbetreiber nicht offen: Die Anmeldung als Installateur braucht den Servicecode des Installateurs. Danach liest die App ohne Passwort.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP ist ab Werk aus. Eingeschaltet wird es in SolarEdge Go, der App für Installateure, im Menü für die Inbetriebnahme des Wechselrichters. Darum fragst du deinen Installateur.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Gut zu wissen: Ein SolarEdge-Wechselrichter erlaubt nur eine Modbus-Verbindung gleichzeitig, und nur über ein Netzwerkkabel. Nutzt schon ein Heimspeicher, ein Energiemanager, evcc oder eine andere App diese Verbindung, kann sich nur einer von beiden verbinden: die App oder dieses System. Die App meldet dann, dass sie den Wechselrichter nicht erreicht. Verbinde in dem Fall lieber dieses System (die App liest auch evcc und Home Assistant) oder einen eigenen Zähler, zum Beispiel P1 oder Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 für Modbus TCP ist auf dem WiNet-S ab Werk aus, und Sungrow rät, nur einzuschalten, was nötig ist. Sungrow sagt nicht, ob du das als Besitzer selbst darfst; dein Installateur kann es.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP wird in der SEMS+-App eingeschaltet. GoodWe sagt nicht, ob das mit einem normalen Besitzer-Konto geht. Klappt es bei dir nicht, kann es dein Installateur. Die App liest nur.";
  @override
  String get koppelWaaromKebaP30 =>
      "Der DIP-Schalter sitzt innen in der Wallbox. Um heranzukommen, muss das Gehäuse auf, und dahinter liegt Netzspannung. Das ist Arbeit für eine Elektrofachkraft: Öffne die Wallbox nicht selbst.";
  @override
  String get koppelWaaromHomevolt =>
      "Die lokale Schnittstelle des Homevolt ist ab Werk aus. Nur der Tibber-Support kann sie einschalten; er prüft vorher, ob es bei deinem Speicher geht. Danach legst du selbst ein Passwort für die Webseite deines Homevolt fest.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox schaltet die lokale Schnittstelle des poweropti nur mit dem kostenpflichtigen PRO-Dienst frei. Ohne PRO kann die App deinen poweropti nicht lesen, auch nicht mit der richtigen Geräte-ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Die App liest nur. Mit einem Token eines eigenen Benutzers ohne Admin-Rechte bekommt die App nicht mehr Zugriff als nötig. Willst du aufhören, lösche diesen Token oder diesen Benutzer in Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Zeigt der App, was du gerade einspeist oder aus dem Netz beziehst.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Zeigt der App, was deine Module gerade erzeugen.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Zeigt der App, wie voll dein Speicher ist.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Zeigt der App, ob dein Auto gerade lädt.";
  @override
  String get koppelZoekMerk =>
      "Marke suchen";
  @override
  String get koppelZoekGeen =>
      "Keine Marke gefunden.";
  @override
  String get koppelZoekViaHub =>
      "Deine Marke fehlt? Nutzt du evcc oder Home Assistant, verbinde lieber das: Sie lesen viele andere Marken.";
  @override
  String get koppelGHomeWizardVraag =>
      "Hast du einen HomeWizard-Zähler oder eine Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Die App kann HomeWizard-Geräte nicht direkt auslesen. Liest du deinen HomeWizard schon in deinem eigenen Home Assistant oder evcc aus? Dann verbinde das: Die App liest deinen Zähler dort.";
  @override
  String get koppelGHomeWizardAndere =>
      "Oder verbinde einen anderen P1-Leser, den die App kennt:";
  @override
  String get koppelKlaarToken =>
      "Halte bereit: die IP-Adresse und einen Token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Halte bereit: die IP-Adresse und das Passwort.";
  @override
  String get koppelKlaarLogin =>
      "Halte bereit: die IP-Adresse, den Benutzernamen und das Passwort.";
  @override
  String get koppelKlaarApparaatId =>
      "Halte bereit: die IP-Adresse und die Geräte-ID vom Etikett.";
  @override
  String get koppelVraagModbusAan =>
      "Frag deinen Installateur, ob Modbus TCP eingeschaltet ist.";
  @override
  String get koppelSolarEdgeBezet =>
      "Nutzt schon ein anderes System die Modbus-Verbindung? Dein SolarEdge erlaubt nur eine gleichzeitig, und nur über ein Netzwerkkabel.";
  @override
  String get koppelStapKostalKsem =>
      "Schalte auf der Webseite deines KOSTAL Smart Energy Meter bei Modbus „TCP Slave“ ein und speichere die Einstellungen. Klappt das nicht, frag deinen Installateur. Gib hier die IP-Adresse deines KSEM ein. Die App liest nur. Lass die Verschlüsselung (TLS) für Modbus aus; die App liest über Port 502.";
  @override
  String get koppelStapNeurio =>
      "Gib die IP-Adresse deines Neurio-Sensors oder Generac PWRview ein; du findest sie in deinem Router. Die App liest den Sensor in deinem eigenen Netzwerk, ohne Konto.";
  @override
  String get koppelStapSolakon =>
      "Dein Solakon ONE muss in deinem Netzwerk sein, mit eingeschaltetem Modbus TCP. Gib hier die IP-Adresse ein; du findest sie in deinem Router. Das Netz sieht die App nur, wenn ein Zähler von Solakon angeschlossen ist. Die App liest nur.";
  @override
  String get koppelStapSunEnergyXt =>
      "Schalte in der SunEnergyXT-App den lokalen Modus deines Speichers ein. Gib hier die IP-Adresse deines Speichers ein; du findest sie in der SunEnergyXT-App. Die App hört nur zu und sendet nichts an den Speicher. Ein Test kann bis zu 11 Sekunden dauern. Solange der lokale Modus an ist, kann die SunEnergyXT-App den Speicher nicht steuern, und Änderungen der Strategie über die Cloud sind gesperrt. Schalte den lokalen Modus wieder aus, um das rückgängig zu machen.";
  @override
  String get koppelLoginFout =>
      "Das Gerät nimmt das Passwort oder den Token nicht an. Prüfe es, gib es noch einmal ein und tippe auf Testen.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Deine FRITZ!Box sperrt nach einem falschen Passwort die Anmeldung für eine Weile. Warte ein paar Minuten, prüfe das Passwort und tippe auf Testen.";
  @override
  String get koppelFritzStrooilicht =>
      "Der FRITZ!Smart Energy 250 sieht Streulicht. Prüfe, ob er gerade und fest auf der optischen Schnittstelle deines Zählers sitzt.";
  @override
  String get koppelFritzGeenWaarden =>
      "Der FRITZ!Smart Energy 250 bekommt gerade keine Werte von deinem Zähler. Sitzt er auf der optischen Schnittstelle des Zählers? Versuch es in einer Minute noch einmal.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-Zähler oder Stromzange angeschlossen";
  @override
  String get koppelStekkerVraag =>
      "Was hängt an dieser Steckdose? Die App nutzt eine Steckdose nur für ein Balkonkraftwerk, nie als deinen Netzanschluss.";
  @override
  String get koppelStekkerBalkon =>
      "Balkonkraftwerk";
  @override
  String get koppelStekkerAnders =>
      "Etwas anderes";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Gut zu wissen: Solange der lokale Modus an ist, kannst du den Speicher nicht mehr mit der SunEnergyXT-App steuern. Schaltest du den lokalen Modus wieder aus, geht das wieder, aber dann kann diese App den Speicher nicht mehr lesen.";
  @override
  String get koppelStapMennekes =>
      "Bitte deinen Installateur, in deiner Wallbox den Modbus TCP Server für Energiemanagementsysteme einzuschalten. Gib hier die IP-Adresse deiner Wallbox ein. Funktioniert mit der AMTRON 4You 500 und 4Business 700. Die App liest nur.";
  @override
  String get koppelWaaromMennekes =>
      "Laut der Kurzanleitung von MENNEKES darf nur eine Elektrofachkraft den Modbus TCP Server in der Wallbox einschalten. Deshalb fragst du deinen Installateur.";
  @override
  String get koppelStapSolarAssistant =>
      "Die lokale API von SolarAssistant braucht ein lokales Passwort: Lege es unter „Configuration → Configure local access“ fest. Gib hier die IP-Adresse deines SolarAssistant ein und füge unten einen Token von deinem SolarAssistant ein. Die App liest nur.";
  @override
  String get koppelStapSunStrong =>
      "Gib hier die IP-Adresse deines PVS5 oder PVS6 ein; du findest sie in deinem Router. Gib unten die Seriennummer deines PVS ein; sie steht in der SunStrong-Connect-App oder auf dem Etikett. Nötig: Firmware 2025.06 oder neuer beim PVS6, 2025.11 oder neuer beim PVS5. Die App liest nur.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong bildet das Passwort der lokalen API deines PVS aus der Seriennummer. Die App rechnet es selbst aus der Seriennummer aus und zeigt es nie an. Nur dieses Passwort bleibt auf diesem Handy, im sicheren Speicher; die Seriennummer nicht.";
  @override
  String get koppelStapBosch =>
      "Funktioniert mit dem K 40 RF (MX400) von Bosch, Buderus und IVT, Firmware 15.00.01 oder neuer. Gib hier die IP-Adresse des Gateways ein; du findest sie in deinem Router. Gib unten Login und Pass vom Etikett des Gateways ein. Drücke am Gateway die Tasten WLAN und Wireless gleichzeitig 1 Sekunde lang (die LEDs blinken blau) und tippe innerhalb von 5 Minuten auf Testen. Die App liest nur.";
  @override
  String get koppelWaaromBosch =>
      "Bosch fragt einmal nach Login und Pass vom Etikett und einem Druck auf die Tasten: So zeigst du, dass du an das Gateway herankommst. Die App nutzt das Passwort vom Etikett einmal, um einen Token zu bekommen, und speichert es nicht. Nur der Token bleibt auf diesem Handy, im sicheren Speicher.";
  @override
  String get koppelKlaarSerienummer =>
      "Halte bereit: die IP-Adresse und die Seriennummer deines PVS.";
  @override
  String get koppelKlaarLabel =>
      "Halte bereit: die IP-Adresse sowie Login und Pass vom Etikett des Gateways. Du drückst auch zwei Tasten am Gateway.";
  @override
  String get koppelSerienummer =>
      "Seriennummer";
  @override
  String get koppelLabelLogin =>
      "Login (Etikett)";
  @override
  String get koppelLabelPass =>
      "Pass (Etikett)";
  @override
  String get koppelDrukKnoppen =>
      "Drücke jetzt an deinem Gateway die Tasten WLAN und Wireless gleichzeitig 1 Sekunde lang. Die App wartet.";
  @override
  String get koppelKnoppenTeLaat =>
      "Die App hat keinen Druck auf die Tasten bemerkt. Tippe noch einmal auf Testen.";
  @override
  String get koppelCertAnders =>
      "Dieses Gerät zeigt ein anderes Zertifikat als beim ersten Mal. Deshalb verbindet sich die App nicht damit. Hast du das Gerät ersetzt? Trenne es und verbinde es neu.";
  @override
  String get koppelGroepWarmtepomp =>
      "Wärmepumpe";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Zeigt der App, was deine Wärmepumpe gerade verbraucht und wie warm dein Warmwasserspeicher ist.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Geklappt: Deine Wärmepumpe verbraucht jetzt $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Geklappt: Das Wasser in deinem Warmwasserspeicher hat jetzt $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Über das Internet, mit deinem eigenen Schlüssel";
  @override
  String get koppelGroepCloudUitleg =>
      "Für Marken, die die App nicht in deinem WLAN lesen kann, oder wenn das nicht klappt. Den Schlüssel erstellst du selbst in deinem Konto bei der Marke.";
  @override
  String get koppelWerktViaInternet =>
      "Läuft über das Internet: Die App liest den Server der Marke, nicht das Gerät in deinem WLAN.";
  @override
  String get koppelStapFoxEss =>
      "Melde dich bei Fox ESS Cloud an. Erstelle in deinem persönlichen Bereich unter API-Verwaltung einen API-Schlüssel. Wähle unten den Server, bei dem du dich anmeldest, und füge den Schlüssel ein. Die App liest nur, höchstens einmal pro Minute.";
  @override
  String get koppelStapSenec =>
      "Melde dich auf developer.senec.com mit deinem bestehenden SENEC-Konto an. Abonniere dort ein Produkt; so bekommst du einen Abonnementschlüssel. Füge ihn unten ein. Die App liest nur, höchstens einmal pro Minute.";
  @override
  String get koppelStapVictronVrm =>
      "Klappt die Verbindung mit deinem GX im WLAN nicht, oder bist du nicht zu Hause? Dann erstelle in VRM einen Access Token und füge ihn unten ein. Die App liest nur, höchstens einmal pro Minute.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Die Daten gehen vom Server von $merk direkt auf dieses Handy, mit deinem eigenen Schlüssel. Dazwischen ist kein Server von uns. Der Schlüssel bleibt nur auf diesem Handy, im sicheren Speicher. Willst du aufhören? Tippe hier auf Trennen oder lösche den Schlüssel in deinem Konto bei $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Halte bereit: einen Schlüssel, den du selbst in deinem Konto bei $merk erstellst.";
  @override
  String get koppelCloudSleutel =>
      "Dein eigener Schlüssel";
  @override
  String get koppelKiesInstallatie =>
      "Du hast mehr als eine Anlage in VRM. Wähle unten, welche die App liest; sie wird sofort getestet.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Der Schlüssel funktioniert nicht (mehr). Erstelle in deinem Konto bei $merk einen neuen, füge ihn hier ein und tippe auf Testen.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud wird durch $nieuw ersetzt. Die App liest ein Gerät je Art.";
  @override
  String get koppelAdresKloptNiet =>
      "Diese Adresse stimmt nicht. Sie sieht etwa so aus: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Dein Schlüssel funktioniert, aber in deinem Konto bei $merk ist keine Anlage. Erstelle den Schlüssel in dem Konto, zu dem deine Anlage gehört.";
  @override
  String get koppelFoxServerNakijken =>
      "Hast du oben den Server gewählt, bei dem du dich anmeldest?";
  @override
  String get koppelViaInternetKort =>
      "über das Internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Der Schlüssel wurde von diesem Handy gelöscht. Lösche ihn auch in deinem Konto bei $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Trennen?";
  @override
  String get koppelOntkoppelUitleg =>
      "Die App hört auf zu lesen und löscht den Schlüssel oder das Passwort von diesem Handy. Du kannst später wieder verbinden.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Die App hört auf zu lesen. Du kannst später wieder verbinden.";
  @override
  String get koppelToonSleutel =>
      "Text zeigen";
  @override
  String get koppelVerbergSleutel =>
      "Text verbergen";
  @override
  String get koppelOpslaanVraag =>
      "Der Test hat geklappt. Möchtest du dieses Gerät speichern, bevor du zurückgehst?";
  @override
  String koppelGekoppeld(String label) =>
      "Verbunden: $label. Die App zeigt jetzt deine echten Messwerte.";
  @override
  String get koppelTestBezig =>
      "Test läuft…";
  @override
  String get koppelNietOpIphone =>
      "Diese Marke funktioniert noch nicht auf dem iPhone. Die App liest sie hier nicht aus.";
  @override
  String get koppelIntroCloud =>
      "Verbinde deinen Zähler, Wechselrichter, Speicher, deine Wallbox oder Wärmepumpe. Dann zeigt die App, was du gerade wirklich erzeugst und verbrauchst. Die App liest nur: die meisten Marken in deinem eigenen WLAN, einige über das Internet mit deinem eigenen Schlüssel.";
  @override
  String get koppelProefUitlegCloud =>
      "Neu: Die App liest nur mit, in deinem eigenen WLAN oder über das Internet mit deinem eigenen Schlüssel. Ein Testbericht hilft uns.";
  @override
  String get koppelSerienummerKort =>
      "Gib die ganze Seriennummer deines PVS ein, wie auf dem Etikett.";
  @override
  String get koppelGekoppeldKort =>
      "verbunden";
  @override
  String koppelGeluktWatt(String w) =>
      "Geklappt: Dein Zähler zeigt gerade $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Gefundene Marken: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Der Server der Marke antwortet gerade nicht. Hast du Internet? Versuche es in ein paar Minuten noch einmal.";
  @override
  String get onlineApparaatCloud =>
      "Dein verbundenes Gerät, über den Server der Marke";
  @override
  String get onlineStuurtSleutel =>
      "Gesendet: dein eigener Schlüssel für diese Marke. Zurück: die Messwerte deines Geräts.";
  @override
  String get eigenPrijsTitel =>
      "Dein eigener Strompreis";
  @override
  String get eigenPrijsNiet =>
      "Mit deinem eigenen Tibber-Konto";
  @override
  String get eigenPrijsUitleg =>
      "Hast du einen dynamischen Vertrag bei Tibber? Dann melde dich mit deinem eigenen Tibber-Konto an. Die App plant dann mit deinem eigenen Preis pro Viertelstunde, alles inklusive. Das ist eine Beta, nur in Testversionen.";
  @override
  String get eigenPrijsWaarom =>
      "Warum?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Die Preise gehen von Tibber direkt auf dieses Handy. Dazwischen ist kein Server von uns. Deine Anmeldung bleibt verschlüsselt auf diesem Handy. Aufhören? Tippe hier auf Trennen: Die App löscht dann deine Anmeldung und deine Preise. Schaltest du die verschlüsselte Sicherung der Geräteschlüssel ein, kommt deine Anmeldung verschlüsselt mit deiner Passphrase in die Sicherung. Deine Erlaubnis ziehst du ganz in deinem Tibber-Konto zurück.";
  @override
  String get eigenPrijsInloggen =>
      "Bei Tibber anmelden";
  @override
  String get eigenPrijsPlakUitleg =>
      "Nach der Anmeldung landest du auf einer Seite von SunMoment. Kopiere die Adresse dieser Seite und füge sie hier ein.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresse nach der Anmeldung";
  @override
  String get eigenPrijsKoppel =>
      "Verbinden";
  @override
  String get eigenPrijsGekoppeld =>
      "Verbunden. Die App plant mit deinem eigenen Preis.";
  @override
  String get eigenPrijsBron =>
      "Quelle: Tibber (dein eigener Vertrag)";
  @override
  String get eigenPrijsOntkoppel =>
      "Trennen";
  @override
  String get eigenPrijsOpnieuw =>
      "Melde dich erneut bei Tibber an, um deinen eigenen Preis weiter zu nutzen.";
  @override
  String get eigenPrijsFout =>
      "Das Verbinden hat nicht geklappt. Melde dich erneut an und füge die neue Adresse ein.";
  @override
  String get eigenPrijsKiesHuis =>
      "Welches Zuhause?";
  @override
  String get eigenPrijsGeenHuis =>
      "In deinem Tibber-Konto ist kein Zuhause.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Dein eigener Preis ist ${isToday ? "heute" : "morgen"} von $van bis $tot unter null: Dann bekommst du Geld für den Strom, den du nutzt. Was ohnehin laufen muss, lässt du am besten dann laufen.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Dein eigener Preis ist jetzt unter null, bis $tot: Du bekommst Geld für den Strom, den du nutzt. Was ohnehin laufen muss, lässt du am besten jetzt laufen.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Deine Preise sind bis $moment bekannt.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Deine Preise für heute sind bekannt. Die für morgen kommen meist im Lauf des Nachmittags.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Deine Preise für heute und morgen sind bekannt.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Von Tibber sind noch keine Preise da. Die App versucht es später noch einmal.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Dein Tibber-Preis ist in $munt. Diese Währung kann die App noch nicht, daher plant sie ohne deinen eigenen Preis.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Dein Tibber-Preis ist in $munt, aber die App rechnet hier in $hier. Daher plant sie ohne deinen eigenen Preis.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Das ist nicht die Adresse nach der Anmeldung. Kopiere die Adresse der SunMoment-Seite und füge sie hier ein.";
  @override
  String get eigenPrijsGeweigerd =>
      "Du hast Tibber keine Erlaubnis gegeben. Es ist nichts verbunden.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber ist gerade nicht erreichbar. Versuche es gleich noch einmal mit derselben Adresse.";
  @override
  String get eigenPrijsPlakken =>
      "Einfügen";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Trennen?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Die App löscht deine Tibber-Anmeldung und deine Preise auf diesem Handy. Danach plant sie wieder ohne deinen eigenen Preis.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Mit den Preisen aus $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Quelle: $bron (bei dir zu Hause)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Mit den Preisen aus $bron planen";
  @override
  String get thuisPrijsVoor =>
      "Die App plant dann mit diesen Preisen, nicht mit den Stundenpreisen, die sie selbst abruft.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Die App liest deine Strompreise in deinem eigenen WLAN, direkt aus $bron. Sie bleiben auf diesem Handy. Die App übernimmt den Preis so, wie $bron ihn angibt. Sind Steuern und Aufschlag nicht enthalten? Dann fehlen sie auch in den Beträgen in der App.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Die App fragt die Preise bei $bron ab.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron liefert keine Preise. Stelle dort zuerst deinen Strompreis ein.";
  @override
  String thuisPrijsVast(String bron) =>
      "In $bron ist der Preis den ganzen Tag gleich. Für den Preis ist es dann egal, wann du etwas einschaltest.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron verlangt ein Passwort. Die App kann die Preise dann nicht lesen.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron ist gerade nicht erreichbar. Die App kann die Preise nur zu Hause lesen, in deinem eigenen WLAN.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Die App kann die Antwort von $bron nicht lesen.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron gibt die Preise in $munt an. Mit dieser Währung kann die App nicht planen.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron gibt die Preise in $munt an, aber die App rechnet hier in $hier. Prüfe, ob die Währung in $bron stimmt.";
  @override
  String get thuisPrijsDagNiet =>
      "Die Preise für diesen Tag sind noch nicht auf diesem Handy.";
  @override
  String get thuisPrijsOpen =>
      "Öffne die App zu Hause, in deinem eigenen WLAN. Dann ruft sie die Preise ab.";
  @override
  String get onlineEigenPrijs =>
      "Dein eigener Strompreis, bei Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Gesendet: deine eigene Tibber-Anmeldung. Zurück: deine eigenen Preise.";
  @override
  String get onlineViaInternet =>
      "Ein Gerät, das du über das Internet verbunden hast, mit deinem eigenen Schlüssel, steht sehr wohl in dieser Liste.";
  @override
  String get koppelGroepLaadpaal =>
      "Wallbox";
  @override
  String koppelGeluktLaden(String kw) =>
      "Geklappt: Deine Wallbox lädt jetzt mit $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Bleibt nur auf diesem Handy, im sicheren Speicher.";
  @override
  String get koppelApparaatId =>
      "Geräte-ID";
  @override
  String get koppelWachtwoord =>
      "Passwort";
  @override
  String get koppelWachtwoordAlsAan =>
      "Passwort (nur wenn es an ist)";
  @override
  String get koppelGebruiker =>
      "Benutzername";
  @override
  String get koppelMeetwaarde =>
      "Messwert";
  @override
  String get koppelMeetwaardeHulp =>
      "Leer bei einer Steckdose. Bei einem Zählerlesekopf zum Beispiel SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Trag zuerst den Schlüssel oder das Passwort ein.";
  @override
  String koppelGeluktAf(String kw) =>
      "Geklappt: Dein Zähler sagt, dass du gerade $kw\u00A0kW aus dem Netz beziehst.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Geklappt: Dein Wechselrichter sagt, dass deine Module gerade $kw\u00A0kW liefern.";
  @override
  String get koppelGelukt =>
      "Geklappt: Das Gerät antwortet.";
  @override
  String get koppelStapHomeWizard =>
      "Schalte in der HomeWizard-App die lokale API für deinen P1-Zähler ein.";
  @override
  String get koppelStapFronius =>
      "Hast du einen Fronius GEN24? Öffne die Webseite deines Wechselrichters, geh zu Kommunikation → Solar API und schalte sie ein. Klappt das nicht, frag deinen Installateur.";
  @override
  String get koppelApiUit =>
      "Die lokale API ist noch aus.";
  @override
  String get koppelNietBereikbaar =>
      "Nicht erreichbar. Bist du zu Hause in deinem WLAN?";
  @override
  String get koppelToestemming =>
      "Darf die App dein Heimnetz nutzen? Schalte Lokales Netzwerk ein unter Einstellungen → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Dieses Gerät gibt eine Antwort, die die App nicht kennt. Stimmt die Marke, die du gewählt hast? Dann schick uns den Testbericht unten.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Dieses Gerät verlangt ein Passwort. Die App meldet sich nicht an und kann es deshalb vorerst nicht auslesen.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Dieses Gerät verlangt ein Passwort oder einen Token. Gib es unten ein und tippe noch einmal auf Testen.';
  @override
  String get amKoppelBezet =>
      'Das Gerät antwortet, aber andere Apps lesen es gerade aus. Versuche es in einer Minute noch einmal.';
  @override
  String get amKoppelMeterPin =>
      'Dein WattWächter bekommt noch keinen Leistungswert von deinem Zähler. Sitzt er auf der optischen Schnittstelle des Zählers? Kommt dann immer noch nichts, entsperre zuerst die PIN deines Zählers.';
  @override
  String get amKoppelEsphomeNamen =>
      'Dein ESPHome-Leser hat keine Sensoren mit den Namen „Power Consumed“ und „Power Produced“. Die App liest nur diese Namen, wie der SlimmeLezer sie hat.';
  @override
  String get amKoppelLocalNaam =>
      'Klappt es mit dem Namen nicht? Dann gib die IP-Adresse ein; du findest sie in deinem Router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Dieser Shelly hat keinen Energiezähler, den die App liest. Die App liest einen Shelly EM, 3EM, Pro 3EM, Pro EM oder EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Das Gerät antwortet, bekommt aber gerade keine Daten von deinem Zähler. Sitzt es richtig an der Schnittstelle des Zählers? Versuche es in einer Minute noch einmal.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant antwortet, aber dein Energie-Dashboard kennt noch kein Netz, keine Module und keinen Speicher. Richte sie dort ein und tippe noch einmal auf Testen.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Diesen Messwert findet die App in deinem Tasmota-Gerät nicht. Es liefert aber: $paden. Gib einen davon bei Messwert ein.';
  @override
  String get koppelGeenThuisAdres =>
      "Das ist keine Adresse in deinem eigenen WLAN. Die App sendet nichts dorthin.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Haushaltsgeräte über Home Connect (Beta)";
  @override
  String get hcUitleg =>
      "Für Bosch, Siemens, Neff, Gaggenau und Constructa. Die App sieht, wann deine Waschmaschine, dein Trockner oder dein Geschirrspüler fertig ist.";
  @override
  String get hcWaarom =>
      "Du meldest dich auf der eigenen Seite von Home Connect an, in deinem Browser. Die App sieht dein Passwort nie. Der Schlüssel bleibt auf diesem Handy. Nur wenn du die verschlüsselte Sicherung der Geräteschlüssel einschaltest, kommt er verschlüsselt mit deiner Passphrase in die Sicherung. Die App startet nur etwas, wenn du tippst.";
  @override
  String get hcKoppel =>
      "Home Connect verbinden";
  @override
  String get hcCodeUitleg =>
      "Melde dich auf der Seite von Home Connect an. Fragt sie nach einem Code? Dann tippe diesen Code ein:";
  @override
  String get hcOpenPagina =>
      "Seite öffnen";
  @override
  String get hcKopieerCode =>
      "Code kopieren";
  @override
  String get hcWachten =>
      "Warten, bis du angemeldet bist…";
  @override
  String get hcVerlopen =>
      "Der Code ist abgelaufen. Versuch es noch einmal.";
  @override
  String get hcGeweigerd =>
      "Du hast nicht zugestimmt. Es ist nichts verbunden.";
  @override
  String get hcGekoppeld =>
      "Mit Home Connect verbunden.";
  @override
  String get hcGeenMachines =>
      "Home Connect zeigt keine Waschmaschine, keinen Trockner und keinen Geschirrspüler.";
  @override
  String get hcKiesMachine =>
      "Welches Gerät ist das?";
  @override
  String get hcNietGekozen =>
      "Noch nicht gewählt. Tippe zum Wählen.";
  @override
  String get hcOntkoppelVraag =>
      "Der Schlüssel von Home Connect wird von diesem Handy gelöscht. Deine Geräte merken nichts davon. Die Erlaubnis, die du gegeben hast, bleibt bei Home Connect bestehen, bis du sie dort zurückziehst.";
  @override
  String hcKlaarOm(String tijd) =>
      "Fertig um $tijd (laut deinem Gerät)";
  @override
  String hcStartOm(String tijd) =>
      "Start um $tijd (laut deinem Gerät)";
  @override
  String hcNaAdvies(String duur) =>
      "Das ist $duur später als empfohlen.";
  @override
  String hcVoorAdvies(String duur) =>
      "Das ist $duur vor der Empfehlung.";
  @override
  String get hcZoalsAdvies =>
      "Das ist genau die Empfehlung.";
  @override
  String get hcGeenEindtijd =>
      "Dein Gerät hat noch keine Endzeit.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Endzeit auf $tijd stellen";
  @override
  String hcZetStarttijd(String tijd) =>
      "Startzeit auf $tijd stellen";
  @override
  String get hcBevestigTitel =>
      "Gerät einstellen?";
  @override
  String hcBevestigEind(String tijd) =>
      "Dein Gerät startet das gewählte Programm später und ist um $tijd fertig.";
  @override
  String hcBevestigStart(String tijd) =>
      "Dein Geschirrspüler startet das gewählte Programm um $tijd.";
  @override
  String get hcInstellen =>
      "Einstellen";
  @override
  String get hcNietVerbonden =>
      "Dein Gerät ist gerade nicht mit Home Connect verbunden.";
  @override
  String get hcBedieningUit =>
      "Schalte am Gerät die Fernsteuerung ein.";
  @override
  String get hcStartUit =>
      "Schalte am Gerät den Fernstart ein. Er bleibt etwa 24\u00A0Stunden an.";
  @override
  String get hcLokaalBezig =>
      "Das Gerät wird gerade an den Tasten bedient. Versuch es gleich noch einmal.";
  @override
  String get hcNietKlaar =>
      "Dein Gerät ist nicht startbereit. Schalte es ein und mach die Tür zu.";
  @override
  String get hcGeenProgramma =>
      "Wähle zuerst ein Programm am Gerät.";
  @override
  String get hcGelukt =>
      "Geschafft. Dein Gerät ist eingestellt.";
  @override
  String hcFout(String tekst) =>
      "Home Connect meldet: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect ist gerade nicht erreichbar. Versuch es später noch einmal.";
  @override
  String get hcOpnieuwKoppelen =>
      "Die Verbindung geht nicht mehr. Verbinde Home Connect neu.";
  @override
  String get hcVernieuw =>
      "Neu lesen";
  @override
  String get hcStaatWacht =>
      "Dein Gerät wartet jetzt auf die Startzeit.";
  @override
  String get hcStaatDraait =>
      "Dein Gerät läuft jetzt.";
  @override
  String get hcGeenStarttijd =>
      "Dein Gerät meldet noch keine Startzeit. Schau am Gerät nach, ob die Zeit eingestellt ist.";
  @override
  String get hcNietInAccount =>
      "Dieses Gerät ist nicht mehr in deinem Home-Connect-Konto.";
  @override
  String hcVoegEerstToe(String machines) =>
      "In Home Connect: $machines. Füge sie zuerst in der App bei deinen Geräten hinzu.";
  @override
  String get hcOpslagSlot =>
      "Der sichere Speicher deines Handys ist gerade nicht lesbar. Entsperre dein Handy und versuche es noch einmal.";
  @override
  String get hcOntkoppelTitel =>
      "Trennen?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: deine Waschmaschine, dein Trockner oder Geschirrspüler (nur Testversion)";
  @override
  String get onlineStuurtHomeConnect =>
      "Gesendet: dein Schlüssel von Home Connect, und die Zeit, wenn du sie einstellst.";
  @override
  String liveOver(String kw) =>
      "Gerade $kw\u00A0kW Überschuss: ein guter Moment, etwas einzuschalten.";
  @override
  String liveVanNet(String kw) =>
      "Gerade beziehst du $kw\u00A0kW aus dem Netz.";
  @override
  String livePanelen(String kw) =>
      "Deine Module liefern gerade $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Dein Auto lädt gerade mit $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Deine Autos laden gerade zusammen mit $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Das Laden kommt gerade aus dem Netz, in einer teuren Stunde.";
  @override
  String get liveWachtAlsHetKan =>
      "Deine Module liefern gerade viel weniger als erwartet. Warte, wenn es geht.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Jetzt gemessen: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Dein Speicher ist zu ${percent(pct)} voll.";
  @override
  String get liveBatterijVol =>
      "Speicher voll: Was du jetzt einschaltest, kommt von der Sonne.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Diagramme";
  @override
  String get grafiekStroom =>
      "Strom";
  @override
  String get grafiekGisteren =>
      "Gestern";
  @override
  String get grafiekZon =>
      "Sonne, gemessen";
  @override
  String get grafiekZonVerwacht =>
      "Sonne, erwartet";
  @override
  String get grafiekVanNet =>
      "Aus dem Netz";
  @override
  String get grafiekNaarNet =>
      "Ins Netz";
  @override
  String get grafiekHuis =>
      "Haus";
  @override
  String get grafiekHuisUitleg =>
      "Das Haus ist berechnet: Netz plus Sonne plus Speicher.";
  @override
  String get grafiekBesteUren =>
      "Beste Stunden";
  @override
  String get grafiekPrijzen =>
      "Strompreise";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Höher ist teurer. Beträge siehst du, wenn du deinen eigenen Preis pro kWh einträgst.";
  @override
  String get grafiekPrijsOnderNul =>
      "Unter der Linie liegt der Preis unter null.";
  @override
  String get grafiekBatterij =>
      "Speicher";
  @override
  String get grafiekApparaten =>
      "Geräte";
  @override
  String get grafiekAuto =>
      "Auto laden";
  @override
  String get grafiekWarmtepomp =>
      "Wärmepumpe";
  @override
  String get grafiekPerDag =>
      "Pro Tag";
  @override
  String get grafiek7Dagen =>
      "7 Tage";
  @override
  String get grafiek30Dagen =>
      "30 Tage";
  @override
  String get grafiekAlleenOpen =>
      "Gemessen, während die App offen war.";
  @override
  String get grafiekGeenMeting =>
      "Gemessene Diagramme erscheinen, sobald du einen Zähler, Wechselrichter oder Speicher verbindest.";
  @override
  String get grafiekNogNiets =>
      "Noch nichts zu zeigen.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sonne: Höchstwert $kw um $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Aus dem Netz $vanNet, ins Netz $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Speicher jetzt $nu, niedrigster Stand $laag, höchster Stand $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: Höchstwert $kw, heute $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sonne $zon, aus dem Netz $vanNet, ins Netz $naarNet.";
  @override
  String get grafiekNu =>
      "Jetzt";
  @override
  String get grafiekGoedkoopsteUur =>
      "Günstigste Stunde";
  @override
  String get grafiekDeelsGemeten =>
      "Teilweise gemessen";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct selbst genutzt";
  @override
  String get grafiekGemiddeldPerDag =>
      "Durchschnitt pro Tag";
  @override
  String get grafiekGemiddeld =>
      "Durchschnitt";
  @override
  String get grafiekSamenVandaag =>
      "Gesamt heute";
  @override
  String get grafiekTotNu =>
      "Bisher";
  @override
  String get grafiekNietGemeten =>
      "Nicht gemessen";
  @override
  String get grafiekToonTabel =>
      "Als Tabelle zeigen";
  @override
  String get grafiekVerbergTabel =>
      "Tabelle ausblenden";
  @override
  String get grafiekKTijd =>
      "Zeit";
  @override
  String get grafiekKDag =>
      "Tag";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Gemessen von deinem $bron um $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Solange du saldierst, bringt die Uhrzeit kein Geld."
        : "Solange du saldierst, ist Selbstverbrauch nur die Einspeisekosten wert: ${approx(kosten)} pro kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Ab $vanaf ist Selbstverbrauch ${approx(later)} pro kWh mehr wert als Einspeisen.";
  }
  @override
  String opDag(int weekday) => const ['am Montag', 'am Dienstag', 'am Mittwoch', 'am Donnerstag', 'am Freitag', 'am Samstag', 'am Sonntag'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Dein Handy blockiert Benachrichtigungen von SunMoment.";
  @override
  String get betalingNogVerwerkt => "Deine Zahlung wird noch bearbeitet. Das kann etwas dauern.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Du musst nicht noch einmal bezahlen. Tippe später auf „$opnieuwKijken“.";
  @override
  String get opnieuwKijken => "Erneut prüfen";
  @override
  String get winkelBezig => "Wird bearbeitet, einen Moment …";
  @override
  String get terugbetaaldTekst => "Die Vollversion ist aus: Der Store zeigt deinen Kauf nicht mehr. Das passiert nach einer Rückerstattung oder wenn im Store ein anderes Konto angemeldet ist.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Heute spielt die Uhrzeit keine Rolle mehr.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Morgen günstig: $venster.";
  @override
  String get geenWeerbericht => "Keine Wettervorhersage";
  @override
  String get geenWeerberichtTekst => "Klappt es gleich wieder, siehst du deinen Moment.";
  @override
  String get meldTochThuistijd => "Trotzdem melden, nach der Uhr zu Hause";
  @override
  String meldingenTijdThuis(String plaats) => "Benachrichtigungen kommen nach der Ortszeit von $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Ab morgen wird deine Batterie knapp. Wasch lieber heute." : "Ab morgen wird deine Batterie knapp.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Ab morgen: $woord bis einschließlich ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "Die Sonne geht hier in diesen Tagen nicht auf.";
  @override
  String get gebruikGoedkopeUren => "Nutze die günstigen Stunden.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Warte bis morgen." : "Warte bis ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Muss es heute sein? $venster." : "Muss es morgen sein? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen Tage gratis, danach einmal bezahlen, wenn du willst.";
  @override
  String get kiesEerstPlaats => "Wähle zuerst deinen Ort.";
  @override
  String get kiesPlaatsUitLijst => "Tippe in der Liste auf deinen Ort.";
  @override
  String get zonVoorbijVandaag => "Die Sonne ist für heute vorbei.";
  @override
  String get zonnigsteUrenVoorbij => "Die sonnigsten Stunden von heute sind vorbei.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Noch $days Tag gratis', other: 'Noch $days Tage gratis');
  @override
  String get weerKort => "Wetter: Deutscher Wetterdienst (DWD)";
  @override
  String get prijsRedenMinstDuur => "Der günstigste Zeitpunkt, der passt.";
  @override
  String get jaMeldHetMe => "Ja, sag mir Bescheid";
  @override
  String get eenPrijsAnders =>
      "Ein anderer Vertrag? Hier ändern.";
  @override
  String get alElders => "Nutzt du SunMoment schon woanders?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Am günstigsten";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Hast du diesen Tarif: $naam? Günstig: $uren.";
  @override
  String get landVraagDureUren =>
      "Kostet Strom bei dir zu festen Zeiten mehr?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Morgen weniger Sonne.";
  @override
  String get rekenhulpTitel => "Was ist dein eigener Strom wert?";
  @override
  String get rekenhulpUitleg => "Gib ein, was eine kWh aus dem Netz kostet und was du für eine eingespeiste kWh bekommst. Dann siehst du, was eine kWh von deinem eigenen Dach wert ist.";
  @override
  String get zelfGebruikGeenWinst => "Bei deinem Tarif bringt Selbstverbrauch kein Geld. Die Uhrzeit spielt keine Rolle.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Hier bringt dein Solarstrom mehr, wenn du ihn einspeist. Darum stehen deine Geräte in den günstigsten Stunden, nicht in der Sonne.";
  @override
  String get boilerOpPrijs =>
      "Warmwasser: Lass es in den günstigsten Stunden aufheizen, nicht in der Sonne. Dein Solarstrom bringt mehr, wenn du ihn einspeist.";
  @override
  String get zonGelijkPrijsTelt =>
      "Hier bringt dein Solarstrom mindestens gleich viel, wenn du ihn einspeist. Darum stehen deine Geräte in den günstigsten Stunden, nicht in der Sonne.";
  @override
  String get boilerOpPrijsGelijk =>
      "Warmwasser: Lass es in den günstigsten Stunden aufheizen, nicht in der Sonne. Dein Solarstrom bringt mindestens gleich viel, wenn du ihn einspeist.";
  @override
  String get zonAllesVerkocht =>
      "Dein ganzer Solarstrom wird verkauft. Was du zu Hause verbrauchst, kommt aus dem Netz. Die Uhrzeit spielt für deine Rechnung keine Rolle.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Hier bringt eingespeister Strom mehr, als Strom aus dem Netz kostet. Schalte deine Geräte lieber ein, wenn keine Sonne auf deine Module scheint, zum Beispiel nach Sonnenuntergang${rond == null ? '' : ' (gegen $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Lieber nach Sonnenuntergang';
  @override
  String autoMorgenZon(String kwh) =>
      "Morgen gibt dein Dach dem Auto etwa $kwh\u00A0kWh. Lade heute Nacht nur, was du morgen früh brauchst.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "E-Bike", 'laptop' => "Laptop", 'phone' => "Handy oder Powerbank", 'tools' => "Akkus von Werkzeug", 'mower' => "Mähroboter", _ => id };
  @override
  String get kleineApparatenVraag => "Was lädst du gern mit Sonnenstrom?";
  @override
  String get kleineApparatenUitleg => "Auf „Heute“ siehst du dann, wann deine Module genug dafür liefern. Die Leistung jedes Ladegeräts ist eine Schätzung.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Von $van bis $tot liefern deine Module genug für: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkonkraftwerk";
  @override
  String get salderenKlopt => "Stimmt";
  @override
  String get salderenAnders => "Bei mir ist es anders";
  @override
  String get salderenToch => "Möchtest du deine Geräte trotzdem mit deiner eigenen Sonne laufen lassen?";
  @override
  String get salderenDagzinAan => "Besten Zeitpunkt zeigen";
  @override
  String get huisgenootVraag => "Wohnst du nicht allein? Verbinde deinen Haushalt: Dann seht ihr alle, was schon läuft.";
  @override
  String get autoThuisVraag => "Wann steht das Auto tagsüber zu Hause?";
  @override
  String get autoAlleenWeekend => "Nur am Wochenende";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Heute wenig Sonne. Warte bis $dag." : "Morgen wenig Sonne. Warte bis $dag.";
  @override
  String batterijNietGerekend(String waar) => "Ohne Heimspeicher gerechnet. Hast du einen? Trag ihn ein unter $waar.";
  @override
  String salderenZin(String plaats) =>
      "In $plaats wird meist saldiert: Was du einspeist, wird mit dem verrechnet, was du beziehst. Die Uhrzeit ändert dann wenig an deiner Rechnung.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Wann möchtest du es hören?';
  @override
  String get wanneerOchtend => 'Am Morgen';
  @override
  String get wanneerAvond => 'Am Abend davor';
  @override
  String get wanneerMoment => 'Wenn es so weit ist';
  @override
  String get wanneerAllebei => 'Morgens und am Abend davor';
  @override
  String get wanneerMomentUitleg => 'Der Hinweis kommt, wenn das Gerät an sein soll.';
  @override
  String get kanaalDag => 'Tageshinweis';
  @override
  String get kanaalDagUitleg => 'Der beste Moment für deine Geräte';
  @override
  String get stilVraag => 'Die App hat sich eine Weile nicht gemeldet, weil du sie nicht geöffnet hast. Warst du weg?';
  @override
  String get stilTerug => 'Ja, ich bin zurück';
  @override
  String get stilGeen => 'Lieber keine Benachrichtigungen';
  @override
  String get ietsAnders => 'Etwas anderes?';
  @override
  String get balkonsetTelt => 'Auch ein Balkonkraftwerk zählt.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Heute wenig Sonne. Günstig: $venster.' : 'Morgen wenig Sonne. Günstig: $venster.';
  @override
  String get proefVoorbijGrijs => 'Dein Testzeitraum ist vorbei. Heute verpasst du nichts: Es gibt wenig Sonne.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => false;
  @override
  String redenZon(String window) => 'Sonne $window.';
  @override
  String redenWisselend(String window) => 'Teils sonnig: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Später einstellen? Wähle die Stufe, mit der das Gerät gegen $tijd startet.';
  @override
  String laatRondStarten(String tijd) => 'Gegen $tijd starten lassen';
  @override
  String get timerWeetNietUitleg =>
      'Du weißt nicht, welchen Timer dein Gerät hat. Die App sagt, wann es starten soll.';
  @override
  String regelTimerAanname(String uren) =>
      'Die App geht von einem Timer aus, der höchstens $uren im Voraus reicht.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mehr';
  @override
  String get grpPlaatsPanelen => 'Ort und Solaranlage';
  @override
  String get grpMeldingenThuis => 'Benachrichtigungen und Zuhause';
  @override
  String get tipsTitel => 'Tipps';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Hier bekommst du für deinen Solarstrom mehr, als Strom aus dem Netz kostet. Selbst verbrauchen bringt dann kein Geld. Darum zeigt die App keinen Betrag.';
  @override
  String get maandBlokken =>
      'Hier hängt dein Preis davon ab, wie viel Strom du im Monat verbrauchst, nicht von der Uhrzeit.';
  @override
  String get gratisTot24Kwh =>
      'In diesen Stunden sind höchstens 24\u00A0kWh pro Tag gratis. Darüber zahlst du den günstigsten Preis der anderen Stunden. Schau in deinen Vertrag.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Du saldierst noch bis $jaar. Bis dahin ändert der Zeitpunkt wenig an deiner Rechnung. Danach: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Du saldierst noch bis $jaar. Trag bei der Einspeisevergütung ein, was dein Anbieter pro kWh für eingespeisten Strom zahlt. Das zählt ab $jaar. Du weißt es nicht? Lass das Feld leer.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} verbraucht";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Davon $kwh zusätzlich durch den Zeitpunkt";
  @override
  String waaromGebruikt(String kwh) =>
      "Dieser Durchgang verbraucht $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Schaltest du ihn jetzt ein, läuft er ganz mit Sonne."
      : pct >= 50
          ? "Schaltest du ihn jetzt ein, läuft er größtenteils mit Sonne."
          : "Schaltest du ihn jetzt ein, läuft er teilweise mit Sonne.";
  @override
  String get faqTitel =>
      "Häufige Fragen";
  @override
  String get faqNietErbij =>
      "Deine Frage ist nicht dabei? Schick uns eine Nachricht.";
  @override
  String get faqAlleenEngels =>
      "";
  @override
  String get aannameThuis =>
      "Die App geht davon aus, dass tagsüber jemand zu Hause ist.";
  @override
  String kloptNietPad(String a, String b) =>
      "Stimmt das nicht? Ändere es unter $a → $b.";
  @override
  String get perWeekAanname =>
      "Das sind übliche Werte; du hast sie nicht selbst eingetragen. Stimmt es nicht? Tippe auf „$voorstelAanpassen“.";
  @override
  String get perWeekUitleg =>
      "Mit diesen Zahlen wählt die App für jedes Gerät die sonnigsten Tage der Woche. Der Plan von heute ändert sich dadurch nicht. Ein Strich (–) heißt: noch keine Zahl, also kein Wochenvorschlag für dieses Gerät.";
  @override
  String get tijdAanpassen =>
      "Zeit ändern";
  @override
  String get anderMoment =>
      "Zu einer anderen Zeit gestartet";
  @override
  String get anderMomentUitleg =>
      "Wähle die Zeit. Die App zählt die Sonne dieses Moments.";
  @override
  String dagMeesteZon(String venster) =>
      "Meiste Sonne gegen $venster.";
  @override
  String get dagPlanKomt =>
      "Den Plan mit Zeiten gibt es am Tag davor, unter „$morgen“.";
  @override
  String get zonKaartWaarom =>
      "Ohne Module ändert die Sonne nichts an deiner Rechnung. Ob es regnet, weiß die App nicht.";
  @override
  String get plaatsGeenPostcode =>
      "Die Suche nach Postleitzahl geht nicht. Tippe den Namen deines Ortes oder eines größeren Ortes in der Nähe.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: auf einem Flachdach, schräg auf einem Gestell. $dakPlatLiggend: Die Module liegen wirklich flach.";
  @override
  String widgetStart(String tijd) =>
      "Start $tijd";
  @override
  String get eenHuisgenoot =>
      "jemand aus deinem Haushalt";
  @override
  String get terugOpDieTelefoon =>
      "Zurücknehmen geht nur auf dem anderen Handy.";
  @override
  String get zelfInvullen =>
      "Nein, selbst ausfüllen";
  @override
  String get proefAppleVraagt =>
      "Apple bittet dich danach, einen kostenlosen Kauf zu bestätigen. Du zahlst nichts.";
  @override
  String proefStartIosLater(int dagen) =>
      "Auf iPhone und iPad startest du den Testzeitraum selbst, mit der Schaltfläche „${proefStartKnop(dagen)}“ unter $instellingen → $volledigTitel. Es wird nie automatisch etwas abgebucht.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Schreib uns über $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Vollversion ansehen";
  @override
  String get typJePlaats =>
      "Ort eintippen";
  @override
  String get geenGpsRegel =>
      "Die App fragt nicht nach deinem Standort. Gib einfach deinen Ort ein.";
  @override
  String get huisgenootStart =>
      "Nutzt jemand im Haushalt SunMoment schon? Code scannen oder einfügen";
  @override
  String get huisgenootStartGeen =>
      "Du bist verbunden. Die Einstellungen aus deinem Haushalt sind noch nicht da. Beantworte die Fragen hier.";
  @override
  String get huisgenootStartOffline =>
      "Kein Internet. Versuch es später noch mal oder beantworte die Fragen selbst.";
  @override
  String herinnerMeOm(String tijd) =>
      "Erinnere mich um $tijd Uhr";
  @override
  String herinneringGezet(String tijd) =>
      "Du bekommst um $tijd Uhr eine Benachrichtigung.";
  @override
  String get gewoneDagLabel =>
      "Keine Wettervorhersage: Das ist ein gewöhnlicher Tag in dieser Jahreszeit.";
  @override
  String get verwachtingTeOud =>
      "Deine letzte Vorhersage ist älter als drei Tage und wird nicht mehr verwendet.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer auf $uren · fertig gegen $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer auf $uren · Start gegen $tijd";
  @override
  String get andersMenu =>
      "Andere Zeit";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Heute kein Hinweis: Das stimmt so. An einem Tag mit genug Sonne meldet sich die App wieder."
          : "Heute kein Hinweis: Das stimmt so. Die App meldet sich wieder am ersten Tag mit genug Sonne. Voraussichtlich: $dag.";
  @override
  String get exportWeetJe =>
      "Weißt du, wie viel Strom du letztes Jahr eingespeist hast? Dann rechnet die App genauer.";
  @override
  String get invullen =>
      "Eintragen";
  @override
  String get welkomKlein =>
      "Kein Konto · ein paar kurze Fragen";
  @override
  String get instellingenBewaard =>
      "Deine Einstellungen sind gespeichert.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Um diese Zeit scheint viel Sonne auf deine Module. Dann läuft dieser Durchgang ${bijnaAlles ? 'fast ganz' : 'zu einem großen Teil'} mit deinem eigenen Strom.";
  @override
  String dagKortTegel(DayVerdict v) => switch (v) {
        // Review 9 #6 (R9B): Flutter draws no hyphen at a soft hyphen.
        DayVerdict.wisselend => 'teils sonnig',
        _ => dagKort(v),
      };
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Mir fehlt Folgendes (setze ein x in die Klammern):\n[ ] Stundenpreise in meinem Land\n[ ] Laden des Heimspeichers aus dem Netz\n[ ] etwas anderes:\n";
  @override
  String get huisNogEenTelefoon =>
      "Noch ein Handy verbinden";
  @override
  String get huisWatGedeeld =>
      "Was wird geteilt?";
  @override
  String get huisTelefoonNaam =>
      "Wie heißt dieses Handy?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Nur dein Haushalt sieht diesen Namen. Zum Beispiel: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Verbunden mit: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Auf diesem Handy noch zu tun";
  @override
  String get nieuweTelefoonUitleg =>
      "Ein paar Dinge kommen nicht mit der Datei mit. Erledige sie hier.";
  @override
  String get nieuweTelefoonHuis =>
      "War dein Haushalt verbunden? Trenne zuerst dein altes Handy, wenn das noch geht. Verbinde dann dieses Handy neu.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Dieses Handy verbinden";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Ab ${datumKort(eind)} bekommst du weniger für Strom, den du einspeist. Dann hilft dir diese App am meisten.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "Strom ist ${isToday ? 'heute' : 'morgen'} $venster viel teurer als sonst.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Heute' : 'Morgen'} macht die Uhrzeit kaum einen Unterschied.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Zwischen $van und $tot kostet dich Einspeisen Geld. Verbrauche dann möglichst viel selbst.";
  @override
  String get uurWilIk =>
      "Sag uns, dass du das möchtest";
  @override
  String get contractCheckAuto =>
      "Das Auto zählt nicht mit. Es macht bei dir wahrscheinlich den größten Unterschied.";
  @override
  String get contractCheckGroot =>
      "Der Heimspeicher und die Wärmepumpe zählen nicht mit. Das Ergebnis gilt nur für Waschmaschine, Geschirrspüler und Trockner.";
  @override
  String get tariefStaatOp =>
      "Steht auf deiner Abrechnung.";
  @override
  String tariefResultaat(String gap) =>
      "Selbst verbrauchen ist jetzt ${approx(gap)} pro kWh mehr wert als einspeisen.";
  @override
  String get exportPerUur =>
      "Ich bekomme jede Stunde einen anderen Preis für eingespeisten Strom";
  @override
  String get exportPerUurUitleg =>
      "Die App rechnet dann pro Stunde mit dem Börsenpreis. Gebühren oder Aufschläge deines Anbieters kennt die App nicht: Der Betrag ist eine Schätzung. Bekommst du einen festen Preis für eingespeisten Strom, zum Beispiel die feste Einspeisevergütung? Dann lass das aus.";
  @override
  String get uurTerugGeenBedrag =>
      "Du bekommst jede Stunde einen anderen Preis für eingespeisten Strom. Die App kann den Betrag nur für heute ausrechnen, mit den Preisen von heute und deinem eigenen Preis pro kWh. Darum siehst du hier kWh und keinen Betrag.";
  @override
  String somUurTerug(String gap) =>
      "Du bekommst jede Stunde einen anderen Preis für eingespeisten Strom. Die App vergleicht mit einer gewöhnlichen Tageszeit: dein eigener Preis im Tagesschnitt minus der Börsenpreis in den sonnigen Stunden, gewichtet nach der Sonne in dieser Zeit. Heute sind das $gap pro kWh. Gebühren deines Anbieters für das Einspeisen kennt die App nicht.";
  @override
  String get tariefKostenHoe =>
      "Wie zahlst du Einspeisekosten?";
  @override
  String get tariefKostenPerKwh =>
      "Pro kWh";
  @override
  String get tariefKostenVast =>
      "Fester Betrag pro Monat oder Staffel";
  @override
  String get tariefKostenVastUitleg =>
      "Einen festen Betrag zählt die App nicht pro Durchgang mit: Eine Wäsche in der Sonne ändert ihn nicht. Weniger einspeisen kann dich aber in eine niedrigere Staffel bringen.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Der Rest (${approxKwh(kwh)}) kommt aus dem Netz." : "Der Rest (${approxKwh(kwh)}): von $from bis $to.";
  @override
  String get autoOp1FaseMeer =>
      "Mit 1 Phase kommt mehr vom Dach.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'Heute' : 'Morgen'} bleibt wenig Sonne übrig. Musst du trotzdem laden? Am sonnigsten ist es von $from bis $to.";
  @override
  String get ampMinUitleg =>
      "Lässt sich der Ladestrom nicht senken? Dann wähle denselben wie oben.";
  @override
  String get autoDeelsNet =>
      "Ein Teil kommt aus dem Netz.";
  @override
  String get autoZelf =>
      "Ja, meine Wallbox regelt das selbst";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Warmwasser: Stell das Warmwasserprogramm deiner Wärmepumpe auf $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Von der App gewählt: An einem Tag mit Wettervorhersage zählt die Temperatur. Ab 18\u00A0°C rechnet die App mit nichts, bei Frost mit der vollen Leistung, dazwischen mit einem Teil.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Steht das Auto doch zu Hause? Dann von $from bis $to mit $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Dein Speicher: heute Abend ${approxKwh(kwh)}${ochtend ? ', reicht bis zum Morgen' : tot == null ? '' : ', reicht bis ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Dein Speicher ist gegen $tijd voll. Danach geht deine Sonne ins Netz: Das ist der beste Moment für deine Geräte.";
  @override
  String get accuVangtAlles =>
      "Dein Speicher wird nicht voll und fängt alles auf. Die Uhrzeit macht dann wenig aus.";
  @override
  String accuNietVol(String kwh) =>
      "Dein Speicher wird nicht voll: Deine Sonne lädt ${approxKwh(kwh)} hinein. Was du tagsüber laufen lässt, kommt direkt vom Dach.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Auto und Boiler nehmen zuerst ${approxKwh(kwh)} Sonne. Die geht nicht in deinen Heimspeicher."
          : car
              ? "Dein Auto nimmt zuerst ${approxKwh(kwh)} Sonne. Die geht nicht in deinen Heimspeicher."
              : "Dein Boiler nimmt zuerst ${approxKwh(kwh)} Sonne. Die geht nicht in deinen Heimspeicher.";
  @override
  String get omvormerGrens =>
      "Dein Wechselrichter liefert höchstens";
  @override
  String get omvormerGrensUitleg =>
      "Leer = keine Grenze. Die Leistung steht auf dem Wechselrichter oder in seiner App.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Das ist viel mehr als deine Module zusammen ($panels). Stimmt die Zahl? Ein Tippfehler zählt in jeder Vorhersage mit.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Das ist viel weniger als deine Module zusammen ($panels). Stimmt die Zahl? Die App rechnet dann an einem sonnigen Tag nie mit mehr.";
  @override
  String get basisVerbruik =>
      "Dein Haus verbraucht immer etwa";
  @override
  String leegIsAanname(String v) =>
      "Leer = $v (von der App gewählt).";
  @override
  String get avondVerbruik =>
      "Dein Haus verbraucht abends etwa";
  @override
  String get boilerVermogen =>
      "Leistung deines Boilers";
  @override
  String get ogWegVerbruik =>
      "Wenn ich weg bin, pro Tag";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Zwischen $van und $tot liefert dein Set ${approx(watt)} mehr, als dein Haus verbraucht. Guter Moment für: Laden oder ein Gerät bis $watt.";
  @override
  String get balkonAllesZelf =>
      "Was dein Set heute liefert, verbraucht dein Haus schon selbst (Kühlschrank, Router). Du musst dafür nichts planen.";
  @override
  String get aannamesTitel =>
      "Womit rechnet die App?";
  @override
  String get aannameEigen =>
      "Von der App gewählt";
  @override
  String get aannameZelf =>
      "Eingetragen";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Dein Haus ohne Geräte: $thuis, wenn jemand zu Hause ist, $weg, wenn niemand da ist und nachts.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Wechselrichter: keine Grenze eingetragen. Die App rechnet mit der Leistung deiner Module." : "Wechselrichter: höchstens $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Vom Strom deiner Module gehen ${percent(pct)} in Kabeln, im Wechselrichter und durch Schmutz auf den Modulen verloren. Das ist der Standardwert von PVGIS (Europäische Kommission).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Boiler: $kw kW, $duur pro Tag.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkonkraftwerk: keine Leistung eingetragen. Die App rechnet mit $watt. Das ist die Grenze für Balkonkraftwerke, nicht die Leistung deines eigenen Geräts."
          : "Balkonkraftwerk: höchstens $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Hier darf dein Set zusammen höchstens $watts Watt liefern.";
  @override
  String get stekkerRegelsVerschilt =>
      "Wie viel Watt erlaubt sind und ob du es selbst anschließen darfst, ist in jedem Land anders.";
  @override
  String get stekkerRegelsKnop =>
      "Regeln an deinem Wohnort ansehen";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkonkraftwerk: keine Leistung eingetragen. Die App rechnet mit $watt${usual ? ', der üblichen Größe' : ''}. Wie viel Watt erlaubt ist, ist je nach Land verschieden.";
  @override
  String get aannameBron =>
      "Zahl mit Quelle";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Tagsüber zu Hause: ${overdag == null ? 'je nach Tag verschieden' : overdag ? 'ja' : 'nein'}.${terug == null ? '' : " Wieder zu Hause gegen $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Für einen Spülgang rechnet die App mit etwa $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Für einen Trocknergang rechnet die App mit etwa $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Der Link ließ sich nicht öffnen. Die Adresse ist jetzt in deiner Zwischenablage.";
  @override
  String get controleTitel =>
      "So prüfst du es selbst";
  @override
  String get controleOpbrengst =>
      "Tagesertrag: Vergleiche mit der App deines Wechselrichters.";
  @override
  String get controleNet =>
      "Weniger Einspeisung: Schau auf deinen Zählerstand.";
  @override
  String get controleBesparing =>
      "Ersparnis: Das ist eine Schätzung. Messen kannst du sie nicht.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Was du hier änderst, wird sofort gespeichert.';
  @override
  String get planVerandertVraag =>
      'Dein Plan ändert sich. Fortfahren?';
  @override
  String get doorgaanKnop =>
      'Fortfahren';
  @override
  String gewijzigd(String wat) =>
      'Geändert: $wat';
  @override
  String get ongedaanGemaakt =>
      'Rückgängig gemacht.';
  @override
  String get paneelMinder =>
      'Ein Modul weniger';
  @override
  String get paneelMeer =>
      'Ein Modul mehr';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: einmal weniger pro Woche';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: einmal mehr pro Woche';
  @override
  String get anderDakVraag =>
      'Auch ein anderes Dach?';
  @override
  String get anderDakJa =>
      'Ja, anderes Dach';
  @override
  String get zelfdePanelen =>
      'Nein, dieselben Module';
  @override
  String get vorigeInstellingenTerug =>
      'Vorherige Einstellungen zurückholen';
  @override
  String get vorigeInstellingenUitleg =>
      'Du bekommst die Einstellungen von vor dem Übernehmen zurück. Das geht bis 24 Stunden danach.';
  @override
  String get terugzetten =>
      'Zurückholen';
  @override
  String get allesWissen =>
      'Alles löschen und neu beginnen';
  @override
  String get nietAllesGewist =>
      'Nicht alles konnte gelöscht werden. Versuch es noch einmal.';
  @override
  String get allesWissenUitleg =>
      'Deine Einstellungen und deine Ersparnis auf diesem Handy werden gelöscht. Dein Kauf bleibt.';
  @override
  String get wissenKnop =>
      'Löschen';
  @override
  String get nlVoorlichting =>
      'niederländische Verbraucherinformation';
  @override
  String get woordenlijstTitel =>
      'Begriffe erklärt';
  @override
  String get paarDagenWeg =>
      'Ich bin ein paar Tage weg…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Saldierung',
            'Strom, den du einspeist, wird mit Strom verrechnet, den du aus dem Netz nimmst.'),
        ('Einspeisekosten',
            'Kosten, die dein Anbieter für eingespeisten Strom berechnet.'),
        ('Wp und kWp',
            'Watt-Peak: was ein Solarmodul in einem Normtest bei heller Sonne liefert (1000\u00A0W/m², 25\u00A0°C). Draußen ist es meist etwas weniger, an einem kalten, klaren Tag manchmal mehr. 1\u00A0kWp sind 1000\u00A0Wp.'),
        ('Wechselrichter',
            'Das Gerät, das den Strom deiner Module für dein Haus nutzbar macht.'),
        ('Kapazitätstarif',
            'Du zahlst auch für deinen höchsten Verbrauch in einem Moment, nicht nur für die Gesamtmenge.'),
        ('Dynamischer Tarif',
            'Der Preis deines Stroms ändert sich jede Stunde oder Viertelstunde, mit dem Preis an der Strombörse.'),
        ('Einspeisevergütung',
            'Was dein Anbieter oder Netzbetreiber dir pro kWh zahlt, die du einspeist.'),
        ('Durchgang',
            'Ein Mal, dass ein Gerät läuft, zum Beispiel eine Wäsche.'),
        ('Eigene Sonne',
            'Strom von deinen eigenen Solarmodulen, den du sofort selbst verbrauchst.'),
        ('Börsenpreis',
            'Der Preis für Strom an der Strombörse, ohne Steuern und ohne die Kosten deines Anbieters.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Die Sonne ist wieder da';
  @override
  String get meldingenUit => 'Benachrichtigungen sind aus';
  @override
  String get hulpTandwiel =>
      'Mit „Einstellungen“ sind hier die Einstellungen deines Handys gemeint (das Zahnrad), nicht die von SunMoment.';
  @override
  String get hulpLaatZien =>
      'Klappt es nicht? Zeig diesen Bildschirm jemandem, der dir helfen kann.';
  @override
  String get hulpAndereTelefoons => 'Andere Handys';
  @override
  String get testNietGezien => 'Nicht gesehen?';
  @override
  String get watTeldeMee => 'Was gezählt wurde';
  @override
  String get weggehaald => 'Entfernt';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} von deinem ${balkon ? 'Balkonkraftwerk' : 'Dach'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} zusätzlich von deinem ${balkon ? 'Balkonkraftwerk' : 'eigenen Dach'} durch diesen Zeitpunkt";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Dieser Durchgang bekommt ${approxKwh(kwh)} von deinem ${balkon ? 'Balkonkraftwerk' : 'Dach'}: ${approxPercent(pct)} dessen, was er verbraucht.";
  @override
  String waaromTijdstip(String kwh) =>
      "Der Unterschied, ${approxKwh(kwh)}, kommt zusätzlich durch den Zeitpunkt. Das zählt als Ersparnis.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Diese Durchgänge verbrauchen ${approxKwh(kwh)} von den ${withKwh(over)}, die übrig sind.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "${isToday ? 'Heute' : 'Morgen'} erwartet: ${approxKwh(kwh)} von deinem Balkonkraftwerk";
  @override
  String get batterijNietOplost =>
      "Was dein Speicher nicht löst: Ist er voll, geht der Rest ins Netz. An einem grauen Tag wird er nicht voll; dann zählt die direkte Sonne. Und ein schwerer Durchgang am Abend leert ihn vor der Nacht.";
  @override
  String get batterijNetLaden =>
      "Die App rechnet noch nicht mit Laden aus dem Netz.";
  @override
  String get batterijNetLadenStand =>
      "Lädt er nachts aus dem Netz? Dann gib morgens bei „$accuStandVraag“ ein, wie voll er ist.";
  @override
  String get accuBruikbaarHulp =>
      "In der App deines Speichers heißt das oft Reserve. Reserve ${percent(10)}? Wähle ${percent(90)}. Ist die Größe schon der nutzbare Teil? Wähle ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mehr zu deinem Speicher";
  @override
  String get onlineThuisnetwerk =>
      "Die App liest deine verbundenen Geräte in deinem eigenen Heimnetz aus, solange die App offen ist. Das läuft nicht über das Internet. Deshalb steht es nicht in dieser Liste.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "Speicher" : "Speicher ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "leer";
  @override
  String ogTegelLaagst(int pct) =>
      "Tiefstand ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "gegen $tijd";
  @override
  String ogRendement(int pct) =>
      "Von dem, was in deine Batterie geht, kommen etwa ${percent(pct)} zurück. Die Zahl stammt von einem Hersteller von Lithiumbatterien (Tesla Powerwall 3, Datenblatt 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Von dem, was in deine Bleibatterie geht, kommen etwa ${percent(pct)} zurück. Die Zahl stammt aus einer Studie für das US-Energieministerium (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Von der App gewählt: Ohne Sonne braucht dein Haus abends $avondKw\u00A0kW und nachts $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Deine Wärmepumpe zählt auch nach der Sonne dazu: etwa $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Mit deinem Heimspeicher zählt als Ersparnis: was dein Haus weniger aus dem Netz holt als mit dem Durchgang zu einem normalen Zeitpunkt (Start zwischen $van und $tot). Die App rechnet das pro halbe Stunde aus, mit deinem Speicher.";
  @override
  String get geldBatterijOnbekend =>
      "Du hast einen Heimspeicher, aber die App weiß nicht, wie groß er ist. Darum steht hier kein Betrag. Trag die Größe unter $instellingen → $grpPlaatsPanelen → $grpDak ein; dann rechnet die App mit deinem Speicher.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Nicht nötig";
  @override
  String timerZetVanaf(String tijd) =>
      "Stell den Timer ab $tijd Uhr.";
  @override
  String nuNietsMelding(String tijd) =>
      "Jetzt musst du nichts tun. Um $tijd Uhr bekommst du eine Benachrichtigung.";
  @override
  String get landGewijzigdPrijzen =>
      "Land geändert. Deine Preise wurden gelöscht.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Diese Übersetzung ist noch nicht geprüft. Fehler gesehen? Melde ihn.';
  @override
  String get nogNietNagekeken => 'noch nicht geprüft';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Alles inklusive zahlst du dann im Schnitt $prijs pro kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Alles inklusive bekommst du dann sogar Geld: im Schnitt $prijs pro kWh.";
  @override
  String get autoNaApparaten =>
      "Starte das Laden, wenn deine anderen Geräte fertig sind, nicht gleichzeitig.";
  @override
  String get uurprijsGeenBedrag =>
      "Mit Stundenpreisen ist eine kWh jede Stunde etwas anderes wert. Die App kennt diese Preise für deinen Ort noch nicht. Darum siehst du kWh und keinen Betrag.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Dein Preis während des Durchgangs, mit allem dabei: im Schnitt $prijs pro kWh. Zu einem gewöhnlichen Zeitpunkt ($van–$tot) an diesem Tag: im Schnitt $gewoon.";
  @override
  String get tipEigenDroger =>
      "Gerechnet mit deinem Trockner (siehe $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Mit Solaranlage plant die App nach deiner eigenen Sonne: In sonnigen Stunden ist dein eigener Strom am günstigsten. An grauen Tagen schaust du in die App deines Anbieters.";
  @override
  String get uurGeenLeverancier =>
      "Die günstigen Stunden findest du in der App deines Anbieters.";
  @override
  String get uurKiesZelf =>
      "Günstige Stunden selbst wählen";
  @override
  String get salderenGestoptTitel =>
      "Die Saldierung ist beendet";
  @override
  String get salderenGestoptTekst =>
      "Solarstrom, den du selbst nutzt, ist jetzt mehr wert als Strom, den du einspeist. Trag deine neue Einspeisevergütung und deine Einspeisekosten ein, dann stimmt der Betrag.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Tage in deinem Testzeitraum, an denen die App einen Plan für dich hatte: $dagen. Du hast noch keinen Durchgang angetippt. Deshalb wurde keine Ersparnis gezählt.";
  @override
  String get nooitVanzelf =>
      "Du musst nichts tun. Es wird nie automatisch etwas abgebucht.";
  @override
  String get koopGratisDal =>
      "Kostenlos bleibt: die günstigen Stunden von heute.";
  @override
  String koopVia(String winkel) =>
      "Du zahlst einmal über $winkel. Kein Abo: Nichts verlängert sich automatisch.";
  @override
  String get proefWinkelWeg =>
      "Der App Store antwortet gerade nicht. Deshalb kann der Testzeitraum noch nicht starten. Prüfe, ob du Internet hast und im App Store angemeldet bist.";
  @override
  String get herstelNogNiets =>
      "Noch kein Kauf gefunden. Versuch es in einer Minute noch einmal. Prüfe auch, ob du mit dem Account angemeldet bist, mit dem du gekauft hast.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Welche Geräte, und welcher Timer?";
  @override
  String get toonMijnPlan =>
      "Meinen Plan zeigen";
  @override
  String get timerKlaarOverUitleg =>
      "Du wählst, in wie vielen Stunden das Programm fertig ist.";
  @override
  String get timerStartOverUitleg =>
      "Du wählst, in wie vielen Stunden das Programm beginnt (Startvorwahl).";
  @override
  String get timerEindtijdUitleg =>
      "Du wählst eine Uhrzeit, zu der das Programm fertig ist.";
  @override
  String get timerGeenUitleg =>
      "Du schaltest die Maschine selbst ein. Die App sagt dir, wann.";
  @override
  String get timerHulpKnop =>
      "Wie sehe ich das an meinem Gerät?";
  @override
  String get timerHulpTitel =>
      "Wie stelle ich den Timer?";
  @override
  List<String> get timerHulpStappen => [
        "Fülle die Maschine und wähle das Programm.",
        "Drücke die Taste mit der kleinen Uhr, bis die Zahl zu dem passt, was die App sagt.",
        "Drücke Start. Die Maschine wartet und beginnt von selbst. Tippe danach in der App auf „$timerGezet“.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "So erkennst du es: Du kannst keine kürzere Zeit wählen, als das Programm dauert. Wählst du 3 Stunden, ist es in 3 Stunden fertig.";
  @override
  String get timerHerkenStartOver =>
      "So erkennst du es: Kannst du eine kürzere Zeit wählen, als das Programm dauert, zum Beispiel 1 Stunde? Dann hast du diesen Timer. Wählst du 3 Stunden, beginnt es in 3 Stunden.";
  @override
  String get timerHulpMerk =>
      "Jede Marke nennt es anders: Startvorwahl, Endzeit, Fertig in. Unsicher? Schau in die Anleitung deiner Maschine.";
  @override
  String get zoLaten =>
      "So lassen";
  @override
  String get geenMeldingen =>
      "Nein, keine Benachrichtigungen";
  @override
  String get meldingenLaterAan =>
      "Geht jederzeit unter $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Möchtest du dazu morgens einen Hinweis?";
  @override
  String get plaatsTypHint =>
      "Tippe die ersten Buchstaben";
  @override
  String get plaatsNietGevonden =>
      "Steht dein Dorf nicht dabei? Wähle den nächsten größeren Ort. Das ist genau genug.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: Heute Abend ist nichts zu tun. Stell den Timer morgen früh.';
  @override
  String get testMeldingKnop => 'Testhinweis senden';
  @override
  String testMeldingTitel(String titel) => 'Beispiel: $titel';
  @override
  String get testMeldingUitleg =>
      'Das ist ein Test: So sieht dein Morgenhinweis aus.';
  @override
  String get testMeldingGestuurd =>
      'Testhinweis gesendet. Siehst du ihn nicht? Schau bei „$hulpMelding“.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Der Testhinweis konnte nicht gesendet werden.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Zu Hause und unterwegs";
  @override
  String get stilleUrenTitel =>
      "Nicht planen, während du schläfst";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Von $from bis $to.";
  @override
  String get thuisKortIemand =>
      "Tagsüber jemand zu Hause";
  @override
  String get thuisKortWeg =>
      "Tagsüber niemand zu Hause";
  @override
  String thuisKortVanaf(String tijd) =>
      "Zu Hause ab $tijd";
  @override
  String get thuisKortPerDag =>
      "Je nach Wochentag";
  @override
  String get stilleUrenAanKort =>
      "nicht, während du schläfst";
  @override
  String wegKort(String datum) =>
      "weg bis einschließlich $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · Einspeisung $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · Einspeisung $back · Kosten $cost";
  @override
  String warmtepompKort(String kw) =>
      "Wärmepumpe: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "In Dänemark rechnet die App das Netzentgelt deines Netzbetreibers für jede Stunde selbst dazu. Trag es hier nicht ein.";
  @override
  String get allInNettariefKies =>
      "In Dänemark rechnet die App das Netzentgelt deines Netzbetreibers für jede Stunde dazu. Wähle zuerst deinen Netzbetreiber unter $instellingen → $stroomEnPrijs. Bis dahin siehst du keine Beträge.";
  @override
  String get meldingOplossen =>
      "Beheben";
  @override
  String get batterijVooraf =>
      "Dein Handy schränkt den Akkuverbrauch dieser App ein. Eine Benachrichtigung kann dann zu spät oder gar nicht kommen. Stelle den Akkuverbrauch der App auf „Nicht eingeschränkt“.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Du kannst den Testzeitraum auch später starten, wenn die Sonne zurück ist.${zon ? ' Bis dahin bleibt der sonnigste Moment von heute kostenlos.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "In deinem Testzeitraum von $dagen Tagen wurde noch kein Durchgang und kein Tipp gezählt: Es gab wenig Sonne.";
  @override
  String proefNietsGeteld(int dagen) =>
      "In deinem Testzeitraum von $dagen Tagen wurde noch kein Durchgang und kein Tipp gezählt.";
  @override
  String get thuisWisselt =>
      "Je nach Tag";
  @override
  String get thuisWisseltDagen =>
      "Tippe die Tage an, an denen tagsüber jemand zu Hause ist.";
  @override
  String get thuisWisseltMeer =>
      "Eine eigene Uhrzeit pro Tag wählst du unter $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Lieber nicht nachts?";
  @override
  String get nieuwTijden =>
      "Die App wählt deine Startzeiten jetzt genauer. Sie können deshalb anders sein, als du es gewohnt bist.";
  @override
  String get nieuwOverdagWeg =>
      "Tagsüber niemand zu Hause? Die App sagt dir jetzt, was du am besten tust, bevor du gehst, und was, wenn du heimkommst.";
  @override
  String get nieuwAutoZon =>
      "Dein Auto bekommt jetzt öfter eine Ladezeit mit deinem eigenen Solarstrom.";
  @override
  String get nieuwLangApparaat =>
      "Eine Poolpumpe oder ein anderes Gerät, das stundenlang läuft, bekommt jetzt die sonnigsten Stunden.";
  @override
  String get nieuwTimerStap =>
      "Geht dein Timer in Schritten von 2 oder 3 Stunden? Das kannst du jetzt bei deinen Geräten eintragen. Dann passt der Rat zu deinem Timer.";
  @override
  String get nieuwKoppelenZon =>
      "Neu: Verbinde deinen Zähler, Wechselrichter oder Heimspeicher, meist in deinem eigenen WLAN. Dann zeigt die App, was deine Module gerade wirklich liefern und was übrig ist.";
  @override
  String get nieuwKoppelenAccu =>
      "Neu: Verbinde deinen Wechselrichter oder Speicher, meist in deinem eigenen WLAN. Dann zeigt die App, wie voll dein Speicher gerade wirklich ist und was deine Module liefern.";
  @override
  String get nieuwKoppelenMeter =>
      "Neu: Verbinde deinen Smart Meter in deinem eigenen WLAN. Dann zeigt die App, was dein Haus gerade aus dem Netz bezieht. Nur lesen, nur zu Hause.";
  @override
  String get nieuwGrafieken =>
      "Neu unter „$meerKnop“: $grafiekTitel. Dort siehst du, was deine verbundenen Geräte gemessen haben, auch pro Tag.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Neu unter „$meerKnop“: $grafiekTitel. Dort siehst du die Strompreise von heute und die von morgen, sobald sie bekannt sind.";
  @override
  String get nieuwHuisgenoten =>
      "Handys im Haushalt verbindest du jetzt mit einer Einladung, die 10 Minuten gilt. Ein Handy, das schon verbunden ist, bestätigt das neue. Danach teilt ihr auch die verbundenen Geräte und was sie messen.";
  @override
  String get nieuwSleutels =>
      "Neu: Die Schlüssel deiner Geräte können mit in die Sicherung, verschlüsselt mit einer Passphrase, die nur du kennst. Dann musst du deine Geräte auf einem neuen Handy nicht neu verbinden.";
  @override
  String get nieuwJapan =>
      "Neu in Japan: Die App kennt jetzt die JEPX-Strompreise für dein Gebiet. Ändert sich dein Preis jede Stunde? Dann wähle „$contractUur“.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Wie groß ist dein Heimspeicher?";
  @override
  String get accuWeetNiet =>
      "Weiß ich nicht";
  @override
  String get accuZonderGrootte =>
      "Ohne die Größe schätzt die App den Abend nicht. Die Größe steht in der App oder der Anleitung deines Speichers.";
  @override
  String get accuHint =>
      "Gib die Größe ein, dann schätzt die App den Abend.";
  @override
  String get accuBruikbaar =>
      "Nutzbarer Teil";
  @override
  String get accuRendement => "Wirkungsgrad Laden und Entladen (aus dem Datenblatt)";
  @override
  String get accuVermogen =>
      "Laden und Entladen, bis";
  @override
  String accuStandaard(String v) =>
      "Weißt du es nicht? Lass es so: Die App rechnet dann mit $v.";
  @override
  String get accuStandVraag =>
      "Wie voll ist er jetzt?";
  @override
  String accuStand(int pct, String tijd) =>
      "Stand: ${percent(pct)} (um $tijd). Die App rechnet von dort aus.";
  @override
  String get accuUitlegTitel =>
      "So schätzt die App deinen Speicher";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Die App rechnet pro halbe Stunde.\n\nDein Speicher lädt nur mit Sonne, die dein Haus und die geplanten Geräte nicht nutzen, und nicht schneller als eingestellt. Ohne Sonne gibt er Strom an dein Haus: abends $avondKw\u00A0kW, nachts $nachtKw\u00A0kW (von der App gewählt). Von dem, was hineingeht, kommen etwa ${percent(rt)} zurück. Diese Zahl stammt von einem Hersteller (Tesla Powerwall 3, Datenblatt 2023); bei deinem Speicher kann sie anders sein. Weiß die App nicht, wie voll er ist, nimmt sie die Schätzung von gestern, sonst: leer um Mitternacht. Alles ist eine Schätzung.";
  @override
  String accuTot(String tijd) =>
      "Reicht bis etwa $tijd.";
  @override
  String get accuTotOchtend =>
      "Reicht bis zum Morgen.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: heute Abend aus deinem Speicher, ab $tijd";
  @override
  String accuAuto(String kwh) =>
      "Schätzung: etwa $kwh\u00A0kWh aus deinem Speicher. Was das Auto nimmt, bekommt dein Haus nachts nicht mehr.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Um Mitternacht waren etwa $kwh\u00A0kWh darin: ab dem Stand, den du angegeben hast.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Um Mitternacht waren etwa $kwh\u00A0kWh darin: die Schätzung von gestern.";
  @override
  String get accuWhyStartLeeg =>
      "Wir wissen nicht, wie voll er war: Wir nehmen an, dass er um Mitternacht leer war.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Dein Speicher: $kwh\u00A0kWh, ${percent(pct)} nutzbar, Laden und Entladen bis $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Die Sonne lädt ihn heute mit etwa $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Nach der Sonne nutzt dein Haus etwa $kwh\u00A0kWh davon (Kühlschrank, Licht).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: etwa $kwh\u00A0kWh aus deinem Speicher.";
  @override
  String accuOverzicht(String kwh) =>
      "Aus deinem Speicher für deine Geräte: etwa $kwh\u00A0kWh eigene Sonne (Schätzung).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Heute nicht eingeplant und ohne Hinweis.';
  @override
  String get alGedaanUitleg =>
      'Nicht als Ersparnis gezählt.';
  @override
  String get alGedaan =>
      'Schon erledigt';
  @override
  String get alGedaanNietGeteld =>
      'Schon erledigt. Nicht als Ersparnis gezählt.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: passt heute nicht. Zwischen $van und $tot soll nichts geplant werden.'
          : '$naam: passt morgen nicht. Zwischen $van und $tot soll nichts geplant werden.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: Heute ist niemand zu Hause, der das Gerät einschaltet.'
          : '$naam: Morgen ist niemand zu Hause, der das Gerät einschaltet.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: passt heute tagsüber nicht in die günstigen Stunden. Schalte das Gerät ein, wann es dir passt."
          : "$naam: passt morgen tagsüber nicht in die günstigen Stunden. Schalte das Gerät ein, wann es dir passt.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: heute kein Moment außerhalb der teuren Stunden.'
          : '$naam: morgen kein Moment außerhalb der teuren Stunden.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Für 3 Phasen bleibt heute zu wenig Sonne übrig: Dafür braucht es mindestens $kw.'
          : 'Für 3 Phasen bleibt morgen zu wenig Sonne übrig: Dafür braucht es mindestens $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Mit 1 Phase geht es von $van bis $tot, wenn Wallbox oder Auto das können.';
  @override
  String widgetKlaar(String tijd) =>
      'fertig $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop kann es bringen. Was es bei dir bringt, siehst du nach ein paar Wochen unter „$overzichtTitel“.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Dein Testzeitraum hat begonnen';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Die App kann dir jetzt wirklich helfen. Darum läuft ab heute dein kostenloser Testzeitraum von $dagen Tagen. Wolltest du die App nur ausprobieren? Setz deine Einstellungen ($pad) innerhalb von ${_plural(proberen, one: '$proberen Tag', other: '$proberen Tagen')} zurück, dann zählt dieser Testzeitraum nicht. Das geht einmal.';
  @override
  String avondNachtStil(String van, String tot) =>
      '„Nicht planen, während du schläfst“ ist an ($van–$tot). Darum kommt dieser Hinweis nicht: Die App plant dann nachts nichts.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '„Nicht planen, während du schläfst“ ist an ($van–$tot). Dieser Hinweis kommt nur für eine günstige Nacht außerhalb dieser Stunden.';
  @override
  String get stilleUrenAuto => 'Gilt nicht für das Auto: Es lädt leise.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, Warmwasser und Wärmepumpe';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Deine Wärmepumpe nutzt heute die Sonne selbst (${approx('$kw\u00A0kW')}). Für deine Geräte bleibt zu wenig übrig.'
          : 'Deine Wärmepumpe nutzt morgen die Sonne selbst (${approx('$kw\u00A0kW')}). Für deine Geräte bleibt zu wenig übrig.')
      : 'Deine Wärmepumpe nutzt tagsüber ${approx('$kw\u00A0kW')} der Sonne. Die Zeiten berücksichtigen das.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Nicht aktualisiert: Gerade ist ein anderes Haus aktiv.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Diese Verbindung gehört zu „$naam“. Nur solange dieses Haus aktiv ist, teilt die App Durchgänge und Einstellungen.";
  @override
  String get huisAlleenZon =>
      "Nur Durchgänge mit Sonne zählen. „Schon erledigt“ sehen auch die anderen im Haushalt, nur für heute. „Heute nicht“ bleibt bei dir. Sie sehen auch, wann du ein Gerät gestartet hast.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Einstellungen von Handy $n übernehmen";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Einstellungen übernehmen von Handy: $name";
  @override
  String get huisgenootVeranderd =>
      "Jemand im Haushalt hat etwas geändert. Übernehmen?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Auf diesem Handy anders eingestellt: $wat. Übernehmen ersetzt das auch.';
  @override
  String get huisgenootBekijken =>
      "Ansehen";
  @override
  String get pauzeSamenTitel =>
      "Pause";
  @override
  String get pauzeSamenUitleg =>
      "Eine Weile keine Benachrichtigungen. Bist du weg? Dann auch kein Plan und kein Widget. Am letzten Abend kommt der Abendhinweis für den nächsten Tag aber trotzdem.";
  @override
  String get pauzeOokPlan =>
      "Auch kein Plan und kein Widget (ich bin weg)";
  @override
  String get huisToevoegenNog =>
      "Noch ein Haus hinzufügen";
  @override
  String get jeGegevens =>
      "Neues Handy";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Die Rechenregeln sind öffentlich';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Häuser";
  @override
  String get huisToevoegen =>
      "Ein zweites Haus hinzufügen";
  @override
  String get huisToevoegenUitleg =>
      "Zum Beispiel ein Ferienhaus. Jedes Haus hat seinen eigenen Ort, eigene Module, Geräte und ein eigenes Protokoll.";
  @override
  String get huisToevoegenKnop =>
      "Hinzufügen";
  @override
  String get huisNaamDit =>
      "Name dieses Hauses";
  @override
  String get huisNaamNieuw =>
      "Name des neuen Hauses";
  @override
  String get huisNaamThuis =>
      "Zuhause";
  @override
  String get huisNaamVakantie =>
      "Ferienhaus";
  @override
  String get huisNieuwStart =>
      "Das neue Haus startet mit denselben Einstellungen, ohne Protokoll. Wähle danach in den Einstellungen ($grpPlaatsPanelen) Ort und Module dieses Hauses.";
  @override
  String huisWisselMislukt(String name) =>
      "Wechseln hat nicht geklappt. Du bleibst in $name. Bitte versuch es später noch einmal.";
  @override
  String huisWisselVraag(String name) =>
      "Zu $name wechseln? Die App startet neu mit den Einstellungen und dem Protokoll dieses Hauses.";
  @override
  String get huisWisselen =>
      "Wechseln";
  @override
  String get huisInGebruik =>
      "Aktiv";
  @override
  String get huisHernoemen =>
      "Umbenennen";
  @override
  String get huisVerwijderen =>
      "Haus entfernen";
  @override
  String huisVerwijderVraag(String name) =>
      "$name entfernen? Die Einstellungen und das Protokoll dieses Hauses werden gelöscht. Das lässt sich nicht rückgängig machen.";
  @override
  String huisOpties(String naam) =>
      "Optionen für $naam";
  @override
  String get huisAppBreed =>
      "Sprache, Benachrichtigungen und dein Kauf gelten für alle Häuser. Der Haushalt gehört zu einem Haus. Eine Datei für ein neues Handy enthält alle Häuser.";
  @override
  String batterijAvond(String kwh) =>
      "Schätzung: Nach der Sonne gibt dein Speicher etwa $kwh\u00A0kWh für den Abend ab.";
  @override
  String get batterijWhyTitel =>
      "So schätzen wir deinen Speicher";
  @override
  String get batterijWhyRendement =>
      "Von der Sonne, die hineingeht, kommen etwa 89\u00A0% zurück: Ein Teil geht beim Laden verloren, ein Teil beim Entladen. Diese Zahl stammt von einem Hersteller (Tesla Powerwall 3, Datenblatt 2023). Bei deinem Speicher kann es anders sein.";
  @override
  String get batterijWhyOnzeker =>
      "Das ist eine Schätzung: Sonne, dein echter Verbrauch und der Stand deines Speichers können abweichen.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Poolpumpe";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Ich lasse den Generator $duur laufen ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Wie lange?";
  @override
  String get ogGeneratorKw =>
      "Wie viele kW gehen in die Batterie?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Zählt an dem Tag als +$kwh\u00A0kWh, in dem Moment, in dem die Batterie am leersten ist. Es sind deine eigenen Zahlen.";
  @override
  String ogGenerator(String kwh) =>
      "Generator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "In %";
  @override
  String get ogInVolt =>
      "In Volt";
  @override
  String get ogVoltUitleg =>
      "Miss die Spannung, wenn die Batterie seit 6 Stunden weder geladen wurde noch Strom abgegeben hat. Zum Beispiel früh am Morgen, bevor Sonne auf den Modulen ist, mit so viel wie möglich ausgeschaltet. Unter Last wirkt die Batterie leerer, als sie ist. Die Tabelle ist von Trojan, für Nass-Bleibatterien bei 25\u00A0°C. Bei AGM oder Gel ist es eine Schätzung.";
  @override
  String get inAgenda =>
      "Zum Kalender hinzufügen";
  @override
  String agendaTitel(String apparaat) =>
      "$apparaat einschalten";
  @override
  String get agendaMislukt =>
      "Auf diesem Handy wurde kein Kalender gefunden.";
  @override
  String get csvKnop =>
      "Protokoll als Tabelle (CSV)";
  @override
  String get fooiUitleg =>
      "Ein Trinkgeld hilft, die Server für das Wetter, die Strompreise und das Teilen mit Mitbewohnern zu bezahlen, und die Kosten der Entwicklung selbst, etwa GitHub. So bleibt SunMoment ohne Werbung und ohne Konto, und kostenlos für alle, die nicht zahlen können. Ein Trinkgeld ist freiwillig und schaltet nichts zusätzlich frei.";
  @override
  String fooiKnop(String prijs) =>
      "Trinkgeld $prijs";
  @override
  String get fooiDank =>
      "Danke für dein Trinkgeld.";
  @override
  String get fooiMinder =>
      "Eins weniger";
  @override
  String get fooiMeer =>
      "Eins mehr";
  @override
  String get fooiAantal =>
      "Anzahl";
  @override
  String get fooiAantalInPlay =>
      "Mehr als eins? Die Anzahl wählst du im Bezahlfenster von Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Dein eigener Preis pro kWh";
  @override
  String get allInUitleg =>
      "Bei Stundenpreisen zahlst du mehr als den Börsenpreis. Gib ein, was pro kWh dazukommt, wie es auf deiner Rechnung oder in deinem Vertrag steht: Steuern und Abgaben sowie den Aufschlag deines Anbieters, beides ohne Mehrwertsteuer. Dann siehst du, was jeder Durchgang kostet, in Cent. Ohne diese Zahlen siehst du nur günstig und teuer. Leere die Felder, um deinen Preis zu löschen.";
  @override
  String get allInBelasting =>
      "Steuern und Abgaben pro kWh (ohne MwSt.)";
  @override
  String get allInOpslag =>
      "Aufschlag deines Anbieters pro kWh (ohne MwSt.)";
  @override
  String get allInBtw =>
      "MwSt.";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Beispiel: Bei einem Börsenpreis von $beurs pro kWh zahlst du $prijs pro kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag mit deinem Preis";
  @override
  String get vergelijkFormule =>
      "Durchschnitt mit deinem eigenen Preis berechnen";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Durchschnitt der $uren Stunden, die die App kennt, jede Stunde gleich gewichtet. Deine Jahresabrechnung ist genauer: Dort zählt, wann du wirklich Strom verbraucht hast.";
  @override
  String get voorproefTitel =>
      "Einspeisung pro Jahr";
  @override
  String get voorproefVeld =>
      "Im letzten Jahr eingespeiste kWh (aus deiner Jahresabrechnung)";
  @override
  String voorproefTekst(String kwh) =>
      "Du speist ${approxKwh(kwh)} pro Jahr ein.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Mit $n ${_plural(n, one: "Durchgang", other: "Durchgängen")} pro Woche mit eigener Sonne speist du ${approxKwh(kwh)} pro Jahr weniger ein. Das ist eine Schätzung.";
  @override
  String get voorproefStaffels =>
      "Manche Anbieter berechnen Einspeisekosten in Stufen (Staffeln): Ab einer bestimmten Zahl an kWh zahlst du einen höheren Betrag. Wie es bei dir ist, erfährst du bei deinem eigenen Anbieter.";
  @override
  String balkonTitel(int watt) =>
      "Was bringen $watt W auf meinem Balkon?";
  @override
  String get balkonUitleg =>
      "Nur ein Test: Deine Einstellungen ändern sich nicht. Die App rechnet mit normalen Solarmodulen von je 430\u00A0Wp. Wähle unten, wie stark dein Set ist.";
  @override
  String get balkonRechtop =>
      "Senkrecht (am Balkongeländer)";
  @override
  String get balkonSchuin =>
      "Schräg (auf dem Boden oder einem Flachdach)";
  @override
  String balkonJaar(String kwh) =>
      "In einem normalen Jahr ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Heute, mit dem aktuellen Wetter: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "So viel machen die Module. Du sparst nur bei dem, was dein Haus in dem Moment verbraucht; der Rest geht oft ohne Vergütung ins Netz.";
  @override
  String get balkonNietOpgeslagen =>
      "Das ist eine Schätzung in kWh. Es wurde nichts gespeichert. Die App rechnet mit einem Balkon ohne Schatten. Fällt Schatten darauf, ist es weniger.";
  @override
  String get stroomkaartTitel =>
      "Preis pro Stunde";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Preis pro Stunde. Günstig: $goedkoop. Teuer: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Mit deinem Preis: von ${approx(laag)} bis ${approx(hoog)} pro kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Zu Hause je Wochentag";
  @override
  String get weekroosterUitleg =>
      "Zum Beispiel montags zu Hause und mittwochs bei der Arbeit. Der Trockner und Geräte ohne Timer warten dann, bis jemand zu Hause ist.";
  @override
  String get weekroosterThuis =>
      "Zu Hause";
  @override
  String get weekroosterWegWisselt =>
      "Weg, Zeit wechselt";
  @override
  String weekroosterWegTot(String tijd) =>
      "Weg, ab $tijd zu Hause";
  @override
  String get weekroosterGelijk =>
      "Jeden Tag gleich";
  @override
  String get huisInstellingenOvernemen =>
      "Einstellungen aus dem Haushalt übernehmen";
  @override
  String get huisInstellingenVraag =>
      "Einstellungen aus deinem Haushalt übernehmen?";
  @override
  String get huisInstellingenUitleg =>
      "Ort, Dach, Geräte, Timer, Vertrag und Preise, Netzbetreiber und Auto werden so übernommen, wie sie auf dem anderen Handy sind. Deine Benachrichtigungen, deine Sprache, „$grpThuisWeg“, dein Kauf und die Verbindung bleiben, wie sie sind.";
  @override
  String get huisInstellingenKnop =>
      "Übernehmen";
  @override
  String get huisInstellingenKlaar =>
      "Einstellungen übernommen";
  @override
  String get huisInstellingenFout =>
      "Das hat nicht geklappt. Bitte versuch es später noch einmal.";
  @override
  String get huisInstellingenDelen =>
      "Dein Haushalt bekommt auch deinen Ort, dein Dach, deine Geräte, Timer, Vertrag, Preise und dein Auto, verschlüsselt, damit er sie übernehmen kann. Das passiert nie von selbst. Er sieht auch den Namen dieses Handys.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Meine Einstellungen mit Mitbewohnern teilen";
  @override
  String wegVanTot(String van, String tot) =>
      "Weg von $van bis einschließlich $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Du bist weg bis einschließlich $tot. Bis dahin kein Plan und keine Benachrichtigungen.${offGrid ? " Die App verfolgt nur die Batterie." : ""}";
  @override
  String get wegTerug =>
      "Ich bin zurück";
  @override
  String get wegWidget =>
      "Du bist weg";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Morgen bist du weg";
  @override
  String get dakPlatLiggend =>
      'Flach liegend (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Flachdach mit Ost und West? Mach zwei Teile daraus';
  @override
  String get warmtepompVraag =>
      'Wärmepumpe zum Heizen';
  @override
  String warmtepompKw(String kw) =>
      'Tagsüber im Winter ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Eine Schätzung. Im Winter braucht eine Wärmepumpe auch tagsüber Strom. Dieser Strom geht zuerst an die Wärmepumpe, also bleibt weniger Sonne für deine Geräte. An milderen Tagen rechnet die App mit weniger, an warmen Tagen mit nichts. Wie viel sie tagsüber braucht, zeigt dir vielleicht die App deiner Wärmepumpe. Warmwasser zählst du hier nicht mit. Danach fragt die App beim Warmwasserspeicher.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Heute Nacht günstig: $venster';
  @override
  String get avondmeldingNacht =>
      'Abendhinweis: günstige Nacht';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Was die App sendet";
  @override
  String get privacyKopWeer =>
      "Wetter";
  @override
  String get privacyKopHuisgenoten =>
      "Haushalt";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Kein Konto. Die App schickt uns nichts, was wir lesen können.",
        "Nur eine Feedback-Nachricht, die du selbst sendest, kommt bei uns an.",
        "Alle deine Einstellungen bleiben auf deinem Handy, außer du verbindest deinen Haushalt. Mit einem dynamischen Tarif holt dein Handy auch die Preisdatei deiner Preiszone bei Bunny.net ab.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Dein Handy fragt das Wetter selbst ab (Daten von Wetterdiensten wie dem Deutschen Wetterdienst DWD). Wie bei jeder Internetanfrage sieht die Wetterquelle deine IP-Adresse.",
        "Deine Vorhersage ist für deinen eigenen Ort gemacht. Dein Handy lädt von unseren Wetterdateien bei Bunny.net ein großes Gebiet und wählt selbst deinen Ort. So erfährt niemand, wo du wohnst. Wie bei jeder Internetanfrage sieht Bunny.net deine IP-Adresse, aber nicht deinen Ort oder deine Einstellungen.",
        "Bright Sky ist nur eine Reserve: Klappt es mit unseren eigenen Wetterdateien nicht, fragt ein Android-Handy das Wetter bei Bright Sky ab. Bright Sky bekommt dann deinen Ort, gerundet auf ein Gebiet von etwa 10 km. Nicht auf iPhone und iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Nur wenn du deinen Haushalt verbindest.",
        "Dann gehen deine Liste, welches Gerät du wann gestartet hast, und die Einstellungen deines Hauses (Ort, Dach, Geräte, Vertrag) verschlüsselt über unser kleines Skript bei Bunny.net. Außerdem geht mit, welches Gerät du heute als „Schon erledigt“ markiert hast. Das zählt nie als Ersparnis.",
        "Wir können sie nicht lesen. Jemand aus dem Haushalt übernimmt deine Einstellungen nur mit einem Knopf, nie von selbst.",
      ];
  @override
  String get privacyAllesLezen =>
      "Alles lesen";
  @override
  String get beloftesKop =>
      "Versprechen, die du prüfen kannst";
  @override
  String get belofteAccount =>
      "Kein Konto";
  @override
  String get belofteAccountCheck =>
      "Du legst bei uns kein Konto an und meldest dich nie bei uns an.";
  @override
  String get belofteTracking =>
      "Kein Tracking";
  @override
  String belofteTrackingCheck(String online) =>
      "Unter „$online“ siehst du die letzten Anfragen der App und wohin sie gingen.";
  @override
  String get belofteData =>
      "Deine Daten gehören dir";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: alle deine Daten in einer Datei.";
  @override
  String get belofteSom =>
      "Jede Ersparnis hat eine Rechnung";
  @override
  String get belofteSomCheck =>
      "Tippe auf das (i) neben einer Ersparnis.";
  @override
  String get belofteOnafhankelijk =>
      "Unabhängig";
  @override
  String get belofteOnafhankelijkCheck =>
      "Keine Absprachen mit Energieversorgern. Keine Werbung, kein Abo.";
  @override
  String get helpVerbeterenTitel =>
      "Hilf, SunMoment zu verbessern";
  @override
  String get helpVerbeterenKort =>
      "Sende ein paar Zahlen, die du vorher selbst ansehen kannst";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment hat keine Tracking-Software. Möchtest du helfen? Dann sende diese Zahlen. Du siehst sie unten genau so, wie sie in die Mail kommen. Nichts wird automatisch gesendet: Du sendest die Mail selbst und kannst vorher etwas löschen.";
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
      "Alles ist für dich kostenlos";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Du hast keine Solarmodule und zahlst den ganzen Tag denselben Preis. Dann gibt es nichts freizuschalten: Alles in der App bleibt kostenlos. Kommen Module, günstige Stunden oder Stundenpreise dazu, kannst du hier selbst den kostenlosen Testzeitraum von $dagen Tagen starten."
      : "Du hast keine Solarmodule und zahlst den ganzen Tag denselben Preis. Dann gibt es nichts freizuschalten: Alles in der App bleibt kostenlos. Kommen Module, günstige Stunden oder Stundenpreise dazu, beginnt dann der kostenlose Testzeitraum von $dagen Tagen.";
  @override
  String get koopMens =>
      "Dein Kauf bezahlt die Wettervorhersagen und hält die App frei von Werbung, ganz ohne SunMoment-Konto.";
  @override
  String get vergelijkEenUitleg =>
      "Du zahlst den ganzen Tag denselben Preis. Würde dir ein Tarif mit günstigen Stunden Geld sparen? Gib die Preise eines Angebots ein, das du selbst gefunden hast.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Dein Preis jetzt: $prijs pro kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Preis in den günstigen Stunden, alles inklusive";
  @override
  String get vergelijkDuur =>
      "Preis in den teuren Stunden, alles inklusive";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Gib zuerst deinen eigenen Preis pro kWh ein. Dann kann die App vergleichen.";
  @override
  String get vergelijkEenAltijd =>
      "Mit diesen Preisen ist dein eigener Preis immer günstiger.";
  @override
  String get vergelijkUrenAltijd =>
      "Mit diesen Preisen ist ein Tarif mit günstigen Stunden immer günstiger. Sogar sein Preis in den teuren Stunden liegt unter deinem eigenen Preis.";
  @override
  String vergelijkDrempel(int procent) =>
      "Günstige Stunden sparen erst Geld, wenn du mehr als ${percent(procent)} deines Stroms in den günstigen Stunden verbrauchst.";
  @override
  String get vergelijkUurUitleg =>
      "Du hast einen Tarif mit Stundenpreisen. Vergleiche, was du im Schnitt bezahlt hast, mit einem festen Preis.";
  @override
  String get vergelijkGemiddeld =>
      "Im Schnitt bezahlt pro kWh, alles inklusive (von deiner Rechnung)";
  @override
  String get vergelijkVast =>
      "Fester Preis zum Vergleich, alles inklusive";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Mit Stundenpreisen hast du ${approx(verschil)} pro kWh weniger bezahlt als mit diesem festen Preis.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Dieser feste Preis ist ${approx(verschil)} pro kWh niedriger als das, was du mit Stundenpreisen bezahlt hast.";
  @override
  String get vergelijkGelijk =>
      "Mit diesen Preisen ist es ungefähr gleich teuer.";
  @override
  String get vergelijkZonderPrijzen =>
      "Trag oben beide Preise ein, dann vergleicht die App.";
  @override
  String get vergelijkGrens =>
      "Hier zählt nur der Preis pro kWh. Monatliche Grundgebühren und Rabatte zählen nicht mit; vergleiche sie selbst. Die App nennt keine Anbieter.";
  @override
  String get prijzenVeranderdTitel =>
      "Haben sich deine Preise geändert?";
  @override
  String get prijzenVeranderdTekst =>
      "Preise können sich ändern, zum Beispiel in einem neuen Jahr oder mit einem neuen Vertrag. Schau kurz auf deine letzte Rechnung. Mit den richtigen Preisen stimmen die Beträge in der App.";
  @override
  String get prijzenNakijken =>
      "Preise prüfen";
  @override
  String get prijzenKloppen =>
      "Stimmt noch";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regeln und Beträge für dein Land zuletzt geprüft am ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Strom und Preis';
  @override
  String get zonnepanelenGeen =>
      'Solarmodule: keine';
  @override
  String get geenAuto =>
      'Kein Auto';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases Phase, $amps\u00A0A', other: 'Auto: $phases Phasen, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 Autos';
  @override
  String get kwhPerBeurtVraag =>
      'Wie viel Strom braucht ein Durchgang?';
  @override
  String kwhStandaard(String v) =>
      'Nicht sicher? Lass es bei $v.';
  @override
  String get drogerSoortVraag =>
      'Was für einen Trockner hast du?';
  @override
  String get drogerCondens =>
      'Kondens- oder Ablufttrockner';
  @override
  String get drogerWarmtepomp =>
      'Wärmepumpentrockner';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Ein Wärmepumpentrockner braucht viel weniger Strom. Wir rechnen mit etwa $kwh pro Durchgang. Das ist eine Schätzung: Wenn du es genau weißt, ändere es unten.';
  @override
  String get stilleUrenUitleg =>
      'Die App plant in diesen Stunden keinen Durchgang, auch wenn Strom dann am günstigsten ist. Praktisch, wenn du Nachbarn hast.';
  @override
  String get stilleUrenVan =>
      'Von';
  @override
  String get wakkerUrenTitel =>
      'Wann bist du wach?';
  @override
  String get stilleUren2Titel =>
      'Auch eine Ruhezeit am Tag';
  @override
  String get stilleUrenTot =>
      'Bis';
  @override
  String get resetTitel =>
      'Eine Einstellung zurückgesetzt';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Beim Start konnte die App eine Einstellung nicht lesen. Sie steht wieder wie am Anfang. Schau bitte in den Einstellungen, ob alles stimmt.' : 'Beim Start konnte die App eine Einstellung bei „$groep“ nicht lesen. Sie steht wieder wie am Anfang. Schau bitte dort in den Einstellungen, ob alles stimmt.';
  // r4-c
  @override
  String get crashKaartTitel => 'Etwas ist schiefgelaufen';
  @override
  String get crashKaartTekst =>
      'Möchtest du einen Bericht senden? Du siehst zuerst, was darin steht. Nichts wird von selbst gesendet.';
  @override
  String get crashKaartKnop => 'Bericht ansehen';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Heute nicht';
  @override
  String get vandaagNietAlle => 'Alle: heute nicht';
  @override
  String get alGedaanNietOpZon => 'Schon erledigt (nicht mit Sonne)';
  @override
  String get alGedaanTeltNiet => 'Schon erledigt, nicht mit Sonne. Nicht als Ersparnis gezählt.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: heute nicht oder schon erledigt';
  @override
  String drogerMorgen(String tijd) => 'Morgen um $tijd passt der Trockner in die Sonne.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Im Winter: am Sonntagabend der beste Waschtag der Woche, falls es einen gibt. Und an einem sonnigen Tag morgens ein Hinweis.';
  @override
  String get meldingAvondSub =>
      'Am Abend vor einem sonnigen Tag: was du für morgen vorbereitest.';
  @override
  String meldingGemist(int n) =>
      'Dein Morgenhinweis kam in den letzten Tagen ${_plural(n, one: 'einmal', other: '$n-mal')} nicht. Oft stoppt das Handy die App, um Akku zu sparen.';
  @override
  String get balkUitlegKnop => 'Was bedeuten die Balken?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sonne und Temperatur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Heute die meiste Sonne zwischen $from und $to.'
          : 'Morgen die meiste Sonne zwischen $from und $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Heute wenig Sonne.' : 'Morgen wenig Sonne.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Bis $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'bis $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Hängst du die Wäsche draußen auf? Sonne und Wärme helfen. Ob es regnet, weiß die App nicht.';
  @override
  String somInJaar(int jaar, String som) => 'Im Jahr $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Deine Daten in einer Datei';
  @override
  String get verhuisUitleg =>
      'Pack deine Einstellungen und dein Protokoll in eine Datei. Schick sie dir selbst, zum Beispiel per Mail oder in deine Cloud. Öffne sie dann hier auf deinem neuen Handy. Die Datei ist auch eine lesbare Kopie deiner Daten.\n\nIn der Datei steht dein Wohnort. Teile sie also nur mit dir selbst. Der Schlüssel deines Haushalts ist nicht dabei: Verbinde das neue Handy neu. Deinen Kauf holst du unter $instellingen → $volledigTitel mit „$herstelKnop“ zurück.';
  @override
  String get verhuisBewaren =>
      'Datei erstellen und teilen';
  @override
  String get verhuisOpenen =>
      'Datei öffnen';
  @override
  String get verhuisVervangVraag =>
      'Daten übernehmen?';
  @override
  String get verhuisOverzetten =>
      'Übernehmen';
  @override
  String get verhuisKlaar =>
      'Fertig: Deine Daten sind jetzt auf diesem Handy.';
  @override
  String get verhuisFoutGeenBestand =>
      'Das ist keine Datei von SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Diese Datei stammt aus einer neueren Version von SunMoment. Aktualisiere zuerst die App.';
  @override
  String get verhuisFoutKapot =>
      'Diese Datei ist beschädigt. Wähle eine andere Datei von SunMoment, etwa eine ältere Sicherung, oder erstelle eine neue Datei.';
  @override
  String get verhuisGeenDeelscherm =>
      'Teilen klappt auf diesem Handy nicht.';
  @override
  String get verhuisHuizenOntbreken =>
      "Achtung: Nur das aktive Haus ist in dieser Datei.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: meine Daten';
  @override
  String get verhuisNotitie =>
      'Deine Einstellungen und dein Protokoll aus SunMoment. Öffne SunMoment auf deinem neuen Handy und tippe auf dem ersten Bildschirm auf „$alElders → $verhuisStart“. Oder später: $instellingen → $grpApp → $jeGegevens. In der Datei steht dein Wohnort: Teile sie nur mit dir selbst.';
  @override
  String get verhuisStart =>
      'Neues Handy oder eine Sicherung? Daten zurückholen';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Schatten auf deinem Balkonmodul?'
      : 'Schatten auf dem Dach?';
  @override
  String get schaduwUitleg =>
      'Steht ein Baum oder ein Haus vor der Sonne? Wähle, bis wann oder ab wann deine Module im Schatten liegen. In diesen Stunden rechnet die App nur mit Licht vom Himmel, nicht mit der Sonne selbst. Der Schatten wandert mit den Jahreszeiten, das ist also eine Schätzung.';
  @override
  String get schaduwTot =>
      'Schatten bis etwa';
  @override
  String get schaduwVanaf =>
      'Schatten ab etwa';
  @override
  String get schaduwGeen =>
      'Keiner';
  @override
  String ampSpoken(int amps) => '$amps Ampere';
  @override
  String kwhSpoken(int kwh) =>
      '$kwh ${_plural(kwh, one: 'Kilowattstunde', other: 'Kilowattstunden')}';
  @override
  String get autoKlaarVraag =>
      'Wann muss das Auto voll sein?';
  @override
  String get autoKwhVraag =>
      'Wie viel lädst du meistens?';
  @override
  String get autoKwhUitleg =>
      'Etwa wie viele kWh eine übliche Ladung in den Akku bringt. Viele Autos und Wallboxen zeigen das nach dem Laden. Weißt du es nicht, nennt die App den ganzen günstigen Block.';
  @override
  String get autoKwhWeetNiet =>
      'Weiß ich nicht';
  @override
  String get autoKwhAnders =>
      "Andere Menge";
  @override
  String get autoZelfZetten =>
      'Die App startet das Laden nicht selbst. Stell diese Zeit in der App deines Autos oder an deiner Wallbox ein.';
  @override
  String get autoTijdMaaktNietUit =>
      'Auto: Die Preise unterscheiden sich kaum von Stunde zu Stunde. Die Uhrzeit macht für deine Rechnung (fast) keinen Unterschied.';
  @override
  String get autoPrijzenNogNiet =>
      "Auto: Die Stundenpreise bis zu der Uhrzeit, zu der das Auto voll sein soll, sind noch nicht da. Meist kommen sie im Laufe des Nachmittags oder Abends.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Die Einstellungen und das Protokoll auf diesem Handy werden durch die aus der Datei ersetzt.'
      : 'Die Einstellungen und das Protokoll auf diesem Handy werden durch die aus der Datei vom $datum ersetzt.';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Die anderen in deinem Haushalt merken das: Die Durchgänge dieses Handys werden ersetzt.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Nur das Haus $naam wird ersetzt. Deine anderen Häuser bleiben, wie sie sind.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Die anderen Häuser aus der Datei kommen nicht dazu: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Die anderen Häuser aus der Datei kommen dazu: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: Lade von $from bis $to. Dann ist Strom am günstigsten.'
          : 'Auto: Lade von $from bis $to ($kwh\u00A0kWh). Dann ist Strom am günstigsten.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: Bis $to ist Strom zu jeder Stunde gleich günstig. Lade, wann es dir passt.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: Lade von $from bis $to ($kwh\u00A0kWh). Die günstigen Stunden allein reichen dafür nicht.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: Bis $to reicht die Zeit nicht für $kwh\u00A0kWh. Lade von $from bis $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Darin passen etwa $fits\u00A0kWh. Du willst mehr? Stell unter $waar die Uhrzeit, zu der das Auto voll sein muss, später.';
  // top10-c
  @override
  String get feedbackZin =>
      'Dieser Satz stimmt nicht';
  @override
  String get feedbackZinUitleg =>
      'Steht in der App ein Satz, der nicht stimmt oder seltsam klingt? Schreib ihn unten ab und dazu, wie es besser wäre. Deine Sprache und die Namen der letzten Bildschirme gehen mit; du siehst sie unten.';
  @override
  String get feedbackZinSjabloon =>
      'Der Satz in der App:\n\nSo ist es besser:\n';
  @override
  String get maandDelenTip =>
      'Als Bild teilen';
  @override
  String get deelPlaatjeUitleg =>
      'Dieses Bild teilst du. Es zeigt keinen Namen und keinen Wohnort.';
  @override
  String get deelOpPlay =>
      'SunMoment · bei Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · im App Store';
  @override
  String get weerdataKortZonder =>
      'Wetter: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Ab ${weekdagLang(weekday)} wird deine Batterie knapp.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Ab ${weekdagLang(weekday)} wird deine Batterie knapp. Wasch lieber am ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Eine kWh kostet dann $at, zu einem gewöhnlichen Zeitpunkt $normal. Das ist nicht günstiger, daher zählt die App hier keine Ersparnis.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Winter: wenig Sonne';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Dein Balkonkraftwerk bekommt bis etwa ${maandNaam(maand)} wenig Sonne. An einem sonnigen Tag siehst du hier trotzdem den besten Zeitpunkt.'
      : 'Deine Module bekommen bis etwa ${maandNaam(maand)} wenig Sonne. An einem sonnigen Tag siehst du hier trotzdem den besten Zeitpunkt.';
  @override
  String netTip(String van, String tot) =>
      "Gut fürs Stromnetz: Verbrauche zwischen $van und $tot so wenig Strom wie möglich. Licht, Fernseher und Laptop sind kein Problem.";
  @override
  String get netTipBron =>
      'Quelle: niederländische Regierung (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Öffnet sich im Browser';
  @override
  String get nieuwTitel =>
      'Was ist neu';
  @override
  String get nieuwTekst =>
      "Du kannst jetzt deinen Zähler, Wechselrichter oder Heimspeicher verbinden, meist in deinem eigenen WLAN. Dann siehst du, was gerade wirklich passiert, auch in Diagrammen unter „$meerKnop“.";
  @override
  String get onlineTitel =>
      'Was hat die App online gemacht?';
  @override
  String get onlineUitleg =>
      'Die letzten 50 Male, bei denen die App etwas aus dem Internet geholt oder gesendet hat. Diese Liste bleibt auf deinem Handy. Steht da „Fehlgeschlagen“? Das ist normal, wenn du kurz kein Internet hattest. Die App versucht es später noch einmal. Bunny.net und Bright Sky sind die Server, bei denen die App das Wetter und die Preise holt. Nicht in dieser Liste: Kaufen, Trinkgeld und Bewerten. Das regelt dein Handy selbst mit Google Play oder dem App Store.';
  @override
  String get onlineLeeg =>
      'Noch nichts.';
  @override
  String get onlineWissen =>
      "Liste löschen";
  @override
  String get onlineVaakGelezen =>
      "Was die App jede Minute online liest, etwa ein Gerät über das Internet, steht hier nur mit den letzten 10 Malen.";
  @override
  String get onlineWeerBestanden =>
      'Wetter (eigene Wetterdateien, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Wetter (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Strompreise (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Netzentgelt (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Gesendet: ein großes Gebiet um deinen Ort (ungefähr so groß wie ein Land). Nicht, wo du wohnst.';
  @override
  String get onlineStuurtPlaats =>
      'Gesendet: dein Ort, auf etwa 10 km gerundet, und das Datum';
  @override
  String get onlineStuurtZone =>
      'Gesendet: deine Preiszone und das Datum';
  @override
  String get onlineStuurtNetbedrijf =>
      'Gesendet: dein Netzbetreiber';
  @override
  String get onlineStuurtNiets =>
      'Gesendet: nichts über dich';
  @override
  String get onlineStuurtHuis =>
      'Gesendet: ein zufälliger Code für deinen Haushalt und für dieses Handy (nicht deine Telefonnummer) und eine Prüfzahl. Der Rest ist verschlüsselt.';
  @override
  String get onlineGelukt =>
      'Erfolgreich';
  @override
  String get onlineNietNieuw =>
      'Erfolgreich, nichts Neues';
  @override
  String get onlineMislukt =>
      'Fehlgeschlagen';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Einspeisekosten pro kWh';
  @override
  String get tariefKostenVraag =>
      'Was zahlst du pro kWh, die du einspeist? Zahlst du nichts, lass das Feld leer.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Das ist mehr als dein Strompreis. Meinst du $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Solange du saldierst, spart jede selbst genutzte kWh die Einspeisekosten: etwa $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Solange du saldierst, bringt das Timing wenig. Zahlst du Einspeisekosten? Trag sie bei „Dein Strompreis“ ein.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Mit deinem Tarif spart jede selbst genutzte kWh jetzt $now (Einspeisekosten) und ab $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Mit deinem Tarif: Strom kaufen kostet $prijs pro kWh, Einspeisen bringt $terug und kostet $kosten. Jede selbst genutzte kWh spart also $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Solange du saldierst, wird das Eingespeiste mit dem Bezogenen verrechnet. Einspeisekosten zahlst du aber für alles, was du einspeist. Jede selbst genutzte kWh spart also $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Einspeisekosten: der Betrag, den du selbst eingetragen hast, von deiner Jahresabrechnung oder Preisübersicht.';
  @override
  String get waarom =>
      'Warum?';
  @override
  String get waaromMoment =>
      'Warum dieser Zeitpunkt?';
  @override
  String waaromVan(String naam) =>
      '$naam: warum dieser Zeitpunkt?';
  @override
  String get zoRekenenWe =>
      'So rechnen wir';
  @override
  String get bronnenKop =>
      'Quellen';
  @override
  String get weerBronHint => 'Zeigt die Wetterquelle';
  @override
  String get alleBronnen =>
      'Alle Quellen';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Zu einem gewöhnlichen Zeitpunkt (Start zwischen $van und $tot) sind es im Schnitt ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Die App vergleicht Startzeiten im Abstand von einer halben Stunde und wählt den Start, bei dem die Sonne die Durchgänge am besten deckt.';
  @override
  String get regelNaWas =>
      'Der Trockner startet erst, wenn die Waschmaschine fertig ist.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Er passt nicht mehr in den sonnigsten Teil des Tages. Danach deckt die Sonne noch ${approxPercent(pct)}; ab ${percent(min)} plant die App ihn trotzdem.';
  @override
  String get regelNaElkaar =>
      'Zwei Geräte heizen nie gleichzeitig: Das nächste startet, nachdem das vorige aufgeheizt hat.';
  @override
  String regelTimerPast(String uren) =>
      'Dein Timer reicht höchstens $uren im Voraus; dieser Zeitpunkt liegt in diesem Bereich.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Dein Timer reicht höchstens $uren im Voraus. Darum stellst du ihn erst ab $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Du hast gesagt, dass tagsüber jemand zu Hause ist.'
      : 'Du hast gesagt, dass tagsüber niemand zu Hause ist. Dann startet der Timer den Durchgang, und der Trockner läuft nur, wenn jemand zu Hause ist.';
  @override
  String regelThuiskomst(String tijd) =>
      'Du kommst gegen $tijd nach Hause: Dann ist der Durchgang gerade fertig.';
  @override
  String get regelOffGrid =>
      'Inselanlage: Die App plant nur, was deine Batterie und dein Wechselrichter schaffen.';
  @override
  String waaromSchatting(String tijd) =>
      'Schätzung aus der Wettervorhersage von $tijd. Je weiter voraus, desto unsicherer.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Zum besten Zeitpunkt liefern deine Module nur ${approxKwh(kwh)} mehr eigene Sonne als zu einem gewöhnlichen Zeitpunkt. Unter $grens\u00A0kWh nennt die App keine Zeit.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kann eine Wäsche ${approxKwh(kwhDag)} eigene Sonne bekommen, ${isToday ? 'heute' : 'morgen'} ${approxKwh(kwhNu)}. Die App sagt nur „warte“, wenn ein späterer Tag mindestens $grens\u00A0kWh mehr bringt.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Mit deinem Tarif: Strom kaufen kostet $prijs pro kWh, Einspeisen bringt $terug. Jede selbst genutzte kWh spart also $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Du hast keinen eigenen Tarif eingegeben. Die App rechnet mit der Schätzung für dein Land: Eine selbst genutzte kWh spart $bereik. Wir nehmen den unteren Wert: $laag.';
  @override
  String get bronSchatting =>
      'Schätzung für dein Land: eigene Recherche von SunMoment zu Strompreisen und Einspeisevergütungen (Oktober–November 2026).';
  @override
  String get somNietGeteld =>
      'Nicht mitgezählt: dein übriger Stromverbrauch und was ein Heimspeicher tut.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Nur Durchgänge, die du mit „$aan“ oder „$timer“ markiert hast, zählen.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n Durchgang: zusammen ${approxKwh(kwh)} zusätzlich durch den Zeitpunkt.', other: '$n Durchgänge: zusammen ${approxKwh(kwh)} zusätzlich durch den Zeitpunkt.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Gewöhnlicher Zeitpunkt ($van–$tot): im Schnitt $prijs pro kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Deine Gewohnheit ($uren): im Schnitt $prijs pro kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam zum geplanten Zeitpunkt: im Schnitt $prijs pro kWh.';
  @override
  String get somPrijzenEigen =>
      'Preise: die du selbst eingegeben hast.';
  @override
  String somPrijzenVast(String bron) =>
      'Preise: die festen Preise zu diesen Zeiten ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Heute" : "Morgen"} von $van bis $tot kann der Preis negativ sein. Das ist eine Schätzung, also nicht sicher. Was ohnehin laufen muss, lässt du am besten dann laufen.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Der Preis kann jetzt negativ sein, bis $tot. Das ist eine Schätzung, also nicht sicher. Was ohnehin laufen muss, lässt du am besten jetzt laufen.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Zwischen $van und $tot kann der Preis negativ sein: Einspeisen kann dich dann Geld kosten. Verbrauche dann möglichst viel selbst.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Geschätzter Preis während des Durchgangs: im Schnitt $prijs pro kWh, wahrscheinlich zwischen $lo und $hi. Zu einem gewöhnlichen Zeitpunkt ($van–$tot) an diesem Tag: im Schnitt $gewoon. Eine Schätzung, kein Börsenpreis.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Börsenpreis während des Durchgangs: im Schnitt $prijs pro kWh. Zu einem gewöhnlichen Zeitpunkt ($van–$tot) an diesem Tag: im Schnitt $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Mit dem Netzentgelt deines Netzbetreibers, ohne Steuern und Aufschlag deines Anbieters.'
      : 'Ohne Steuern, Netzkosten und Aufschlag deines Anbieters.';
  @override
  String regelWakker(String van, String tot) =>
      'Geräte, die du selbst einschaltest, und den Trockner plant die App nur zwischen $van und $tot.';
  @override
  String get regelGoedkoopst =>
      'Die App wählt den günstigsten Zeitpunkt, der noch möglich ist.';
  @override
  String get somGoedkoopBeurt =>
      'Pro Durchgang schauen wir auf den Preisunterschied: den Vergleichspreis minus den Preis zu dem Zeitpunkt. Dieser Unterschied mal die kWh des Durchgangs ist deine Ersparnis. Wir rechnen mit deinen eigenen Preisen von dem Moment, als du ihn markiert hast.';
  @override
  String get somTip =>
      'Pro Tipp: die kWh aus der Quelle × dein eigener Preis.';
  @override
  String somMetUren(String som) =>
      'Mit deinen günstigen Stunden: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Mit einem Preis: $som';
  @override
  String somOpZon(String som) =>
      'Mit eigener Sonne: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Günstige Stunden und Tipps: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sonne: ${approxKwh(zon)}. Fester Verbrauch: ${approxKwh(vast)}. Geplante Durchgänge: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batterie: ${approxKwh(begin)} am Tagesanfang, ${approxKwh(eind)} am Ende.';
  @override
  String ogSomKrap(String reserve) =>
      'Knapp heißt: Die Batterie liegt am Ende des Tages unter ${approxKwh(reserve)} oder wird leer. So viel hält die App selbst als Reserve zurück.';
  @override
  String get taalLandWijzig => 'Ändern';
  @override
  String get beveiligingMail =>
      'Sicherheitsproblem? Schreib uns eine E-Mail.';
  @override
  String get meldingAanzetten => 'Einschalten';
  @override
  String get urenOntbreken =>
      'Wähle noch, welche Stunden günstiger sind. Bis dahin rechnet die App mit einem Preis.';
  @override
  String urenVerlopen(String naam) =>
      'Die App weiß nicht sicher, ob deine Stunden ($naam) noch stimmen. Aktualisiere die App oder trage deine günstigen Stunden selbst ein. Bis dahin rechnet die App mit einem Preis.';
  @override
  String get urenKiezen =>
      'Wähle deine günstigen Stunden';
  @override
  String get uurprijzenNogNiet =>
      "Die Stundenpreise für diesen Tag sind noch nicht da. Die für morgen kommen meist im Laufe des Nachmittags oder Abends.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Es gibt keine Verbindung, deshalb sind die Stundenpreise für diesen Tag nicht angekommen.";
  @override
  String dektMetZon(int pct) => 'Sonne deckt ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} Sonne';
  @override
  String morgenTijd(String tijd) => 'morgen $tijd';
  @override
  String startMorgenRond(String tijd) => 'Start morgen gegen $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Dein Netzbetreiber liegt in Ostdänemark (DK2), dein Ort in Westdänemark (DK1). Die App nimmt die Preise deines Netzbetreibers.'
      : 'Dein Netzbetreiber liegt in Westdänemark (DK1), dein Ort in Ostdänemark (DK2). Die App nimmt die Preise deines Netzbetreibers.';
  @override
  String get teWeinigZonKort =>
      'Deine Solarmodule liefern zu wenig Strom für deine Geräte.';
  @override
  String get huisOnder16 =>
      'Bist du unter 16? Dann frag zuerst einen Elternteil.';
  @override
  String get huisQrUitleg =>
      'Nebeneinander? Scanne diesen Code mit dem anderen Handy: $huisHebCode, dann $huisScan.';
  @override
  String get huisQrLabel =>
      'Code als QR-Code. Mit dem anderen Handy scannen';
  @override
  String get huisScan =>
      'Code scannen';
  @override
  String get huisScanUitleg =>
      'Halte die Kamera auf den QR-Code auf dem anderen Handy.';
  @override
  String get huisGeenCamera =>
      'Die Kamera funktioniert hier nicht. Füge den Code ein oder tippe ihn ab.';
  @override
  String get kwhWatIs =>
      'Was ist kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'Eine kWh (Kilowattstunde) ist eine Strommenge. Für eine Wäsche rechnet die App mit etwa $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Je länger der Balken, desto mehr Sonne an diesem Tag.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Deine Solarmodule liefern ${isToday ? 'heute' : 'morgen'} zu wenig Strom für deine Geräte. Schalte die Geräte ein, wann immer es dir passt.';
  @override
  String get zonVergelijk =>
      clockTexts('Verglichen mit einem normalen Zeitpunkt zwischen 07:00 und 22:00: Nur der zusätzliche Strom von deiner eigenen Sonne zählt als Ersparnis.');
  @override
  String get checkMeldingKlaar => 'Der nächste Hinweis ist geplant';
  @override
  String get checkMeldingGeen =>
      'Gerade ist kein Hinweis geplant. Das ist normal, wenn kein guter Moment ansteht oder laut deinem Rhythmus kein Hinweistag ist.';
  @override
  String get checkGeplandGeenPanelen =>
      'Kein Morgenhinweis geplant. Das ist normal, wenn heute kein günstiger Moment mehr kommt oder heute laut deinem Rhythmus kein Hinweistag ist.';
  @override
  String proefStartKort(int dagen) =>
      'Der Testzeitraum beginnt, wenn du auf den Knopf tippst, und dauert $dagen Tage.';
  @override
  String get plaatsVraag =>
      'Wo wohnst du?';
  @override
  String get apparatenVraag =>
      'Welche Geräte nutzt du?';
  @override
  String get meldingGoedkoop =>
      'Schick mir einen Hinweis zu den günstigen Stunden';
  @override
  String get ogOpHetNet =>
      'Am Stromnetz angeschlossen';
  @override
  String get koopGeeftJe =>
      'Einmal kaufen, dann bekommst du:';
  @override
  String get netbedrijfGeen =>
      'Kein Netzbetreiber mit diesem Namen gefunden.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Verglichen mit deiner Gewohnheit: dem Durchschnittspreis von $uren an diesem Tag.';
  @override
  String planScheeltGewoonte(String money) =>
      'Verglichen mit deiner Gewohnheit spart dir dieser Plan etwa $money';
  @override
  String get netbedrijfVraag =>
      'Dein Netzbetreiber';
  @override
  String get netbedrijfHint =>
      'Der Name steht auf deiner Rechnung.';
  @override
  String get netbedrijfZoek =>
      'Suchen';
  @override
  String get netbedrijfNietGeladen =>
      'Die Liste konnte nicht geladen werden. Prüfe deine Internetverbindung und versuch es noch einmal.';
  @override
  String get contractCheckTitel =>
      'Passt dein Vertrag zu dir?';
  @override
  String get contractCheckKanNiet =>
      'Passt dein Vertrag zu dir? Das kann die App für diesen Vertrag noch nicht ausrechnen.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Durchgänge im letzten Monat: $beurten. Mit deinem Vertrag mit günstigen Stunden kosteten sie ${approx(eigen)}, mit einem Einheitspreis ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Durchgänge seit $sinds: $beurten. Mit deinen günstigen Stunden kosteten sie ${approx(eigen)}, mit einem Preis ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Durchgänge im letzten Monat: $beurten von $nodig. Der Vertragscheck erscheint ab $nodig Durchgängen.';
  @override
  String get contractCheckPast =>
      'Für diese Geräte passt dein Vertrag.';
  @override
  String get contractCheckNiet =>
      'Für diese Geräte wäre ein Preis günstiger gewesen.';
  @override
  String get contractCheckScope =>
      'Nur für Waschmaschine, Geschirrspüler und Trockner. Der Rest deines Stroms zählt nicht mit.';
  @override
  String get prijsEenVergelijk =>
      'Ein Preis den ganzen Tag (zum Vergleich)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Hinweis, wenn es günstig wird';
  @override
  String get nuGoedkoopUitleg =>
      'Wenn die günstigen Stunden beginnen und du noch nicht gemeldet hast, dass dein Gerät läuft.';
  @override
  String get nuGoedkoopTitel =>
      'Jetzt günstig';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Guter Moment für: $apparaten. Günstig bis $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'SunMoment $dagen Tage kostenlos testen';
  @override
  String proefStartUitleg(int dagen) =>
      'Der Testzeitraum beginnt, wenn du auf den Knopf tippst, und dauert $dagen Tage. Danach bleibt nur der sonnigste Moment von heute kostenlos.';
  @override
  String get proefStartDicht =>
      'Nach dem Testzeitraum ist Folgendes gesperrt, bis du kaufst:';
  @override
  String proefStartPrijs(String prijs) =>
      'Die Vollversion kostet einmalig $prijs. Kein Abo.';
  @override
  String proefStartKnop(int dagen) =>
      '$dagen Tage kostenlos starten';
  @override
  String proefGestart(int dagen) =>
      'Dein Testzeitraum läuft: $dagen Tage lang ist alles freigeschaltet.';
  @override
  String proefUitlegVast(int dagen) =>
      'Der Testzeitraum dauert $dagen Tage ab dem Tag, an dem du ihn gestartet hast.';
  @override
  String get winkelWegIos =>
      'Der App Store ist gerade nicht erreichbar. Öffne den App Store, prüfe, ob du angemeldet bist, und versuch es dann noch einmal.';
  @override
  String get geenAankoopIos =>
      'Kein Kauf mit diesem Apple Account gefunden.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Zuletzt von selbst aktualisiert: $tijd. Öffne SunMoment ab und zu, dann bleiben deine Hinweise aktuell.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Der Hinweis von $tijd ist noch nicht gekommen.';
  @override
  String get hulpIntroIos =>
      'So kommen deine Benachrichtigungen weiterhin an:';
  @override
  List<String> get hulpStappenIos => const [
        'Öffne SunMoment ab und zu. Dann legt die App die Hinweise für die nächsten Tage bereit.',
        'Prüfe, ob Mitteilungen an sind: Einstellungen → Mitteilungen → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Schalte die Hintergrundaktualisierung ein: Einstellungen → Allgemein → Hintergrundaktualisierung → SunMoment. Der Stromsparmodus pausiert sie.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Halte eine freie Stelle auf deinem Home-Bildschirm gedrückt. Füge dann das Widget von SunMoment hinzu.';
  @override
  String get vooruitTitel =>
      'Heute vielleicht Sonne';
  @override
  String get vooruitTekst =>
      'Der Wetterbericht ist alt. Öffne SunMoment, dann siehst du den Plan für heute.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'In deinem Testzeitraum: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten Durchgang', other: '$beurten Durchgänge'),
        if (tips > 0) _plural(tips, one: '$tips Tipp', other: '$tips Tipps'),
      ].join(' und ')}, ${approxKwh(kwh)} verbraucht${geld == null ? '' : '. Das hat dir schätzungsweise $geld gespart.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Noch $approxPrefix${_plural(beurten, one: '$beurten Durchgang', other: '$beurten Durchgänge')}, dann hast du die $prijs wieder eingespart.';
  @override
  String proefAlTerug(String prijs) =>
      'Das ist geschätzt schon mehr als die $prijs, die SunMoment kostet.';
  @override
  String get terugverdiendTitel =>
      'SunMoment hat sich bezahlt gemacht (Schätzung)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Seit du angefangen hast, hat es dir ${approx(bespaard)} gespart. SunMoment hat $prijs gekostet.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'So funktioniert es: Die App sucht die sonnigsten Tage aus, etwa 2 oder 3 pro Woche, ${timer ? 'und sagt dir, auf wie viele Stunden du den Timer stellst' : 'und sagt dir, wann du dein Gerät einschaltest'}. Grauer Tag? Dann sagt sie dir, ob sich Warten lohnt.${knop ? ' Tippe auf „${timer ? timerGezet : gedaan}“, wenn du es tust; mehr musst du dir nicht merken.' : ''}'
      : 'So funktioniert es: Jeden Tag siehst du, was du heute tun kannst, um zu sparen. Tippe auf den Knopf, wenn du es tust: Dann zählt die App, was du sparst.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Heute günstig' : 'Morgen günstig'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Die Uhrzeit spielt keine Rolle';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batterie heute Abend ${approxPercent(pct)}' : 'Batterie morgen Abend ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Bei deinem Strompreis spielt die Uhrzeit keine Rolle. Darum schickt die App keine Benachrichtigungen.';
  @override
  String get ritmeElkeDag => 'Jeden Tag';
  @override
  String get panelenOngeveer => 'Ungefähr wie viele Module?';
  @override
  String panelenGeschat(String panelen) =>
      'Die App rechnet dann mit $panelen. Der Plan ist dann eine Schätzung.';
  @override
  String get meerDetails => 'Mehr Details';
  @override
  String get meesteZon => 'meiste Sonne';
  @override
  String get panelenVraag =>
      'Hast du Solarmodule?';
  @override
  String get contractVraag =>
      'Wie bezahlst du deinen Strom?';
  @override
  String get contractEen =>
      'Den ganzen Tag derselbe Preis';
  @override
  String get contractVast =>
      'Zu festen Zeiten günstiger';
  @override
  String get contractUur =>
      'Jede Stunde oder Viertelstunde ein anderer Preis';
  @override
  String get contractHint =>
      "Schau auf deine Rechnung. Zwei verschiedene Preise pro kWh (z.\u00A0B. HT/NT): zu festen Zeiten günstiger. Ein Preis oder zweimal derselbe Preis: den ganzen Tag derselbe Preis.";
  @override
  String get contractDk =>
      clockTexts('Fast jeder Netzbetreiber verlangt von 17:00 bis 21:00 mehr. Das berücksichtigt die App.');
  @override
  String get contractUurGeen =>
      "Stundenpreise für deinen Ort kann die App nicht zeigen. Schau dafür in die App deines Anbieters.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Stundenpreise zeigt die App hier vorerst nicht mehr: Wir dürfen diese Preise nicht mehr verwenden. Schau dafür in die App deines Anbieters.";
  @override
  String get welkeUren =>
      'Welche Stunden sind günstiger?';
  @override
  String get eigenUren =>
      'Meine eigenen Zeiten';
  @override
  String get goedkoopVan =>
      'Günstig ab';
  @override
  String get goedkoopTot =>
      'bis';
  @override
  String get weekendGoedkoop =>
      'Das ganze Wochenende günstig';
  @override
  String get extraBlok =>
      'Noch ein günstiger Block';
  @override
  String get weekendEigenUren =>
      'Andere günstige Stunden am Wochenende';
  @override
  String get seizoenEigenUren =>
      'Andere günstige Stunden im Sommer oder Winter';
  @override
  String get seizoenUitleg =>
      'Wähle die Monate mit anderen Stunden. In den anderen Monaten gelten die Stunden oben.';
  @override
  String get seizoenMaanden =>
      'In welchen Monaten?';
  @override
  String get seizoenGeenMaand =>
      'Wähle mindestens einen Monat. Ohne Monat gelten diese Stunden nie.';
  @override
  String get seizoenWeekendVoorrang =>
      'Am Wochenende gilt, was du für das Wochenende gewählt hast, auch in diesen Monaten.';
  @override
  String get nlVoorstel =>
      'So ist es meistens. In manchen Regionen ist es anders: Schau in deinen Vertrag.';
  @override
  String get prijzenVraag =>
      'Was kostet eine kWh? Darf leer bleiben.';
  @override
  String get bandLaag =>
      'Kostenlos oder sehr günstig';
  @override
  String get bandDal =>
      'Günstige Stunden';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Ein Teil des Programms läuft in den günstigen Stunden ($tijd).";
  @override
  String get bandMidden =>
      'Normale Stunden';
  @override
  String get bandPiek =>
      'Teure Stunden';
  @override
  String get prijsPerKwh =>
      'Preis pro kWh';
  @override
  String get geenGoedkoopMoment =>
      'Heute passt kein günstiger Zeitpunkt mehr.';
  @override
  String get heleDagGoedkoop =>
      'Heute gilt den ganzen Tag dein Niedertarif. Die Uhrzeit spielt keine Rolle.';
  @override
  String get eenPrijs =>
      'Du zahlst den ganzen Tag denselben Preis. Dann spielt die Uhrzeit keine Rolle.';
  @override
  String get prijsUitnodiging =>
      'Gib deine Preise ein, dann siehst du, was es spart.';
  @override
  String get prijzenInvullen =>
      'Preise eingeben';
  @override
  String get goedkoopTitel =>
      'Günstige Stunden und Tipps';
  @override
  String get goedkoopUitleg =>
      clockTexts('Verglichen mit dem Durchschnittspreis von 07:00 bis 22:00 an diesem Tag.');
  @override
  String get tipKop =>
      'Tipp';
  @override
  String get tipWas30 =>
      'Wasche mit 30 °C statt 40 °C. Das braucht nur ein Drittel bis die Hälfte des Stroms.';
  @override
  String get tipWasEco =>
      'Wähle das Programm Eco 40-60. Es braucht im Schnitt 25\u00A0% weniger Strom als Baumwolle.';
  @override
  String get tipWasVol =>
      'Wasche immer mit voller Trommel.';
  @override
  String get tipVaatEco =>
      'Stell den Geschirrspüler auf Eco. Das spart mehr als 25\u00A0% Strom.';
  @override
  String get tipVaatVol =>
      'Starte den Geschirrspüler erst, wenn er ganz voll ist. Dann läuft er seltener: immer voll statt zu drei Vierteln voll spart fast 20\u00A0% Strom.';
  @override
  String get tipVoorspoelen =>
      'Spül das Geschirr nicht mit warmem Wasser vor.';
  @override
  String get tipLijn =>
      'Heute ist es sonnig. Häng die Wäsche draußen auf statt in den Trockner.';
  @override
  String get tipWarmtepomp =>
      'Ein Wärmepumpentrockner braucht etwa 70\u00A0% weniger Strom als ein normaler Trockner.';
  @override
  String get doeIk =>
      'Mache ich';
  @override
  String get nietVoorMij =>
      'Nichts für mich';
  @override
  String get tipGeteld =>
      'Gezählt';
  @override
  String contractHintLand(String naam) =>
      'Auf deiner Rechnung heißt das: $naam.';
  @override
  String bron(String b) =>
      'Quelle: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} in den günstigen Stunden';
  @override
  String tipScheelt(String x) =>
      'Spart ${approx(x)} pro Mal.';
  @override
  String goedkoopWeek(int n) =>
      'Diese Woche $n× in den günstigen Stunden';
  @override
  String tipsAantal(int n) =>
      'Tipps umgesetzt: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Günstig: $uren${weekend ? ', das ganze Wochenende' : ''}${zondag ? ', den ganzen Sonntag' : ''}${feestdagen ? ' und an Feiertagen' : ''}';
  @override
  String get huisNieuweCode =>
      'Neuen Verbindungscode erstellen';
  @override
  String get huisNieuweCodeVraag =>
      'Mach das, wenn jemand den Code hat, der nicht mitlesen soll, zum Beispiel auf einem alten Handy. Dieses Handy nutzt danach nur noch den neuen Code. Lass die anderen Handys in deinem Haushalt den neuen Code bald einmal eingeben: Bis dahin sieht, wer den alten Code hat, noch, was sie teilen.';
  @override
  String get huisNieuweCodeKnop =>
      'Neuen Code erstellen';
  @override
  String get huisNieuweCodeGemaakt =>
      'Neuer Code erstellt. Schick ihn an die anderen Handys in deinem Haushalt.';
  @override
  String get huisVerhuisd =>
      'Jemand in deinem Haushalt hat einen neuen Code erstellt. Frag nach dem neuen Code und gib ihn unten ein.';
  @override
  String get huisOpnieuwKoppelen =>
      'Nach dem Zurückspielen einer Sicherung ist dieses Handy nicht mehr verbunden. Verbinde es neu.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Hinweis für $tijd geplant.',
        DayNote.sent => 'Hinweis um $tijd gesendet.',
        DayNote.heldBack => 'Der Hinweis von $tijd ist noch nicht gekommen: Android hält ihn zurück.',
        DayNote.off => 'Kein Hinweis: Der Morgenhinweis ist aus.',
        DayNote.quiet => 'Kein Hinweis: Benachrichtigungen sind pausiert.',
        DayNote.noForecast => 'Kein Hinweis: Es gab noch keine Wettervorhersage.',
        DayNote.trialOver => 'Kein Hinweis: Der Testzeitraum ist vorbei.',
        DayNote.trialNotStarted => 'Kein Hinweis: Der Testzeitraum hat noch nicht begonnen.',
        DayNote.otherZone => 'Kein Hinweis: Dein Handy war in einer anderen Zeitzone.',
        DayNote.noGoodMoment => 'Kein Hinweis: kein guter Moment mit Sonne.',
        DayNote.rhythm => 'Kein Hinweis: keiner deiner sonnigsten Tage.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Kein Hinweis: dieselbe Sonne wie an den Tagen davor, und da hast du schon einen bekommen.',
        DayNote.notRun => 'Kein Hinweis: Die App konnte nicht planen.',
      };
  @override
  String get meldingPerDag => 'Pro Tag';
  @override
  String get checkAllesGoed => 'Auf diesem Handy ist alles für den Hinweis eingestellt.';
  @override
  String get fixMeldingen => 'Benachrichtigungen einschalten';
  @override
  String get fixBatterij => 'Akku-Einstellung öffnen';
  @override
  String fixUitleg(String merk) => 'Hilfe für $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} Strom von deinen eigenen Solarmodulen';
  @override
  String planScheelt(String money) => 'Dieser Plan spart dir etwa $money';
  @override
  String get overzichtTitel =>
      "Deine Ersparnis";
  @override
  String get dezeWeek => 'Diese Woche';
  @override
  String get dezeMaand => 'Diesen Monat';
  @override
  String get sindsBegin => 'Seit Beginn';
  @override
  String waardVanaf(String money, int year) =>
      'Wenn du nicht mehr saldierst (ab $year), ist dieselbe Menge eigener Sonne ${approx(money)} wert. Was du bis dahin machst, fällt noch unter das Saldieren.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Schätzung: was jeder Durchgang etwa verbraucht. Geld: der zusätzliche Strom von deiner eigenen Sonne, mal wie viel mehr eine kWh davon wert ist als eingespeist.'
      : 'Schätzung: was jeder Durchgang etwa verbraucht.';
  @override
  String get overzichtSamen =>
      'Woche und Monat zählen deinen Haushalt mit. Seit Beginn: nur deine eigenen Durchgänge.';
  @override
  String get voorwaarden => 'Nutzungsbedingungen';
  @override
  String get koopGeldTerug =>
      "Nicht zufrieden? Bis 14 Tage nach dem Kauf bekommst du dein Geld zurück.";
  @override
  String get ogVraag =>
      "Kein Anschluss ans Stromnetz (Haus, Hütte, Boot, Wohnmobil)";
  @override
  String get ogVraagUitleg =>
      'Für Hütte, Boot, Wohnmobil oder ein Haus nur mit Modulen und Batterie. Die App rechnet dann in kWh und Batterie, nicht in Geld.';
  @override
  String get ogTitel =>
      'Inselanlage und Batterie';
  @override
  String ogKort(String kwh, int pct) =>
      'Batterie $kwh\u00A0kWh, ${percent(pct)} nutzbar';
  @override
  String get ogBatterijKwh =>
      'Wie groß ist deine Batterie?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Zum Beispiel 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Art der Batterie';
  @override
  String get ogLithium =>
      'Lithium (LiFePO4)';
  @override
  String get ogLood =>
      'Blei-Säure, AGM oder Gel';
  @override
  String ogBruikbaar(int pct) =>
      'Du nutzt höchstens ${percent(pct)} der Batterie';
  @override
  String get ogBruikbaarUitleg =>
      'Blei-Säure hält viel kürzer, wenn du sie unter die Hälfte entlädst. Sie leidet auch, wenn sie lange nicht ganz voll wird. Lade sie darum ab und zu ganz voll.';
  @override
  String get ogVerbruik =>
      'Verbrauch pro Tag ohne große Geräte';
  @override
  String get ogVerbruikUitleg =>
      'Kühlschrank, Licht, Pumpe, Laden und dein Wechselrichter selbst. Nicht die Waschmaschine: die plant die App.';
  @override
  String get ogSchatten =>
      'Hilf mir beim Schätzen';
  @override
  String ogApparaat(int n) =>
      'Gerät $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Stunden pro Tag';
  @override
  String ogSchatting(String kwh) =>
      'Zusammen ${approxKwh(kwh)} pro Tag';
  @override
  String get ogOmvormer =>
      'Wie viel Watt kann dein Wechselrichter liefern?';
  @override
  String get ogOmvormerUitleg =>
      'Steht auf dem Typenschild. Leer lassen, wenn du es nicht weißt.';
  @override
  String get ogWaarschuw =>
      'Warne mich am Abend vor einem knappen Tag';
  @override
  String get ogKaartTitel =>
      'Deine Batterie';
  @override
  String ogNu(int pct) =>
      'Jetzt ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Heute Abend ${approxPercent(pct)}' : 'Morgen Abend ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Heute übrig: ${approxKwh(kwh)} für die Wäsche.' : 'Morgen übrig: ${approxKwh(kwh)} für die Wäsche.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Heute genug für den festen Verbrauch, wenig übrig für große Geräte.' : 'Morgen genug für den festen Verbrauch, wenig übrig für große Geräte.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Heute knapp: spar Strom oder plane den Generator ein.' : 'Morgen knapp: spar Strom oder plane den Generator ein.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Ab ${weekdagLang(weekday)} wird es knapp. Wasch lieber früher.';
  @override
  String get ogGeschat =>
      'Schätzung: Die App weiß nicht, wie voll deine Batterie ist.';
  @override
  String get ogStandKnop =>
      'Wie voll ist sie jetzt?';
  @override
  String get ogStandVraag =>
      'Wie voll ist deine Batterie jetzt?';
  @override
  String get ogStandUitleg =>
      'Schau auf deinen Batteriemonitor oder Wechselrichter.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Passt heute nicht in deine Batterie: $names.' : 'Passt morgen nicht in deine Batterie: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Zu stark für deinen Wechselrichter: $names.';
  @override
  String get ogKoudeWas =>
      "Ein kaltes Waschprogramm heizt das Wasser nicht auf und braucht viel weniger Strom.";
  @override
  String get ogMeldingTitel =>
      'Morgen wird es knapp';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Deine Batterie ist morgen gegen $tijd wohl leer. Spar Strom oder plane den Generator ein.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Deine Batterie ist morgen wohl leer. Spar Strom oder plane den Generator ein.' : 'Deine Batterie sinkt morgen auf ${approxPercent(pct)}. Spar Strom.';
  @override
  String get prijsKop => 'Dynamischer Tarif';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Günstigste Zeit${nacht ? ' (heute Nacht)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Strom ist ${isToday ? 'heute' : 'morgen'} $venster teuer.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Der Börsenpreis ist ${isToday ? "heute" : "morgen"} von $van bis $tot unter null. Günstiger wird Strom an diesem Tag nicht. Was ohnehin laufen muss, lässt du am besten dann laufen.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Der Börsenpreis ist jetzt unter null, bis $tot. Günstiger wird Strom heute nicht. Was ohnehin laufen muss, lässt du am besten jetzt laufen.";
  @override
  String get prijsBron =>
      'Börsenpreise (dynamischer Tarif): Energinet (www.energidataservice.dk), CC BY 4.0. Die App ordnet sie pro Tag.';
  @override
  String get schattingLabel =>
      "Schätzung";
  @override
  String get schattingLabelUitleg =>
      "Schätzung, kein Börsenpreis. Tippe für eine Erklärung.";
  @override
  String get schattingUitlegTitel =>
      "So machen wir diese Schätzung";
  @override
  String get schattingKopEigen =>
      "Eine eigene Berechnung";
  @override
  String get schattingKopHoe =>
      "So rechnen wir";
  @override
  String get schattingKopGoed =>
      "Wie gut ist die Schätzung?";
  @override
  String get schattingKopBronnen =>
      "Quellen";
  @override
  String get schattingKopNiet =>
      "Was wir nicht verwenden";
  @override
  String get schattingEigen =>
      "Die Stundenpreise in der App sind eine Schätzung, die SunMoment selbst macht. Es ist nicht der echte Börsenpreis, und der echte Preis kann abweichen. Deshalb siehst du bei einer Schätzung keinen Betrag dafür, was dich eine kWh kostet.";
  @override
  String get schattingMethodeNu =>
      "Die Strombörse veröffentlicht jeden Tag die Stundenpreise für morgen. Für dein Land hat die App diese Preise nicht, darum rechnen wir sie selbst aus. Wir beginnen bei den Börsenpreisen von Nachbarländern, wie Energinet sie mit einer offenen Lizenz veröffentlicht, und passen sie mit Prognosen für Wind, Sonne und Stromverbrauch in Deutschland und Dänemark an.";
  @override
  String get schattingMethodeVooruit =>
      "Für Tage, die noch keinen Preis haben, rechnen wir voraus. Wir schauen nur auf die echten Preise der letzten Tage in diesem Gebiet und auf den Tag und die Uhrzeit. Wettervorhersagen verwenden wir hier nicht. Je weiter voraus, desto unsicherer.";
  @override
  String schattingFout(String cent) =>
      "Im Schnitt lag die Schätzung etwa $cent Cent pro kWh neben dem echten Preis.";
  @override
  String schattingTop3(int n) =>
      "Schaut man auf die 3 günstigsten Stunden eines Tages, hatte die Schätzung im Schnitt $n von 10 davon richtig.";
  @override
  String schattingBand(int n) =>
      "Manchmal siehst du eine Spanne: „wahrscheinlich zwischen … und …“. In $n von 10 Fällen lag der echte Preis in dieser Spanne.";
  @override
  String get schattingNietTeMeten =>
      "Für dein Land selbst können wir das nicht messen, weil wir den echten Preis nicht haben. Darum messen wir in ähnlichen Gebieten, in denen wir den echten Preis kennen. In deinem Land kann die Schätzung weiter danebenliegen.";
  @override
  String get schattingAchterafGemeten =>
      "Wir messen das, indem wir die Schätzung hinterher mit dem echten Preis vergleichen.";
  @override
  String schattingGemetenOp(String waar) =>
      "Gemessen in: $waar.";
  @override
  String get schattingZekerHoog =>
      "Wie sicher: hoch.";
  @override
  String get schattingZekerMiddel =>
      "Wie sicher: mittel. Nutze die Schätzung als Richtung, nicht als Versprechen.";
  @override
  String get schattingZekerLaag =>
      "Wie sicher: niedrig. Nutze die Schätzung nur als grobe Richtung.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Diese Zahlen wurden am $datum aktualisiert.";
  @override
  String get schattingBronnenUitleg =>
      "Die Schätzung ist unsere eigene Arbeit, gemacht aus offenen Daten. Wir haben diese Daten bearbeitet. Die Urheber dieser Daten haben die Schätzung weder gemacht noch gebilligt.";
  @override
  String get schattingNiet =>
      "Es geht nichts über dich mit: Die App holt nur die Datei deiner Preiszone, und die ist für alle dort gleich. Wie bei jeder Anfrage sieht der Server deine IP-Adresse (siehe Datenschutzerklärung). Wir verwenden keine bezahlten Daten der Strombörse, nur offene Daten mit Lizenz oder mit schriftlicher Erlaubnis.";
  @override
  String get schattingTwijfel =>
      "Unsicher? Schau in die App deines Anbieters: Dort steht dein echter Preis.";
  @override
  String get schattingWebsite =>
      "Mehr dazu auf unserer Website";
  @override
  String get schattingNietBeschikbaar =>
      "Für dein Gebiet gibt es gerade keine Schätzung des Stundenpreises. Die App verwendet dann keine Stundenpreise.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "In Gebieten, die deinem ähneln, lag die Schätzung im Schnitt etwa $cent Cent pro kWh neben dem echten Börsenpreis.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Welche Stunden genau am günstigsten werden, lässt sich ein paar Tage im Voraus schwer sagen. Von den 3 günstigsten Stunden eines Tages hatte die Schätzung im Schnitt nur $n von 10 richtig, etwa so oft, wie wenn man einfach auf die Vorwoche schaut. Die Schätzung sagt vor allem, ob ein Tag günstig oder teuer wird.";
  @override
  String get schattingAchtervoegsel =>
      " (Schätzung)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Die Stundenpreise in Neuseeland kommen erst am Tag selbst, meist im Laufe des Vormittags.";
  @override
  String get prijsBronNz =>
      "Stundenpreise in Neuseeland: Prognose der Electricity Authority, CC BY 4.0. Die App ordnet sie pro Tag.";
  @override
  String prijsBronPse(String dag) =>
      "Stundenpreise in Polen: RCE von PSE S.A. (raporty.pse.pl), abgerufen am $dag. Die App hat die Daten bearbeitet und ordnet sie pro Tag.";
  @override
  String get prijsOntarioRpp =>
      "Die meisten Haushalte in Ontario zahlen einen festen Zeitzonentarif. Wähle das nur, wenn sich dein Strompreis jede Stunde mit dem Markt bewegt.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Voraussichtlich günstig${nacht ? ' (heute Nacht)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Der erwartete Großhandelspreis ist ${isToday ? "heute" : "morgen"} von $van bis $tot unter null. Günstiger wird Strom an diesem Tag wahrscheinlich nicht. Was ohnehin laufen muss, lässt du am besten dann laufen.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Der erwartete Großhandelspreis ist jetzt unter null, bis $tot. Günstiger wird Strom heute wahrscheinlich nicht. Was ohnehin laufen muss, lässt du am besten jetzt laufen.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Erwarteter Großhandelspreis während des Durchgangs: im Schnitt $prijs pro kWh. Zu einem gewöhnlichen Zeitpunkt ($van–$tot) an diesem Tag: im Schnitt $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Erwarteter Großhandelspreis unter 0: $venster";
  @override
  String get prijsBronIeso =>
      "Stundenpreise in Ontario: IESO. © Independent Electricity System Operator; siehe die Nutzungsbedingungen auf www.ieso.ca. Die App ordnet sie pro Tag.";
  @override
  String get prijsSchattingBron =>
      'Geschätzte Stundenpreise: eine eigene Schätzung von SunMoment, kein Börsenpreis. Erstellt aus Börsenpreisen der Nachbarländer (Quelle: Energinet, www.energidataservice.dk) und deutschen Prognosen (Quelle: Bundesnetzagentur | SMARD.de), CC BY 4.0, bearbeitet. Der echte Preis kann abweichen.';
  @override
  String get prijsBronAemo =>
      'Börsenpreise (dynamischer Tarif) in Australien. Quelle: AEMO. Die App ordnet sie pro Tag.';
  @override
  String tariefBedoelJe(String amount) =>
      'Das ist zu viel für 1 kWh. Meinst du $amount?';
  @override
  String get tariefTitel =>
      'Dein Strompreis';
  @override
  String get tariefPrijsKort =>
      'Strompreis pro kWh';
  @override
  String get tariefPrijsVraag =>
      'Was zahlst du pro kWh? Mit Steuern, Abgaben und MwSt. Es steht auf deiner Rechnung.';
  @override
  String get tariefTerugKort =>
      'Einspeisevergütung pro kWh';
  @override
  String get tariefTerugVraag =>
      'Was bekommst du pro eingespeister kWh? Bekommst du nichts, gib 0 ein.';
  @override
  String get tariefSaldeerVraag =>
      'Ich saldiere / mein Zähler läuft rückwärts';
  @override
  String get tariefSaldeerUitleg =>
      'Was du einspeist, wird mit deinem Bezug verrechnet.';
  @override
  String get tariefSaldeerTot =>
      'Bis Ende welchen Jahres?';
  @override
  String get tariefWeetNiet =>
      'Weiß ich nicht';
  @override
  String get btwFout =>
      "Gib einen Prozentsatz von 0 bis 50 ein, zum Beispiel 19 oder 7.";
  @override
  String get tariefFout =>
      'Gib einen Betrag pro kWh ein, mit Komma oder Punkt.';
  @override
  String tariefSchatting(String gap) =>
      'Schätzung für dein Land: Selbst genutzt ist eine kWh etwa $gap mehr wert als eingespeist.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Bekommst du doch eine Einspeisevergütung? Dann trag deinen eigenen Tarif ein.';
  @override
  String get tariefUitnodiging =>
      'Trag deinen Strompreis ein, dann siehst du, was es bringt.';
  @override
  String get tariefInvullen =>
      'Strompreis eintragen';
  @override
  String get metJouwTarief =>
      'mit deinem Tarif';
  @override
  String get tariefSaldeert =>
      'Solange du saldierst, spart das Timing wenig auf der Rechnung.';
  @override
  String get tariefGeenVerschil =>
      'Mit deinem Tarif ist selbst genutzter Strom nicht mehr wert als eingespeister. Das Timing bringt dann wenig.';
  @override
  String maandBespaard(String money) =>
      'Das hat dir ${approx(money)} gespart';
  @override
  String get tariefWissen =>
      'Löschen';
  @override
  String maandNaam(int month) => const [
        'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli',
        'August', 'September', 'Oktober', 'November', 'Dezember'
      ][month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)} mit eigener Sonne';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Zusammen ' : ''}$runs× mit eigener Sonne, '
      'an ${_plural(days, one: '$days Tag', other: '$days Tagen')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Etwa $kwh\u00A0kWh zu einer guten Zeit genutzt (Schätzung)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Diese Woche zusammen' : 'Diese Woche'} $runs× mit eigener '
      'Sonne, an ${_plural(days, one: '$days Tag', other: '$days Tagen')}';
  @override
  String get kaartSluiten => 'Schließen';
  @override
  String datumKort(DateTime d) => '${d.day}. ${const [
        'Jan.', 'Feb.', 'März', 'Apr.', 'Mai', 'Juni', 'Juli', 'Aug.',
        'Sep.', 'Okt.', 'Nov.', 'Dez.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)}., ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 Tage';
  @override
  String get pauzeWeek => '1 Woche';
  @override
  String get pauze2Weken => '2 Wochen';
  @override
  String get pauzeDatum => 'Datum wählen…';
  @override
  String pauzeTot(String datum) => 'Pausiert bis einschließlich $datum';
  @override
  String pauzeKort(String datum) => 'pausiert bis einschließlich $datum';
  @override
  String pauzeVandaag(String datum) =>
      'Benachrichtigungen pausiert bis einschließlich $datum';
  @override
  String pauzeCheck(String datum) =>
      'Deine Benachrichtigungen sind bis einschließlich $datum pausiert.';
  @override
  String get pauzeWeerAan => 'Wieder an';
  @override
  String get snelMorgenKort => 'Morgen';
  @override
  String get snelMorgenLang => 'Plan für morgen';
  @override
  String get snelDelenKort => 'Teilen';
  @override
  String get snelDelenLang => 'Plan teilen';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'So viel Sonne hatte dein Balkonkraftwerk seit dem ${d.day}. ${maandNaam(d.month)} nicht.'
      : 'So viel Sonne hatte dein Dach seit dem ${d.day}. ${maandNaam(d.month)} nicht.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'So viel Sonne hatte dein Balkonkraftwerk seit $maanden Monaten nicht.'
      : 'So viel Sonne hatte dein Dach seit $maanden Monaten nicht.';
  @override
  String get perWeekKop => 'Pro Woche';
  @override
  String get perWeekGeleerd => 'So oft hast du sie eingeschaltet.';
  @override
  String get kloptGisteren => 'Hat es gestern gestimmt?';
  @override
  String get weetJePrecies => 'Weißt du es genau? Trag die kWh ein';
  @override
  String get nietPerWeek => 'nie';
  @override
  String zetTimerOp(String uren) => 'Stell den Timer auf $uren';
  @override
  String klaarRondZin(String tijd) => 'Fertig gegen $tijd.';
  @override
  String startZelfRond(String tijd) =>
      'Das Gerät startet von selbst gegen $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Stell ${_plural(n, one: 'den Timer', other: 'die Timer')} '
      '${vanaf == null ? 'morgen früh' : 'morgen ab $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Dein Plan für ${isToday ? 'heute' : 'morgen'}';
  @override
  String get kiesEerstTimer => 'Wähle zuerst deinen Timer';
  @override
  String voorstelLabel(String namen) => 'Vorschlag: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Gespeichert. Noch $n ${_plural(n, one: 'Tag', other: 'Tage')}, dann passt sich die Vorhersage an deine Module an.';
  @override
  String get opbrengstLeert =>
      'Gespeichert. Die Vorhersage passt sich an deine Module an.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Die App erwartet jetzt ${percent(pct)} ${lager ? 'weniger' : 'mehr'}. Das hat sie aus $dagen Tagen gelernt, die du eingetragen hast.';
  // begin il
  @override
  String get ilTitel =>
      'Vom Wechselrichter lernen';
  @override
  String get ilUitleg =>
      'Abends liest die App ab, wie viel Strom deine Module an dem Tag erzeugt haben. So passt die Vorhersage immer besser zu deinem Dach. Das Gerät muss alle deine Module messen.';
  @override
  String get ilWacht =>
      'Noch kein ganzer Tag gemessen. Öffne die App an zwei Abenden hintereinander, nach Sonnenuntergang und zu Hause.';
  @override
  String ilControle(int n) =>
      'Gemessene Tage: $n von 5. Danach lernt die App daraus.';
  @override
  String ilAnders(String paneel) =>
      'Die Messung weicht stark von dem ab, was die App erwartet. Deshalb lernt die App nicht daraus. Misst das Gerät alle deine Module? Stimmen deine Angaben unter „$paneel“?';
  @override
  String ilLeert(int n) =>
      'Die App lernt von deinen Modulen. Gemessene Tage: $n.';
  @override
  String get ilWeg =>
      'Die gemessenen Tage sind weg. Was du selbst eingetragen hast, bleibt.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Die App erwartet jetzt ${percent(pct)} ${lager ? 'weniger' : 'mehr'}. Das hat sie aus deinem gemessenen Ertrag gelernt.';
  @override
  String get ilFactorGoed =>
      'Die Vorhersage passt gut zu deinem gemessenen Ertrag.';
  @override
  String ilMarge(int pct) =>
      'An 4 von 5 Tagen hat deine Anlage höchstens ${percent(pct)} mehr oder weniger erzeugt als erwartet.';
  @override
  String ilWaakhond(String titel) =>
      'Ist „$titel“ an? Dann zählt auch, was die App selbst misst. Was du selbst einträgst, hat Vorrang.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Die Vorhersage passt gut zu deinen Einträgen ($dagen Tage).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Nutze ${isToday ? 'den heutigen' : 'den morgigen'} Tag: Danach kommen wahrscheinlich '
      '${switch (n) { 2 => 'zwei', 3 => 'drei', _ => 'ein paar' }} Tage mit viel weniger Sonne.';
  @override
  String get grijsNa => ' Danach weniger Sonne.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Pro Woche: $lijst.${geleerd ? ' So oft hast du sie eingeschaltet.' : ''}';
  @override
  String get voorstelAanpassen => 'Anpassen';
  @override
  String get hoeVaakPerWeek => 'Wie oft läuft jedes Gerät pro Woche?';
  @override
  String get geenVoorstel => 'Kein Vorschlag';
  @override
  String heroTimerNu(String namen) => 'Jetzt Timer stellen: $namen';
  @override
  String heroAanNu(String namen) => 'Jetzt einschalten: $namen';
  @override
  String get statusTimerNu => 'Timer jetzt stellen';
  @override
  String get statusAanNu => 'Jetzt einschalten';
  @override
  String get timerGezet => 'Timer gestellt';
  @override
  String timerGezetRond(String tijd) => 'Timer gestellt · Start gegen $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Der Timer von $apparaat ist gestellt';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      '${isToday ? 'Heute' : 'Morgen'} erwartet: ${approxKwh(kwh)} von deinem Dach';
  @override
  String get koopGratis => 'Kostenlos bleibt: der sonnigste Moment von heute.';
  @override
  String get koopOok => 'Einmal kaufen, dann bekommst du auch:';
  @override
  List<String> get koopPunten => const [
        'Deinen Plan mit Timerzeiten',
        'Benachrichtigungen',
        'Morgen und die nächsten Tage',
        'Das Widget',
        'Auto und Warmwasser',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat gestartet';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Notiert.'
          : '$apparaat gestartet. Notiert.';
  @override
  String aangezetOm(String tijd) => 'Gestartet um $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat ist gestartet';
  @override
  String get opbrengstFout => 'Gib bitte eine Zahl ein, zum Beispiel 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Gestern erwartete die App $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Das ist mehr, als deine Anlage an einem Tag liefern kann. Steht da Wh? Dann teile durch 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Zeiten in der Ortszeit von $plaats. Benachrichtigungen pausieren, solange dein Handy in einer anderen Zeitzone ist.';
  @override
  String zonweekBespaard(String money) => 'Seit Beginn gespart: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Ab $year spart dir das etwa $money';
  @override
  String get waakhond => 'Ertragswächter';
  @override
  String get waakhondUnknown =>
      'Noch zu wenige Daten. Trag ab und zu deinen Tagesertrag ein, dann prüft die App, ob deine Module liefern, was sie sollen.';
  @override
  String waakhondHealthy(int pct) =>
      'Deine Module liefern etwa ${percent(pct)} von dem, was die App erwartet. Das sieht gut aus.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Deine Module liefern etwa ${percent(pct)} von dem, was die App erwartet: etwas weniger als normal. Behalte es im Auge (Schatten, Schmutz?).';
  @override
  String waakhondCheck(int pct) =>
      'Deine Module liefern schon länger nur etwa ${percent(pct)} von dem, was die App erwartet. Prüfe deine Anlage: Schau in die App deines Wechselrichters und ruf deinen Installateur an, solange die Garantie läuft.';
  @override
  String get voerOpbrengstIn => 'Ertrag von gestern eintragen';
  @override
  String get opbrengstVraag =>
      'Wie viele kWh zeigte deine Wechselrichter-App für gestern?';
  @override
  String get opbrengstVeld =>
      "Ertrag gestern";
  @override
  String get waakhondUitlegTitel =>
      "Was macht der Ertragswächter?";
  @override
  String get waakhondUitleg =>
      "Die App rechnet jeden Tag aus, wie viel Strom deine Module erzeugen sollten.\n\nTrägst du ab und zu ein, was deine Wechselrichter-App anzeigt? Dann vergleicht der Wächter diese beiden Zahlen. Nur Tage mit genug Sonne zählen.\n\nHast du mindestens 5 solcher Tage eingetragen? Dann stellt der Wächter den Durchschnitt der letzten Tage, die du eingetragen hast (höchstens 20), neben das, was erwartet wurde. Das Ergebnis siehst du hier auf dem Bildschirm Heute. Ist es deutlich zu niedrig, kann etwas nicht stimmen: ein Wechselrichter, der ausfällt, ein defektes Modul, Schmutz oder neuer Schatten.\n\nWas du einträgst, nutzt die App auch, um die Vorhersage anzupassen. Die letzten Tage zählen am meisten.\n\nTrägst du nichts ein, macht der Wächter nichts.";
  @override
  String get begrepen =>
      "Verstanden";
  @override
  String get opslaan => 'Speichern';
  @override
  String get annuleren => 'Abbrechen';
  @override
  String get opbrengstBedankt => 'Gespeichert. Der Ertragswächter passt auf.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final tag = isToday ? 'Heute' : 'Morgen';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$tag ${approxPercent(pct)} weniger durch Hitze am Balkonkraftwerk (Schätzung).'
          : '$tag ${approxPercent(pct)} weniger durch Hitze auf dem Dach (Schätzung).',
      ExplanationKind.heavyClouds =>
        '$tag stark bewölkt: Deine Module liefern wenig.',
      ExplanationKind.mixedClouds =>
        '$tag wahrscheinlich wechselnd bewölkt: Die Sonne kommt und geht.',
      ExplanationKind.evenGrey =>
        '$tag wahrscheinlich gleichmäßig grau (Nebel oder eine dünne Wolkenschicht): Deine Module liefern den ganzen Tag weniger.',
      ExplanationKind.clearCool =>
        'Klarer Tag und kühl genug: ideale Bedingungen für deine Module.',
      ExplanationKind.clearLowSun => balkon
          ? '$tag: Klarer Himmel, aber zu dieser Jahreszeit steht die Sonne zu tief für dein Balkonkraftwerk.'
          : '$tag: Klarer Himmel, aber zu dieser Jahreszeit steht die Sonne zu tief für dein Dach.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Heute sonnig' : 'Heute teils sonnig'}: $window';
  @override
  String get tikVoorPlan => ' Tippe für deinen ganzen Plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Morgen sonnig' : 'Morgen teils sonnig'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: Stell den Timer auf $uren, noch heute Abend. Dann ist das Gerät morgen gegen $tijd Uhr fertig.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: Stell den Timer auf $uren, noch heute Abend. Dann startet das Gerät morgen gegen $tijd Uhr.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: Stell heute Abend die Endzeit auf $tijd Uhr.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: morgen um $tijd Uhr einschalten.';
  @override
  String avondTeVer(String name) =>
      '$name: zu weit im Voraus für den Timer – morgen früh einstellen.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: zu weit im Voraus für den Timer – ab $tijd Uhr einstellen.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Heute wenig Sonne' : 'Morgen wenig Sonne';
  @override
  String get widgetOud => 'Öffne SunMoment für einen neuen Plan';
  @override
  String widgetBijgewerkt(String tijd) => 'aktualisiert $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'aktualisiert ${opDag(weekday)}, $tijd Uhr';
  @override
  String get widgetPinTitel => 'SunMoment auf den Startbildschirm';
  @override
  String get widgetPinUitleg =>
      'Dann siehst du den Plan für heute, ohne die App zu öffnen.';
  @override
  String get widgetPinKnop => 'Widget hinzufügen';
  @override
  String get nietNu => 'Nicht jetzt';

  @override
  String get feedbackTitel => 'Feedback und Hilfe';
  @override
  String get feedbackRij => 'Schreib uns eine Nachricht';
  @override
  String feedbackNaar(String email) => 'Unsere E-Mail-Adresse: $email';
  @override
  String get feedbackUitleg =>
      'Stimmt etwas nicht, oder hast du eine Idee? Deine Nachricht geht über deine eigene Mail- oder Messenger-App. Schreib ruhig auf Deutsch.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Etwas stimmt nicht',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idee',
    FeedbackKind.melding => 'Hinweis kommt nicht',
    FeedbackKind.anders => 'Etwas anderes',
  };
  @override
  String get feedbackBericht => 'Deine Nachricht';
  @override
  String get feedbackTechInfo => 'Technische Infos mitschicken';
  @override
  String get feedbackTechUitleg =>
      'Hilft bei der Fehlersuche. Kein Name, keine Adresse, aber dein Ort und deine Einstellungen: Unten siehst du genau, was mitgeht. Deine Mail-App schickt aber deine E-Mail-Adresse mit.';
  @override
  String get feedbackVersturen => 'Senden';
  @override
  String get feedbackKopieer => 'Kopieren';
  @override
  String get feedbackGekopieerd =>
      'Kopiert. Füge es in eine Mail oder Nachricht ein.';
  @override
  String get feedbackGeenApp =>
      'Keine App zum Senden gefunden. Der Text ist kopiert; füge ihn in eine Mail oder Nachricht ein.';
  @override
  String get feedbackGeenAppVraag =>
      'Keine App zum Senden gefunden. Möchtest du den Text kopieren, um ihn selbst in eine Mail oder Nachricht einzufügen?';
  @override
  String get techInfoKop => 'Technische Infos (darfst du löschen)';
  @override
  String get beoordeel => 'SunMoment bewerten';
  @override
  String get checkTitel => 'Hinweis-Check';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Benachrichtigungen sind für SunMoment an'
      : 'Benachrichtigungen sind für SunMoment aus';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Die Kategorie „$naam“ ist an'
      : 'Die Kategorie „$naam“ ist in Android aus';
  @override
  String get checkBatterijOfStop =>
      "Der Energiesparmodus kann die Benachrichtigung blockieren. Oder hast du SunMoment in den Telefoneinstellungen zwangsweise beendet? Dann sind die geplanten Benachrichtigungen weg, bis du die App wieder öffnest.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Akku: keine Einschränkungen'
      : 'Die Akku-Optimierung kann den Hinweis blockieren';
  @override
  String checkGepland(bool ok) => ok
      ? 'Der nächste Morgenhinweis ist geplant'
      : 'Kein Morgenhinweis geplant. Das ist normal bei wenig Sonne oder wenn es keiner deiner sonnigsten Tage ist.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Die App hat sich noch nicht von selbst aktualisiert. Das passiert innerhalb eines Tages.'
      : 'Zuletzt von selbst aktualisiert: $tijd';
  @override
  String get openAppInstellingen => 'App-Einstellungen öffnen';

  @override
  String weetjesTitel(Country c) => 'Gut zu wissen';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Heimspeicher: erst nachrechnen', 'Ein Speicher rechnet sich oft erst nach vielen Jahren. Rechne mit deinem eigenen Verbrauch nach.');
  static const _weetje2 = ('Geräte nacheinander einschalten', 'Waschmaschine und Geschirrspüler ziehen vor allem beim Aufheizen viel Strom. Nacheinander passt mehr in deinen Solarstrom.');
  static const _weetje3 = ('Den Trockner nur laufen lassen, wenn jemand zu Hause ist', 'Sicherheitsexperten raten, den Trockner nicht unbeaufsichtigt laufen zu lassen, etwa wenn du weg bist. Häng einen Rauchmelder in den Raum, in dem er steht.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Die Saldierung endet auf einen Schlag am 1.\u00A0Januar 2027',
        'Sie wird nicht schrittweise abgebaut. Danach ist selbst genutzter Strom viel mehr wert als eingespeister.',
      ),
      (
        'Ein Festpreisvertrag rettet die Saldierung meist nicht',
        'Ab 2027 zahlst du Energiesteuer und Mehrwertsteuer auf allen Netzstrom, auch mit Festpreisvertrag. Nur wenn dein Vertrag die Saldierung wörtlich verspricht, kann es anders sein. Lies nach.',
      ),
      (
        'Ab 2027 ist Selbstnutzen etwa 0,22⁠–⁠0,30 € pro kWh wert',
        'Einspeisen bringt bei den meisten Festpreisverträgen netto fast nichts: 0 bis 3 Cent pro kWh.',
      ),
      (
        'Schalte deine Module nicht ab',
        'Mit einem Festpreisvertrag lohnt sich das nicht. Nur mit einem dynamischen Tarif kann es bei negativen Preisen sinnvoll sein.',
      ),
      (
        'Ein Heimspeicher lohnt sich meist (noch) nicht',
        'Er hält oft etwa 10 Jahre, aber bis er sich rechnet, kann es 15 Jahre oder länger dauern. Es gibt keine Förderung.',
      ),
      (
        'Geräte nacheinander einschalten, nicht gleichzeitig',
        'Waschmaschine und Geschirrspüler ziehen vor allem beim Aufheizen viel Strom. Nacheinander passt mehr in deinen Solarstrom.',
      ),
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Das Netz ist von 16:00 bis 21:00 am vollsten',
        'Die Regierung bittet, in diesen Stunden weniger Strom zu verbrauchen. Licht, Laptop, Fernseher und Kochen sind dann kein Problem.',
      ),
      (
        'Module auf dem Dach: meist keine Genehmigung nötig',
        'Die Module müssen aber dieselbe Neigung haben wie das Dach. Manchmal braucht es doch eine Genehmigung, etwa wenn der örtliche Plan sie nicht erlaubt. Deine Gemeinde weiß es.',
      ),
      (
        'Melde deine Solaranlage an',
        'Das ist gesetzlich Pflicht und geht über energieleveren.nl. Der Netzbetreiber braucht diese Information.',
      ),
      (
        'Melde auch deinen Heimspeicher an',
        'Hängt dein Speicher am Netz und hat er eine Leistung von 0,8\u00A0kW oder mehr? Dann registriere ihn selbst über energieleveren.nl.',
      ),
      (
        'Solarmodule am Haus: 0\u00A0% Mehrwertsteuer',
        'Auch für die Montage zahlst du keine Mehrwertsteuer. Module mit mehreren Funktionen, etwa PVT-Module, Solarkollektoren oder Module in Fenstern, haben 21\u00A0%.',
      ),
      (
        'Mehrwertsteuer auf Einspeisung: meist nichts zu tun',
        'Wer Strom einspeist, gilt offiziell als Unternehmer für die Mehrwertsteuer. Ohne USt-Nummer und mit höchstens 15.000 Wattpeak musst du nichts tun.',
      ),
      (
        'Mai ist der sonnigste Monat',
        'Im Mai scheint die Sonne in den Niederlanden im Schnitt 223 Stunden, mehr als in jedem anderen Monat.',
      ),
      (
        'Im Dezember zehnmal weniger Sonnenlicht als im Juni',
        'Über einen ganzen Tag ist die Sonnenstrahlung im Dezember nur ein Zehntel von der im Juni. Deine Module machen im Winter also viel weniger Strom.',
      ),
      (
        'An der Westküste scheint die Sonne am meisten',
        'Auch auf den westlichen Watteninseln. Bei Wind vom Meer bilden sich wegen des kalten Meerwassers weniger Haufenwolken.',
      ),
      (
        'Im Sommer ist die Sonne gegen halb zwei am stärksten',
        'Nicht um zwölf Uhr: In den Niederlanden steht die Sonne im Sommer gegen halb zwei am höchsten. Dann ist sie am stärksten.',
      ),
      (
        '2025 hatte Strom 581 Stunden einen negativen Preis',
        'Das war an der Strombörse, etwa 7\u00A0% des Jahres. Der Grund: mehr Sonnen- und Windstrom als nötig, an sonnigen und windigen Tagen im Frühling und Sommer.',
      ),
      (
        'Geschirrspüler: Wähle das Eco-Programm',
        'Es dauert länger, braucht aber über 25\u00A0% weniger Strom als das Standardprogramm. Immer voll statt dreiviertel voll spart noch einmal fast 20\u00A0%.',
      ),
    ],
    Country.be => const [
      (
        'Einspeisen bringt wenig',
        'Für Strom, den du ins Netz gibst, bekommst du nur ein paar Cent pro kWh. Netzstrom kostet schnell 25\u00A0Cent oder mehr. Selbst verbrauchen spart also am meisten.',
      ),
      (
        'Kapazitätstarif: große Spitzen vermeiden',
        'Dein Netzbetreiber misst jeden Monat die Viertelstunde, in der du am meisten Strom aus dem Netz beziehst. Du zahlst nach dem Durchschnitt dieser Monatsspitzen über 12 Monate, mindestens 2,5\u00A0kW. Schalte Geräte nacheinander ein, nicht gleichzeitig.',
      ),
      (
        'Günstige Netztarife von 11 bis 17\u00A0Uhr',
        'Seit 2026 hat der Tag-Nacht-Tarif jeden Tag auch günstige Stunden von 11:00 bis 17:00, neben der Nacht. Das passt zu den sonnigen Stunden.',
      ),
      (
        'Ältere Anlagen: rückwärts laufender Zähler bis 2030',
        'Anlagen bis 10\u00A0kW von vor 2024 behalten ihn bis Ende 2030, auch mit digitalem Zähler. Für sie bringt Timing jetzt wenig. Neuere oder größere Anlagen haben ihn nicht.',
      ),
      (
        'Steckersolar: unter 800\u00A0W bleiben',
        'Unter 800\u00A0W mit digitalem Zähler musst du nichts melden. Mit einem alten Zähler meldest du sie innerhalb von 30\u00A0Tagen bei Fluvius.',
      ),
      (
        'Verbrauch in Mijn Fluvius ansehen',
        'Mit einem digitalen Zähler siehst du dort pro Viertelstunde, was du beziehst und einspeist.',
      ),
      (
        'Brüssel: neue Netztarife 2028 und 2030',
        'Ab 1. Januar 2028 hängt ein Teil des Netzentgelts von der Leistung ab, die deinem Zuhause zur Verfügung steht, nicht von der Uhrzeit. Ab 1. Januar 2030 gibt es drei Blöcke: Spitze 17:00\u2060–\u206022:00, Tag 07:00\u2060–\u206017:00, Nacht 22:00\u2060–\u206007:00.',
      ),
      (
        'Exklusiver Nachttarif endet am 1. Januar 2028',
        'Dann endet der exklusive Nachttarif für Boiler und Speicherheizung ganz, und auch das Signal, das sie einschaltet. Bis dahin schaltet das Netz so einen Boiler: Er braucht keinen Timer.',
      ),
      _weetje1,
      (
        'Den Trockner laufen lassen, wenn du zu Hause bist',
        'Das rät die Feuerwehr. Sorge für einen funktionierenden Rauchmelder.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Der Juli ist der sonnigste Monat, nicht der Juni',
        'Im Juni sind die Tage am längsten, aber im Juli scheint die Sonne im Schnitt am meisten. Das misst das belgische Wetterinstitut KMI in Uccle.',
      ),
      (
        'Dynamischer Vertrag: ein Preis pro Viertelstunde',
        'Mit einem dynamischen Vertrag ändert sich dein Strompreis jede Viertelstunde. Die Preise für morgen stehen schon einen Tag vorher fest. Du brauchst dafür einen digitalen Zähler.',
      ),
      (
        'Wärmepumpenboiler: warmes Wasser mit Solarstrom',
        'Ein Wärmepumpenboiler braucht viel weniger Strom als ein normaler Elektroboiler. Lass ihn das Wasser heizen, wenn deine Module Strom machen, um die Mittagszeit.',
      ),
      (
        'Einspeisen zählt nicht für deine Spitze',
        'Für den Kapazitätstarif zählt nur der Strom, den du aus dem Netz holst. Speisen deine Module viel Strom ein, wird deine Spitze dadurch nicht höher.',
      ),
      (
        'Netzentgelte 2027: etwa 498\u00A0€ im Jahr',
        'Ein durchschnittlicher Haushalt in Flandern zahlt 2027 etwa 498\u00A0€ Netzentgelte für Strom, mit Mehrwertsteuer. Das sind 35\u00A0€ mehr als 2026.',
      ),
      (
        'Ein digitaler Zähler für alle bis Juli 2029',
        'Spätestens am 1.\u00A0Juli 2029 müssen in Flandern alle alten Zähler durch einen digitalen Zähler ersetzt sein.',
      ),
      (
        'Der Stroomvoorspeller zeigt Sonne und Wind bei dir',
        'Diese Website der flämischen Regierung schätzt jede Stunde, wie viel Strom aus Sonne und Wind kommt, auch pro Gemeinde. Es gibt auch eine Vorhersage für morgen.',
      ),
      (
        'Tarif Impact: drei Preise am Tag',
        'Mit einem digitalen Zähler kannst du bei deinem Lieferanten den Tarif Impact verlangen. Das Netz kostet dann am wenigsten von 01:00 bis 07:00 und von 11:00 bis 17:00, am meisten von 17:00 bis 22:00.',
      ),
      (
        'Auch am Wochenende teure Stunden',
        'Seit 2026 ist das Wochenende beim Tag-Nacht-Tarif nicht mehr ganz günstig. Auch samstags und sonntags kostet Strom von 07:00 bis 11:00 und von 17:00 bis 22:00 mehr.',
      ),
      (
        'Digitaler Zähler: gratis, für alle bis Ende 2029',
        'Einen alten Zähler durch einen digitalen Zähler zu ersetzen, ist gratis. Bis zum 31.\u00A0Dezember 2029 sollen alle Zähler in der Wallonie digital sein.',
      ),
      (
        'Brüssel: intelligenter Zähler auf Anfrage, ohne Mehrkosten',
        'Jeder Brüsseler Haushalt kann Sibelga bitten, ohne Mehrkosten einen intelligenten Zähler einzubauen. Nur für einen neuen Anschluss oder einen zusätzlichen Zähler zahlst du.',
      ),
      (
        'Brüssel: das ganze Wochenende Niedertarif',
        'Mit einem Tag-Nacht-Zähler zahlst du in Brüssel nachts, das ganze Wochenende und an gesetzlichen Feiertagen den niedrigen Tarif. Der hohe Tarif gilt nur werktags tagsüber.',
      ),
    ],
    Country.de => const [
      (
        'Selbst verbrauchen lohnt sich am meisten',
        'Neue kleine Anlagen bekommen etwa 7,7\u00A0Cent pro eingespeister kWh (2026). Netzstrom kostet im Schnitt etwa 37\u00A0Cent. Jede selbst genutzte kWh ist also viel mehr wert.',
      ),
      (
        'Solarspitzengesetz: Strom mittags nutzen',
        'Seit dem 25.\u00A0Februar 2025 dürfen neue Anlagen ohne Smart Meter höchstens 60\u00A0% ihrer installierten Leistung einspeisen. Mit Smart Meter gibt es bei negativen Börsenpreisen keine Vergütung.',
      ),
      (
        'Balkonkraftwerk: Einspeisen bringt fast nichts',
        'Ein Balkonkraftwerk darf bis 800\u00A0W Wechselrichter und 2.000\u00A0W Module haben. Melde es im Marktstammdatenregister an. Eingespeister Strom wird fast nie vergütet.',
      ),
      _weetje2,
      (
        'Heimspeicher: erst nachrechnen',
        'Ein Speicher lohnt sich nicht für jedes Haus. Es hängt von deinem Strompreis, deiner Einspeisevergütung und deinem Abendverbrauch ab.',
      ),
      (
        'Den Trockner nur laufen lassen, wenn jemand zu Hause ist',
        'Stiftung Warentest rät, den Trockner nicht unbeaufsichtigt laufen zu lassen, etwa wenn du weg bist. Häng einen Rauchmelder in den Raum, in dem er steht.',
      ),
      (
        'Wallbox oder Wärmepumpe: Das Netz darf drosseln',
        'Der Netzbetreiber darf neue Wallboxen, Wärmepumpen und Heimspeicher drosseln, aber nie ganz abschalten. Ein günstigeres Netzentgelt nach Uhrzeit gibt es nur mit so einem Gerät. Es gilt dann für allen Strom über denselben Zähler.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Keine Mehrwertsteuer auf Solaranlage und Heimspeicher',
        'Auf Solarmodule auf oder bei deinem Wohnhaus zahlst du keine Mehrwertsteuer. Das gilt auch für den Wechselrichter, die Montage und einen Heimspeicher.',
      ),
      (
        'Mieter oder Eigentümer: Balkonkraftwerk verlangen',
        'Ein Vermieter muss ein Balkonkraftwerk grundsätzlich erlauben; eine andere Optik allein reicht nicht für ein Nein, so der Bundesgerichtshof. In einer Eigentumswohnung müssen es die Eigentümer auch erlauben, entscheiden aber über das Wie mit.',
      ),
      (
        'Keine Einkommensteuer auf deinen Solarstrom',
        'Was Anlagen bis 30\u00A0kWp auf einem Einfamilienhaus einbringen, ist frei von Einkommensteuer. Das gilt auch für die Vergütung für eingespeisten Strom.',
      ),
      (
        'Jeder Anbieter muss einen dynamischen Tarif anbieten',
        'Seit 2025 muss jeder Stromanbieter einen dynamischen Tarif anbieten. Dafür brauchst du ein intelligentes Messsystem (Smart Meter). Du kannst es selbst verlangen; ein einmaliges Entgelt bis 100\u00A0Euro gilt als angemessen.',
      ),
      (
        'Der Börsenpreis ändert sich jede Viertelstunde',
        'Seit Oktober 2025 hat die Strombörse einen Preis pro Viertelstunde. Gebote für morgen müssen bis 12:00 vorliegen, also sind die Preise für morgen am Nachmittag bekannt.',
      ),
      (
        '573 Stunden mit negativem Strompreis',
        'Im Jahr 2025 war der Börsenstrompreis in 573 Stunden negativ, mehr als 2024 (457 Stunden). Mit einem dynamischen Tarif sind solche Stunden die günstigste Zeit zum Waschen.',
      ),
      (
        'Im Winter viel weniger Sonne',
        'Im Juni und Juli fallen im Mittel über 160\u00A0kWh Sonnenenergie pro Monat auf jeden Quadratmeter, im Dezember unter 20\u00A0kWh. Deine Module liefern im Winter also viel weniger.',
      ),
      (
        'Kalte, sonnige Tage sind gut für Solarmodule',
        'Solarmodule arbeiten bei Kälte effizienter. Ein klarer, kalter Tag bringt daher recht viel Strom.',
      ),
      (
        'Ein Kurzprogramm spart keinen Strom',
        'Ein Kurzprogramm spart Zeit, keine Energie. Die Temperatur zählt viel mehr als die Dauer. Nimm für normale Wäsche das Eco-Programm.',
      ),
      (
        'Geschirrspüler: nicht vorspülen',
        'Ein voller Geschirrspüler im Eco-Programm ist sparsamer als Spülen per Hand. Spül das Geschirr nicht vor, vor allem nicht mit warmem Wasser.',
      ),
      (
        '2025: Rekordjahr für Solarstrom',
        '2025 kamen 16\u00A0% des in Deutschland erzeugten Stroms aus Photovoltaik: 70,1\u00A0Milliarden kWh. So viel war es in einem ganzen Jahr noch nie seit Beginn der Erhebung 2018.',
      ),
      (
        'Solarstrom mit anderen teilen',
        'Seit 1.\u00A0Juni 2026 muss dein Netzbetreiber es möglich machen, Strom aus deiner Anlage mit anderen in seinem Netzgebiet zu teilen (Energy Sharing). Den übrigen Strom kaufen sie weiter bei einem Anbieter.',
      ),
    ],
    Country.at => const [
      (
        'Selbst nutzen ist meist mehr wert',
        'Viele Anbieter zahlen nur etwa 2\u2060–\u20606\u00A0Cent pro eingespeister kWh (2026). Die OeMAG zahlt den Marktpreis, der jeden Monat neu festgelegt wird. Netzstrom kostet viel mehr.',
      ),
      (
        'Neue Anlagen: Einspeisung auf 70\u00A0% begrenzbar',
        'Bei neuen oder erweiterten Anlagen darf der Netzbetreiber die Einspeisung auf 70\u00A0% der Modulleistung begrenzen. Ein Haushalt speist dadurch nur etwa 2\u00A0% weniger pro Jahr ein. An sonnigen Mittagen mehr selbst nutzen.',
      ),
      _weetje2,
      (
        'Heimspeicher: erst nachrechnen',
        'Ein Speicher rechnet sich oft erst nach vielen Jahren. Manche Länder fördern ihn, etwa das Burgenland. Rechne mit deinem eigenen Verbrauch nach.',
      ),
      _weetje3,
      (
        'Sommer: günstigeres Netz von 10:00 bis 16:00',
        'Vom 1. April bis 30. September ist das Netzentgelt pro kWh jeden Tag von 10:00 bis 16:00 um 20\u00A0% niedriger (2026). Auch 2027 gibt es dieses Zeitfenster. Du brauchst einen Smart Meter, der deinen Verbrauch je Viertelstunde misst.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Solarstrom teilen ohne Verein',
        'Mit dem neuen Stromgesetz (ElWG) darfst du Solarstrom auch über einen Peer-to-Peer-Vertrag teilen. Du musst keinen Verein mehr gründen. Den Preis vereinbarst du selbst, auch gratis ist möglich.',
      ),
      (
        'Energiegemeinschaft: weniger Abgaben auf geteilten Strom',
        'In einer Erneuerbare-Energie-Gemeinschaft (EEG) zahlst du auf geteilten Strom keine Elektrizitätsabgabe und keinen Erneuerbaren-Förderbeitrag. Im Lokal- oder Regionalbereich ist auch das Netzentgelt niedriger.',
      ),
      (
        'Eine kurze Spitze beim Einschalten zählt nicht automatisch',
        'Für den neuen Preis deiner höchsten Spitze zählt der Mittelwert einer ganzen Viertelstunde. Ein paar Minuten hohe Leistung beim Einschalten eines Geräts machen diese Viertelstunde nicht automatisch teuer.',
      ),
      (
        'Ab Oktober 2027: günstigeres Netz in Winternächten',
        'Vom 1. Oktober bis 31. März wird das Netzentgelt jede Nacht von 23:00 bis 05:00 niedriger, erstmals im Oktober 2027. Dein Netzbetreiber muss deinen Smart Meter viertelstündlich ablesen können.',
      ),
      (
        'Viertelstundenmessung: oft selbst einschalten',
        'Für das günstigere Netzentgelt im Sommer brauchst du einen Smart Meter, der jede Viertelstunde misst. Das kannst du meist selbst im Kundenportal aktivieren.',
      ),
      (
        'Ein dynamischer Tarif passt nicht zu allen',
        'Bei einem dynamischen Tarif ändert sich der Preis jede Stunde oder sogar jede Viertelstunde. Die Preise erfährst du erst am Vortag. Brauchst du Strom vor allem früh morgens und abends, ist laut Ministerium ein fixer Tarif wahrscheinlich besser.',
      ),
      (
        'Sozialtarif: 6 Cent pro kWh für die Energie',
        'Bist du vom ORF-Beitrag befreit (nicht wegen eines Studiums), zahlst du für die Energie nur 6 Cent pro kWh, für höchstens 2.900 kWh im Jahr. Netzentgelt, Steuern und Abgaben kommen dazu.',
      ),
      (
        'Wärmepumpe: bis zu 5.000 Euro Förderung 2027',
        'Ersetzt du eine Öl-, Gas- oder Kohleheizung oder Elektrospeicheröfen durch eine Wärmepumpe, bekommst du 2027 bis zu 5.000 Euro, solange Geld da ist. Stell den Antrag, bevor du etwas bestellst: frühere Arbeiten zählen nicht.',
      ),
      (
        'Die Sonne ist je nach Region sehr verschieden',
        'In Neusiedl am See scheint die Sonne im Schnitt rund 2.100 Stunden im Jahr, in Krimml nur rund 1.360 Stunden. Wie viel Solarstrom du erzeugst, hängt also stark vom Wohnort ab.',
      ),
      (
        'Rund 11 GW Solaranlagen',
        'Ende 2025 gab es in Österreich rund 11 GW an Photovoltaik. Allein 2025 kamen rund 1,8 GW dazu.',
      ),
      (
        'Mehr E-Autos als Benzin und Diesel zusammen',
        'Im Oktober 2026 wurden in Österreich 8.434 neue Elektroautos zugelassen. Schon im zweiten Monat in Folge waren das mehr als neue Benzin- und Dieselautos zusammen.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Steckersolar: unter 800\u00A0W',
        'Unter 800\u00A0Watt brauchst du keinen Netzzugangsvertrag. Melde die Anlage deinem Netzbetreiber zwei Wochen, bevor du sie einschaltest.',
      ),
      (
        'Ab 2027: Deine höchste Viertelstunde zählt',
        'Ab 2027 rechnet dein Netzbetreiber auch nach deiner höchsten Viertelstunde im Monat ab. Wann das beginnt, ist je Netzbereich verschieden. Spätestens ab 1. Juli 2028 gilt es für alle. Lass große Geräte nacheinander laufen: So bleibt die Spitze niedrig.',
      ),
    ],
    Country.ch => const [
      (
        'Selbst nutzen bringt etwa 15⁠–⁠20\u00A0Rp. pro kWh mehr als einspeisen',
        'Netzstrom kostet 2026 etwa 27.7\u00A0Rp. pro kWh (Median). Für eingespeisten Strom gibt es je nach Energieversorger 6\u2060–\u206013\u00A0Rp.',
      ),
      (
        'Selbst verbrauchen lohnt sich am meisten',
        'Netzstrom kostet ab 1. Januar 2027 etwa 26.5 Rp. pro kWh (Median). Eingespeister Strom bringt viel weniger, also spart Selbstnutzen am meisten.',
      ),
      (
        "Viele Netzbetreiber: höchstens 70\u00A0% Einspeisung",
        "Viele Netzbetreiber (etwa CKW und WWZ) lassen neue Anlagen und Anlagen mit neuem Wechselrichter höchstens 70\u00A0% der Modulleistung einspeisen. Das Gesetz erlaubt ihnen seit 1. Januar 2026, so höchstens 3\u00A0% der Jahresproduktion abzuregeln. An sonnigen Mittagen mehr selbst nutzen.",
      ),
      (
        'Ab 2027 kann die Rückliefervergütung dem Marktpreis folgen',
        'Ab 1.\u00A0Januar 2027 darf dein Versorger den Preis zum Zeitpunkt der Einspeisung zahlen. An sonnigen Mittagen ist er oft tief. Kleine Anlagen behalten ein gesetzliches Minimum.',
      ),
      (
        'Prüfe deinen Nacht- und Mittagstarif',
        'Viele Versorger schaffen den günstigen Niedertarif in der Nacht ab. Manche machen dafür den Mittag günstiger. Schau auf dein Tarifblatt, bevor du nachts wäschst.',
      ),
      (
        'Steckersolar: bis 600\u00A0W',
        'Kleine Plug-in-Anlagen sind bis 600\u00A0Watt erlaubt. Melde sie deinem Netzbetreiber, bevor du sie einschaltest.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Solarstrom mit Nachbarn teilen: 40\u00A0% weniger Netzkosten",
        "Seit 1. Januar 2026 kannst du mit Nachbarn im selben Netzgebiet eine lokale Elektrizitätsgemeinschaft (LEG) bilden. Für den geteilten Solarstrom zahlst du 40\u00A0% weniger Netznutzungstarif, oder 20\u00A0%, wenn der Strom über einen Transformator muss.",
      ),
      (
        "Kleine Anlagen: mindestens 6\u00A0Rp. pro kWh",
        "Anlagen unter 30 kW erhalten für eingespeisten Solarstrom gesetzlich mindestens 6\u00A0Rp. pro kWh. Ist der Marktpreis tiefer, zahlt dein Netzbetreiber die Differenz quartalsweise nach.",
      ),
      (
        "Steile Module erhalten einen Bonus",
        "Sind deine Module mindestens 75 Grad geneigt, etwa an einer Fassade? Dann gibt es bei Pronovo zusätzlich zur Einmalvergütung einen Bonus: 400 CHF pro kW für integrierte, 200 CHF pro kW für angebaute Module.",
      ),
      (
        "Einmalvergütung ab 2 kW",
        "Die Einmalvergütung von Pronovo gibt es nur für Anlagen ab 2 kW mit einem fixen Standort. Ein kleines Steckersolargerät gehört nicht dazu.",
      ),
      (
        "2027: Energie und Netz kosten fast gleich viel",
        "2027 zahlt ein typischer Haushalt etwa 11.35\u00A0Rp. pro kWh für die Energie und 10.94\u00A0Rp. für das Netz (Median). Den Tarif deiner Gemeinde findest du auf strompreis.elcom.admin.ch.",
      ),
      (
        "Dynamische Netztarife sind jetzt erlaubt",
        "Seit 2026 darf dein Netzbetreiber einen dynamischen Netztarif verrechnen, der Verbrauch bei ruhigem Netz belohnt. Ist das sein Standardtarif, muss er auch einen Tarif ohne dynamischen Teil anbieten.",
      ),
      (
        "Waschmaschine: etwa 10\u00A0% deines Stroms",
        "Eine Waschmaschine braucht im Schnitt etwa 10\u00A0% des Stroms eines Haushalts. Wähle das Sparprogramm mit 20\u2060–\u206030 Grad: Es dauert länger, aber das Kurzprogramm braucht viel mehr Strom und Wasser.",
      ),
      (
        "Geschirrspüler schlägt Handabwasch",
        "Ein moderner Geschirrspüler braucht für gleich viel Geschirr nur halb so viel Wasser und ein Viertel weniger Strom als der Handabwasch. Starte ihn erst, wenn er voll ist, und spül nicht vor.",
      ),
      (
        "Solarstrom deckt fast 14\u00A0% des Verbrauchs",
        "2025 erzeugten Solaranlagen in der Schweiz 7948 GWh Strom. Das sind 13.7\u00A0% des gesamten Stromverbrauchs des Landes in diesem Jahr.",
      ),
      (
        "Im April war Solarstrom nur 2.3\u00A0Rp. wert",
        "Im April 2026 war Solarstrom am Markt im Mittel nur 2.3\u00A0Rp. pro kWh wert (ohne MWST). Netzstrom kostet über zehnmal so viel. Selbst nutzen lohnt sich im Frühling also besonders.",
      ),
      (
        "So viel Sonne bekommt dein Dach",
        "Auf sonnendach.ch zeigt der Bund für jedes Dach, wie viel Strom und Wärme es liefern kann. Es gibt auch eine Version für Fassaden.",
      ),
      (
        "Ein Auto steht 23 Stunden am Tag still",
        "Laut EnergieSchweiz steht ein Personenwagen im Schnitt 23 Stunden am Tag still. Es bleibt also oft Zeit, ein Elektroauto bei Sonnenschein zu laden.",
      ),
    ],
    Country.li => const [
      (
        'Frag, was du für eingespeisten Strom bekommst',
        'Vergleiche die Vergütung für eingespeisten Strom mit deinem Strompreis. Kostet Netzstrom mehr, spart Selbstnutzen am meisten.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      (
        'Ab 2027: Deine höchste Viertelstunde zählt',
        'Ab 1. Januar 2027 zahlst du bei den Liechtensteinischen Kraftwerken (LKW) auch für die Viertelstunde im Monat, in der du am meisten Strom gleichzeitig brauchst: 2.10 CHF pro kW. Von 17:00 bis 22:00 kostet jede kWh 2.10 Rp. mehr.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Einspeisung: der Börsenpreis jeder Viertelstunde',
        'Bei der marktorientierten Vergütung von LKW bekommt eingespeister Strom den Börsenpreis jeder Viertelstunde, aber nie weniger als null. An sonnigen Nachmittagen ist der Preis oft tief: Dann lohnt Selbstnutzen am meisten.',
      ),
      (
        '303 Stunden mit einem Preis unter null',
        '2025 lag der Preis an der Strombörse 303 Stunden unter null. Mit den vielen Solaranlagen kommt das immer öfter vor. Am tiefsten war er am 11. Mai zwischen 13:00 und 14:00.',
      ),
      (
        'Das Netz kostet im Sommer weniger',
        '2027 kostet das Netz bei LKW vom 1. April bis 30. September 6.70 Rp. pro kWh. Von Oktober bis März sind es 8.80 Rp. pro kWh (ohne MWST).',
      ),
      (
        'LKWfree: ab 2027 ein Preis pro Viertelstunde',
        'Ab 2027 folgt der dynamische Tarif LKWfree dem Börsenpreis jeder Viertelstunde, plus 1.40 Rp. pro kWh. Die Preise für morgen siehst du einen Tag im Voraus.',
      ),
      (
        'Anderer Tarif? Nur auf 1. Januar oder 1. Juli',
        'Bei LKW kannst du den Tarif nur auf den 1. Januar oder 1. Juli wechseln. Melde es zwei Monate vorher: für den 1. Juli also bis Ende April.',
      ),
      (
        'Solaranlage: 650 CHF pro kWp vom Land',
        'Auf einem bestehenden Dach gibt das Land 650 CHF pro kWp, für 10 kWp also 6500 CHF. Die Gemeinde gibt meist bis zum gleichen Betrag dazu. Frag bei deiner Gemeinde nach.',
      ),
      (
        'Förderung? Erst die Zusicherung, dann anfangen',
        'Fang mit Solaranlage oder Wärmepumpe erst an, wenn die Förderung zugesichert ist. Fängst du früher an, verlierst du den Anspruch auf Förderung.',
      ),
      (
        'Wärmepumpenboiler: 750 CHF Förderung',
        'Für einen Wärmepumpenboiler für Warmwasser gibt das Land 750 CHF. Pro Wohnung wird ein Boiler gefördert.',
      ),
      (
        'Jedes dritte Gebäude macht Solarstrom',
        'Ende 2025 liefen in Liechtenstein 3852 Solaranlagen mit zusammen 87.1 MWp. Damit macht rund ein Drittel aller Gebäude eigenen Solarstrom.',
      ),
      (
        'Wasch bei 20 Grad',
        'Nicht stark verschmutzte Wäsche wird bei 20 Grad gut sauber, sagt LKW. Das spart bis zu 70\u00A0% Energie gegenüber einem Waschgang bei 60 Grad.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Steckersolar: bis 600\u00A0W',
        'Kleine Plug-in-Anlagen sind bis 600\u00A0Watt erlaubt. Melde deine Anlage bei LKW an. LKW passt deinen Zähler kostenlos an.',
      ),
    ],
    Country.lu => const [
      (
        'Einspeisen oder selbst nutzen?',
        'Schau, was du für eingespeisten Strom bekommst, und vergleiche es mit deinem Strompreis. Kostet Netzstrom mehr, lohnt sich Selbstnutzen am meisten.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Feste Vergütung für Anlagen mit Start 2027',
        'Beginnt deine Anlage bis 10 kWp 2027 mit der Einspeisung, beträgt die feste Vergütung 0,1293 Euro pro kWh. Von 10 bis 30 kWp sind es 0,1215 Euro.',
      ),
      (
        'Klimabonus oder feste Vergütung',
        'Bekommst du den Klimabonus für neue Solarmodule, verzichtest du auf eine feste Vergütung für eingespeisten Strom. Deinen Überschuss darfst du aber zum Marktpreis verkaufen.',
      ),
      (
        'Klimabonus direkt von der Rechnung',
        'Ab dem 1. Januar 2027 kann der Klimabonus für neue Solarmodule, mit oder ohne Batterie, direkt von der Rechnung abgezogen werden. Die Firma muss dir den ganzen Betrag als Rabatt weitergeben.',
      ),
      (
        'Heimspeicher: bis 2.250 Euro Klimabonus',
        'Für einen Heimspeicher zu deinen Solarmodulen bekommst du den Klimabonus. Der Speicher muss mindestens 2 kWh haben; ab 9 kWh gibt es das Maximum von 2.250 Euro.',
      ),
      (
        'Wärmepumpe: höherer Klimabonus bis Ende Juni 2027',
        'Bestellst du bis zum 30. Juni 2027 eine Wärmepumpe für ein bestehendes Zuhause, ist der Klimabonus höher. Die Rechnung muss dann bis zum 31. Dezember 2028 kommen.',
      ),
      (
        'Dein Smart Meter misst jede Viertelstunde',
        'Der Smarty-Zähler von Creos speichert deinen Stromverbrauch jede Viertelstunde. Am Zähler gibt es einen Anschluss für ein separates Display oder ein Smart-Home-System.',
      ),
      (
        'Juli: sechsmal so viel Sonne wie Dezember',
        'Laut MeteoLux scheint die Sonne im Juli im Schnitt etwa sechsmal so lange wie im Dezember. Deine Module liefern im Winter also viel weniger Strom.',
      ),
      (
        'Die Sonne ist die größte Stromquelle',
        '2025 kamen 34\u00A0% des in Luxemburg erzeugten Stroms von der Sonne. Damit überholte Solarstrom zum ersten Mal den Wind.',
      ),
      (
        'Ältere Anlage? Kostenlos auf Eigenverbrauch',
        'Speist deine ältere Anlage den ganzen Strom ins Netz ein? Du kannst ohne Zusatzkosten auf Eigenverbrauch umstellen. Wende dich dafür an deinen Netzbetreiber.',
      ),
      (
        'Trockner: bügeltrocken wählen',
        'Das Programm „bügeltrocken“ braucht weniger Energie als „schranktrocken“. Noch sparsamer: Wäsche draußen aufhängen und vorher gut schleudern.',
      ),
      (
        'Strompreisrabatt auch 2027',
        'Die Regierung hat vereinbart, 2027 weiter 4 Cent pro kWh (inkl. MwSt.) deines Strompreises zu zahlen. Das gilt für Haushalte, die weniger als 25.000 kWh im Jahr verbrauchen.',
      ),
      (
        'Netzkosten: Achte auf deine Leistung',
        'Seit dem 1. Januar 2025 hat jeder Haushalt eine Referenzleistung. Brauchst du mehr Strom gleichzeitig, kostet dieser zusätzliche Teil mehr pro kWh. Für die meisten Haushalte macht das derzeit wenig aus. Geräte nacheinander laufen zu lassen, hilft.',
      ),
    ],
    Country.gb => const [
      (
        'Selbst nutzen ist mehr wert als einspeisen',
        'Jede selbst genutzte kWh spart etwa 33p (Preisdeckel Januar\u2060–\u2060März 2027). Die meisten Einspeisetarife zahlen 3p bis 15p pro kWh.',
      ),
      (
        'Prüfe, was dein Einspeisetarif zahlt',
        'Große Anbieter müssen mehr als 0p pro eingespeister kWh zahlen. Manche zahlen nur etwa 3p, Tarife für eigene Kunden oft 12p bis 15p. Der Abnehmer muss nicht dein Stromanbieter sein.',
      ),
      (
        'Alter Feed-in Tariff? Jede eigene kWh zählt',
        'Mit einem alten Feed-in Tariff ohne Einspeisezähler gilt meist die Hälfte deiner Erzeugung als eingespeist. Mehr Selbstnutzung senkt diese Zahlung nicht.',
      ),
      (
        'Steckersolar ist seit 27.\u00A0August 2026 erlaubt',
        'In England, Schottland und Wales darfst du ein zugelassenes Steckerset bis 800\u00A0W pro Wohnung nutzen. Kauf ein komplettes Set. In Nordirland ist es noch nicht erlaubt.',
      ),
      (
        'Keine Mehrwertsteuer auf Strom bis 31.\u00A0März 2027',
        'Vom 1. Oktober 2026 bis 31. März 2027 gibt es keine Mehrwertsteuer auf Haushaltsstrom. Vom Installateur montierte Module und Speicher haben bis dahin auch 0\u00A0%.',
      ),
      (
        'Nordirland: Selbstnutzen lohnt sich am meisten',
        'Strom von Power NI kostet seit Juli 2026 etwa 34\u00A0Pence pro kWh mit Mehrwertsteuer. Für Einspeisung zahlt Power NI vom 1. Oktober 2026 bis 30. September 2027 11,88\u00A0Pence pro kWh, einmal im Jahr ausgezahlt.',
      ),
      (
        'Elektroauto: Die Wallbox startet vielleicht später',
        'Neue Wallboxen zu Hause meiden ab Werk die Stoßzeiten an Werktagen. Das kannst du ändern. Außerdem können sie bis zu einer halben Stunde später starten als eingestellt. Laden kann also nach der gezeigten Zeit beginnen.',
      ),
      (
        'Den Trockner nur laufen lassen, wenn du zu Hause bist',
        'Die Feuerwehr in Cornwall rät: Waschmaschine und Trockner nie nachts oder unbeaufsichtigt laufen lassen. Die Londoner Feuerwehr rät: das Flusensieb nach jedem Durchgang reinigen.',
      ),
      (
        'Wärmepumpentrockner? Prüfe den Rückruf',
        'Die Londoner Feuerwehr bittet, bestimmte Wärmepumpentrockner von Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona und Montpellier nicht mehr zu nutzen. Prüfe deinen und lass ihn umrüsten.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: günstige Stunden meist nachts',
        'Mit Economy 7 hast du jede Nacht sieben günstigere Stunden, meist von 00:00 bis 07:00. Die genauen Stunden hängen von deinem Anbieter und deinem Zähler ab. Schau auf deine Rechnung.',
      ),
      (
        'Strom ist am frühen Abend am teuersten',
        'Am Großhandelsmarkt ist Strom meist in der Abendspitze am teuersten und nachts am günstigsten. Ofgem nennt 16:00 bis 19:00 als Abendspitze.',
      ),
      (
        'Geld für weniger Strom zu Spitzenzeiten',
        'Mit dem Demand Flexibility Service von NESO, dem Betreiber des Stromsystems, kann dein Anbieter dich belohnen, wenn du zu Spitzenzeiten weniger Strom nutzt. Du brauchst einen Smart Meter. Aussetzen kostet nichts.',
      ),
      (
        'Wie sauber ist dein Strom? Tage im Voraus',
        'NESO sagt für jede Region in Großbritannien voraus, wie sauber der Strom ist, mehr als vier Tage im Voraus, auf carbonintensity.org.uk. Lass deine Geräte laufen, wenn der Strom am saubersten ist.',
      ),
      (
        'Startzeitvorwahl: höchstens einen Tag im Voraus',
        'Laut Gesetz lässt sich die Startzeitvorwahl einer neuen Waschmaschine, eines Waschtrockners oder Geschirrspülers höchstens einen Tag im Voraus einstellen. Stell sie also frühestens am Tag vor den sonnigen Stunden ein.',
      ),
      (
        'Steckersolar in England: nicht an Holz',
        'Ohne Baugenehmigung darf ein Steckersolargerät in England nicht an einer Holzwand, einem Holzbalkon, Holzzaun oder Holztor oder an einer Holzverkleidung hängen. Wähle einen Platz, der nicht aus Holz ist.',
      ),
      (
        'Keine Einkommensteuer auf verkauften Solarstrom',
        'Auf Strom, den du von Modulen an deinem Haus verkaufst, zahlst du keine Einkommensteuer. Bedingung: Du willst nicht viel mehr Strom erzeugen, als dein Haus verbraucht.',
      ),
      (
        'Shetland: Der Mai ist sonniger als der Juni',
        'In Lerwick auf Shetland scheint die Sonne im Mai im Mittel etwa 192 Stunden, mehr als im Juni (148 Stunden). Im Dezember sind es nur etwa 21 Stunden.',
      ),
      (
        'Nordirland: Economy 7 geht mit der Uhr mit',
        'Bei Power NI liegen die sieben günstigen Stunden in der Winterzeit von 01:00 bis 08:00 und in der Sommerzeit von 02:00 bis 09:00. Sie verschieben sich, wenn die Uhr umgestellt wird.',
      ),
      (
        'Nordirland: Der Mai ist der sonnigste Monat',
        'In Nordirland scheint die Sonne im Mai am meisten und im Dezember am wenigsten. Juli und August haben oft weniger Sonne als gedacht, mit mehr Wolken und Westwind.',
      ),
    ],
    Country.fr => const [
      (
        'Selbst nutzen ist etwa 0,19\u00A0€ pro kWh wert',
        'Netzstrom kostet etwa 0,20\u00A0€ pro kWh (Tarif Bleu Base seit dem 1. August 2026). Neue Anlagen (ab dem 5. Juni 2026) bekommen nur 0,011\u00A0€ pro eingespeister kWh.',
      ),
      (
        'Keine Solarprämie mehr für neue Anlagen',
        'Seit dem 5. Juni 2026 bekommen neue Anlagen keine „prime à l’autoconsommation“ mehr, und die Vergütung fiel auf 0,011\u00A0€ pro kWh. Ältere Verträge behalten ihren Tarif 20 Jahre.',
      ),
      (
        'Günstige Stunden wandern in den Nachmittag',
        'Enedis verlegt einen Teil der „heures creuses“ in den Nachmittag, je nach Jahreszeit. Schau auf deiner Rechnung nach, ob sich deine Stunden geändert haben.',
      ),
      (
        'Steckerset: zuerst bei Enedis melden',
        'Ein Plug-and-play-Solarset meldest du bei Enedis mit der kostenlosen CACSI-Vereinbarung. Strom, den es ins Netz schickt, wird nicht bezahlt. Lass deine Geräte laufen, wenn es Strom macht.',
      ),
      (
        'Tempo: Solarstrom an roten Tagen nutzen',
        'Mit der Option Tempo kostet Strom in den Spitzenstunden der 22 roten Tage mehr als 0,70\u00A0€ pro kWh. Lass deine Geräte an roten Tagen mit Solarstrom laufen oder warte auf einen blauen Tag.',
      ),
      (
        'Den Trockner nur laufen lassen, wenn du zu Hause bist',
        'Ein Feuerwehrmann rät, den Trockner nicht laufen zu lassen, wenn du weg bist oder schläfst. Reinige das Flusensieb nach jedem Durchgang. Jede Wohnung braucht einen Rauchmelder.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Solarmodule aufs Dach? Zuerst zur Gemeinde',
        'Für Solarmodule auf einem Dach reichst du zuerst eine „déclaration préalable“ bei der Mairie ein. Ist die Akte vollständig, hat die Gemeinde 1 Monat Zeit. Kommt keine Antwort, gilt sie meist als Ja.',
      ),
      (
        '5,5\u00A0% Mehrwertsteuer auf kleine Solaranlagen',
        'Module bis 9 kW auf einer Wohnung haben 5,5\u00A0% statt 20\u00A0% Mehrwertsteuer. Der Installateur muss zertifiziert sein, und der Strom muss vor Ort verbraucht werden. Ein Heimspeicher zählt nicht dazu.',
      ),
      (
        'Bis 3 kWp: keine Steuer auf verkauften Strom',
        'Geld für Strom aus einer Anlage bis 3 kWp ist frei von Einkommensteuer und Sozialabgaben. Das gilt für den Verkauf von allem oder nur vom Überschuss, wenn die Anlage nicht beruflich genutzt wird.',
      ),
      (
        'Tempo: die Farbe von morgen um 10:30',
        'RTE veröffentlicht jeden Tag um 10:30 die Tempo-Farbe des nächsten Tages. So weißt du rechtzeitig, ob die Waschmaschine besser heute oder morgen läuft.',
      ),
      (
        'Der 24. und 31. Dezember sind nie rot',
        'Seit dem 1. November 2026 können der 24. und 31. Dezember keine roten Tempo-Tage mehr sein. Blau oder weiß können sie noch sein.',
      ),
      (
        'Nachts immer mindestens 5 günstige Stunden',
        'Auch mit günstigen Stunden am Nachmittag behältst du nachts mindestens 5 günstige Stunden am Stück, zwischen 23:00 und 07:00.',
      ),
      (
        'Boiler mit Zeitschaltuhr? Selbst umstellen',
        'Ein Boiler, der am Zähler hängt, folgt den neuen günstigen Stunden von selbst. Nutzt du eine eigene Zeitschaltuhr, stell sie um, wenn sich deine Stunden ändern.',
      ),
      (
        'Der regulierte Tarif ändert sich im Februar und August',
        'Der Tarif Bleu ändert sich zweimal im Jahr, im Februar und im August. Prüfe dann, ob sich das Verschieben noch genauso lohnt.',
      ),
      (
        'Mittags kostet Strom manchmal weniger als nichts',
        'Im Jahr 2025 war der Großhandelspreis 513 Stunden lang negativ, vor allem mittags von April bis August. Mit einem Festpreis siehst du das nicht auf deiner Rechnung.',
      ),
      (
        'Der Süden hat fast doppelt so viel Sonne',
        'Brest und Rouen haben etwa 1.500 Sonnenstunden im Jahr, Marseille etwa 2.800. Je weiter südlich du wohnst, desto mehr Strom machen deine Module.',
      ),
      (
        'EcoWatt: der Wetterbericht für Strom',
        'EcoWatt von RTE und ADEME zeigt, wie ausgelastet das Netz ist. Grün: kein Alarm. Orange: das Netz ist knapp. Rot: sehr knapp, ohne weniger Verbrauch drohen Abschaltungen.',
      ),
      (
        'Heimspeicher: in Frankreich selten rentabel',
        'Laut photovoltaique.info rechnet sich ein Speicher für deinen eigenen Solarstrom in Frankreich selten, weil er viel kostet. Lass deine Geräte lieber laufen, wenn die Sonne scheint.',
      ),
    ],
    Country.dk => const [
      (
        'Selbst nutzen ist mehr wert als verkaufen',
        'Überschuss wird zum stündlichen Marktpreis bezahlt, im Frühjahr mittags oft nur etwa 20\u00A0Øre pro kWh. Strom kaufen kostet viel mehr: Netzentgelt und Mehrwertsteuer kommen dazu.',
      ),
      (
        'Im Winter 17\u2060–\u206021\u00A0Uhr meiden',
        'Vom 1. Oktober bis 31. März verlangen die meisten Netzbetreiber von 17:00 bis 21:00 ihren höchsten Tarif. Bei Radius sind es im Winter 2026\u2060–\u206027 etwa 100\u00A0Øre pro kWh, nachts etwa 11\u00A0Øre.',
      ),
      (
        'Stromsteuer 2026 und 2027 fast null',
        'Die Elafgift beträgt vom 1. Januar 2026 bis 31. Dezember 2027 etwa 1\u00A0Øre pro kWh, vorher etwa 90\u00A0Øre. Strom ist billiger, also spart das Verschieben in die Sonne etwas weniger.',
      ),
      (
        'Balkonmodule: nicht in die normale Steckdose',
        'In Dänemark dürfen Solarmodule nicht über einen normalen Stecker angeschlossen werden. Balkonmodule sind nur erlaubt, wenn eine zugelassene Elektrofachkraft sie wie eine normale Anlage anschließt.',
      ),
      (
        'Trockner: Rauchmelder und sauberes Sieb',
        'Laut Bolius kann ein funktionierender Rauchmelder bei einem Brand Leben retten: teste ihn regelmäßig. Reinige das Flusensieb des Trockners nach jedem Durchgang.',
      ),
      (
        'Das Netzentgelt ändert sich über den Tag',
        'Laut Forbrugerrådet Tænk ändert sich das Netzentgelt über den Tag, mit festem wie mit variablem Preis. Im Winter ist es meist von 17:00 bis 21:00 am höchsten. Verschiebe, was geht, in die günstigsten Stunden.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Gefrierschrank in teuren Stunden nicht ausschalten',
        'Die dänische Energiebehörde sagt: Schalte den Gefrierschrank nicht aus, um ein paar Kronen zu sparen. Lebensmittel halten dann kürzer, und danach braucht er mehr Strom, um wieder kalt zu werden.',
      ),
      (
        'Ein langes Eco-Programm spart Energie',
        'Ein kurzes Spülprogramm braucht oft mehr Energie als ein langes Eco-Programm, sagt Sparenergi. Wähle Eco und lass es in Ruhe laufen, wenn die Sonne scheint.',
      ),
      (
        'Startzeitvorwahl kostet fast nichts',
        'Eine Waschmaschine, die auf ihre Startzeit wartet, braucht nur wenige Watt, sagt Sparenergi. Später starten lohnt sich sogar mit festem kWh-Preis: Der Stromtransport ist nachts billiger.',
      ),
      (
        'Am meisten Sonne am Kattegat und auf Bornholm',
        'In Dänemark scheint die Sonne im Schnitt etwa 1.669\u00A0Stunden im Jahr (1991–2020). Die Kattegat-Region und Bornholm bekommen am meisten Sonne, Mitteljütland am wenigsten.',
      ),
      (
        'Im Juni fünfmal so viel Sonne wie im Dezember',
        'Normalerweise scheint die Sonne im Juni etwa 227\u00A0Stunden und im Dezember nur etwa 43\u00A0Stunden (DMI, 1991–2020). Im Winter machen Solarmodule also viel weniger Strom.',
      ),
      (
        'Module arbeiten auch ohne sichtbare Sonne',
        'Dänemark ist nicht das Land mit den meisten Sonnenstunden. Trotzdem funktioniert Solarstrom hier gut, sagt die Energistyrelsen: Die Sonne muss nicht sichtbar sein, damit die Module Strom machen.',
      ),
      (
        'Der erste Offshore-Windpark der Welt',
        'Der erste Offshore-Windpark der Welt ist dänisch: Vindeby vor Lolland, aus dem Jahr 1991. Heute kommen mehr als 40\u00A0% des dänischen Stroms aus Windrädern.',
      ),
      (
        'Etwa 175.000 Solaranlagen',
        'Am 30. September 2026 waren in Dänemark 175.455 Solaranlagen ans Netz angeschlossen, zusammen etwa 5.468\u00A0MW.',
      ),
      (
        'Jedes vierte Auto fährt elektrisch',
        'Ende Oktober 2026 gab es in Dänemark 741.200 Elektroautos: 24,9\u00A0% aller Pkw. Fast 9 von 10 gehören Privathaushalten.',
      ),
      (
        'E-Auto an der Steckdose: höchstens 6\u00A0A',
        'Eine normale dänische Steckdose verträgt auf Dauer nur 6\u00A0A, sagt Sikkerhedsstyrelsen. Besser: ein Ladestromkreis mit eigenem FI-Schalter, gelegt von einem zugelassenen Elektriker (Bolius).',
      ),
      (
        'Steuerabzug für Montage von Solarmodulen oder Wärmepumpe',
        'Der Arbeitslohn für Solarmodule (auch mit Batterie) oder eine Wärmepumpe zählt für den håndværkerfradrag: bis 9.200\u00A0kr. pro Person 2027 (9.000\u00A0kr. 2026). Material zählt nicht, und zahle nicht bar.',
      ),
      (
        'Solarstrom verkaufen: bis 7.000\u00A0kr. steuerfrei',
        'Strom, den du selbst nutzt, ist steuerfrei. Verkaufst du für mehr als 7.000\u00A0kr. im Jahr, zählen in der Regel 60\u00A0% des Betrags darüber als Einkommen (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Eigenen Solarstrom nutzen lohnt sich oft am meisten',
        'Schau, was du für eingespeisten Strom bekommst und was du für Strom aus dem Netz zahlst. Ist Kaufen teurer? Dann nutze deinen eigenen Strom, wenn die Sonne scheint.',
      ),
      (
        'Die Regeln sind in jedem Land anders',
        'Saldierung, Einspeisevergütung, Steckersolar und Netzentgelte sind je nach Land und manchmal je nach Region anders. Frag deinen Netzbetreiber oder Stromanbieter, was für dich gilt.',
      ),
      (
        'Steckersolar: erst die Regeln prüfen',
        'In manchen Ländern darfst du kleine Module in eine Steckdose stecken. In anderen darf nur eine Elektrofachkraft sie anschließen.',
      ),
      (
        'Trockner: nur, wenn du zu Hause bist',
        'Lass den Trockner nur laufen, wenn du zu Hause und wach bist. Reinige das Flusensieb nach jedem Durchgang. Sorge für einen funktionierenden Rauchmelder.',
      ),
      (
        'Die Vorhersage kann hier ungenauer sein',
        'Hier kommt die Vorhersage aus einem Wettermodell, nicht aus Messungen in der Nähe. Eine Wolke kann früher oder später kommen, als das Modell zeigt. Schau auch selbst zum Himmel.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Südhalbkugel: Sommer um Dezember',
        'Wohnst du südlich des Äquators? Dann ist um Dezember Sommer und um Juni Winter. Die sonnigsten Monate liegen dort um den Jahreswechsel.',
      ),
      (
        'Im Januar ist die Erde der Sonne am nächsten',
        'Trotzdem ist dann im Norden Winter. Die Jahreszeiten kommen von der Neigung der Erde, nicht vom Abstand zur Sonne.',
      ),
      (
        'Der Sonnenmittag wandert durchs Jahr',
        'Der Moment, in dem die Sonne am höchsten steht, heißt Sonnenmittag. Er verschiebt sich im Lauf des Jahres und fällt nicht jeden Tag auf dieselbe Uhrzeit.',
      ),
      (
        'Solarmodule mögen Kälte',
        'Solarzellen arbeiten meist am besten bei niedrigen Temperaturen. Ein sonniger, kühler Tag ist also gut für deine Module.',
      ),
      (
        'Waschen: die meiste Energie heizt das Wasser',
        'Etwa 90\u00A0% der Energie einer Waschmaschine gehen in das Erhitzen von Wasser. Eine kühlere Wäsche braucht viel weniger Strom.',
      ),
      (
        'Geschirrspüler: voll laden, nicht vorspülen',
        'Ein Geschirrspüler braucht halb oder ganz voll etwa gleich viel Strom und Wasser. Vorspülen kostet extra Wasser und Energie: kratz nur die Reste ab.',
      ),
      (
        'Wärmepumpentrockner: viel weniger Strom',
        'Ein Wärmepumpentrockner braucht etwa 70\u00A0% weniger Energie als ein herkömmlicher Trockner.',
      ),
      (
        'Die erste brauchbare Solarzelle stammt von 1954',
        'Forscher von Bell Telephone in den USA bauten 1954 die erste Solarzelle, die wirklich brauchbar war. Deine Module bauen darauf auf.',
      ),
      (
        '2025 hat Solar die Windkraft überholt',
        '2025 erzeugten Solarmodule weltweit zum ersten Mal mehr Strom als Windräder: 2.778 TWh, 30\u00A0% mehr als 2024.',
      ),
      (
        'Fast überall 3 bis 5 kWh am Tag',
        '93\u00A0% der Menschen leben in einem Land, in dem 1 kWp Module im Schnitt 3 bis 5 kWh am Tag liefert. In sonnigen Ländern schwankt der Ertrag übers Jahr oft wenig.',
      ),
      (
        'Spanien: das ganze Wochenende ist Niedertarif',
        'Beim spanischen Tarif 2.0TD gelten Samstag, Sonntag und landesweite Feiertage mit festem Datum den ganzen Tag als günstige Zeit. Werktags ist Strom von 10:00 bis 14:00 und von 18:00 bis 22:00 am teuersten (Ceuta und Melilla: eine Stunde später).',
      ),
      (
        'Ontario: sehr günstiger Strom in der Nacht',
        'Mit dem Tarif Ultra-Low Overnight in Ontario (Kanada) kostet Strom jede Nacht von 23:00 bis 07:00 3,7 Cent pro kWh. Werktags von 16:00 bis 21:00 sind es 37,7 Cent. Preise in kanadischen Cent, von der OEB ab 1. November 2026 festgelegt.',
      ),
      (
        'USA: keine Steuergutschrift mehr für Solarmodule',
        'In den USA gilt die bundesweite Steuergutschrift von 30\u00A0% nicht für Solarmodule oder Heimspeicher, die nach dem 31. Dezember 2025 in Betrieb genommen wurden.',
      ),
      (
        'Totale Sonnenfinsternis am 2. August 2027',
        'Am 2. August 2027 ist die Sonne bis zu 6 Minuten und 23 Sekunden ganz bedeckt, unter anderem in Marokko, Spanien, Ägypten und Saudi-Arabien. Deine Module liefern dann kurz viel weniger Strom.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Hinweis kommt nicht?';
  @override
  String get hulpIntro =>
      'Android schränkt Apps ein, die du eine Weile nicht öffnest. '
      'So kommen deine Benachrichtigungen weiterhin an:';
  @override
  String get hulpAlleTelefoons => 'Alle Handys';
  @override
  List<String> get hulpAlleStappen => const [
    'Öffne SunMoment ab und zu – so bleibt die App für Android „aktiv“.',
    'Einstellungen → Apps → SunMoment → Akku → „Nicht eingeschränkt“ wählen oder „App-Aktivität pausieren, wenn nicht verwendet“ ausschalten.',
    'Prüfe, ob Benachrichtigungen an sind: Einstellungen → Apps → SunMoment → Benachrichtigungen.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Einstellungen → Akku → Hintergrundnutzungslimits → SunMoment aus „Apps im Standby“ und „Apps im Tiefschlaf“ entfernen.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Einstellungen → Apps → SunMoment → Energiesparmodus → „Keine Einschränkungen“.',
    '„Autostart“ für SunMoment einschalten.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Einstellungen → Akku → Erweitert → Optimierung für SunMoment ausschalten.',
    '„Autostart“ für SunMoment einschalten.',
  ];
  @override
  String get hulpSlot =>
      'Kommt der Hinweis immer noch nicht? Dann öffne die App selbst: Du siehst immer den neuesten Plan.';
  @override
  String get grpPlaats => 'Ort';
  @override
  String get grpDak => "Module und Speicher";
  @override
  String get grpApparaten => 'Geräte';
  @override
  String get grpHulp => 'Hilfe und Infos';
  @override
  String get gekochtKort => 'Gekauft';
  @override
  String get gratisHierKort => 'Auf diesem Handy kostenlos';
  @override
  String get gratisHier =>
      'Google Play kann diese App auf deinem Handy nicht verkaufen. Deshalb ist hier alles kostenlos.';
  @override
  String get geenApparatenKort => 'Noch keine Geräte';
  @override
  String dakKort(int n, String richting) => '${panelenAantal(n)}, $richting';
  @override
  String meldingenKort(String? ochtend, String? avond) => ochtend == null && avond == null
      ? 'Aus'
      : [if (ochtend != null) 'morgens $ochtend', if (avond != null) 'abends $avond'].join(' · ');
  @override
  String get nuLabel => 'jetzt';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sonnig',
        DayVerdict.wisselend => 'teils sonnig',
        DayVerdict.weinigZon => 'wenig Sonne',
      };
  @override
  String get programmaDuurVraag =>
      'Wie lange dauert das Programm, das du meistens wählst? (steht im Display)';
  @override
  String get programmaDuurEco =>
      'Ein Eco-Programm dauert oft 3 bis 4\u00A0Stunden.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Heute' : 'Morgen'} keine sonnige Zeit mehr frei für: $names.';
  @override
  String get timerStapVraag =>
      "In welchen Schritten geht dein Timer?";
  @override
  String timerStapHint(String uur) =>
      "Erst halbe Stunden und später ganze? Dann wähle „$uur“.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Über $grens lässt sich der Timer dieser Maschine nur in ganzen Stunden einstellen. Wähle bei den Schritten „$uur“.";
  @override
  String timerMerkStapVan(String uren) =>
      "Beim Timer dieser Maschine ist ein Schritt $uren lang.";
  @override
  String get timerMerkMaxVerschilt =>
      "Wie weit es geht, ist je nach Modell verschieden.";
  @override
  String get timerLetOpKop =>
      "Macht die Maschine etwas anderes?";
  @override
  String get timerLetOpStart =>
      "Zählt sie nicht herunter? Prüfe, ob die Tür richtig zu ist und ob du Start gedrückt hast.";
  @override
  String get timerLetOpMeteen =>
      "Beginnt sie sofort? Dann ist die gewählte Zeit kürzer als das Programm. Wähle eine längere Zeit.";
  @override
  String get timerLetOpUit =>
      "Hast du sie ausgeschaltet oder ist der Strom ausgefallen? Dann ist der Timer oft weg. Stelle ihn neu ein.";
  @override
  String get timerLetOpSlot =>
      "Reagieren die Tasten nicht? Vielleicht ist die Kindersicherung an. Oft schaltest du sie aus, indem du die Taste mit dem Schloss ein paar Sekunden gedrückt hältst.";
  @override
  String get timerLetOpWasmiddel =>
      "Muss die Wäsche lange warten? Dann nimm lieber Pulver statt Flüssigwaschmittel.";
  @override
  String get accuVeilig =>
      "Lade den Akku von Fahrrad, E-Scooter oder Roller nur, wenn du zu Hause und wach bist. Zieh den Stecker, wenn er voll ist.";
  @override
  String get voorbeeldAirco =>
      "Mobiles Klimagerät";
  @override
  String get voorbeeldBroodbakmachine =>
      "Brotbackautomat";
  @override
  String get voorbeeldStep =>
      "E-Scooter";
  @override
  String get voorbeeldScooter =>
      "Elektroroller";
  @override
  String get voorbeeldSlowcooker =>
      "Schongarer";
  @override
  String get voorbeeldWasDroog =>
      "Waschtrockner";
  @override
  String get timerMerkStopUit =>
      "Abbrechen? Schalte die Maschine aus.";
  @override
  String get timerMerkStopNul =>
      "Abbrechen? Drücke die Timertaste, bis keine Zeit mehr angezeigt wird.";
  @override
  String get timerMerkStopPauze =>
      "Abbrechen? Drücke zuerst Start/Pause und stelle die Zeit dann auf null.";
  @override
  String get timerMerkStopStart =>
      "Abbrechen? Halte die Starttaste ein paar Sekunden gedrückt.";
  @override
  String get timerMerkStopTimer =>
      "Abbrechen? Halte die Timertaste ein paar Sekunden gedrückt.";
  @override
  String get timerMerkStopProgramma =>
      "Abbrechen? Wähle ein anderes Programm.";
  @override
  String get timerMerkStopMeteen =>
      "Drückst du danach noch einmal die Timertaste, beginnt das Programm sofort.";
  @override
  String get timerMerkStroomWeg =>
      "War der Strom weg oder der Stecker gezogen? Dann ist der Timer weg. Stelle ihn neu ein.";
  @override
  String get timerMerkStroomKlok =>
      "War der Strom weg? Dann stelle die Uhr und den Timer neu ein.";
  @override
  String get timerMerkStroomBlijft =>
      "Die Uhr läuft weiter, wenn der Strom ausfällt.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Setze keine Zeitschaltuhr und keinen anderen Schalter zwischen Steckdose und Maschine. Die Anleitung verbietet das.";
  @override
  String get timerMerkTeKort =>
      "Ist die Zeit kürzer als das Programm? Dann beginnt sie sofort.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: passt mit Timer-Schritten von $stap nicht in die Sonnenzeit. Selbst einschalten geht, um $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Du wählst auf der Uhr nur eine Startzeit. Übernimm sie aus der App.";
  @override
  String get timerMerkVensterUren =>
      "Du wählst auf der Uhr eine Startzeit und dann eine Anzahl Stunden. Zähle die Stunden von der Startzeit bis zur Endzeit in der App.";
  @override
  String get timerMerkStopKnop =>
      "Abbrechen? Drücke noch einmal auf die Timertaste.";
  @override
  String get timerMerkSlotOpen =>
      "Ist die Wallbox gesperrt? Dann beginnt das Laden nicht. Entsperre sie zuerst.";
  @override
  String get timerMerkLaadklep =>
      "Schließe das Kabel an und verriegle das Auto. Drücke dann innerhalb einer Minute den Knopf in der Ladeklappe. Erst dann wartet das Auto.";
  @override
  String get timerMerkVenster =>
      "Du wählst auf der Uhr eine Startzeit und eine Endzeit. Übernimm sie aus der App.";
  @override
  String get timerLetOpSchakelklok =>
      "Schließe Waschmaschine, Trockner und Geschirrspüler nicht an eine Zeitschaltuhr oder smarte Steckdose an. Viele Hersteller verbieten das. Nimm den Timer an der Maschine selbst.";
  @override
  String timerMerkFout(String modellen) =>
      "Hast du die $modellen, gebaut von August bis November 2024? Dann kann sie durch einen Fehler sofort beginnen. Der Hersteller repariert das kostenlos.";
  @override
  String get timerMerkStap10 =>
      "Diese Maschine lässt sich in Schritten von zehn Minuten einstellen.";
  @override
  String get timerMerkEenSchema =>
      "Hat deine Wallbox auch einen Zeitplan? Schalte nur einen davon ein, sonst lädt das Auto vielleicht nicht.";
  @override
  String get apparaatRijstkoker =>
      "Reiskocher";
  @override
  String get apparaatAirco =>
      "Klimaanlage";
  @override
  String get timerMerkAlle =>
      "Alle";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0Std.';
    return h == 0 ? '½\u00A0Std.' : '$h½\u00A0Std.';
  }
  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Noch $days Tag Testzeitraum', other: 'Noch $days Tage Testzeitraum')
      : 'Dein Testzeitraum ist bald vorbei';
  @override
  String get ongedaanMaken => 'Rückgängig';
  @override
  String get apparatenKiezen => 'Geräte wählen';
  @override
  String get kiesMinstensEen => 'Wähle mindestens ein Gerät.';
  @override
  String get apparaatWeg => 'Gerät entfernt.';
  @override
  String get naamNodig => 'Gib zuerst einen Namen ein';
  @override
  String get prijzenWissen => 'Preise löschen';
  @override
  String get ogBatterijPerDag => 'Batterie pro Tag';
  @override
  String get nachtMagWel => 'Nachts ist in Ordnung';
  @override
  String get faqNietGevonden => 'Keine Frage gefunden.';
  @override
  String get faqZoeken => 'In den Fragen suchen';
  @override
  String get accuInvullen => 'Heimspeicher eintragen';
  @override
  String get feedbackEerstBericht => 'Schreib zuerst deine Nachricht';
  @override
  String get widgetHandmatig =>
      'Klappt es nicht? Halte den Startbildschirm gedrückt und wähle Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Früher als $tijd Uhr geht nicht: Der Abendhinweis gilt für morgen.';
  @override
  String get huisNietBijgewerkt =>
      'Noch nicht aktualisiert. Versuch es später noch einmal.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Keine Internetverbindung. Der Haushalt wird aktualisiert, sobald wieder eine Verbindung besteht.';
  @override
  String get aiSyncHalf =>
      'Was die anderen im Haushalt gemacht haben, ist angekommen. Was dieses Handy gemacht hat, geht beim nächsten Mal mit.';
  @override
  String get aiWachttijdVoorbij =>
      'Die Wartezeit ist vorbei. Versuch es jetzt noch einmal.';
  @override
  String get aiNieuweCodeLater =>
      'Die anderen Handys erfahren es, sobald wieder eine Verbindung besteht.';
  @override
  String get huisNuBijwerken => 'Jetzt aktualisieren';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatische Sicherung';
  @override
  String get backupUitleg =>
      'Die App legt von selbst eine Kopie deiner Daten in einem Ordner ab, den du wählst, zum Beispiel Dokumente oder deine SD-Karte. Das passiert, wenn du die App öffnest: einmal pro Woche und nach einer Änderung höchstens einmal am Tag. Die 2 neuesten Kopien bleiben. Bevor du eine Datei öffnest, legt die App dort auch eine Kopie ab. Sie bleibt, bis du sie selbst löschst. Du brauchst kein Konto, und die App schickt nichts an uns. Liegt der Ordner nur auf diesem Handy? Dann ist die Kopie weg, wenn das Handy verloren geht oder kaputtgeht. Wähle darum lieber deine SD-Karte, oder leg die Dateien ab und zu an einen anderen Ort.';
  @override
  String backupMap(String map) => 'Ordner: $map';
  @override
  String backupLaatste(String datum) => 'Letzte Sicherung: $datum';
  @override
  String get backupNogGeen =>
      'Noch keine Sicherung.';
  @override
  String get backupNu =>
      'Jetzt sichern';
  @override
  String get backupAndereMap =>
      'Anderen Ordner wählen';
  @override
  String get backupGeenToegang =>
      'Die App kommt nicht mehr an den Ordner. Wähle den Ordner neu.';
  @override
  String get backupMislukt =>
      'Die letzte Sicherung hat nicht geklappt. Die App versucht es später noch einmal.';
  @override
  String get backupNietNodig =>
      "Gerade wurde keine neue Sicherung erstellt. Die letzte Sicherung ist noch in deinem Ordner.";
  @override
  String get backupNuNiet =>
      "Gerade wurde keine Sicherung erstellt. Versuch es später noch einmal.";
  @override
  String get backupTerugzetten =>
      'Zurückholen? Tippe auf „$verhuisOpenen“ und wähle die neueste Datei in diesem Ordner.';
  @override
  String get backupIphone =>
      'Auf deinem iPhone oder iPad sind deine Daten in der Sicherung des Geräts selbst (iCloud oder dein Computer), wenn du sie eingeschaltet hast.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Heute ist doch jemand zu Hause"
      : "Morgen ist doch jemand zu Hause";
  @override
  String nogEenWas(String van, String tot) =>
      "Hast du noch eine Wäsche? Starte sie zwischen $van und $tot, dann läuft auch sie größtenteils mit Sonne.";
  @override
  String nogTeKomen(String kwh) => "Heute noch zu erwarten: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Auch gut: um $tijd starten";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Bessere Übersetzung? Sag uns Bescheid';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Eine kWh, die du selbst verbrauchst, ist etwa $bedrag mehr wert als eine kWh, die du einspeist.";
  @override
  String get regelWaardeSchatting =>
      "Das ist eine vorsichtige Schätzung. Wir haben sie selbst berechnet, unter anderem mit der Quelle unten.";
  @override
  String regelTotEnMet(String datum) =>
      "Gilt bis einschließlich $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Keine offizielle Quelle gefunden. Das stammt aus unserer eigenen Recherche.";
  @override
  String get regelSalderenUitleg =>
      "Du darfst den Strom, den du einspeist, von dem Strom abziehen, den du aus dem Netz beziehst.";
  @override
  String get regelIedereenSaldeert =>
      "Hier saldieren alle mit Solaranlage.";
  @override
  String get regelPiekKwartier =>
      "Ein Teil deines Netzentgelts hängt von der Viertelstunde mit deinem höchsten Verbrauch im Monat ab. Viele große Geräte zugleich machen es teurer.";
  @override
  String get regelPiekVermogen =>
      "Nutzt du mehr Strom gleichzeitig als deine Referenzleistung? Dann kostet dieser zusätzliche Teil mehr pro kWh. Für die meisten Haushalte macht das derzeit wenig aus.";
  @override
  String regelStekkerTot(int watts) =>
      "Der Wechselrichter eines Steckersolargeräts darf höchstens $watts Watt liefern.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Nur für alle, die die alte Regelung noch haben: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Keine Saldierung mehr";
  @override
  String get regelFeitSalderen =>
      "Die Saldierung gibt es nicht mehr. Du zahlst Energiesteuer und Mehrwertsteuer auf allen Strom, den du aus dem Netz beziehst. Eingespeister Strom wird davon nicht mehr abgezogen.";
  @override
  String get regelFeitMinimumTitel =>
      "Mindestvergütung für Einspeisung";
  @override
  String get regelFeitMinimum =>
      "Hast du einen Anbieter für Bezug und Einspeisung und einen normalen Hausanschluss? Dann bekommst du für eingespeisten Strom mindestens die Hälfte des Strompreises, den du vereinbart hast (ohne Energiesteuer und Mehrwertsteuer). Diese Regel gilt 2027, 2028 und 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Einspeisekosten";
  @override
  String get regelFeitKosten =>
      "Verlangt dein Anbieter Einspeisekosten? Ab 2027 stehen sie pro kWh auf deiner Rechnung. Wie dein Anbieter sie berechnet, steht in deinem Vertrag.";
  @override
  String get regelFeitBatterijTitel =>
      "Doppelte Energiesteuer beim Heimspeicher";
  @override
  String get regelFeitBatterij =>
      "Hast du einen Heimspeicher? Ab 2027 kann dein Anbieter verhindern, dass du für Strom, den du speicherst und wieder einspeist, zweimal Energiesteuer zahlst. Er muss das nicht tun. Frag deinen Anbieter.";
  @override
  String get regelFeitTijdTitel =>
      "Tarif mit Preisen nach Uhrzeit";
  @override
  String get regelFeitTijd =>
      "Große Anbieter müssen dir einen Tarif anbieten, dessen Preis sich je nach Tageszeit ändert, wenn du einen intelligenten Zähler hast. Frag deinen Anbieter danach.";
  @override
  String get regelFeitOverschotTitel =>
      "Einspeisung monatlich verrechnet";
  @override
  String get regelFeitOverschot =>
      "Bei der vereinfachten Verrechnung wird eingespeister Strom jeden Monat verrechnet und ist nie mehr wert als der Strom, den du in dem Monat aus dem Netz beziehst. Was übrig bleibt, verfällt.";
  @override
  String get regelFeitNegatiefTitel =>
      "Keine Vergütung bei negativen Preisen";
  @override
  String get regelFeitNegatief =>
      "Neuere Solaranlagen bekommen unter Umständen keine Einspeisevergütung, solange der Börsenpreis unter null ist. Nutze deinen Solarstrom dann selbst, zum Beispiel für die Waschmaschine.";
  @override
  String get regelFeitExportgrensTitel =>
      "Höchstens 60\u00A0% einspeisen";
  @override
  String get regelFeitExportgrens =>
      "Bis ein intelligentes Messsystem eingebaut ist, dürfen Solaranlagen aus der Zeit vor 2027 mit Einspeisevergütung unter Umständen nur 60\u00A0% ihrer Leistung einspeisen. Was darüber liegt, geht verloren: Nutze es an sonnigen Mittagen selbst, zum Beispiel für das Auto, den Warmwasserspeicher oder den Heimspeicher.";
  @override
  String get regelFeitExportHelftTitel =>
      "Anlagen ab 2027: höchstens 50\u00A0% einspeisen";
  @override
  String get regelFeitExportHelft =>
      "Solaranlagen, die 2027 oder später in Betrieb gehen, dürfen unter Umständen nur 50\u00A0% ihrer Leistung einspeisen, bis ein intelligentes Messsystem mit Steuerbox eingebaut ist. Ab 20\u00A0kWp kann die Grenze auch danach bleiben. Bis 2\u00A0kWp gilt diese Grenze nicht. Nutze den Rest an sonnigen Mittagen selbst.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Netzentgelt je nach Uhrzeit";
  @override
  String get regelFeitNettariefTijd =>
      "Mit einer Wärmepumpe, Wallbox oder einem Heimspeicher, den der Netzbetreiber steuern darf (§ 14a), und einem intelligenten Messsystem kannst du ein Netzentgelt wählen, das sich mit der Uhrzeit ändert (Modul 3). Dein Netzbetreiber legt die Zeiten jedes Jahr fest.";
  @override
  String get regelFeitExportVastTitel =>
      "Neun Jahre etwas mehr für Einspeisung";
  @override
  String get regelFeitExportVast =>
      "Kunden von PG&E und SCE, die neue Solarmodule vor Ende 2027 anmelden, bekommen neun Jahre lang etwas mehr Gutschrift für den Strom, den sie einspeisen.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problem mit deinem Anbieter?";
  @override
  String regelFeitHulp(String naam) =>
      "Beschwere dich zuerst beim Unternehmen. Keine Lösung? Dann hilft dir $naam kostenlos.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Zuschuss für Heimspeicher sinkt weiter";
  @override
  String get regelFeitAccusubsidie =>
      "Der staatliche Zuschuss für einen Heimspeicher sinkt in Schritten. Es zählt der Tag, an dem der Speicher eingebaut wird, nicht der Tag der Bestellung.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Keine Steuer auf eingespeisten Strom";
  @override
  String get regelFeitBelastingvrij =>
      "Du zahlst keine Einkommensteuer auf das, was du für zu Hause eingespeisten Strom bekommst, bis zu einer Höchstgrenze pro Jahr.";
  @override
  String get regelFeitKortingWegTitel =>
      "Kein Steuerabzug mehr fürs Einspeisen";
  @override
  String get regelFeitKortingWeg =>
      "Für Strom, den du seit 2026 einspeist, gibt es keinen Steuerabzug mehr. Deinen Solarstrom selbst zu nutzen lohnt sich dadurch mehr als früher.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fester Preis endet nach 10 Jahren";
  @override
  String get regelFeitTienJaarPrijs =>
      "Du bekommst 10 Jahre lang einen festen Preis für deinen Solarstrom. Wähle danach einen neuen Abnehmer oder nutze mehr davon selbst. Ohne neuen Vertrag bekommst du nichts mehr dafür.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Alte Regelung gilt 10 Jahre";
  @override
  String get regelFeitTienJaarOud =>
      "Hast du noch die alte Regelung, bei der eingespeister Strom von deinem Verbrauch abgezogen wird? Sie endet 10 Jahre nach dem Start deiner Solaranlage. Schau das Datum nach. Danach ist es klüger, den Solarstrom selbst zu nutzen.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Zuschuss für Solarmodule zu Hause";
  @override
  String get regelFeitSubsidiePanelen =>
      "Du kannst einen staatlichen Zuschuss für Solarmodule auf deinem Haus bekommen. Beantrage ihn auf der offiziellen Website PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Jetzt keine Mehrwertsteuer auf Solar und Speicher";
  @override
  String get regelFeitGeenBtw =>
      "Lässt du Solarmodule oder einen Heimspeicher einbauen? Dann zahlst du jetzt keine Mehrwertsteuer. Danach sind es 5\u00A0%. Kaufst du sie ohne Einbau, zahlst du Mehrwertsteuer.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Extra fürs Einspeisen zu Stoßzeiten";
  @override
  String get regelFeitPiekVergoeding =>
      "Netzbetreiber müssen etwas für Strom zahlen, den Haushalte zu Stoßzeiten einspeisen. Frag deinen Anbieter, welche Stunden das sind und was du bekommst.";
  @override
  String get regelFeitUurprijsTitel =>
      "Preise pro Stunde wählen";
  @override
  String get regelFeitUurprijs =>
      "Bekommst du für eingespeisten Strom noch einen Preis pro Monat? Du kannst deinen Anbieter um Preise pro Stunde bitten. Dann kann dir ein größerer Teil deines Guthabens ausgezahlt werden. Zurück zum Monatspreis geht es nicht mehr.";
  @override
  String get regelFeitAftrekTitel =>
      "Steuerabzug für Solarmodule aus 2026";
  @override
  String get regelFeitAftrek =>
      "Hast du 2026 zu Hause Solarmodule einbauen lassen und bezahlt? Dann kannst du einen Teil von der Einkommensteuer abziehen. Gib es in der Steuererklärung für 2026 an und bewahre die Rechnungen auf.";
  @override
  String get regelFeitDelenTitel =>
      "Solarstrom teilen";
  @override
  String get regelFeitDelen =>
      "Solarstrom, den du nicht selbst nutzt, darfst du über das Netz mit anderen Adressen teilen, zum Beispiel mit Familie oder Nachbarn. Das musst du vorher anmelden. Die Regeln stehen in der Quelle.";
  @override
  String get regelFeitVerlooptTitel =>
      "Dein Guthaben verfällt";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Guthaben für eingespeisten Strom gilt $maanden Monate. Danach wird es nicht mehr von deiner Rechnung abgezogen. Nutze es also rechtzeitig.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Guthaben für ein anderes Zuhause nutzen";
  @override
  String get regelFeitAnderHuis =>
      "Bleibt Guthaben aus eingespeistem Strom übrig? Du kannst es auch für ein anderes Zuhause auf deinen Namen nutzen, beim selben Netzbetreiber oder Anbieter. Frag danach.";
  @override
  String get regelFeitPerMaandTitel =>
      "Verrechnung pro Monat";
  @override
  String get regelFeitPerMaand =>
      "Eingespeister Strom wird nur mit Strom verrechnet, den du im selben Monat aus dem Netz beziehst. Nutze in sonnigen Monaten also möglichst viel selbst.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Melde deine Solaranlage an";
  @override
  String get regelFeitAanmelden =>
      "Solaranlagen am Netz musst du bei Eskom oder deiner Gemeinde anmelden. Bekommst du deinen Strom direkt von Eskom? Dann ist die Anmeldung für Anlagen bis 50 kVA zurzeit kostenlos.";
  @override
  String get regelFeitContractTitel =>
      "Geld für deinen Strom? Schließ einen Vertrag ab";
  @override
  String get regelFeitContract =>
      "Du bekommst nur Geld für eingespeisten Strom, wenn du einen Vertrag mit einem Abnehmer hast. Ohne Vertrag geht dein Strom kostenlos ins Netz.";
  @override
  String get regelFeitHelftTitel =>
      "Bis zur Hälfte verkaufen";
  @override
  String get regelFeitHelft =>
      "Du darfst normalerweise bis zur Hälfte des Stroms von deinem Dach ans Netz verkaufen. Als Haushalt musst du dafür kein Gewerbe anmelden.";
  @override
  String get regelFeitKortingOverTitel =>
      "Noch Steuergutschrift aus früheren Jahren?";
  @override
  String get regelFeitKortingOver =>
      "Für Solarmodule, die nach 2025 eingebaut wurden, gibt es keine Steuergutschrift des Bundes mehr. Hast du von einer früheren Gutschrift noch etwas übrig? Du kannst es in die nächste Steuererklärung mitnehmen.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Alte Regelung endet an einem festen Tag";
  @override
  String get regelFeitOudeDatum =>
      "Hast du noch die alte Regelung, bei der eingespeister Strom von deinem Verbrauch abgezogen wird? Sie endet für alle an dem Datum, das hier steht. Danach ist es klüger, den Solarstrom selbst zu nutzen.";
  @override
  String get regelFeitMeldNaTitel =>
      "Neue Solaranlage? Melde sie an";
  @override
  String regelFeitMeldNa(String naam) =>
      "Melde eine neue Solaranlage an: $naam. Machst du das innerhalb von vier Wochen nach dem Start, bist du rechtzeitig dran.";
  @override
  String get regelNetbeheerderDno =>
      "bei deinem regionalen Netzbetreiber (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Erst anmelden, dann einschalten";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Melde eine Solaranlage an, bevor sie Strom erzeugt: $naam. Oft macht das der Installationsbetrieb. Frag danach.";
  @override
  String get regelFeitNulBtwTitel =>
      "Keine Mehrwertsteuer auf Solarmodule zu Hause";
  @override
  String get regelFeitNulBtw =>
      "Lässt du Solarmodule auf deinem Haus einbauen? Dann zahlst du keine Mehrwertsteuer auf die Module und den Einbau.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Kleine Anlage? Keine Einkommensteuer";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Verkaufst du Strom von der Solaranlage auf deinem eigenen Haus? Bei einer kleinen Anlage zahlst du darauf keine Einkommensteuer. Bis zu welcher Größe das gilt, steht bei der Quelle.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Vergütung läuft 20 Jahre";
  @override
  String get regelFeitTwintigJaar =>
      "Die gesetzliche Vergütung für eingespeisten Strom läuft 20 Jahre. Schau nach, wann sie bei dir endet. Dann kannst du rechtzeitig etwas Neues wählen.";
  @override
  String get regelFeitUurMarktTitel =>
      "Vergütung folgt dem Preis des Moments";
  @override
  String get regelFeitUurMarkt =>
      "Hast du nichts anderes mit deinem Netzbetreiber vereinbart? Dann folgt deine Vergütung für eingespeisten Strom dem Marktpreis in diesem Moment. In sonnigen Stunden kann er niedrig sein. Für kleine Anlagen bleibt eine Mindestvergütung.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Solaranlage im Notfall aus der Ferne gedrosselt";
  @override
  String get regelFeitOpAfstand =>
      "Neue Solaranlagen müssen sich aus der Ferne drosseln oder abschalten lassen. Das passiert nur bei einem Notfall im Stromnetz, als letztes Mittel. Manchmal gilt das erst ab einer bestimmten Größe.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solarstrom bei Stromausfall";
  @override
  String get regelFeitStopcontact =>
      "Ist der Strom weg? Viele Solaranlagen haben einen Notbetrieb mit eigener Steckdose. Schau schon jetzt nach, wo diese Steckdose ist und wie du den Notbetrieb einschaltest.";
  @override
  String get regelFeitSteunTitel =>
      "Förderung für Solarmodule zu Hause";
  @override
  String regelFeitSteun(String naam) =>
      "Es gibt eine Förderung für Solarmodule auf deinem Haus: $naam. Prüfe bei der Quelle, ob du sie bekommen kannst. Mach das, bevor du etwas bestellst.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Einfache Ansicht';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Zeigt nur, was du als Nächstes tun musst, in großer Schrift.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mehr Kontrast';
  @override
  String get meerContrastUitleg =>
      'Dunklerer Text und deutlichere Ränder, auch wenn dein Handy das nicht verlangt.';
  @override
  String get planAlleTijden =>
      'Alle Zeiten und abhaken';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Startzeit, Start-Knopf und warum', other: '$n Geräte · Startzeiten, Start-Knöpfe und warum');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${d.day}. ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Die App weiß noch nicht, wie du deinen Strom bezahlst. Darum nennt sie noch keine Uhrzeit. Schau auf deine Rechnung: Stehen dort zwei verschiedene Preise pro kWh, hast du günstige Stunden.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Stimmt das? Auf einer Batterie steht oft Ah. $ah\u00A0Ah bei $volt\u00A0V sind $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Die Feuerwehr in Cornwall rät davon ab, Waschmaschine oder Trockner nachts laufen zu lassen. Lieber nicht nachts?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: Lade von $from bis $to mit $amps\u00A0A pro Phase. Langsames Laden hält deine höchste Spitze im Monat niedrig.';
  @override
  String get ampMinVraag =>
      "Was ist der kleinste Ladestrom deines Autos?";
  @override
  String get autoTraagVerlies =>
      'Langsames Laden verliert etwas mehr Strom im Ladegerät des Autos.';
  @override
  String get frTempoNoot =>
      'Tempo: Die App kennt die Farbe des Tages noch nicht. Sie rechnet jeden Tag als blauen Tag. An roten Tagen sind deine teuren Stunden viel teurer.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Wähle zuerst eine Antwort.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Module: $dak, $wp pro Modul'
      '${hoek == null ? '' : ', Neigung $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Die Zeiten haben sich geändert.'
      '${clockChanged ? ' Die Uhr wurde um eine Stunde umgestellt.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Gefundene Orte: $n';
  @override
  String plaatsGekozen(String naam) => 'Gewählt: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Im selben Ort umgezogen?';
  @override
  String get helpGetallenFout =>
      'Die App kann die Zahlen gerade nicht lesen. Versuch es noch einmal. Klappt es nicht? Dann schick uns einfach eine normale Nachricht.';
  @override
  String get checkGetallenFout => 'Die App kann die Zahlen gerade nicht lesen. Versuch es noch einmal.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Zeiten in der Ortszeit von $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Für die Strompreise und günstigen Stunden an deinem Ort, und für das Wetter. Keine Adresse, kein GPS: Ein Ort in der Nähe reicht.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Sonnige Tage: jeden Tag zwischen $van und $tot. Du erfährst es, wenn sich das ändert.';
  @override
  String get nieuweTelefoonBackup =>
      'Die automatische Sicherung ist auf diesem Handy aus.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen Tage lang ist alles freigeschaltet. Danach bleibt der sonnigste Moment von heute kostenlos; für den Rest zahlst du einmal, wenn du willst.";
  @override
  String get welkomAuto =>
      "Die App hilft auch bei deinem Elektroauto.";
  @override
  String get boilerKlokSeizoenDal =>
      "Warmwasser: In diesen Wochen gibt es zu wenig Sonne. Lass es in deinen günstigen Stunden aufheizen.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Warmwasser: In diesen Wochen gibt es zu wenig Sonne. Die Uhrzeit macht für deine Rechnung keinen Unterschied.";
  @override
  String get boilerVoetDal =>
      "Im Winter zu wenig warmes Wasser? Stell einen zweiten Block in deinen günstigen Stunden dazu. Stell den Warmwasserspeicher nicht unter 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Im Winter zu wenig warmes Wasser? Stell einen zweiten Block dazu. Stell den Warmwasserspeicher nicht unter 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Auch ein anderer Balkon?";
  @override
  String get anderBalkonJa =>
      "Ja, anderer Platz";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Dein neuer Ort: $name. Hängt dein Balkonkraftwerk jetzt anders? Dann löscht die App den Schatten, die Leistung deines Wechselrichters und den Ertrag vom letzten Jahr. Auch was die App über dein Balkonkraftwerk gelernt hat, geht verloren. Dein Protokoll und deine Ersparnis bleiben."
      : "Dein neuer Ort: $name. Ein anderes Dach oder andere Module? Dann löscht die App den Schatten, die Leistung deines Wechselrichters und den Ertrag vom letzten Jahr. Auch was die App über deine Module gelernt hat, geht verloren. Dein Protokoll und deine Ersparnis bleiben.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'unter $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Hast du eine Sicherung? Dann spiel sie zurück.';
  @override
  String get onleesbaarBackupKnop => 'Sicherung zurückspielen';
  @override
  String allesWissenBackupMap(String map) =>
      'Deine Sicherungen im Ordner „$map“ bleiben dort. Du kannst sie selbst löschen.';
  @override
  String get toegankelijkheid => 'Barrierefreiheit';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam hat einen neuen Code erstellt. Frag $naam nach dem neuen Code und gib ihn unten ein.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Jemand in deinem Haushalt hat einen neuen Code erstellt. Frag nach dem neuen Code und gib ihn ein.'
      : '$naam hat einen neuen Code erstellt. Frag $naam nach dem neuen Code und gib ihn ein.';
  @override
  String get huisNieuweCodeTitel => 'Neuer Verbindungscode';
  @override
  String get huisCodeInvullen => 'Code eingeben';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Nicht mehr zeigen';
  @override
  String get tegelLabel => 'Wann starten?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'An der Maschine';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam startet gegen $aan, fertig gegen $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Für diese Jahreszeit ist das ein guter Tag.';
  @override
  String get maandZonMinder =>
      'Es gab weniger Sonne als üblich für diese Jahreszeit. Das lag am Wetter, nicht an dir.';
  @override
  String get maandZonMeer =>
      'Es gab mehr Sonne als üblich für diese Jahreszeit.';
  @override
  String get maandZonGewoon =>
      'Es gab etwa so viel Sonne wie üblich für diese Jahreszeit.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Die Uhrzeit spielt kaum eine Rolle: zwischen $van und $tot starten";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: die Uhrzeit spielt kaum eine Rolle, zwischen $van und $tot starten";
  @override
  String get heelGoedMoment => "Sehr guter Zeitpunkt";
  @override
  String get goedMoment => "Guter Zeitpunkt";
  @override
  String get prijsVastZonSchatting =>
      "Die Preise für morgen stehen fest. Wie viel Sonne kommt, ist noch eine Schätzung.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Letzte Sicherung: ${datumEind(datum)} Geprüft: Die Datei ist lesbar.';
  @override
  String get backupNietLeesbaar =>
      'Die neue Sicherung ließ sich nicht richtig zurücklesen. Deine früheren Sicherungen bleiben erhalten. Die App versucht es später noch einmal.';
  @override
  String verhuisInhoud(int beurten) =>
      'Einträge im Protokoll dieser Datei: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Alles, was die App geprüft hat';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Noch keine Wettervorhersage geladen.'
      : 'Wettervorhersage zuletzt geladen: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Die App nimmt an:';
  @override
  String aannameChipHoek(int hoek) =>
      '$hoek° Neigung';
  @override
  String aannameChipWatt(String watt) =>
      '$watt pro Modul';
  @override
  String get aannameChipsKlopt =>
      'Stimmt';
  @override
  String get aannameChipsHint =>
      'Tippe, um es in den Einstellungen zu ändern.';
  @override
  String get snelVragen =>
      'Jetzt oder später starten?';
  @override
  String get snelVragenUitleg =>
      'Wie viel Sonne du bekommst, wenn du zu einer anderen Zeit startest.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Startest du um $tijd, wie geplant? Dann kommen ${approxPercent(pct)} des Stroms von deiner eigenen Sonne.';
  @override
  String snelNu(int pct) =>
      'Startest du jetzt? Dann sind es ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Lieber später? Dann starte spätestens um $tijd. Das ist fast genauso gut.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Muss es innerhalb von $duur sein? Dann starte um $tijd. Dann kommen ${approxPercent(pct)} von deiner eigenen Sonne.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Neue Wettervorhersage: Start jetzt um $nu (vorher $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Sonnenfinsternis $venster: Der Mond bedeckt hier bis zu etwa ${percent(procent)} der Sonne. Deine Solarmodule liefern dann weniger Strom.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Besondere Stunden heute';
  @override
  String get specialTitel =>
      'Besondere Stunden, nur heute';
  @override
  String get specialUitleg =>
      'Hat dein Anbieter oder Netzbetreiber dir eine Nachricht zu heute geschickt? Trag die Stunden hier ein. Die App plant heute darum herum. Morgen ist es wieder weg.';
  @override
  String get specialLieverNiet =>
      'Dann lieber keinen Strom nutzen';
  @override
  String get specialJuist =>
      'Dann bewusst Strom nutzen (gratis oder besonders günstig)';
  @override
  String get specialVan =>
      'Ab wie viel Uhr?';
  @override
  String get specialTot =>
      'Bis wie viel Uhr?';
  @override
  String get specialFout =>
      'Das Ende muss nach dem Beginn liegen.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Du wolltest heute von $from bis $to keinen Strom nutzen. Die App plant dann nichts.'
      : 'Du hast angegeben, dass Strom heute von $from bis $to gratis oder besonders günstig ist. Die App wählt diese Stunden, wenn es geht.';
  @override
  String get prijsVanafKnop =>
      'Neuer Preis ab einem Datum';
  @override
  String get prijsVanafUitleg =>
      'Zum Beispiel ein neuer Vertrag ab 1. Januar. Der Tag darf auch schon vorbei sein. Bis zu diesem Tag rechnet die App mit deinem jetzigen Preis, danach mit dem neuen. Was du in früheren Jahren gespart hast, zählt weiter mit dem alten Preis. Was du aber in dem Jahr vor diesem Tag gespart hast, zählt dann mit dem neuen Preis.';
  @override
  String get prijsVanafDag =>
      'Ab';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Ab $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Die App hält $min Minuten Abstand zu Beginn und Ende der günstigen Stunden, wenn das Programm dann noch passt. Die Uhr deines Zählers kann etwas abweichen. Diese $min Minuten hat die App selbst gewählt.';
  @override
  String margeRandPastNiet(int min) =>
      'Mit $min Minuten Abstand vom Beginn oder Ende der günstigen Stunden passt dieses Programm nicht. Darum liegt es nah am Rand. Halte diese Zeit also genau ein.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Steht ein Baum oder ein Haus vor der Sonne? Wähle, bis wann oder ab wann deine Module im Schatten liegen. In diesen Stunden rechnet die App nur mit Licht vom Himmel, nicht mit der Sonne selbst. Die App merkt sich den Tag, an dem du das wählst. In anderen Monaten steht die Sonne anders; dann rechnet die App die Uhrzeit selbst um. Ein Baum, der sein Laub verliert, folgt dem nicht.";
  @override
  String get terugleverGrens =>
      "Einspeise-Begrenzung deines Wechselrichters";
  @override
  String get terugleverGrensUitleg =>
      "Leer = keine Grenze. Dein Netzbetreiber oder Installateur weiß es. Die App nutzt das nur für die Ladezeit deines Speichers.";
  @override
  String accuLaadPas(String tijd) =>
      "Lass deinen Speicher heute erst gegen $tijd laden. Dann hat er noch Platz, wenn deine Module mehr liefern, als du einspeisen darfst. Nicht jede Speicher-App kann eine Startzeit einstellen.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Lass deinen Speicher morgen erst gegen $tijd laden. Dann hat er noch Platz, wenn deine Module mehr liefern, als du einspeisen darfst. Nicht jede Speicher-App kann eine Startzeit einstellen.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Wenn die Sonne wie erwartet kommt, behältst du so etwa $kwh\u00A0kWh Sonnenstrom, der sonst über deiner Einspeisegrenze von $watt\u00A0W verloren ginge.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment darf die Kamera noch nicht nutzen. Erlaube die Kamera in den Einstellungen deines Handys. Oder füge den Code ein oder tippe ihn ab.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "In Deutschland und Luxemburg zahlst du auch ein Netzentgelt pro kWh. Es steht auf deiner Rechnung. Rechne es zu „$allInBelasting“ dazu.";
  @override
  String get allInEnerginet =>
      "Den Netztarif und den Systemtarif von Energinet rechnet die App nicht dazu. Sie stehen extra auf deiner Rechnung. Rechne sie zu „$allInBelasting“ dazu.";
  @override
  String get contractNorgespris =>
      "Hast du Norgespris? Dann wähle „$contractEen“. Mit Norgespris ist der Strompreis jede Stunde gleich.";
  @override
  String get tariefPrijzenGelijk =>
      "Deine Preise sind gleich. Dann ist die Uhrzeit für deine Rechnung egal. Wähle dann lieber „$contractEen“.";
  @override
  String get blokGelijk =>
      'Beginn und Ende sind gleich. Wähle eine andere Endzeit.';
  @override
  String get alNetUrenAlEr =>
      "Diese Stunden stehen schon in der Liste.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Auf volle Viertelstunden gerundet: $uren.";
  @override
  String get blokHalf =>
      'Wähle eine Start- und eine Endzeit. Sonst zählt dieser Block nicht.';
  @override
  String get prijsAndereOok =>
      'Gib auch den anderen Preis ein.';
  @override
  String contractLiepKop(String datum) =>
      "Dein Vertrag lief bis $datum. Stimmen deine günstigen Stunden und dein Preis noch?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Mit den Stundenpreisen, die die App jetzt kennt, würdest du ${approx(verschil)} pro kWh weniger zahlen als mit diesem festen Preis. Ein oder zwei Tage sagen wenig über ein ganzes Jahr.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Mit den Stundenpreisen, die die App jetzt kennt, wäre dieser feste Preis ${approx(verschil)} pro kWh niedriger. Ein oder zwei Tage sagen wenig über ein ganzes Jahr.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Später einstellen? Die passende Stufe siehst du dann in der App.';
  @override
  String get gisterenAlGezet => 'Timer schon gestern Abend gestellt? Dann lass ihn so.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Später einstellen? Wähl die Stufe, mit der das Gerät gegen $tijd fertig ist.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: morgen gegen $tijd Uhr starten lassen.';
  @override
  String get prijsVanafKosten =>
      'Ändern sich auch deine Einspeisekosten? Pass sie an diesem Tag selbst an.';

  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Die Uhrzeit ändert wenig an deiner Rechnung';

  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Deine Wärmepumpe nutzt die Sonne selbst. Für deine Geräte bleibt zu wenig übrig.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "keine";
  @override
  String stroomkaartGoedkoop(String tijden) => "Günstig: $tijden";
  @override
  String get stroomkaartTikHint => "Tippe auf eine Stunde für mehr.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Kostenlos bleibt: die günstigen Stunden von heute und, sobald die Preise da sind, von morgen.";

  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kann ein Durchgang eines Geräts ${approxKwh(kwhDag)} eigene Sonne bekommen, ${isToday ? 'heute' : 'morgen'} ${approxKwh(kwhNu)}. Die App sagt nur „warte“, wenn ein späterer Tag mindestens $grens\u00A0kWh mehr bringt.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kann ein Durchgang eines Geräts ${approxKwh(kwhDag)} eigene Sonne bekommen, ${isToday ? 'heute' : 'morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'Heute' : 'Morgen'} gibt es keinen guten sonnigen Moment für deine Geräte, an jenem Tag wahrscheinlich schon.";

  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Dieselben Module? Dann löscht die App den Schatten und was sie über deine Module gelernt hat. Deine Module${batterij ? ' und deine Batterie' : ''} bleiben.";
  @override
  String get verhuisKoppelVraag =>
      "Kommen deine verbundenen Geräte mit?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Verbunden: $namen.\n\nNimmst du sie mit, dann behalte die Verbindungen. Bleiben sie zurück? Dann hört die App auf zu lesen und löscht ihre Schlüssel und Passwörter von diesem Handy. Kommt nur ein Teil mit? Behalte sie jetzt und trenne den Rest unter „$plek“.";
  @override
  String get verhuisKoppelHoud => "Verbindungen behalten";
  @override
  String get verhuisKoppelWeg => "Verbindungen löschen";
  @override
  String verhuisOokGewist(String namen) => 'Auch gelöscht: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Bei „$ja“ auch gelöscht: $namen.';

  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Wähle eine Zahl von $van bis $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Deine eigenen Strompreise und deine Antworten zu deinem Vertrag werden auch gelöscht.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Dieser Timer reicht nicht weiter, als das Programm dauert. Dann gibt dir die App eine Uhrzeit, um das Gerät selbst einzuschalten.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Hast du die App neu eingerichtet? Dann wähle „$bestand“. Darin sind deine Daten von vorher.";
  @override
  String get backupTelefoonKwijt =>
      "Ist der Ordner auf diesem Handy? Dann ist die Kopie weg, wenn dein Handy verloren geht oder kaputtgeht. Leg die Datei deshalb ab und zu auch woanders ab.";

  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Die App legt zuerst eine Kopie deiner jetzigen Daten in deinen Sicherungsordner. Die Kopie hat „voor-overzetten“ im Namen.";
  @override
  String get verhuisKopieMislukt =>
      "Die Kopie hat nicht geklappt. Es hat sich nichts geändert. Willst du die Daten trotzdem übernehmen? Dann schalte zuerst die automatische Sicherung aus.";
  @override
  String get backupVoorOverzetten =>
      "Zurück zum Stand vor dem Übernehmen einer Datei? Dann wähle die Datei mit „voor-overzetten“ im Namen.";
  @override
  String get backupGemaakt => "Sicherung erstellt.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Hast du einen digitalen Zähler und liefert dein Set weniger als $watts Watt? Dann musst du es nicht anmelden. In allen anderen Fällen meldest du es bei deinem Netzbetreiber an.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Eine offizielle Grenze haben wir hier nicht gefunden. Die App rechnet mit Sets bis $watts Watt.";
  @override
  String get regelStekkerMelden =>
      "Melde dein Set bei deinem Netzbetreiber an.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Unter $watts Watt und mit einem digitalen Zähler musst du dein Set nicht anmelden. Ab $watts Watt oder mit einem alten Zähler meldest du es bei deinem Netzbetreiber an.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Schau auch, ob dein Niedertarif wirklich günstiger ist. Bei vielen Anbietern kostet er gleich viel.";

  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Netzentgelt über deiner Referenzleistung";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Du bist umgezogen. Vielleicht hast du jetzt einen anderen Netzbetreiber.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Es geht darum, wie dein Auto lädt, nicht um den Anschluss deines Hauses. Weißt du es nicht? Wähle 1 Phase.";
  @override
  String get ampUitleg =>
      "Das steht in der App oder auf dem Typenschild deiner Wallbox. Lädt dein Auto selbst mit weniger Strom, wähle das, was das Auto schafft.";
  @override
  String autoGemeten(String kw) =>
      "Von deiner Wallbox gemessen: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Übernehmen";
  @override
  String get autoZelfUitleg =>
      "Die App zeigt dann keine Ladezeiten für dein Auto.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Stell den Ladestrom dann auf $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Die App rechnet zuerst mit 1 Phase und $amps\u00A0A Ladestrom. Hast du 3 Phasen oder einen anderen Strom? Dann ändere es unter $where."
      : "Die App rechnet zuerst mit 1 Phase und $amps\u00A0A Ladestrom. Lädst du mit einem anderen Strom? Ändere es unter $where.";

  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Kühlschrank: kWh pro Jahr (auf dem Energielabel)';

  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Stimmt das? Auf einer Batterie steht oft Ah. $ah\u00A0Ah sind ${withKwh(kwh12)} bei 12\u00A0V, ${withKwh(kwh24)} bei 24\u00A0V oder ${withKwh(kwh48)} bei 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Bist du unterwegs? Dann wähle unter $instellingen → $grpPlaatsPanelen → $grpPlaats, wo du gerade stehst. Prüfe auch, ob die Richtung deiner Module noch stimmt.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} pro Tag";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Fester Verbrauch pro Tag, ohne große Geräte: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Fällt deine Batterie unter ${percent(pct)} des nutzbaren Teils? Dann nennt die App den Tag knapp. Das ist deine Reserve, falls die Wettervorhersage nicht stimmt.";
  @override
  String get aannameOgStart =>
      "Weiß die App nicht, wie voll deine Batterie ist? Dann rechnet sie so, als wäre der nutzbare Teil halb voll.";
  @override
  String aannameOgWeg(String kwh) =>
      "Bist du weg? Dann rechnet die App mit ${withKwh(kwh)} pro Tag. Trägst du nichts ein, ist das ein Viertel deines festen Verbrauchs.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Der Preis in den günstigen Stunden ist höher als in den teuren Stunden. Stimmt das?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Ein Tipp zählt, sobald du auf „$doeIk“ tippst.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Du hast keine Solarmodule, und die App kann deine Stundenpreise nicht zeigen. Solange das so ist, bleibt alles in der App kostenlos.";
  @override
  String get gratisVoorJouProefAl =>
      "Du hast keine Solarmodule und zahlst den ganzen Tag denselben Preis. Dann gibt es nichts freizuschalten: Alles in der App bleibt kostenlos. Kommen Module, günstige Stunden oder Stundenpreise dazu, beginnt kein neuer kostenloser Testzeitraum. Dein früherer Testzeitraum gilt weiter.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Diese Datei ist zu groß. Eine Datei von SunMoment ist viel kleiner. Wähle die Datei, die dein altes Handy erstellt hat.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Orte: GeoNames (CC BY 4.0). Stromverlauf von Geräten: REFIT, University of Strathclyde (CC BY 4.0). Sonnenjahr pro Ort: PVGIS, © Europäische Union. Die App hat diese Daten bearbeitet.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Leer = keine Grenze. Dein Netzbetreiber oder Installateur weiß es. Die App legt schwere Geräte dann lieber in die Stunden, in denen deine Sonne über diese Grenze kommt.";
  @override
  String get eigenGrens =>
      "Höchstleistung deines Anschlusses";
  @override
  String get eigenGrensUitleg =>
      "Leer = keine Grenze. Zum Beispiel deine Hauptsicherung oder die Leistung in deinem Vertrag. Die App warnt, wenn dein Plan insgesamt darüber liegt. Nur das Auto bekommt dann eine andere Zeit oder einen kleineren Ladestrom, der Rest bleibt. In kW: 3 × 25\u00A0A sind etwa 17 kW, 1 × 40\u00A0A etwa 9 kW.";
  @override
  String get eigenGrensIt =>
      "In Italien haben die meisten Häuser 3\u00A0kW; der Zähler lässt mindestens 10\u00A0% mehr zu, also etwa 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Nacheinander, nicht gleichzeitig: Das hilft, unter deiner Grenze von $kw zu bleiben.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Gegen $tijd braucht dein Plan zusammen etwa $kw. Das ist mehr als deine Grenze von $grens. Starte ein Gerät später.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Gleichzeitig: $lijst. Die App rechnet eine Schätzung für den übrigen Verbrauch im Haus dazu.";
  @override
  String get eigenGrensDeAuto => "das Auto";
  @override
  String get eigenGrensDeBoiler => "der Warmwasserspeicher";
  @override
  String eigenGrensAuto(String pad) =>
      "Lädt dann das Auto? Wähle einen kleineren Ladestrom ($pad) oder lade später.";
  @override
  String get klaarVoor =>
      "Fertig vor";
  @override
  String get klaarVoorUitleg =>
      "Muss es rechtzeitig fertig sein? Dann wählt die App den besten Moment, der davor endet.";
  @override
  String get klaarVoorGeen =>
      "Keine feste Zeit";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam fertig vor $tijd: etwa $kwh weniger eigene Sonne als im besten Moment.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam fertig vor $tijd: Dafür reicht deine Sonne heute nicht.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Morgen füllt die Sonne deinen Speicher nicht. Willst du ihn heute Nacht in den günstigen Stunden laden ($van–$tot)? Dann reichen etwa $lo bis $hi\u00A0kWh. Nur geschätzt: Die App ist nicht mit deinem Speicher verbunden, kennt den echten Stand nicht und steuert nichts.";
  @override
  String get accuNetDynamisch =>
      "Mit Preisen, die sich jede Stunde ändern, gibt die App keinen Rat zum Laden deines Speichers aus dem Netz heute Nacht: Dafür braucht sie feste günstige Stunden.";
  @override
  String get accuNetNiet =>
      "Morgen füllt die Sonne deinen Speicher. Laden aus dem Netz ist heute Nacht dann nicht nötig. Nur geschätzt: Die App ist nicht mit deinem Speicher verbunden, kennt den echten Stand nicht und steuert nichts.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Morgen füllt die Sonne deinen Speicher nicht. Willst du ihn heute Nacht in den günstigen Stunden laden ($van–$tot)? Dann reichen etwa $lo bis $hi\u00A0kWh. Geschätzt ab dem jetzigen Stand deines verbundenen Speichers. Die App steuert nichts.";
  @override
  String get accuNetNietGemeten =>
      "Morgen füllt die Sonne deinen Speicher. Laden aus dem Netz ist heute Nacht dann nicht nötig. Geschätzt ab dem jetzigen Stand deines verbundenen Speichers. Die App steuert nichts.";
  @override
  String get accuZonderPanelen =>
      "Ohne Solarmodule lädt deine Batterie nur aus dem Netz.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Das sind etwa $lo bis $hi\u00A0% deiner Batterie.";
  @override
  String get accuNetPiek =>
      "Langsam laden, über diese Stunden verteilt, nicht mit voller Leistung: So setzt das Laden keine neue Monatsspitze.";
  @override
  String get accuNetGrens =>
      "Lade langsam, verteilt über diese Stunden, nicht mit voller Leistung: Dann bleibt dein Haus mit dem Auto und anderen Geräten leichter unter deiner eigenen Grenze.";
  @override
  String get vergelijkMetPanelen =>
      "Mit Modulen geht es bei dieser Rechnung nur um den Strom, den du aus dem Netz beziehst.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Hier wird je Zeitfenster verrechnet: Solarstrom, den du tagsüber einspeist, zählt meist weniger, wenn du abends Strom verbrauchst. Tagsüber selbst verbrauchen lohnt sich also.";
  @override
  String get regelPiekPerDag =>
      "Ein Teil deines Netzentgelts hängt von der Viertelstunde mit deinem höchsten Verbrauch an jedem Tag ab. Diese Tagesspitzen werden über die ganze Rechnung zusammengezählt. Viele große Geräte zugleich machen es teurer.";
  @override
  String get regelPiekAfschakelen =>
      "Du hast eine vertraglich vereinbarte Leistung. Nutzt du mehr auf einmal, schaltet der Zähler den Strom ab und du musst ihn wieder einschalten. Viele große Geräte zugleich können das auslösen.";
  @override
  String get piekNotitieAfschakelen =>
      "Nacheinander, nicht zugleich: So bleibst du unter deiner vereinbarten Leistung und der Zähler schaltet den Strom nicht ab.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Vertrag läuft bis";
  @override
  String get contractTotUitleg =>
      "Trägst du das Enddatum ein? Dann bekommst du etwa sechs Wochen vorher eine ruhige Karte, um deinen Vertrag zu prüfen.";
  @override
  String get nietIngevuld =>
      "Nicht ausgefüllt";
  @override
  String contractEindeKop(String datum) =>
      "Dein Vertrag läuft bis $datum. Ein guter Moment, in Ruhe zu prüfen:";
  @override
  String get contractKijkUren =>
      "ob es günstige Stunden gibt, und welche";
  @override
  String get contractKijkTerug =>
      "was dich die Einspeisung kostet oder bringt";
  @override
  String get contractKijkSoort =>
      "ein fester Preis oder ein Preis pro Stunde";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Einspeisung vergleichen";
  @override
  String get terugVergelijkUitleg =>
      "Was bringt dir die Einspeisung bei einem anderen Angebot? Gib die Beträge eines Angebots ein, das du selbst gefunden hast.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Deine Einspeisevergütung jetzt: $vergoeding pro kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Deine Einspeisekosten jetzt: $kosten pro kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Deine Einspeisekosten pro Jahr (fester Betrag oder Staffel)";
  @override
  String get terugVergelijkVergoeding =>
      "Einspeisevergütung des Angebots, pro kWh";
  @override
  String get terugVergelijkKosten =>
      "Einspeisekosten des Angebots, pro kWh (keine: leer lassen)";
  @override
  String get terugVergelijkVast =>
      "Einspeisekosten des Angebots pro Jahr, als fester Betrag oder Staffel (keine: leer lassen)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Speist du so viel ein wie im letzten Jahr (${withKwh(kwh)}), bringt dir dieses Angebot ${approx(bedrag)} pro Jahr mehr. Das ist eine Schätzung.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Speist du so viel ein wie im letzten Jahr (${withKwh(kwh)}), bringt dir dein eigener Tarif ${approx(bedrag)} pro Jahr mehr. Das ist eine Schätzung.";
  @override
  String get terugVergelijkNodig =>
      "Trag die Einspeisevergütung des Angebots und deine Einspeisung vom letzten Jahr ein. Dann vergleicht die App.";
  @override
  String get terugVergelijkEigenNodig =>
      "Trag zuerst deine eigene Einspeisevergütung ein. Dann kann die App vergleichen.";
  @override
  String get terugVergelijkGrens =>
      "So rechnen wir: deine kWh vom letzten Jahr mal Vergütung minus Einspeisekosten pro kWh, minus Einspeisekosten pro Jahr. Andere Kosten und Rabatte zählen nicht mit.";
  @override
  String get terugVergelijkUurprijs =>
      "Du bekommst für eingespeisten Strom den Stundenpreis. Deshalb kann die App die Einspeisung nicht mit einer festen Vergütung vergleichen.";
  @override
  String get slimStekkerKopieer =>
      "Zeiten für smarte Steckdose kopieren";
  @override
  String get slimStekkerUitleg =>
      "Einfacher Text für deine Steckdosen- oder Auto-App. Es wird nichts verbunden oder gesendet.";
  @override
  String slimStekkerAuto(String venster) =>
      "Auto laden: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopiert. Füge es in deine Steckdosen- oder Auto-App ein.";
  @override
  String get machineNotitie =>
      "Notiz an der Maschine";
  @override
  String get machineNotitieUitleg =>
      "Eine Zeile, die du siehst, wenn du an der Maschine stehst, zum Beispiel: Programm Eco 40 wählen.";
  @override
  String get systeemTitel =>
      "Deine Anlage";
  @override
  String get systeemUitleg =>
      "Für später: wer sie installiert hat und bis wann die Garantie läuft. Alles darf leer bleiben. Es kommt mit in deine Sicherung.";
  @override
  String get systeemInstallateur =>
      "Installateur";
  @override
  String get systeemGeplaatst =>
      "Installiert am";
  @override
  String get systeemGarantie =>
      "Garantie bis";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Stand: ${percent(pct)} ($moment). Die App rechnet von dort aus.";
  @override
  String get boilerOpwarmUren =>
      'Aufheizzeit (von kalt)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Quelle: MeteoSchweiz (ICON-CH), CC BY 4.0, bearbeitet";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: ${isToday ? 'heute' : 'morgen'} nicht nötig. Die Sonne macht den Speicher sowieso voll.";
  @override
  String ogWeerVoor(String plaats) =>
      "Das Wetter gilt für $plaats. Bist du woanders? Wähle den Ort ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Mehr als $max? Wähle $max. Unter $pad trägst du den Rest als zweite Dachfläche ein.";
  @override
  String get aannamePanelenGeschat =>
      "Die Zahl der Module ist geschätzt: Beim Einrichten wusstest du sie noch nicht.";
  @override
  String get accuStandHuisUitleg =>
      "Schau in die App deines Speichers oder Wechselrichters. Trag den Prozentwert ein, der dort steht.";
  @override
  String get allInZonderNettarief =>
      "Dazu kommt noch der Netztarif deines Netzbetreibers. Die App rechnet ihn mit.";
  @override
  String frAchtUren(String duur) =>
      "In Frankreich hat ein Zähler mit Schwachlastzeiten 8 günstige Stunden am Tag. Du hast $duur eingetragen. Fehlt ein Block, zum Beispiel am Nachmittag?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× mit eigener Sonne';
  @override
  String get hetHelePlan =>
      "Der ganze Plan";
  @override
  String get gebruiktAanname =>
      "Das ist ein üblicher Durchgang: Die App geht von diesem Verbrauch aus.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: Ein Programm dauert für die App ${datumEind(duur)}";
  @override
  String get timerAndersKop =>
      "Passt es nicht genau?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kann deine Maschine nur eine Startzeit, etwa Start um 10:00? Wähle dann „$geen“ und stell die Zeit selbst ein. Die App plant dann nur an Tagen, an denen jemand zu Hause ist. Geht dein Timer nicht so kurz, wie die App sagt? Dann schalte die Maschine zu dem Zeitpunkt selbst ein.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Dein Steckerspeicher wird nicht voll: Deine Sonne lädt ${approxKwh(kwh)} hinein. Was du tagsüber laufen lässt, kommt direkt von deinen Modulen.";
  @override
  String kaartSluitenVan(String titel) =>
      "$titel schließen";
  @override
  String geteldAls(String bedrag) =>
      "Gezählt als $bedrag pro kWh.";
  @override
  String get ogGeneratorOok =>
      "Lädst du mit Landstrom oder während der Fahrt? Dann trag diese Stunden und kW hier ein.";
  @override
  String get ecoDuurtLanger =>
      "Es dauert aber länger.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam fertig vor $tijd: Das ist teurer als der günstigste Moment.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam fertig vor $tijd: Das passt nicht. Ohne diese Endzeit gäbe es einen Moment.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Nicht aktualisiert: Das Haus dieser Verbindung wurde entfernt, deshalb teilt die App nichts mehr. Wieder teilen? Tippe auf „$huisOntkoppelen“. Bitte danach die andere Person um den Code und tippe auf „$huisHebCode“.';
  @override
  String get huisCodeLabel =>
      'Verbindungscode. Nutze Kopieren oder Teilen.';
  @override
  String get uitnodigingUitleg =>
      'Schick diesen Code an das neue Handy oder lass es den QR-Code scannen. Das Handy zeigt dann eine Zahl; tippe hier dieselbe Zahl an. Erst dann ist es verbunden.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Gültig bis $tijd, für ein Handy.';
  @override
  String get uitnodigingGeldig =>
      'Der Code funktioniert einmal, 10 Minuten lang.';
  @override
  String get uitnodigingMaken =>
      'Einladung wird erstellt…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Keine Verbindung zum Kopplungsserver. Versuch es noch einmal.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam möchte sich verbinden. Welche Zahl steht auf dem anderen Handy?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Ein Handy möchte sich verbinden. Welche Zahl steht auf dem anderen Handy?';
  @override
  String get uitnodigingWeigerKnop =>
      'Kenne ich nicht, ablehnen';
  @override
  String get uitnodigingGeweigerd =>
      'Abgelehnt. Es wurde nichts geteilt.';
  @override
  String get uitnodigingKlaar =>
      'Verbunden. Ihr teilt jetzt die Daten des Haushalts.';
  @override
  String get uitnodigingMislukt =>
      'Das Verbinden hat nicht geklappt. Es wurde nichts geteilt; erstelle einen neuen Code.';
  @override
  String get uitnodigingFoutGetal =>
      'Die Zahl war falsch. Es wurde nichts geteilt; erstelle einen neuen Code.';
  @override
  String get uitnodigingTeVeel =>
      'Zwei Handys haben diesen Code benutzt. Zur Sicherheit wurde er gestoppt; es wurde nichts geteilt.';
  @override
  String get uitnodigingVerlopen =>
      'Dieser Code ist abgelaufen. Es wurde nichts geteilt.';
  @override
  String get uitnodigingNieuw =>
      'Neuen Code erstellen';
  @override
  String get uitnodigingGetalTitel =>
      'Tippe diese Zahl auf dem Handy an, das schon verbunden ist';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tippe die Zahl $getal auf dem Handy an, das schon verbunden ist.';
  @override
  String get uitnodigingWachten =>
      'Warten auf das andere Handy…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Warten auf $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Dieser Code funktioniert nicht mehr. Bitte um einen neuen.';
  @override
  String get hOntkoppeld =>
      'Getrennt. Dieses Handy teilt nichts mehr.';
  @override
  String get hOntkoppeldLater =>
      'Getrennt. Der Server wird aktualisiert, sobald wieder eine Verbindung besteht.';
  @override
  String get hTeVaakGeprobeerd =>
      'Zu viele Verbindungsversuche aus diesem Netzwerk in der letzten Stunde. Versuch es in einer Stunde noch einmal.';
  @override
  String hTeVaakOver(int m) =>
      'Zu viele Verbindungsversuche aus diesem Netzwerk in der letzten Stunde. Versuch es in ${_plural(m, one: 'einer Minute', other: '$m Minuten')} noch einmal.';
  @override
  String get hScanGeenCode =>
      'Dieser QR-Code ist kein Verbindungscode. Halte die Kamera auf den QR-Code auf dem anderen Handy.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Immer noch nicht lesbar. Spiel deine Sicherung zurück oder richte die App neu ein.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Schlüssel der Geräte auch mitnehmen (verschlüsselt)";
  @override
  String get backupSleutelsUitleg =>
      "Dann musst du deine Geräte auf einem neuen Handy nicht neu verbinden. Die Schlüssel kommen verschlüsselt in deine Datei, mit einer Passphrase, die nur du kennst.";
  @override
  String get backupSleutelsKies =>
      "Wähle eine Passphrase";
  @override
  String get backupSleutelsWaarschuwing =>
      "Nimm mindestens 10 Zeichen. Ohne diese Passphrase kannst du die Schlüssel nicht zurückholen. Wir können dir dabei nicht helfen. Schreib sie an einem sicheren Ort auf.";
  @override
  String get backupSleutelsVeld =>
      "Passphrase";
  @override
  String get backupSleutelsNogEens =>
      "Passphrase noch einmal";
  @override
  String get backupSleutelsTeKort =>
      "Nimm mindestens 10 Zeichen.";
  @override
  String get backupSleutelsNietGelijk =>
      "Die beiden Passphrasen sind nicht gleich.";
  @override
  String get backupSleutelsAan =>
      "Einschalten";
  @override
  String get backupSleutelsTerugVraag =>
      "Schlüssel der Geräte zurückholen?";
  @override
  String get backupSleutelsTerugUitleg =>
      "In dieser Datei stehen die Schlüssel deiner Geräte, verschlüsselt. Gib deine Passphrase ein, um sie zurückzuholen. Überspringst du das? Dann verbindest du deine Geräte neu.";
  @override
  String get backupSleutelsFout =>
      "Diese Passphrase stimmt nicht. Versuch es noch einmal.";
  @override
  String get backupSleutelsOverslaan =>
      "Überspringen";
  @override
  String get backupSleutelsKlaar =>
      "Die Schlüssel deiner Geräte sind zurück.";
  @override
  String get backupSleutelsMislukt =>
      "Das Zurückholen hat nicht geklappt. Verbinde deine Geräte neu.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Melde dich bei diesen Verbindungen neu an: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "Die Schlüssel deiner Geräte konnten diesmal nicht in die Datei. Versuch es später noch einmal.";
  @override
  String get backupMetSleutels =>
      "Mit den Schlüsseln deiner Geräte, verschlüsselt.";
  @override
  String get backupZonderSleutels =>
      "Ohne Schlüssel der Geräte. Erstelle eine neue Sicherung.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Nimm mehr verschiedene Zeichen.";
  @override
  String get backupSleutelsToon =>
      "Passphrase zeigen";
  @override
  String get backupSleutelsVerberg =>
      "Passphrase verbergen";
  @override
  String get backupSleutelsOokHier =>
      "Auch auf diesem Handy mitnehmen";
  @override
  String backupSleutelsDatum(String datum) =>
      "Diese Datei ist vom ${datumEind(datum)} Nimm die Passphrase, die du damals hattest.";
  @override
  String get backupSleutelsInloggen =>
      "Manche Verbindungen wollen danach trotzdem eine neue Anmeldung.";
  @override
  String get backupSleutelsUitMelding =>
      "Neue Sicherungen enthalten keine Schlüssel der Geräte mehr. Ältere Dateien schon, verschlüsselt.";
  @override
  String get backupSleutelsVoorstel =>
      "In den Feldern unten steht schon eine starke Passphrase für dich: fünf zufällige englische Wörter. Schreib sie auf oder bewahre sie in deinem Passwortmanager auf. Du kannst auch eine eigene eingeben.";
  @override
  String get backupSleutelsAndere =>
      "Andere Passphrase";
  @override
  String get backupSleutelsGekopieerd =>
      "Passphrase kopiert. Bewahre sie an einem sicheren Ort auf.";
  @override
  String get backupSleutelsTeZwak =>
      "Diese Passphrase ist zu leicht zu erraten. Mach sie länger, mit Wörtern, die nicht zusammengehören, oder nimm die vorgeschlagene.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Die Liste der zurückgezogenen Regeln ist seit dem $datum abgelaufen. Die App nutzt sie weiter, hat aber keine neuere bekommen.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Neu anmelden";
  @override
  String get verhuisSleutelsInBestand =>
      "In dieser Datei stehen die Schlüssel deiner Geräte, verschlüsselt. Halte deine Passphrase bereit.";
  @override
  String get nieuweTelefoonSleutels =>
      "Schlüssel der Geräte zurückholen";
  @override
  String get huisMetingenDelenAan =>
      "Meine Messwerte mit Mitbewohnern teilen";
  @override
  String get uitnodigingGastMislukt =>
      "Dieses Handy konnte die Verbindung nicht speichern. Bitte um einen neuen Code.";
  @override
  String get uitnodigingWachtOvername =>
      "Warten, bis das andere Handy es übernimmt…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Das andere Handy hat es nicht übernommen. Erstelle einen neuen Code.";
  @override
  String get uitnodigingGeenGetal =>
      "Siehst du keine Zahl auf dem neuen Handy? Dann tippe auf „$uitnodigingWeigerKnop“.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Keine Verbindung. Wir versuchen es weiter.";
  @override
  String get huisUitlegPrijs =>
      "Verbinde die Handys in deinem Haushalt. Dann siehst du, was jemand schon gestartet hat. Alles ist verschlüsselt; wir können es nicht lesen.";
  @override
  String get huisAlleenZonPrijs =>
      "Die anderen im Haushalt sehen, was du heute oder gestern gestartet hast und wann, auch „$alGedaan“. Was du sparst, zählt nur auf deinem eigenen Handy. „$vandaagNiet“ bleibt bei dir.";
  @override
  String get uitnodigingNieuweApp =>
      "SunMoment ist noch nicht auf deinem Handy? Installiere die App, tippe auf dem ersten Bildschirm auf „$alElders“ und füge den Code ein.";
  @override
  String get uitnodigingEerstApp =>
      "Hat das andere Handy SunMoment noch nicht? Installiere die App dort zuerst. Der Code funktioniert nur 10 Minuten.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Zusammen etwa $totaal\u00A0kWp ($wp pro Modul)";
  @override
  String get iOntkoppelenMislukt =>
      "Das Trennen hat nicht geklappt. Versuche es noch einmal.";
  @override
  String get iOostEnWest =>
      "Ost und West";
  @override
  String iRichtingGeschat(String richting) =>
      "Bis du es weißt, rechnet die App mit der sonnigsten Seite: $richting.";
  @override
  String get iKwpWeetIk =>
      "Ich kenne meine Gesamtleistung (kWp)";
  @override
  String get iKwpVeld =>
      "Gesamtleistung";
  @override
  String get iKwpUitleg =>
      "Steht im Angebot oder in der App deines Wechselrichters. Die App rechnet die Zahl der Module aus.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: wenn es sein muss, am besten um $tijd";
  @override
  String get lVoorDeZon =>
      "Vor der Sonne, damit der Trockner die Sonne bekommt.";
  @override
  String get bwZonEnPrijs =>
      "Nach Sonne und Strompreis zusammen gewählt.";
  @override
  String get sJaarBedragFout =>
      "Gib einen Betrag pro Jahr ein, mit Komma oder Punkt.";
  @override
  String get sGetalGroterDanNul =>
      "Gib eine Zahl über 0 ein.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Ohne Sonne braucht dein Haus abends $avondKw\u00A0kW (deine eigene Zahl) und nachts $nachtKw\u00A0kW (von der App gewählt).${warmtepompKw == null ? '' : " Deine Wärmepumpe zählt auch nach der Sonne dazu: etwa $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Du hast selbst eingetragen, dass ${percent(pct)} von dem zurückkommen, was hineingeht. Damit rechnet die App.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Speicher $nu bei der letzten Messung ($tijd), niedrigster Stand $laag, höchster Stand $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Gemessen, während die App offen war, hier oder auf dem Handy von jemandem aus dem Haushalt.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Gestartet um $aan · fertig gegen $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Gestartet um $aan · fertig';
  @override
  String get akAllesKlaar =>
      'Alles ist fertig.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment ist eine unabhängige App von Gala Apps. Die genannten Hersteller haben die App weder gemacht noch getestet oder genehmigt und helfen nicht dabei. Die Markennamen gehören ihren Inhabern und stehen hier nur, um zu sagen, welches Gerät du auslesen kannst.";
  @override
  String get koppelAlleenEigen =>
      "Verbinde nur ein Gerät, das dir gehört oder das du verwalten darfst. Gehört es deinem Vermieter oder jemand anderem, frag vorher. Umgehe nie ein Passwort oder eine andere Sicherung.";
  @override
  String get koppelGevorderden =>
      "Für Fortgeschrittene";
  @override
  String get koppelGevorderdenUitleg =>
      "Diese Geräte werden über Modbus oder eine andere Schnittstelle ohne Passwort gelesen. Die schaltest du oder dein Installateur selbst ein. Lies zuerst die Warnung.";
  @override
  String get koppelOpenWaarschuwing =>
      "Lies das, bevor du diese Schnittstelle einschaltest. Sie hat kein Passwort. Solange sie an ist, kann jedes Gerät in deinem Heimnetz, auch das eines Gastes oder ein infiziertes Gerät, dein Gerät auslesen und manchmal auch steuern. Öffne in deinem Router keinen Port zu diesem Gerät. Schalte die Schnittstelle wieder aus, wenn du die Verbindung nicht mehr nutzt: Trennen in SunMoment tut das nicht. Unsicher? Lass sie aus; die App funktioniert auch ohne Verbindung.";
  @override
  String get koppelOpenUit =>
      "Schalte die Schnittstelle auf deinem Gerät wieder aus, wenn du sie nicht mehr nutzt.";
  @override
  String get koppelNieuwLabel =>
      "Verbinden ist neu und noch wenig getestet. Der Test zeigt sofort, ob es bei dir funktioniert.";
  @override
  String get koppelNieuwUitleg =>
      "Diese Verbindung wurde nach der Dokumentation des Herstellers gebaut, aber noch nicht durch einen Testbericht von einem echten Gerät bestätigt; der Test unten zeigt sofort, ob sie bei dir funktioniert.";
  @override
  String get koppelGarantieAlgemeen =>
      "Die App liest nur Messwerte und sendet keine Einstellungen an dein Gerät. Für die Garantie ist der Hersteller zuständig; schau im Zweifel in deine Garantiebedingungen.";
  @override
  String get koppelGarantieMaker =>
      "Die App liest nur; schau im Zweifel in deine Garantiebedingungen.";
  @override
  String get koppelGarantieBosch =>
      "Die App legt einmal einen Zugangsschlüssel auf deinem Gateway an und sendet sonst keine Einstellungen. Trennen entfernt diesen Schlüssel nicht vom Gateway. Schau im Zweifel in deine Garantiebedingungen.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL schreibt, dass jeder Missbrauch die Garantie beendet.";
  @override
  String get koppelGarantieAnker =>
      "Anker schreibt, dass falsche Nutzung die Garantie beeinträchtigen oder das Gerät beschädigen kann.";
  @override
  String get koppelGarantieVictron =>
      "Victron stellt Modbus TCP so bereit, wie es ist, kostenlos und ohne Garantie.";
  @override
  String get koppelGarantieFritz =>
      "AVM übernimmt für diese Schnittstelle keine Gewährleistung und kann sie ohne Ankündigung ändern.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong schreibt, dass du diese Schnittstelle auf eigenes Risiko nutzt und SunStrong keine Haftung dafür übernimmt.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber schreibt, dass es für eigene Integrationen wie diese weder Stabilität noch Hilfe noch Kompatibilität garantiert.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU schreibt, dass du diese Schnittstelle auf eigenes Risiko nutzt und dass sie sich ändern kann.";
  @override
  String get vKoppelDruk =>
      "Das Gerät antwortet, liefert aber gerade keine Daten. Vielleicht startet es gerade. Versuche es in einer Minute noch einmal.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Der Server von $merk bittet die App zu warten. Versuche es in einer Viertelstunde noch einmal.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Der Server von $merk meldet gerade einen Fehler. Daran kannst du selbst nichts ändern. Versuche es später noch einmal.";
  @override
  String get vKoppelKaartOnbekend =>
      "Das Gerät gibt eine Antwort, die die App nicht kennt. Tippe hier, um es noch einmal zu testen.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Das ist nicht die Haupteinheit deines EcoFlow-Systems. Gib die IP-Adresse der Haupteinheit ein.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Deine FRITZ!Box antwortet, sieht aber gerade kein FRITZ!Smart Energy 250. Ist es eingeschaltet und an deiner FRITZ!Box angemeldet?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Das Gerät antwortet, hat aber gerade keine aktuelle Messung. Schau in der App des Geräts nach, ob es noch misst.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Mitgezählt: $n von $van Tagen.";
  @override
  String vWaakhondHoog(int pct) =>
      "Deine Module liefern etwa ${percent(pct)} von dem, was die App erwartet. Das ist auffallend viel. Stimmen die Anzahl der Module und die Leistung pro Modul?";
  @override
  String get vWaakhondGrens =>
      "Du hast eine Grenze für die Einspeisung eingetragen. An sonnigen Tagen kann sie deine Module bremsen. Dann ist ein geringerer Ertrag normal.";
  @override
  String get vCsvLeeg =>
      "In deinem Protokoll stehen noch keine Durchgänge. Es gibt also noch nichts zu teilen.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Monat für Monat';
  @override
  String get perMaandTelefoon =>
      'Das sind die Durchgänge dieses Handys.';
  @override
  String perMaandEerder(String sinds) =>
      'Von älteren Durchgängen kennt die App den Monat nicht mehr. Bei „$sinds“ zählen sie mit.';
  @override
  String eersteBeurt(String maand) =>
      'Erster Durchgang: $maand';
  @override
  String get balkonOvernemen =>
      'Ich habe dieses Set';
  @override
  String get balkonOvernemenUitleg =>
      'Dann plant die App deine Geräte nach der Sonne auf diesem Set.';
  @override
  String klokVerzetOp(String datum) =>
      'Am $datum wird die Uhr umgestellt. Schau dann noch einmal hier: Die Zeit kann anders sein.';
  @override
  String meldTijdTip(String tijd) =>
      'Du startest deine Geräte meistens gegen $tijd. Der Hinweis kann kurz davor kommen.';
  @override
  String meldTijdZet(String tijd) =>
      'Hinweis auf $tijd stellen';
  @override
  String get nachtMeten =>
      'Mit dem Stromzähler ausrechnen';
  @override
  String get nachtMetenUitleg =>
      'Lies deinen Zähler ab, wenn du schlafen gehst und wenn du aufstehst, mit den Stellen nach dem Komma. Lass in diesen Stunden keine Waschmaschine und keinen Geschirrspüler laufen und lade kein Auto. Stehen dort zwei Werte? Zähle sie zusammen.';
  @override
  String get nachtStandAvond =>
      'Stand beim Schlafengehen';
  @override
  String get nachtStandOchtend =>
      'Stand beim Aufstehen';
  @override
  String get nachtUren =>
      'Stunden dazwischen';
  @override
  String nachtUitkomst(String watt) =>
      'Dein Haus verbraucht dann etwa $watt.';
  @override
  String get nachtKanNiet =>
      'Das kann nicht stimmen. Prüfe die Werte und die Stunden noch einmal.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Deshalb startet das Gerät gegen $echt und nicht zum besten Zeitpunkt, gegen $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Stellst du den Timer um $tijd, startet es doch zum besten Zeitpunkt.";
  @override
  String aiMorgenAan(String tijd) =>
      'Morgen um $tijd Uhr einschalten.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Heute kein Moment für: $namen.' : 'Morgen kein Moment für: $namen.'} Zwischen $van und $tot soll nichts geplant werden.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: heute aus deinem Speicher, ab $tijd" : "$name: morgen aus deinem Speicher, ab $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Gerade $kw\u00A0kW Überschuss, genug für: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Die Stundenpreise hier sind eine Vorhersage von $tijd. Eine neuere gibt es gerade nicht, daher können die Preise anders ausfallen.";
  @override
  String backupLogBestand(String bestand) =>
      "Fehlen dir ältere Einträge? Dann wähle „$bestand“. Die Datei ist von der Zeit, bevor das Protokoll beschädigt wurde.";
  @override
  String get logBeschadigd =>
      "Dein Protokoll war teilweise beschädigt und nicht mehr lesbar. Deshalb können hier ältere Einträge fehlen. Ab jetzt zählt die App wie gewohnt weiter.";
  @override
  String get opbrengstTitelDag =>
      "Ertrag deiner Module eintragen";
  @override
  String get opbrengstVraagDag =>
      "Wie viele kWh zeigt deine Wechselrichter-App für diesen Tag?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Die App erwartete an diesem Tag $verwacht. Das ist ein großer Unterschied. Stimmen die Zahl und der Tag? Dann tippe noch einmal auf „$knop“.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Die App erwartet jetzt ${percent(pct)} weniger. Das kommt von deinen Antworten auf „$vraag“."
      : "Die App erwartet jetzt ${percent(pct)} mehr. Das kommt von deinen Antworten auf „$vraag“.";
  @override
  String get tipLijnLijst =>
      "Häng die Wäsche an einem warmen, sonnigen Tag nach draußen, statt den Trockner zu nehmen.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "In den gemessenen Stunden erwartete die App $kwh Sonne.";
  @override
  String csvBereik(int dagen) =>
      "Die Datei enthält deine Durchgänge der letzten $dagen Tage.";
  @override
  String bespaardBekend(String bedrag) =>
      "Gespart in den Durchgängen mit bekanntem Preis: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Feste Stunden ohne Strom';
  @override
  String get stroomuitvalHint =>
      'Fällt der Strom bei dir nach Plan aus? Trag die Stunden ein.';
  @override
  String get stroomuitvalUitleg =>
      'Fällt der Strom bei dir nach einem festen Plan aus? Trag diese Stunden hier ein. Die App plant dann nichts in diesen Stunden, auch nicht in der Viertelstunde davor und danach. Ändert sich der Plan? Pass ihn hier an, denn die App ruft ihn nicht selbst ab.';
  @override
  String get stroomuitvalDagen =>
      'An welchen Tagen?';
  @override
  String get stroomuitvalNacht =>
      'Geht es über Mitternacht hinaus? Dann wähle den Tag, an dem es beginnt.';
  @override
  String get stroomuitvalGeenDag =>
      'Wähle mindestens einen Tag.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: Vor dem Start fällt der Strom aus. Dabei kann die Timereinstellung verloren gehen. Stell den Timer besser erst nach $tijd ein.';
  @override
  String uitvalZon(String uren) =>
      'In den sonnigen Stunden fällt der Strom laut deinem Plan aus ($uren). Deshalb plant die App dann nichts.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Heute kein Zeitpunkt für: $namen. Die App plant nichts in deinen Stunden ohne Strom ($uren).'
          : 'Morgen kein Zeitpunkt für: $namen. Die App plant nichts in deinen Stunden ohne Strom ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Laut deinem Plan kein Strom: $uren.';
}
