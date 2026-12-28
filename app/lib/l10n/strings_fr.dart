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

/// French plural by the CLDR rules (plural.dart): [one] 0 and 1, also with a fraction ("0,5 heure", "1,5 heure"); [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.fr, n, one: one, other: other);

class StringsFr extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Il n’y a du soleil que pendant les heures où l’app ne planifie rien ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Il ne fera probablement pas nettement plus beau ${isToday ? 'dans les prochains jours' : 'les jours suivants'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Eau chaude\u00A0: laissez-la chauffer pendant vos heures creuses ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Eau chaude\u00A0: laissez-la chauffer aux heures les moins chères ($window).";
  @override
  String get boilerZonderPanelen =>
      "Eau chaude\u00A0: laissez-la chauffer aux heures les moins chères.";
  @override
  String get boilerVoetZonderPanelen =>
      "Ne réglez pas le ballon sous 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Le départ a changé\u00A0: votre notification de $tijd est annulée.";
  @override
  String get pHerinneringMislukt =>
      "Le rappel n’a pas pu être programmé. Réessayez.";
  @override
  String get pHeroAllesGeregeld =>
      "Tout est réglé pour aujourd’hui.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Me le rappeler demain à $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Vous recevrez une notification demain à $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name\u00A0: délai trop long pour le départ différé — à régler demain à partir de $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Cette heure de fin est déjà passée aujourd’hui. Choisissez une heure plus tardive.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Avec $scheme, le courant injecté vaut à peu près autant que celui que vous consommez vous-même. L’heure compte alors surtout pour le soleil, pas pour votre argent. Les heures de soleil restent affichées.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Avec $scheme, le courant que vous injectez est payé à un tarif fixe plus élevé que le prix du courant du réseau. Le consommer vous-même ne rapporte alors rien, jusqu’à la fin de ce régime.";
  @override
  String get terugleverenLevertNiets =>
      "Ici, le courant que vous injectez ne vous rapporte rien. Chaque kWh que vous consommez vous-même vous fait économiser le prix plein.";
  @override
  String get terugleverenMinder =>
      "Ici, le courant injecté vous rapporte moins que ce que coûte le courant du réseau. Le consommer vous-même est donc rentable.";
  @override
  String get terugkoopEigen =>
      "Ici, le prix de rachat figure dans votre propre contrat avec votre fournisseur. Saisissez-le avec vos prix ($instellingen → $stroomEnPrijs), et l’app montre ce que rapporte l’autoconsommation.";
  @override
  String get regelPiekNetbedrijf =>
      "Une partie de vos frais de réseau dépend de la puissance que vous utilisez en même temps. Votre gestionnaire de réseau choisit comment elle est mesurée. Beaucoup de gros appareils en même temps la font en général monter.";
  @override
  String get regelPiekBlokken =>
      "Une partie de vos frais de réseau dépend de votre puissance convenue par bloc horaire. Elle correspond à la moyenne de vos cinq quarts d’heure les plus élevés par bloc, mesurés d’octobre à septembre. Au-delà, vous payez un supplément pour le dépassement. Beaucoup de gros appareils en même temps la font monter. Vous pouvez demander à votre gestionnaire de réseau de modifier votre puissance convenue.";
  @override
  String get piekNotitieAlgemeen =>
      "L’un après l’autre, pas en même temps : votre consommation maximale reste basse, et une partie de vos frais de réseau aussi.";
  const StringsFr();

  @override
  String get zonnig => 'Ensoleillé';
  @override
  String get wisselend => 'Soleil et nuages';
  @override
  String get weinigZon => 'Peu de soleil';

  @override
  String get vandaag => 'Aujourd’hui';
  @override
  String get morgen => 'Demain';
  @override
  String get besteMoment => 'Soleil sur vos panneaux';

  @override
  String get deelKnop => 'Partager avec votre foyer';
  @override
  String get deelOnderwerp => 'Plan solaire de SunMoment';
  @override
  String get deelVoet =>
      'Estimation basée sur la prévision météo, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Ensoleillé' : 'Soleil et nuages'} '
      '${isToday ? 'aujourd’hui' : 'demain'}, meilleur moment\u00A0: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam\u00A0: à allumer maintenant, fini vers $klaar.'
      : '$naam\u00A0: départ à $start, fini vers $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'Pas de bon moment pour les gros appareils '
      '${isToday ? 'aujourd’hui' : 'demain'}.';
  @override
  String get geenVerwachting =>
      'Pas encore de prévision pour ce jour. Revenez plus tard.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas =>
      'Si cela ne peut pas attendre\u00A0: ce sera surtout du courant du réseau. Si possible, choisissez le programme éco\u00A0: il consomme moins.';

  @override
  String weekdagKort(int weekday) =>
      const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'lundi',
        'mardi',
        'mercredi',
        'jeudi',
        'vendredi',
        'samedi',
        'dimanche',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Prochains jours';
  @override
  String get besteLabel => 'meilleur';
  @override
  String get weekOnzeker => 'Plus c’est loin, moins c’est sûr.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Gardez la lessive pour ${isTomorrow ? 'demain' : weekdagLang(weekday)}\u00A0: '
      'plus de soleil ce jour-là, vers $venster '
      '(${onzeker ? 'encore incertain' : 'estimation'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Il ne fera probablement pas nettement plus beau '
      '${isToday ? 'dans les prochains jours' : 'les jours suivants'}. Si la '
      'lessive ne peut pas attendre, ${isToday ? 'aujourd’hui' : 'demain'} vers '
      '$venster est votre meilleure chance (en partie avec votre propre '
      'électricité solaire).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Lessive\u00A0: attendez ${weekdagLang(weekday)}${onzeker ? ' (encore incertain)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Meilleure chance\u00A0: $venster';
  @override
  String get kanaalWeek => 'Meilleur jour de lessive (hiver)';
  @override
  String get kanaalWeekUitleg =>
      'Le dimanche soir\u00A0: le meilleur jour de lessive de la semaine, pendant les mois d’hiver';
  @override
  String weekTitel(int weekday) =>
      'Meilleur jour de lessive\u00A0: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Le plus de soleil vers $venster. Encore incertain\u00A0: ouvrez l’app ce matin-là.';
  @override
  String get weerdata =>
      'Données météo\u00A0: Deutscher Wetterdienst (DWD), modèle mondial ICON, licence CC BY 4.0, transformées par SunMoment en fichiers météo propres (Bunny.net). Sur Android, parfois en secours via Bright Sky. Pour une partie des lieux, aussi DMI (HARMONIE DINI) et ECMWF (IFS open data), licence CC BY 4.0, et aux États-Unis NOAA (HRRR). Converties en électricité solaire par SunMoment. Année solaire type par lieu\u00A0: PVGIS, © Union européenne.';
  @override
  String get opnieuw => 'Réessayer';
  @override
  String get brandveilig =>
      'Pour votre sécurité, évitez de faire tourner les appareils pendant votre sommeil ou votre absence. N’utilisez le départ différé que si c’est sans danger pour votre appareil. Ayez un détecteur de fumée qui fonctionne.';
  @override
  String get teZonnig => 'Prévision trop ensoleillée';
  @override
  String get klopte => 'À peu près juste';
  @override
  String get teSomber => 'Prévision trop sombre';
  @override
  String get bedanktKalibratie => 'Merci. La prévision va s’ajuster.';
  @override
  String get batterijNotitie =>
      'Avec une batterie domestique, le moment compte moins\u00A0: votre batterie stocke déjà le surplus.';
  @override
  String get stekkerbatterijNotitie =>
      'Avec une batterie à brancher, bien choisir le moment reste utile\u00A0: en chauffant, le lave-linge et le lave-vaisselle tirent bien plus que ce que fournit la batterie.';
  @override
  String get capaciteitNotitie =>
      'L’un après l’autre, pas en même temps\u00A0: cela limite votre pic pour le tarif capacitaire (Flandre).';
  @override
  String get piekNotitie =>
      'L’un après l’autre, pas en même temps\u00A0: votre pic du mois reste bas.';
  @override
  String verouderdeData(String tijd) =>
      'Pas de connexion — dernière prévision\u00A0: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Pas encore de nouvelle prévision — dernière prévision\u00A0: $tijd.';
  @override
  String get taalEnWeergave => 'Langue et apparence';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Une seule orientation peut avoir au plus $max\u00A0panneaux. Retirez d’abord des panneaux des pans de toit.';
  @override
  String get taalMeertalig => 'Langue / Language';
  @override
  String get waarPanelen => 'Où sont vos panneaux ?';
  @override
  String get panelenOpDak => 'Sur le toit';
  @override
  String get panelenDakStekker => 'Toit + panneaux à brancher';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof sur le toit + $plug à brancher, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Toit';
  @override
  String get stekkerDeel => 'Panneaux à brancher';
  @override
  String deel(int n) => 'Partie $n';
  @override
  String get geenAutoBoiler => 'Ni voiture ni chauffe-eau';
  @override
  String get omvormerVraag => 'Puissance de votre onduleur';
  @override
  String get omvormerUitleg => 'Combien de watts votre kit peut-il '
      'fournir ? C’est indiqué sur l’onduleur ou dans la notice.';
  @override
  String get grpApp => 'Application';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n panneau', other: '$n panneaux');
  @override
  String get timerBereikHint =>
      'Regardez jusqu’où va le nombre, par ex. 24 h.';
  @override
  String get checkGeplandUit =>
      'Aucune notification du matin programmée : elle est désactivée. '
      'Activez-la dans $instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Aucune notification du matin programmée : votre téléphone est '
      'dans un autre fuseau horaire que vos panneaux.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Dernière mise à jour automatique\u00A0: $tijd. C’est trop '
      'ancien : Android bloque l’app.';
  @override
  String actieTimerGezet(String apparaat) =>
      '$apparaat : départ différé réglé';
  @override
  String get alleenStekker => 'Seulement des panneaux à brancher';
  @override
  String get stekkerStand => 'Comment sont-ils posés ?';
  @override
  String get dakRechtop => 'Vertical (90°)';
  @override
  String heroStraks(String naam, String tijd) =>
      'Plus tard : $naam à $tijd';
  @override
  String get heroAllesAan => 'Tout est lancé. Le reste se fait tout seul.';
  @override
  String get statusStraks => 'Plus tard';
  @override
  String get statusVoorbij => 'Passé';
  @override
  String boilerKlok(String from, String to) =>
      'Eau chaude : réglez l’horloge sur $from⁠–⁠$to. Cet horaire convient pour les semaines à venir.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Eau chaude : réglez maintenant votre horloge sur $from⁠–⁠$to.'
      '${clockChanged ? ' Le changement d’heure a eu lieu.' : ''}';
  @override
  String get boilerKlokIngesteld => 'C’est fait';
  @override
  String get boilerKlokSeizoen =>
      'Eau chaude : trop peu de soleil ces semaines-ci. Laissez-la chauffer la nuit.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Assez de soleil aujourd’hui.' : 'Assez de soleil demain.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Un peu de soleil pour le ballon ${today ? 'aujourd’hui' : 'demain'} : le reste vient du réseau.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Il reste peu de soleil pour le ballon ${today ? 'aujourd’hui' : 'demain'} : il chauffe avec le courant du réseau.';
  @override
  String stapVan(int n, int total) => 'Étape $n sur $total';
  @override
  String besparingKop(String amount) => 'Environ $amount par an';
  @override
  String get besparingModelKort =>
      'À partir de 2027, si le lave-linge, le lave-vaisselle et le '
      'sèche-linge tournent avec votre propre électricité solaire (foyer '
      'moyen).';
  @override
  String get besparingModelExtra =>
      'Avec un chauffe-eau ou une voiture électrique, cela peut représenter '
      '40⁠–⁠370 € par an.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Le lave-linge, le lave-vaisselle et le sèche-linge peuvent ensemble '
      'déplacer environ $kwh kWh par an vers les heures '
      'ensoleillées. Un kWh que vous utilisez vous-même vaut environ $gap de '
      'plus qu’un kWh injecté.';
  @override
  String get besparingAlgemeenExtra =>
      'Avec un chauffe-eau ou une voiture électrique, cela peut être bien plus.';
  @override
  String get wattPerPaneelKort =>
      'Watts-crête par panneau (sur votre devis, ex. 430)';
  @override
  String get codeGekopieerd => 'Code copié.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Le widget fait partie de la version complète.";
  @override
  String get beurtenVolledig =>
      "Le suivi de vos cycles fait partie de la version complète.";
  @override
  String get autoBoilerVolledig =>
      "Voiture et eau chaude font partie de la version complète.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Fin de l’essai\u00A0: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Ensuite, les notifications s’arrêtent.";
  @override
  String get meldingenVolledig =>
      'Les notifications font partie de la version complète.';
  @override
  String panelenNaar(bool north) => north
      ? 'Les panneaux sont maintenant orientés au nord, comme d’habitude ici.'
      : 'Les panneaux sont maintenant orientés au sud, comme d’habitude ici.';
  @override
  String avondmeldingAan(String hhmm) =>
      'La notification du soir est maintenant activée ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'hier à $tijd';

  @override
  String get wasmachine => 'Lave-linge';
  @override
  String get vaatwasser => 'Lave-vaisselle';
  @override
  String get wasdroger => 'Sèche-linge';

  @override
  String eindtijd(String tijd) => 'Réglez l’heure de fin sur $tijd';
  @override
  String startOm(String tijd) => 'Allumez à $tijd';
  @override
  String get momentVoorbij =>
      'Trop tard pour un cycle au soleil.';
  @override
  String get zetNuAan => 'Allumez maintenant';
  @override
  String get geenApparaten =>
      'Choisissez dans $instellingen → $grpApparaten quels appareils planifier.';
  @override
  String get drogerNaThuiskomst =>
      'Nous ne planifions le sèche-linge que lorsque quelqu’un est à la maison. D’après vos paramètres, personne n’est là pendant la partie la plus ensoleillée de la journée.';
  @override
  String get alleenAlsThuis =>
      'Nous ne planifions ces appareils que lorsque quelqu’un est à la maison. D’après vos paramètres, personne n’est là pendant la partie la plus ensoleillée de la journée.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Encore trop loin pour le départ différé. Réglez-le demain, à partir de $tijd.'
      : 'Encore trop loin pour le départ différé. Réglez-le à partir de $tijd.';
  @override
  String get timerMorgenochtend =>
      'Encore trop loin pour le départ différé. Réglez-le demain matin.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    // French: "one" covers 0 and 1 with any fraction ("1 heure",
    // "1,5 heure", "2 heures").
    if (m == 0) return _plural(h, one: '$h\u00A0heure', other: '$h\u00A0heures');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'une demi-heure';
    return _plural(h + 0.5, one: '$h,5\u00A0heure', other: '$h,5\u00A0heures');
  }

  @override
  String urenKort(int h) => '$h\u00A0h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Le meilleur moment pour vos appareils';
  @override
  String get welkomUitleg =>
      "Le matin, l’app vous dit sur combien d’heures régler le départ différé. Avec des panneaux solaires, votre appareil tourne alors les jours ensoleillés à l’énergie solaire\u00A0: l’électricité de vos propres panneaux. Si vous avez des heures creuses, l’app vous les indique.";
  @override
  String get welkomAutoBoiler => "Cela marche aussi pour votre voiture électrique et votre chauffe-eau.";
  @override
  String get besparingModel =>
      'À partir de 2027, un foyer moyen avec des panneaux solaires économise '
      'environ 10\u2060–\u206070\u00A0€ par an (estimation) en faisant tourner le '
      'lave-linge, le lave-vaisselle et le sèche-linge avec sa propre '
      'électricité solaire. Avec un chauffe-eau ou une voiture électrique, '
      'cela peut représenter 40\u2060–\u2060370\u00A0€ par an.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Le lave-linge, le lave-vaisselle et le sèche-linge peuvent ensemble '
      'déplacer environ 50\u2060–\u2060220\u00A0kWh par an vers les heures '
      'ensoleillées. Un kWh que vous utilisez vous-même vaut environ $gap de '
      'plus qu’un kWh injecté. Cela fait environ $perYear par an. Avec un '
      'chauffe-eau ou une voiture électrique, cela peut être bien plus.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount\u00A0€',
    Currency.chf => 'CHF\u00A0$amount',
    Currency.gbp => '$amount\u00A0£',
    Currency.dkk => '$amount\u00A0kr.',
  };
  @override
  String get besparingZonderBedrag =>
      'Le lave-linge, le lave-vaisselle et le sèche-linge peuvent ensemble '
      'déplacer environ 50\u2060–\u2060220\u00A0kWh par an vers les heures '
      'ensoleillées. Ce que cela économise dépend de l’écart entre votre prix '
      'de l’électricité et ce que vous touchez pour le courant injecté.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Avec $scheme, le courant que vous injectez est compensé avec celui que '
      'vous prélevez. Consommer aux heures de soleil change alors peu votre '
      'facture, jusqu’à la fin de ce régime.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Avez-vous encore l’ancien régime ($scheme) ?';
  @override
  String get oudeRegelingUitleg =>
      'Il est fermé aux nouvelles installations. Activez-le si votre installation en bénéficie encore\u00A0: l’app en tient alors compte.';
  @override
  String get oudeRegelingAlleenGeld =>
      'Activé\u00A0: l’app ne donne plus de conseil financier, car avec ce régime l’heure change peu sur votre facture. Les heures de soleil restent.';
  @override
  String get land => 'Pays';
  @override
  String get plaats => 'Ville';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Pays-Bas',
    Country.be => 'Belgique',
    Country.de => 'Allemagne',
    Country.at => 'Autriche',
    Country.ch => 'Suisse',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxembourg',
    Country.gb => 'Royaume-Uni',
    Country.fr => 'France',
    Country.dk => 'Danemark',
    Country.world => 'Autre pays',
  };

  @override
  String get stap1Titel => 'Où sont vos panneaux\u00A0?';
  @override
  String get stap1Uitleg =>
      "Pour la météo et les prix de l’électricité de chez vous. Pas d’adresse, pas de GPS\u00A0: une ville proche suffit.";
  @override
  String get weerdataKort =>
      'Météo\u00A0: DWD (CC BY 4.0), convertie en électricité solaire par SunMoment.';
  @override
  String get opbrengstLink =>
      'L’estimation est-elle juste\u00A0? Saisissez la production d’hier';
  @override
  String get ritmeVraag => 'À quelle fréquence voulez-vous une notification\u00A0?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2×')} par semaine',
        NudgeRhythm.some => '${approxStart('3×')} par semaine',
        NudgeRhythm.every => 'Chaque jour ensoleillé',
      };
  @override
  String get ritmeUitleg =>
      'L’app choisit les jours les plus ensoleillés à venir. Une notification vaut pour tous vos appareils.';
  @override
  String get meldingSub => 'Les jours les plus ensoleillés.';
  @override
  String startRond(String tijd) => 'Démarre vers $tijd';
  @override
  String get thuiskomVraag => 'À quelle heure quelqu’un rentre-t-il en général\u00A0?';
  @override
  String get thuiskomWisselt => 'Ça varie';
  @override
  String get thuiskomAnderUur => 'Autre heure…';
  @override
  String get thuiskomUitleg =>
      'La lessive est alors prête à votre retour, encore au soleil. Le sèche-linge ne tourne que si quelqu’un est là.';
  @override
  String proefNog(int days) =>
      _plural(days, one: 'Essai gratuit\u00A0: encore $days jour', other: 'Essai gratuit\u00A0: encore $days jours');
  @override
  String proefEindigtOm(String tijd) =>
      "Essai gratuit\u00A0: se termine aujourd’hui à $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Essai gratuit\u00A0: se termine demain à $tijd";
  @override
  String get proefVoorbijTitel =>
      'Votre essai gratuit est terminé';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Acheter' : 'Acheter pour $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Déjà acheté\u00A0? Restaurez votre achat.";
  @override
  String get gekocht =>
      'Achat effectué. Merci pour votre soutien.';
  @override
  String get koopMislukt =>
      'L’achat n’a pas abouti. Réessayez plus tard.';
  @override
  String get koopWacht =>
      'Votre paiement est en cours de traitement. Cela peut prendre un moment.';
  @override
  String get winkelWeg =>
      'Le Play Store n’est pas joignable pour l’instant. Ouvrez le Play Store, vérifiez que votre compte est connecté, puis réessayez.';
  @override
  String get geenAankoop =>
      "Aucun achat trouvé sur ce compte Google. Acheté avec un autre compte\u00A0? Choisissez ce compte dans le Play Store, puis touchez de nouveau ce bouton.";
  @override
  String get huisTitel =>
      'Foyer';
  @override
  String get huisUitleg =>
      'Reliez les téléphones de votre foyer. La carte de la semaine compte alors les cycles au soleil de tout le monde, et vous voyez ce qu’une autre personne a déjà lancé. Tout est chiffré\u00A0; nous ne pouvons pas le lire.';
  @override
  String get huisStart =>
      'Afficher mon code';
  @override
  String get huisCodeUitleg =>
      'Envoyez ce code à l’autre téléphone et saisissez-le là-bas dans $instellingen, puis $grpApp, puis $huisTitel, puis $huisHebCode. Ne le partagez avec personne d’autre\u00A0: quiconque a ce code voit votre lieu et vos réglages, et peut modifier ce que vous partagez.';
  @override
  String get huisCodeDelen =>
      'Partager le code';
  @override
  String get huisHebCode =>
      'J’ai un code';
  @override
  String get huisCodeVeld =>
      'Code de votre foyer';
  @override
  String get huisCodeFout =>
      'Ce code n’est pas valable. Touchez «\u00A0$huisScan\u00A0» et visez le code QR de l’autre téléphone, ou copiez le code en entier et touchez «\u00A0$huisPlakken\u00A0».';
  @override
  String get huisCodeEigen =>
      'C’est le code de ce téléphone. Saisissez le code de l’autre téléphone.';
  @override
  String get huisKoppelenMislukt =>
      'La liaison n’a pas abouti. Vérifiez la connexion Internet et réessayez.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Il n’y a pas de code de foyer dans le presse-papiers. Copiez le code entier et collez-le à nouveau.';
  @override
  String get huisBezigBijwerken =>
      'Mise à jour…';
  @override
  String get huisPlakken =>
      'Coller';
  @override
  String get huisKoppelen =>
      'Relier';
  @override
  String get huisWelGekoppeld =>
      'Relié.';
  @override
  String get huisOntkoppelen =>
      'Dissocier';
  @override
  String get huisOntkoppelenVraag =>
      'Dissocier\u00A0? Les autres téléphones ne verront plus vos cycles. Ce qu’ils ont déjà reçu reste visible.';
  @override
  String get huisNietGekoppeld =>
      'Non relié';
  @override
  String get huisBerichtOnderwerp =>
      'SunMoment\u00A0: code de liaison';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Pas encore relié. Partagez le code avec l’autre téléphone.'
      : 'Relié à $others ${_plural(others, one: 'autre téléphone', other: 'autres téléphones')}';
  @override
  String huisLaatst(String when) => 'Dernière mise à jour\u00A0: $when';
  @override
  String huisBericht(String code) =>
      'Pour relier nos SunMoment\u00A0: $instellingen, puis $grpApp, puis $huisTitel, puis $huisHebCode. Ne partagez ce code avec personne d’autre.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Ensemble\u00A0: $runs× au soleil cette semaine';
  @override
  String get widgetProefVoorbij =>
      'Essai terminé · ouvrir SunMoment';
  @override
  String get volledigTitel =>
      'SunMoment version complète';
  @override
  String get eenmalig =>
      'Un seul paiement, sans abonnement.';
  @override
  String get geenPlaatsGevonden => 'Aucune ville trouvée. Essayez une ville plus grande à proximité.';
  @override
  String get schattingBewolking =>
      'Ici, notre source météo ne mesure pas l’ensoleillement. Nous estimons le soleil à partir de la couverture nuageuse. C’est moins précis.';
  @override
  String get aantalPanelen => 'Nombre de panneaux';
  @override
  String get richting => 'Dans quelle direction sont les panneaux\u00A0?';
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
    'Sud-ouest',
    'Ouest',
    'Nord-ouest',
  ];
  @override
  String get tweedeKant => 'Dans quelle direction est le deuxième côté\u00A0?';
  @override
  String get meerDakvlakken =>
      'Panneaux dans plus d’une direction';
  @override
  String get meerDakvlakkenUitleg =>
      'Par exemple est et ouest, ou un toit plat et un toit en pente.';
  @override
  String dakvlak(int n) => 'Pan de toit $n';
  @override
  String get dakvlakToevoegen => 'Ajouter une partie';
  @override
  String get dakvlakWeghalen => 'Supprimer la partie';
  @override
  String get weergave => 'Apparence';
  @override
  String get themaSysteem => 'Selon le téléphone';
  @override
  String get themaLicht => 'Clair';
  @override
  String get themaDonker => 'Sombre';
  @override
  String get verdelingVraag => 'Combien de panneaux de chaque côté\u00A0?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1\u00A0: $n1\u00A0${_plural(n1, one: 'panneau', other: 'panneaux')} · '
      '$kant2\u00A0: $n2\u00A0${_plural(n2, one: 'panneau', other: 'panneaux')}';
  @override
  String get soortDak => 'Type de toit';
  @override
  String get dakSchuin => 'En pente (${approx('35°')})';
  @override
  String get dakPlat => 'Plat (${approx('12°')})';
  @override
  String get dakSteil => 'Très pentu (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Si vous répondez, l’app calcule plus précisément pour vos panneaux. Combien de kWh ont-ils produit l’an dernier\u00A0? Vous le trouvez dans l’app de votre onduleur.';
  @override
  String get jaarOpbrengstKort => 'Production de l’an dernier (facultatif)';
  @override
  String get jaarOpbrengstFout => 'Saisissez un nombre entier, par exemple 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Ce chiffre est inhabituel pour ces panneaux. Vérifiez le nombre de zéros.';
  @override
  String get batterijVraag =>
      'Avez-vous une batterie pour votre électricité solaire\u00A0?';
  @override
  String get batterijNee => 'Non';
  @override
  String get batterijThuis => 'Batterie domestique';
  @override
  String get batterijStekker => 'Batterie à brancher';
  @override
  String get batterijStekkerUitleg =>
      'Vous avez les deux\u00A0? Choisissez les deux.';
  @override
  String get stap3Titel => 'Quels appareils doivent tourner au soleil\u00A0?';
  @override
  String get timerVraag => 'Quel type de départ différé propose votre lave-linge\u00A0?';
  @override
  String get timerVraagVaatwasser =>
      'Quel type de départ différé propose votre lave-vaisselle\u00A0?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Le lave-vaisselle a le même départ différé que le lave-linge';
  @override
  String get timerVraagDroger => 'Quel type de départ différé propose votre sèche-linge\u00A0?';
  @override
  String get zelfdeTimerDroger =>
      'Le sèche-linge a le même départ différé que le lave-linge';
  @override
  String get eigenApparaatToevoegen =>
      'Ajouter votre propre appareil';
  @override
  String get eigenApparaatAanpassen =>
      'Votre propre appareil';
  @override
  String get eigenVoorbeelden =>
      'Choix rapide\u00A0:';
  @override
  String get eigenNaam =>
      'Nom';
  @override
  String get eigenNaamHint =>
      'P.\u00A0ex. machine à pain';
  @override
  String get eigenVermogen =>
      'Combien de watts\u00A0? Regardez l’étiquette de l’appareil.';
  @override
  String get eigenDuur =>
      'Combien de temps tourne-t-il\u00A0?';
  @override
  String get eigenPiekDuur => 'Combien de temps dure la partie la plus gourmande\u00A0?';
  @override
  String get eigenPiekVraag =>
      'Quand consomme-t-il le plus\u00A0?';
  @override
  String get eigenPiekGelijk =>
      'À peu près pareil tout le temps';
  @override
  String get eigenPiekBegin =>
      'Surtout au début (quand il chauffe)';
  @override
  String get eigenTimerVraag =>
      'Quel type de départ différé propose-t-il\u00A0?';
  @override
  String get eigenWegVraag =>
      'Peut-il tourner quand personne n’est à la maison\u00A0?';
  @override
  String get eigenNietVoor =>
      'Pas pour un radiateur, une plaque de cuisson, une friteuse ou un fer à repasser\u00A0: ils ne doivent jamais fonctionner sans surveillance.';
  @override
  String get weghalen =>
      'Supprimer';
  @override
  String get wijzigingenBewaren => 'Enregistrer les modifications\u00A0?';
  @override
  String get weggooien => 'Abandonner';
  @override
  String get voorbeeldEbike =>
      'Batterie vélo élec.';
  @override
  String get voorbeeldOntvochtiger =>
      'Déshumidificateur';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000}\u00A0${(w % 1000).toString().padLeft(3, '0')}' : w}\u00A0W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0heure', other: '$h\u00A0heures');
    final ms = _plural(m, one: '$m\u00A0minute', other: '$m\u00A0minutes');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs et $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m\u00A0min';
    return m == 0 ? '$h\u00A0h' : '$h\u00A0h $m\u00A0min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Fin dans … h';
  @override
  String get timerStartOver => 'Départ dans … h';
  @override
  String get timerEindtijd => 'Heure de fin (p. ex. fini à 14 h)';
  @override
  String get timerGeen => 'Pas de départ différé';
  @override
  String get timerBereik =>
      'Quelle est la durée maximale de votre départ différé ?';
  @override
  String get thuisVraag =>
      'Y a-t-il en général quelqu’un à la maison en journée pour allumer les appareils\u00A0?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Oui\u00A0: l’app choisit le moment le plus ensoleillé de la journée pour '
          'chaque appareil. Vous l’allumez vous-même, ou vous utilisez le départ '
          'différé. Le sèche-linge peut aussi tourner en journée.'
      : 'Non\u00A0: le lave-linge et le lave-vaisselle reçoivent un réglage de '
          'départ différé, pour tourner au soleil pendant votre absence. Le '
          'sèche-linge attend votre retour\u00A0: il est plus sûr d’être là quand il '
          'tourne. Avec la notification du soir, vous savez dès la veille '
          'comment régler le départ différé.';
  @override
  String get infoStekkerTitel => 'Que sont les panneaux solaires à brancher\u00A0?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Les panneaux solaires à brancher (ou de balcon) sont quelques panneaux '
      'que vous branchez vous-même sur une prise. ${general ? 'La puissance autorisée varie selon le pays.' : 'Ensemble, ils peuvent fournir $watts watts au plus.'}\n\n'
      'Choisissez sous «\u00A0$omvormerVraag\u00A0» combien de watts votre '
      'kit peut fournir. Vous avez aussi des panneaux sur le toit\u00A0? Ce réglage ne vaut '
      'alors que pour les panneaux à brancher, pas pour votre toit.';
  @override
  String get infoBatterijTitel => 'Batterie domestique ou batterie à brancher\u00A0?';
  @override
  String get infoBatterij =>
      'Batterie domestique\u00A0: une grande batterie (souvent 5 à 15\u00A0kWh) '
      'raccordée par un installateur. Elle stocke une grande partie de votre '
      'électricité solaire de la journée.\n\n'
      'Batterie à brancher\u00A0: une batterie plus petite (souvent 1 à 3\u00A0kWh) que '
      'vous branchez vous-même sur une prise. Elle fournit en général 800 '
      'watts au plus. La puissance autorisée varie selon le pays.\n\n'
      'Vous pouvez avoir les deux. Choisissez alors les deux.\n\n'
      'Qu’est-ce que cela change pour l’app\u00A0? Avec une batterie domestique, '
      'le moment compte moins\u00A0: la batterie stocke déjà le surplus. Avec '
      'seulement une batterie à brancher, bien choisir le moment reste utile\u00A0: '
      'un lave-linge tire environ 2\u00A0000 watts quand il chauffe, bien plus que '
      'ce que fournit la batterie.\n\n'
      'Coupure de courant\u00A0? Une batterie n’alimente votre maison que si elle a été installée avec une sortie de secours. Demandez à votre installateur.';
  @override
  String get infoThuisTitel => 'Pourquoi cette question\u00A0?';
  @override
  String get infoThuis =>
      'Votre réponse change le plan ainsi\u00A0:\n\n'
      '• Oui\u00A0: l’app choisit le moment le plus ensoleillé pour chaque '
      'appareil. Vous l’allumez vous-même, ou vous utilisez le départ différé.\n\n'
      '• Non\u00A0: le lave-linge et le lave-vaisselle reçoivent un réglage de '
      'départ différé, pour tourner au soleil pendant votre absence. L’app '
      'planifie le sèche-linge seulement quand vous êtes là\u00A0: c’est plus sûr. '
      'Avec la notification du soir, vous savez dès la veille comment régler '
      'le départ différé.\n\n'
      '• En journée, votre frigo, votre box internet et vos autres appareils utilisent aussi l’électricité solaire. '
      'Il en reste donc moins pour le lave-linge. '
      'Avec quelqu’un à la maison, cette consommation est plus élevée\u00A0: l’app compte environ 400\u00A0watts, sinon 250\u00A0watts. '
      'L’app planifie donc un peu plus prudemment.';
  @override
  String get auto2Vraag => "Rechargez-vous aussi une deuxième voiture électrique à la maison\u00A0?";
  @override
  String get auto2ThuisVraag => "Quand la deuxième voiture est-elle à la maison en journée\u00A0?";
  @override
  String get auto2Uitleg =>
      "La deuxième voiture reçoit le soleil qui reste pendant que la première se recharge. Les heures creuses et la notification restent pour la première voiture.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Deuxième voiture\u00A0: réglez le courant de charge sur $amps\u00A0A, de $from à $to. Environ $kwh\u00A0kWh venant de votre toit.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Deuxième voiture\u00A0: elle est quand même à la maison\u00A0? Alors de $from à $to à $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Deuxième voiture\u00A0: aujourd’hui, il reste trop peu de soleil après la première voiture."
      : "Deuxième voiture\u00A0: demain, il restera trop peu de soleil après la première voiture.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Voiture\u00A0: réglez votre borne ou l’app de la voiture sur $amps\u00A0A (courant de charge), de $from à $to. Environ $kwh\u00A0kWh venant de votre toit.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Voiture et eau chaude'
          : (car ? 'Voiture électrique' : 'Eau chaude');
  @override
  String get autoNiet =>
      'Voiture\u00A0: plus assez de soleil aujourd’hui. Rechargez quand cela vous arrange.';
  @override
  String get autoVoorbij =>
      "Voiture\u00A0: le soleil est passé pour aujourd’hui. Rechargez quand cela vous arrange.";
  @override
  String get boilerVoet =>
      "Pas assez d’eau chaude en hiver\u00A0? Ajoutez une deuxième plage la nuit. Ne réglez pas le ballon sous 60\u00A0°C.";
  @override
  String get autoVraag =>
      'Rechargez-vous une voiture électrique à la maison\u00A0?';
  @override
  String get autoGeen =>
      'Non';
  @override
  String get auto1Fase =>
      'Oui, monophasé (1\u00A0phase)';
  @override
  String get auto3Fasen =>
      'Oui, triphasé (3\u00A0phases)';
  @override
  String get ampVraag =>
      "Avec combien d’ampères par phase votre voiture se recharge-t-elle\u00A0? Prenez le plus bas entre la voiture et la borne.";
  @override
  String get boilerVraag =>
      'Avez-vous un chauffe-eau avec horloge, ou une pompe à chaleur avec ballon d’eau chaude\u00A0?';
  @override
  String get boilerGeen =>
      "Non, ou je ne sais pas";
  @override
  String get boilerElektrisch =>
      'Chauffe-eau électrique';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Chauffe-eau solaire avec appoint électrique';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Pompe à chaleur avec son propre programme d’eau chaude";
  @override
  String get ja => 'Oui';
  @override
  String get nee => 'Non';
  @override
  String get meldingKnop =>
      'Prévenez-moi les jours ensoleillés';
  @override
  String get zonderMelding =>
      'Voir mon plan';
  @override
  String get verder => 'Suivant';
  @override
  String get terug => 'Retour';
  @override
  String get klaar => 'Terminé';

  @override
  String get instellingen => 'Paramètres';
  @override
  String get meldingen => 'Notifications';
  @override
  String get ochtendmelding => 'Notification du matin';
  @override
  String get tijdOchtendmelding => 'Heure de la notification du matin';
  @override
  String get tijdAvondmelding => 'Heure de la notification du soir';
  @override
  String get tijdAvondmeldingUitleg => 'Choisissez une heure à partir de 16\u00A0h. Elle disparaît à minuit\u00A0; le plan reste dans l’app.';
  @override
  String get avondmelding => 'Notification du soir : plan de demain';
  @override
  String get privacyBronnen => 'Confidentialité et sources';
  @override
  String get privacyTekst =>
      'Vous n’avez pas besoin de compte, et l’app ne nous envoie rien que nous puissions lire. Seul un message que vous nous envoyez vous-même nous parvient.\n\nPour la météo, votre téléphone demande lui-même une prévision (données de services météo comme le service allemand DWD). La prévision vaut pour votre propre emplacement, et l’app la combine avec vos propres panneaux, votre toit et vos appareils. Dans tous les pays, l’app la demande d’abord à nos propres fichiers météo chez Bunny.net (une entreprise européenne). Pour garder votre position privée, votre téléphone y télécharge la météo d’une grande région. Il y choisit lui-même la prévision pour votre propre emplacement, un carré d’environ 10\u00A0km. Ainsi, personne ne sait où vous habitez, et la prévision reste locale. Si nos fichiers météo ne répondent pas, un téléphone Android la demande à Bright Sky. L’app envoie alors votre position, arrondie à une zone d’environ 10\u00A0km. Comme pour toute requête Internet, le service météo interrogé voit votre adresse IP.\n\nSur un iPhone ou un iPad, l’app demande la météo uniquement à nos propres fichiers météo chez Bunny.net, dans tous les pays.\n\nSans liaison, tous vos réglages restent sur votre téléphone. Si vous reliez votre foyer, vos propres cycles passent chiffrés par notre petit script chez Bunny.net\u00A0; nous ne pouvons pas les lire. Si vous reliez votre foyer, les réglages de votre maison partent aussi chiffrés (comme votre ville, votre toit, vos appareils et votre contrat), pour qu’un membre du foyer puisse les reprendre d’un seul bouton. Nous ne pouvons pas les lire. S’y ajoute l’appareil pour lequel vous avez touché «\u00A0Déjà fait\u00A0» aujourd’hui. Cela ne compte jamais comme une économie.\n\nAvec un contrat dynamique, votre téléphone récupère aussi chez Bunny.net le fichier des prix de votre zone de prix. En Australie (sauf l’Australie-Occidentale et le Territoire du Nord), c’est le fichier de votre région du NEM. Au Danemark, si vous choisissez votre gestionnaire de réseau, il récupère aussi son fichier de tarifs. Votre ville n’est pas envoyée. À chaque requête, aussi sur Android, le service voit votre adresse IP, comme pour tout site web.';
  @override
  String get privacyTekstKoppelen =>
      "Si vous connectez un compteur, un onduleur ou une batterie, votre téléphone ne le lit que tant que l’app est ouverte : le plus souvent directement sur votre propre wifi, pour quelques marques via le service du fabricant, avec une clé que vous y créez vous-même. Cette clé ne va qu’à ce fabricant, pas chez nous. Si vous reliez aussi votre foyer, l’adresse de l’appareil (sans clé) et ses mesures sont aussi transmises, chiffrées.";
  @override
  String get privacyVerklaring => 'Politique de confidentialité complète';
  @override
  String get ossLicenties => 'Licences open source';
  @override
  String get weerdataLicentie => 'Licence des données météo (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Les notifications sont désactivées pour SunMoment. Activez-les dans les paramètres de l’app.';

  @override
  String klaarRond(String tijd) => 'fini vers $tijd, à votre retour';

  @override
  String get gedaan => 'Lancé';
  @override
  String get widgetMeerApparaten => 'Autres appareils';
  @override
  String veld(String label, String value) => '$label\u00A0: $value';
  @override
  String wp(int watts) => '$watts\u00A0Wc';
  @override
  String mijlpaal(int n) =>
      'Étape franchie\u00A0: votre ${_ordinal(n)} cycle avec votre propre électricité solaire.';
  @override
  String zonweek(int n) => n == 0 ? 'Pas encore de cycle au soleil cette semaine' : '$n× au soleil cette semaine';
  @override
  String get huisVol =>
      'Ce foyer est complet\u00A0: il accepte 8 téléphones. Les anciens téléphones qui n’ont pas été dissociés comptent encore pendant 90 jours. Vous ne voulez pas attendre\u00A0? Touchez «\u00A0$huisNieuweCode\u00A0» et envoyez le nouveau code aux autres.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Vous ne pouvez pas payer maintenant\u00A0? Utilisez SunMoment gratuitement.";
  @override
  String get gratisVragenTitel =>
      "Utiliser SunMoment gratuitement";
  @override
  String get gratisVragenUitleg =>
      "Tout le monde mérite d’utiliser intelligemment son propre soleil ou les heures creuses, même quand l’argent manque un peu. Chaque kWh solaire que vous utilisez vous-même est un kWh que vous ne prenez pas sur le réseau. C’est pourquoi vous pouvez aussi utiliser SunMoment gratuitement. Vous avez accès à tout sur ce téléphone, sans avoir à vous justifier.";
  @override
  String get gratisVragenUitleg2 =>
      "Si votre situation s’améliore, vous pourrez toujours acheter l’app ou laisser un pourboire ($instellingen → $volledigTitel). Vous aiderez ainsi d’autres personnes qui ne peuvent pas payer.";
  @override
  String get gratisVragenJa =>
      "Utiliser gratuitement";
  @override
  String get gratisGekozen =>
      "Vous utilisez SunMoment gratuitement. Merci d’être des nôtres.";
  @override
  String get gratisGekozenKort =>
      "Vous utilisez SunMoment gratuitement.";
  @override
  String get tochKopen =>
      "Acheter quand même";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Pouvez-vous acheter SunMoment maintenant\u00A0?";
  @override
  String get gratisVraagTekst =>
      "Vous utilisez SunMoment gratuitement depuis un moment. Pouvez-vous le payer maintenant\u00A0? Un achat aide l’app à avancer, et aide d’autres personnes qui ne peuvent pas payer. Continuer gratuitement, c’est très bien aussi\u00A0: rien ne change.";
  @override
  String get gratisDoorgaan =>
      "Continuer gratuitement";
  @override
  String get nietMeerVragen =>
      "Ne plus demander";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Météo\u00A0: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Météo\u00A0: KNMI et service météo allemand (DWD)";
  @override
  String get knmiBron => "Source\u00A0: KNMI, CC BY 4.0, modifié";
  @override
  String bronBewerkt(String bron) =>
      "Source\u00A0: $bron, modifié";
  @override
  String weerKortVan(String namen) => 'Météo\u00A0: $namen';
  @override
  String get dmiBron => "Source\u00A0: DMI, CC BY 4.0, modifié";
  @override
  String get ecmwfBron =>
      'Ce service s’appuie sur des données et produits de l’European Centre for Medium-Range Weather Forecasts (ECMWF). Source\u00A0: www.ecmwf.int, licence CC BY 4.0, modifiées par SunMoment. L’ECMWF décline toute responsabilité pour les erreurs ou lacunes des données, leur disponibilité ou tout dommage lié à leur utilisation.';
  @override
  String get noaaBron => "Source\u00A0: NOAA (HRRR), modifié";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Choisissez votre marque";
  @override
  String get koppelMerkNietInProef =>
      "Cette marque ne fait pas partie de cet essai. L’app ne la lit pas. Déconnectez-la ici.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment a désactivé cette marque à distance, pour le moment. L’app ne lit pas cet appareil pour l’instant. Dès que la marque est réactivée, tout reprend de lui-même\u00A0; vous n’avez rien à faire.";
  @override
  String get koppelNieuwereVersie =>
      "Ces connexions viennent d’une version plus récente de l’app. Mettez l’app à jour pour les modifier.";
  @override
  String get koppelModbusWaarschuwing =>
      "Lisez ceci avant d’activer Modbus. Modbus n’a pas de mot de passe. S’il est activé, n’importe quel appareil de votre réseau domestique, y compris celui d’un invité ou un appareil infecté, peut lire votre onduleur et, sur beaucoup de modèles, aussi modifier ses réglages. Choisissez «\u00A0lecture seule\u00A0» si votre appareil le propose. N’ouvrez dans votre box aucun port vers cet appareil. Si une borne de recharge ou un gestionnaire d’énergie utilise déjà Modbus, demandez d’abord à votre installateur. Désactivez Modbus quand vous n’utilisez plus la connexion\u00A0: déconnecter dans SunMoment ne le fait pas. Un doute\u00A0? Laissez-le désactivé\u00A0; l’app fonctionne aussi sans connexion.";
  @override
  String get koppelModbusZelfAan =>
      "Je l’active moi-même";
  @override
  String get koppelModbusUit =>
      "Désactivez Modbus sur votre appareil quand vous ne l’utilisez plus.";
  @override
  String get koppelTesterMededeling =>
      "Vous testez une version d’essai. Cette marque n’a pas encore été testée sur un vrai appareil. L’app ne fait que lire des mesures et n’envoie aucun réglage. Si vous devez activer quelque chose sur votre appareil, lisez d’abord l’avertissement à cette étape et désactivez-le après le test si vous ne voulez pas le garder. Ne désactivez jamais un mot de passe pour ce test. Si quelque chose ne va pas ou en cas de doute\u00A0: arrêtez et écrivez-nous. La participation est gratuite et volontaire\u00A0; vous pouvez arrêter à tout moment.";
  @override
  String get koppelVerslagUitleg =>
      "Avec «\u00A0Envoyer le rapport de test\u00A0», vous envoyez à Gala Apps\u00A0: marque, modèle, firmware, port et mesures arrondies. Pas d’adresse IP ni de numéro de série. Nous voyons aussi le nom et l’adresse e-mail ou le numéro avec lesquels vous l’envoyez. Nous l’utilisons pour améliorer la connexion et pour noter qu’une marque fonctionne sur un vrai appareil. Nous effaçons votre message au plus tard 12\u00A0mois après sa réception\u00A0; nous gardons le rapport sans votre nom ni votre adresse. L’envoi est volontaire\u00A0; en l’envoyant, vous donnez votre consentement. Pour retirer votre consentement ou faire effacer vos données\u00A0: écrivez-nous.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Comment votre marque l’appelle-t-elle\u00A0?";
  @override
  String get timerMerkIntro =>
      "D’après les notices que nous avons lues. Touchez votre marque.";
  @override
  String timerMerkNaam(String naam) =>
      "Dans la notice, cela s’appelle «\u00A0$naam\u00A0».";
  @override
  String timerMerkKies(String keuze) =>
      "Choisissez dans l’app\u00A0: «\u00A0$keuze\u00A0».";
  @override
  String get timerMerkStapHalf =>
      "Cette machine avance par pas d’une demi-heure.";
  @override
  String get timerMerkStapUur =>
      "Cette machine avance par pas d’une heure.";
  @override
  String timerMerkMax(String uren) =>
      "Vous pouvez régler jusqu’à $uren à l’avance.";
  @override
  String timerMerkMin(String uren) =>
      "La durée la plus courte est de $uren.";
  @override
  String get timerMerkBron =>
      "Ceci vient de la notice ou de la page d’aide de la marque. Un autre modèle peut fonctionner autrement. Dans ce cas, regardez la notice de votre machine.";
  @override
  String get timerHulpMerkNiet =>
      "Votre marque n’est pas dans la liste\u00A0? Chaque marque a son nom. Regardez la notice de votre machine.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Seulement si quelqu’un est à la maison";
  @override
  String get thuisAlleenUit =>
      "Il peut tourner en départ différé quand vous n’êtes pas là.";
  @override
  String get thuisAlleenAan =>
      "Il n’est alors planifié que si quelqu’un est à la maison. Un jour où vous n’êtes pas là, il attend votre retour.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name\u00A0: allumez juste avant de partir. Soleil\u00A0: ${approxPercent(pct)} (à votre retour ${approxPercent(later)}). Seulement si c’est sans danger pour cet appareil.";
  @override
  String zodraThuis(String name) =>
      "$name\u00A0: allumez dès votre retour. Chaque heure plus tard, il y a moins de soleil.";
  @override
  String get avondMaaktNietUit =>
      "À votre retour, le soleil a presque disparu. L’heure à laquelle vous allumez un appareil ne change alors rien.";
  @override
  String get eerderWegHint =>
      "Vous partez plus tôt\u00A0? Faites alors venir la notification plus tôt.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names\u00A0: aujourd’hui, personne n’est à la maison en journée."
      : "$names\u00A0: demain, personne n’est à la maison en journée.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Demain, quelqu’un est à la maison et du soleil est prévu."
      : "${const ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'][weekday - 1]}, quelqu’un est à la maison et du soleil est prévu.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "«\u00A0$tegel\u00A0» indique que quelqu’un est à la maison en journée le ${weekdagLang(weekday)}.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Êtes-vous à la maison le week-end\u00A0? Indiquez-le dans «\u00A0$tegel\u00A0». Nous planifierons alors aussi le sèche-linge ces jours-là."
      : "Êtes-vous à la maison le week-end\u00A0? Indiquez-le dans «\u00A0$tegel\u00A0». Nous planifierons alors aussi ces jours-là ce qui attend que quelqu’un soit à la maison.";
  @override
  String get weekendInstellen => "Régler le week-end";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Votre batterie à brancher est pleine vers $tijd. Ce que vous allumez ensuite tourne avec le surplus solaire qui serait sinon injecté dans le réseau.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Choisi par l’app : votre batterie à brancher ${kw == null ? '' : 'se charge et se décharge jusqu’à $kw kW et '}alimente votre maison quand elle en a besoin. Elle fournit toujours la même puissance ? Alors le moment qui suit sa recharge complète compte encore plus.";
  @override
  String get accuStekkerGrootteVraag =>
      "Quelle est la taille de votre batterie à brancher ?";
  @override
  String get accuStekkerZonderGrootte =>
      "Sans sa taille, l’app ne peut pas dire quand elle est pleine. La taille figure dans l’app ou le manuel de votre batterie.";
  @override
  String get accuStekkerHint =>
      "Indiquez la taille, et l’app dira quand elle est pleine.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculé sans votre batterie à brancher. C’est pourquoi aucun montant n’apparaît ici. Indiquez sa taille dans $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Avec votre batterie à brancher, compte comme économie : ce que votre maison prend en moins sur le réseau par rapport au même cycle à un moment ordinaire (un départ entre $van et $tot). L’app le calcule par demi-heure, batterie comprise.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Les jours ensoleillés, votre soleil et les heures creuses tombent le plus souvent au même moment\u00A0: vers midi. Ce plan vous aide donc aussi avec un contrat dynamique.";
  @override
  String voorproefGeld(String money) =>
      "Avec votre tarif, cela vaut ${approx(money)} par an.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Avec votre tarif, cela vaut ${approx(money)} par an à partir de $year.";
  @override
  String get voorproefZonderKosten =>
      "Vous payez des frais d’injection\u00A0? Saisissez-les, et l’app en tient compte.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      '4 jours sur 5, vos panneaux ont produit au plus ${percent(pct)} de plus ou de moins que prévu. C’est ce que montrent $dagen jours que vous avez saisis.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Rechargez-vous une voiture électrique à la maison, ou avez-vous un chauffe-eau\u00A0? Ils consomment beaucoup d’électricité. L’app vous indique alors aussi les heures les moins chères pour eux.'
      : boiler
      ? 'Rechargez-vous une voiture électrique à la maison, ou avez-vous un chauffe-eau\u00A0? Ils consomment beaucoup d’électricité. L’app les planifie alors aussi sur votre soleil.'
      : 'Rechargez-vous une voiture électrique à la maison\u00A0? L’app vous dit alors aussi quand la recharge coûte le moins cher.';
  @override
  String get grootTijdschakelaar =>
      'Vous réglez l’heure une seule fois. Cet horaire convient pour les semaines à venir.';
  @override
  String kanAltijdBij(String group) =>
      'Modifiable à tout moment dans $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Voiture\u00A0: recharge possible de $from à $to, à $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Chargement de votre journée…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Tirez l’écran vers le bas pour réessayer.";
  @override
  String get verouderdOnlineVervolg =>
      "Vous n’avez rien à faire\u00A0: la nouvelle prévision arrivera d’elle-même. D’ici là, le plan est moins sûr.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Impossible de lire vos réglages";
  @override
  String get instellingenOnleesbaarTekst =>
      "L’app ne peut pas lire vos réglages pour le moment. Réessayez. Ça ne marche toujours pas\u00A0? Configurez alors l’app de nouveau. Vous pouvez aussi nous envoyer un rapport.";
  @override
  String get opnieuwInstellen =>
      "Reconfigurer";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'La Corse n’est pas encore prise en charge. Les règles pour l’électricité que vous injectez y sont différentes de celles du continent.';
  @override
  String get tariefBandUitleg =>
      'L’app calcule vos économies avec votre prix des heures creuses ci-dessus, pas avec ce prix.';
  @override
  String get tariefBandLeeg =>
      'Indiquez ci-dessus votre prix des heures creuses et des heures pleines.';
  @override
  String get tariefUurUitleg =>
      'Ce que vous payez en moyenne par kWh, taxes et TVA comprises. Donc pas seulement ce qui s’ajoute au prix de marché.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Jusqu’en $jaar inclus, vous étiez encore en compensation. Ce que vous avez fait alors ne compte que pour les frais d’injection."
      : "Jusqu’en $jaar inclus, vous étiez encore en compensation. Ce que vous avez fait alors ne compte pas en argent.";
  @override
  String get koopPuntAuto => "Recharge de la voiture aux heures creuses";
  @override
  String get koopPuntKlein => "Quand votre électricité solaire suffit pour recharger et pour les petits appareils";
  @override
  String get proefNietGestartKort => "Essai gratuit pas encore commencé";
  @override
  String get proefWachtGoedkeuring =>
      "L’essai gratuit attend encore une validation. S’agit-il du compte d’un enfant\u00A0? Un parent doit alors d’abord accepter, sur son propre appareil. Cela ne vous coûte rien.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Le prix de marché est négatif ${isToday ? "aujourd\u2019hui" : "demain"} de $van à $tot. Un autre moment est pourtant moins cher, car les coûts de réseau sont plus élevés pendant ces heures.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Le prix de marché est négatif en ce moment, jusqu’à $tot. Un autre moment est pourtant moins cher, car les coûts de réseau sont plus élevés pendant ces heures.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "En Allemagne, le prix de marché est négatif ${isToday ? "aujourd’hui" : "demain"} $uren.";
  @override
  String get deMeestalNl => "Aux Pays-Bas, c’est alors le plus souvent aussi le cas.";
  @override
  String get deMeestalBe => "En Belgique, c’est alors le plus souvent aussi le cas.";
  @override
  String get deAdviesDynamisch =>
      "Avec votre contrat dynamique, mieux vaut alors ne pas injecter. Si besoin, coupez votre onduleur dans l’app de votre onduleur. Faites tourner les gros appareils pendant ces heures.";
  @override
  String get deAdviesVast =>
      "Avec un prix fixe ou la compensation, vous n’avez rien à faire. Utilisez simplement votre propre électricité solaire.";
  @override
  String deGoedkoopst(String uren) =>
      "D’après le prix allemand, les trois heures les moins chères sont $uren. Ce sont le plus souvent aussi les moins chères chez vous.";
  @override
  String get deBron =>
      "D’après le prix de marché allemand, pas votre propre prix. Source\u00A0: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Source\u00A0: prix de marché allemand, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "En Autriche, le prix de marché peut alors aussi devenir négatif.";
  @override
  String get deKanOokCh =>
      "En Suisse, le prix de marché peut alors aussi devenir négatif.";
  @override
  String get deKanOokCz =>
      "En Tchéquie, le prix de marché peut alors aussi devenir négatif.";
  @override
  String get de51Nieuw =>
      "Les installations récentes peuvent ne recevoir aucune rémunération pour l’électricité injectée pendant ces heures. Utilisez ou stockez alors votre propre électricité solaire.";
  @override
  String get de51Mogelijk =>
      "Votre installation a-t-elle été mise en service le 25 février 2025 ou après\u00A0? Vous pouvez alors ne recevoir aucune rémunération pour l’électricité injectée pendant ces heures. Utilisez ou stockez alors votre propre électricité solaire.";
  @override
  String get deNieuwVraag =>
      "Installation mise en service le 25 février 2025 ou après";
  @override
  String get deNieuwUitleg =>
      "Vous pouvez alors ne recevoir aucune rémunération pour l’électricité injectée aux heures où le prix de marché est négatif.";
  @override
  String de60Voorstel(String watt) =>
      "Suggestion\u00A0: 60\u00A0% de la puissance, $watt. Les installations récentes sans compteur communicant ne peuvent souvent pas injecter plus. Modifiez-le si c’est différent chez vous.";
  @override
  String get deVanaf2027Vraag =>
      "Installation mise en service le 1er janvier 2027 ou après";
  @override
  String get deVanaf2027Uitleg =>
      "Vous ne pouvez alors souvent injecter que 50\u00A0% de la puissance, au lieu de 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Suggestion\u00A0: 50\u00A0% de la puissance, $watt. Les installations mises en service à partir de 2027 ne peuvent souvent pas injecter plus tant qu’un compteur communicant avec boîtier de commande n’est pas installé. Modifiez-le si c’est différent chez vous.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Suggestion\u00A0: 50\u00A0% de la puissance, $watt. Les installations de 20\u00A0kWc ou plus mises en service à partir de 2027 ne peuvent souvent pas injecter plus, même avec un compteur communicant. Modifiez-le si c’est différent chez vous.";
  @override
  String get netUrenTitel =>
      "Heures réseau bon marché (§ 14a, module 3)";
  @override
  String get netUrenUitleg =>
      "Avez-vous chez votre gestionnaire de réseau un tarif de réseau variable dans le temps pour votre pompe à chaleur, votre borne de recharge ou votre batterie\u00A0? Choisissez votre gestionnaire. S’il n’est pas dans la liste, saisissez les heures creuses de sa grille tarifaire.";
  @override
  String get netUrenOpRekening =>
      'Sur votre facture d’électricité, cherchez «\u00A0Netzbetreiber\u00A0». Ce n’est pas toujours votre fournisseur.';
  @override
  String get netUrenZoek =>
      'Rechercher par nom ou par lieu';
  @override
  String get netUrenOmgeving =>
      'Près de chez vous';
  @override
  String get netUrenAlle =>
      'Tous les gestionnaires de réseau';
  @override
  String netUrenVanafDag(String datum) =>
      "À partir du $datum, votre tarif de réseau dépend de l’heure. L’app planifie alors aux heures moins chères.";
  @override
  String get netUrenZelf =>
      'L’app ne connaît pas les heures de cette entreprise. Saisissez-les vous-même à partir de la grille tarifaire.';
  @override
  String get netUrenToevoegen =>
      "Ajouter des heures";
  @override
  String get netUrenGeen =>
      "Non renseigné";
  @override
  String get deAdviesEigenApp =>
      "Regardez votre propre app de prix\u00A0; si le prix y est négatif, mieux vaut ne pas injecter.";
  @override
  String get gbMeterOpGmt => 'Mon compteur reste à l’heure GMT toute l’année';
  @override
  String get gbWintertijdUren =>
      "Certains compteurs restent à l’heure d’hiver (GMT) toute l’année. Vos heures creuses commencent alors une heure plus tard à l’horloge en été. Vérifiez sur votre facture ou demandez à votre fournisseur.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Votre batterie se charge moins vite que votre soleil ne produit. Dès $tijd environ, une partie de votre soleil part déjà sur le réseau\u00A0: un bon moment pour vos appareils.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Eau chaude\u00A0: trop peu de soleil ces semaines-ci. Laissez votre pompe à chaleur suivre son propre programme.";
  @override
  String get warmtepompBoilerVoet =>
      "Votre pompe à chaleur a un programme qui rend parfois l’eau plus chaude (contre les légionelles, des bactéries)\u00A0? Laissez-le activé.";
  @override
  String get boilerBalkonDal =>
      "Eau chaude : votre panneau de balcon est trop petit pour le chauffe-eau. Laissez-la chauffer pendant vos heures creuses.";
  @override
  String get boilerBalkonEenPrijs =>
      "Eau chaude : votre panneau de balcon est trop petit pour le chauffe-eau. L’heure ne change rien à votre facture.";
  @override
  String get boilerBalkonNacht =>
      "Eau chaude : votre panneau de balcon est trop petit pour le chauffe-eau. Laissez-la chauffer la nuit.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "C’est une estimation\u00A0: l’app ne sait pas à quel point votre batterie est pleine. Regardez son niveau et indiquez-le dans l’app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'En plus aujourd’hui\u00A0: ${approxKwh(kwh)} pour les gros appareils.'
      : 'En plus demain\u00A0: ${approxKwh(kwh)} pour les gros appareils.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Si cela ne peut pas attendre\u00A0: surveillez la batterie.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Demain, peu importe l’heure';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Votre batterie ne recevra presque pas de soleil demain.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Votre contrat indique-t-il «\u00A0dynamique\u00A0», ou l’app de votre fournisseur affiche-t-elle un prix par heure ou par quart d’heure\u00A0? Choisissez alors «\u00A0$contractUur\u00A0».";
  @override
  String get contractUurWel =>
      "L’app récupère chaque jour les prix horaires de votre zone et vous dit quand vos appareils tournent au moins cher.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "L’horloge de votre téléphone n’est pas à l’heure. Réglez l’heure en automatique dans les réglages du téléphone, et les heures de l’app seront justes.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Ces derniers jours, votre notification du soir n’est pas arrivée ${_plural(n, one: 'à une reprise', other: 'à $n reprises')}. Souvent, le téléphone arrête l’app pour économiser la batterie.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Fonctionne quand les notifications sont activées ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (horloge de l’appareil pas encore changée\u00A0? Alors $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explication\u00A0: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Ce nombre concerne votre ancien lieu et ne compte pas ici. Quand vous saurez ce que vos panneaux ont produit ici en un an, indiquez-le.";
  @override
  String get wegVervangVraag =>
      "Vous avez déjà prévu ce voyage. Voulez-vous le remplacer par le nouveau ?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Votre plan n’a pas pu être établi pour l’instant. Votre connexion Internet n’y est pour rien. Réessayez.";
  @override
  String get autoNietMorgen =>
      "Voiture\u00A0: pas assez de soleil demain pour recharger. Rechargez quand cela vous arrange.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Votre batterie\u00A0: demain soir ${approxKwh(kwh)}${ochtend ? ', assez jusqu’au matin' : tot == null ? '' : ', assez jusqu’à ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name\u00A0: demain soir sur votre batterie, à partir de $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Demain, votre tarif réduit s’applique toute la journée. L’heure ne compte pas.';
  @override
  String get frSeizoenUren =>
      'En France, vos heures creuses peuvent changer entre l’été et l’hiver. Vérifiez-les sur votre facture au changement de saison (1er avril et 1er novembre).';
  @override
  String get landVraagPerioden =>
      'Votre facture indique-t-elle un prix par kWh différent pour P1, P2 et P3 ?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'aujourd’hui $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tarif bihoraire";
  @override
  String get tariefTijdvakken => "Tarif selon l’heure";
  @override
  String get tariefNachtLaag => "Tarif de nuit très bas";
  @override
  String get tariefMiddag => "Heures creuses à midi";
  @override
  String get tariefNetUren => "Tarif réseau selon l’heure";
  @override
  String get salderenNaam => "compensation";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Utiliser un code';
  @override
  String get huisTeGroot =>
      'Il y a trop à partager. Les autres personnes du foyer ne voient pas les nouveaux cycles de ce téléphone pour l’instant. Réessayez plus tard.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "À $tijd, vous avez indiqué le niveau\u00A0: environ $kwh\u00A0kWh. À partir de là, l’app calcule avec ce chiffre.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "À $tijd, votre batterie connectée indiquait environ $kwh\u00A0kWh. À partir de là, l’app calcule avec ce chiffre.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Le meilleur moment pour vos appareils\u00A0: sur votre propre soleil ou aux heures creuses."
          : zon
              ? "Le meilleur moment pour vos appareils\u00A0: sur votre propre soleil."
              : "Le meilleur moment pour vos appareils\u00A0: aux heures creuses.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag, une lessive peut recevoir ${approxKwh(kwhDag)} de soleil, ${isToday ? 'aujourd’hui' : 'demain'} ${approxKwh(kwhNu)}. ${isToday ? 'Aujourd’hui' : 'Demain'}, il n’y a pas de bon moment ensoleillé pour vos appareils\u00A0; ce jour-là, probablement si.";
  @override
  String get regelNaVensterZon =>
      "Il ne tient plus dans la partie la plus ensoleillée de la journée. Ensuite, le soleil couvre encore une grande partie du cycle\u00A0; combien, c’est indiqué plus haut.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Quand lancer\u00A0?";
  @override
  String get inAgendaBestand =>
      "Partager en fichier d’agenda";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Cette comparaison est un peu favorable à votre propre contrat\u00A0: l’app a placé ces cycles justement dans ses heures creuses.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Les heures sont celles de la maison.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Les conditions ou la politique de confidentialité ont changé. Elles se trouvent dans $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Partager ou imprimer vos heures creuses";
  @override
  String get koelkastTitel =>
      "Heures creuses des 7 prochains jours";
  @override
  String get koelkastVoet =>
      "Les heures fixes de votre contrat d’électricité. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Les prix horaires d’aujourd’hui manquent. Vérifiez votre connexion internet et réessayez.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Choisissez d’abord votre pays.";
  @override
  String get adStekkerTelt =>
      "Les panneaux à brancher comptent aussi.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Pour la météo de chez vous. Pas d’adresse, pas de GPS\u00A0: une ville proche suffit.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Vous lancez un appareil\u00A0? Touchez «\u00A0$timer\u00A0» ou «\u00A0$aan\u00A0». Il comptera alors ici.';
  @override
  String get dagenWeerLanger =>
      'Les jours rallongent déjà.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Ce nombre concerne vos anciens panneaux et ne compte plus. Quand vous saurez ce que vos panneaux actuels produisent en un an, indiquez-le.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Les cycles précédents comptent aussi avec vos prix actuels. Si vos prix changent, ce montant change aussi.";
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
      'Lancez vos appareils plutôt ${isTomorrow ? 'demain' : weekdagLang(weekday)}\u00A0: '
      'plus de soleil ce jour-là, vers $venster '
      '(${onzeker ? 'encore incertain' : 'estimation'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Il ne fera probablement pas nettement plus beau '
      '${isToday ? 'dans les prochains jours' : 'les jours suivants'}. Si cela '
      'ne peut pas attendre, ${isToday ? 'aujourd’hui' : 'demain'} vers '
      '$venster est votre meilleure chance (en partie avec votre propre '
      'électricité solaire).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Attendez ${weekdagLang(weekday)}${onzeker ? ' (encore incertain)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Meilleur jour pour vos appareils\u00A0: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'L’enregistrement n’a pas fonctionné. Votre téléphone est-il plein\u00A0? Libérez un peu d’espace et réessayez.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'de $van à $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Merci. La prévision reste telle quelle.";
  @override
  String get terugbetaaldBewaard => "Vos réglages et votre journal sont conservés.";
  @override
  String allesWissenBewaar(String knop) =>
      "C’est irréversible. Vous voulez garder vos données\u00A0? Touchez d’abord «\u00A0$knop\u00A0».";
  @override
  String allesWissenHuizen(String namen) =>
      "Vos autres logements sont aussi supprimés\u00A0: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Ce téléphone quitte aussi votre foyer. Les autres gardent leurs propres données.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vous voulez continuer à recevoir des notifications\u202f? Touchez ici ou ouvrez l’app. Sinon, les notifications s’arrêtent d’elles-mêmes.";
  @override
  String get laatsteVoorStilLente =>
      "Ensuite, vous en recevrez au plus une, quand le soleil sera de retour au printemps.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Vos batteries sont pleines à ${percent(a)} et ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Cycles en cours";
  @override
  String get kanaalLopendUitleg =>
      "L’heure de fin d’un appareil, pendant qu’il tourne";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam\u00A0: fini vers $tijd";
  @override
  String get snelWanneerKort =>
      "Quand\u00A0?";
  @override
  String get snelWanneerLang =>
      "Lave-linge\u00A0: quand\u00A0?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Paramètres → Batterie → Lancement d’applications → SunMoment → désactivez «\u00A0Gérer automatiquement\u00A0» et activez tous les interrupteurs.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Paramètres → Applis → SunMoment → Utilisation de la batterie par l’appli → choisissez «\u00A0Non restreinte\u00A0».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Paramètres → Batterie → Paramètres d’économie d’énergie → Gestion de la batterie des applis → SunMoment → activez «\u00A0Autoriser l’activité en arrière-plan\u00A0».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Appuyez longuement sur l’icône de SunMoment → Infos sur l’appli → Batterie → Optimisation de la batterie → choisissez «\u00A0Non optimisée\u00A0».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Ce que vous pouvez faire";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Comparez votre prix avec une offre à heures creuses, avec vos propres chiffres.";
  @override
  String get eenPrijsTipsUitleg =>
      "Pour consommer moins d’électricité, avec la source.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Un simple essai\u00A0: vos réglages restent tels quels.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "L’app ne peut pas lire ce fichier. Choisissez un fichier créé par SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Dimanche\u00A0: meilleur jour de lessive de la semaine";
  @override
  String get weekKeuzeUitleg =>
      "Une notification le dimanche soir, seulement si un jour est nettement plus ensoleillé.";
  @override
  String get kanaalOverzicht =>
      "Récapitulatifs";
  @override
  String get kanaalOverzichtUitleg =>
      "Le dimanche soir, le meilleur jour de lessive de la semaine, et le 1er, votre mois au soleil";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Hier\u00A0: prévu $verwacht, réel $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Hier, l’app prévoyait $verwacht. Elle ne sait pas ce que vos panneaux ont vraiment produit.";
  @override
  String get recordSindsBegin =>
      "Sans doute la journée la plus ensoleillée depuis que vous utilisez l’app.";
  @override
  String recordSinds(String datum) =>
      "Sans doute la journée la plus ensoleillée depuis le ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notification quand le prix est bas";
  @override
  String get prijsMeldingUitleg =>
      "Au plus une par jour, seulement en journée.";
  @override
  String get prijsMeldingNegatief =>
      "Prix de marché sous 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Votre prix sous $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Indiquez votre propre prix par kWh pour choisir aussi votre propre seuil.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Prix de marché sous 0\u00A0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Ce que vous payez alors dépend de votre contrat.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Prix bas\u00A0: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Votre prix est alors sous $grens par kWh, avec vos propres taxes et marge.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Votre téléphone n’a pas pu enregistrer la clé de votre compteur pour l’instant. Réessayez dans un moment.";
  @override
  String get nietBewaard =>
      "Votre téléphone n’a pas pu l’enregistrer pour l’instant. Réessayez dans un moment.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Votre batterie ne reçoit presque pas de soleil aujourd’hui.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "C’est bon\u00A0: vos panneaux produisent $kw\u00A0kW en ce moment.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Vérification\u00A0: les règles de l’app sont-elles toujours justes\u00A0? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Vérification\u00A0: quelles marques de connexion sont désactivées pour le moment\u00A0? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Règles là où vous habitez";
  @override
  String get regelsUitleg =>
      "Voici les règles qui s’appliquent à votre lieu. Pour chacune, vous voyez la source et la date de notre vérification.";
  @override
  String get regelsGeen =>
      "L’app n’a pas de règles propres à votre lieu. Elle calcule avec ce que vous indiquez.";
  @override
  String get regelsVerouderd =>
      "Quelques règles pour votre lieu n’ont pas été vérifiées depuis longtemps. Elles reviendront après une mise à jour de l’app.";
  @override
  String get regelBesparing =>
      "Ce qu’un kWh de votre propre soleil fait économiser";
  @override
  String get regelRegeling =>
      "Règles pour l’électricité injectée";
  @override
  String get regelOudeRegeling =>
      "Anciennes règles pour l’électricité injectée";
  @override
  String get regelPiek =>
      "Tarif réseau selon votre pic de consommation";
  @override
  String get regelSpitsuren =>
      "Heures de pointe du réseau";
  @override
  String get regelStekker =>
      "Panneaux solaires à brancher";
  @override
  String get regelFeestdagen =>
      "Jours fériés en heures creuses";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "La liste de cette année n’est pas encore publiée. D’ici là, l’app compte un jour férié comme un jour ouvrable normal.";
  @override
  String regelTarief(String naam) =>
      "Tarif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Vérifié le $datum";
  @override
  String get regelStatusGeldt =>
      'S’applique maintenant';
  @override
  String get regelStatusBesloten =>
      'Décidé, pas encore en vigueur';
  @override
  String regelVanaf(String datum) =>
      "S’applique à partir du $datum";
  @override
  String get regelKloptNiet =>
      "C’est inexact\u00A0?";
  @override
  String regelFeedback(String id) =>
      "La règle $id est inexacte.\nQu’est-ce qui est différent\u00A0?\nVous connaissez la source officielle\u00A0? Mettez le lien ici\u00A0:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Mesuré par votre compteur, aux heures proposées\u00A0: $kwh de votre propre soleil.";
  @override
  String get gemetenAlleenOpen =>
      "Mesuré seulement quand Aujourd’hui était ouvert. L’estimation ci-dessus compte toutes les heures.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Une semaine avec peu de soleil. Dès qu’une journée ensoleillée arrivera, vous la verrez ici.";
  @override
  String stekkerMinderDan(int watts) =>
      "Ici, votre kit doit fournir moins de $watts watts au total.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Votre téléphone n’a pas pu lire la clé de votre compteur pour l’instant. Réessayez dans un moment\u00A0: la connexion reste en place.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Ici, les panneaux ne peuvent pas être branchés sur une prise. Seul un électricien agréé peut les raccorder de façon fixe.";
  @override
  String get stekkerRegelsOnbekend =>
      "Nous ne connaissons pas les règles pour les kits solaires de balcon dans votre pays. La puissance autorisée et le droit de le brancher vous-même sur une prise varient selon le pays. Vérifiez les règles locales avant de le brancher.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Votre Shelly a un mot de passe\u00A0? Alors l’app ne peut pas le lire pour l’instant. Laissez le mot de passe activé.";
  @override
  String get koppelStapHuawei =>
      "Demandez à votre installateur d’activer Modbus TCP dans votre dongle ou onduleur Huawei. L’app ne fait que lire.";
  @override
  String get koppelStapSungrow =>
      "Demandez à votre installateur d’activer Modbus TCP dans votre Sungrow WiNet-S, ou utilisez le port LAN de l’onduleur. Saisissez ici l’adresse IP.";
  @override
  String get koppelStapOpenDtu =>
      "Laissez la lecture sans mot de passe activée dans les réglages de sécurité d’OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Activez le mode local dans l’app AP EasyPower. L’app lit via le port 8050.";
  @override
  String get koppelStapMarstek =>
      "Activez l’Open API dans l’app Marstek. Si ça ne marche pas, demandez au support Marstek. Saisissez ici l’adresse IP de votre batterie.";
  @override
  String get koppelStapHomey =>
      "Activez l’API locale dans les réglages de votre Energy Dongle dans l’app Homey. L’adresse IP y figure aussi. L’app ne lit qu’un compteur sans chiffrement, comme aux Pays-Bas et en Belgique.";
  @override
  String get koppelStapSparky =>
      "L’API locale est active à partir du firmware 95 (Flint : 105). Vous pouvez le vérifier dans l’app Chargee : Profile → My House → Local API. L’app ne lit qu’un compteur sans chiffrement, comme aux Pays-Bas et en Belgique.";
  @override
  String get koppelStapSmartGateways =>
      "Connectez la passerelle à votre wifi comme l’indique le mode d’emploi de Smart Gateways. Saisissez ici l’adresse IP de la passerelle ; vous la trouvez dans votre box. L’app lit le port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Saisissez ici l’adresse IP de votre EcoTracker\u00A0; vous la trouvez dans votre box. Pas de connexion\u00A0? Vérifiez dans l’app everHome que Lokaler HTTP-Server est activé.";
  @override
  String get aqKoppelStapAdres =>
      "Saisissez ici l’adresse IP de cet appareil\u00A0; vous la trouvez dans votre box. L’app lit seulement.";
  @override
  String get aqKoppelStapGoEController =>
      "Dans l’app go-e, activez l’API HTTP locale v2 de votre Controller. Saisissez ici l’adresse IP du Controller. L’app lit seulement le réseau et les panneaux.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Saisissez l’adresse IP de votre SmartEVSE. L’app lit le compteur que le menu appelle EV METER\u00A0; s’il est sur Disabled, il n’y a pas de puissance à lire.";
  @override
  String aqKoppelMenu(String pad) =>
      "Dans le menu du fabricant\u00A0: $pad. Dans une autre langue, le nom peut être différent.";
  @override
  String get koppelStapEvcc =>
      "Saisissez ici l’adresse IP de l’appareil sur lequel tourne evcc\u00A0; vous la trouverez dans votre box. L’app lit dans evcc votre batterie domestique, vos panneaux et ce que votre borne recharge en ce moment, port 7070. Elle ne pilote rien. Si evcc a un compteur réseau, l’app lit aussi ce qu’il mesure.";
  @override
  String get koppelStapIammeter =>
      "Connectez votre IAMMETER à votre wifi. Saisissez ici son adresse IP\u00A0; vous la trouverez dans votre box. L’app lit seulement la puissance, sans le cloud d’IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "Dans IoTaWatt, nommez la série de votre raccordement Grid et celle de vos panneaux Solar. Activez «\u00A0Allow negative values\u00A0» pour Grid, afin que l’app voie quand vous injectez sur le réseau. Votre IoTaWatt a un mot de passe\u00A0? Alors l’app ne peut pas encore le lire. Gardez le mot de passe.";
  @override
  String get koppelStapEchonet =>
      "Saisissez ici l’adresse IP de votre contrôleur HEMS, de votre batterie domestique ou de votre onduleur\u00A0; vous la trouverez dans votre box. L’app demande via ECHONET Lite ce que font en ce moment vos panneaux, votre batterie domestique et votre compteur. Elle ne pilote rien.";
  @override
  String get koppelStapAmsReader =>
      "Donnez à votre AMS reader une adresse fixe dans votre box et saisissez ici cette adresse IP. L’app lit la puissance directement sur le lecteur, sans cloud. Un mot de passe sur le lecteur peut rester actif.";
  @override
  String get koppelShellyKanalen =>
      "Additionner tous les canaux";
  @override
  String get koppelShellyKanalenHulp =>
      "Votre Shelly a plusieurs canaux. Mesurent-ils ensemble toute la maison\u00A0? Activez cette option. Un canal mesure-t-il seulement les panneaux ou un seul appareil\u00A0? Laissez-la désactivée.";
  @override
  String get koppelTekenOm =>
      "Inverser plus et moins";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "L’achat est lié à votre compte Apple. Un membre du foyer qui a son propre compte doit acheter l’app de son côté.";
  @override
  String get koopAccountGoogle =>
      "L’achat est lié à votre compte Google. Un membre du foyer qui a son propre compte doit acheter l’app de son côté.";
  @override
  String get geldTerugIos =>
      "Cela ne vous convient pas\u00A0? Vous pouvez demander un remboursement à Apple\u00A0: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Essai pas encore commencé · ouvrir SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Connecter votre compteur ou onduleur (essai)';
  @override
  String get koppelProefUitleg =>
      'Nouveau\u00A0: l’app ne fait que lire, sur votre propre wifi. Un rapport de test nous aide.';
  @override
  String get koppelStuurVerslag =>
      'Envoyer le rapport de test';
  @override
  String get koppelVerslagVraag =>
      'La connexion fonctionne. Vous voulez nous aider\u00A0? Envoyez le court rapport de test. Il ne contient ni adresse ni numéro de série.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimé)';
  @override
  String get heleDagUren => 'toute la journée';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Votre électricité est moins chère à heures fixes. Sans l’app, un appareil tourne souvent pendant ces heures creuses. C’est pourquoi aucun montant n’apparaît ici. Saisissez dans $instellingen → $stroomEnPrijs les prix par kWh de vos heures ; l’app calculera alors le montant.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panneaux sous la neige";
  @override
  String get sneeuwUitleg =>
      "Aujourd’hui, l’app ne compte pas sur le soleil. L’app laisse ce jour de côté quand elle apprend combien vos panneaux produisent.";
  @override
  String get sneeuwGezet =>
      "Panneaux sous la neige : aujourd’hui, l’app ne compte pas sur le soleil.";
  @override
  String get buurDelen => "Parlez-en à un voisin qui a des panneaux";
  @override
  String get buurTekst =>
      "SunMoment vous dit quand faire tourner le lave-linge et le lave-vaisselle avec votre propre électricité solaire.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "$kw\u00A0kW en trop en ce moment.";
  @override
  String vorigeWeekOpZon(int n) =>
      "La semaine dernière\u00A0: ${_plural(n, one: 'une fois', other: '$n fois')} avec votre propre soleil.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Compteur";
  @override
  String get koppelGroepOmvormer =>
      "Onduleur";
  @override
  String get koppelGroepBatterij =>
      "Batterie";
  @override
  String get koppelBatterijViaOmvormer =>
      "Votre batterie est reliée à votre onduleur (par exemple BYD)\u00A0? Connectez alors l’onduleur. Il montre aussi la batterie.";
  @override
  String get koppelIpNakijken =>
      "Vérifiez aussi que l’adresse IP est juste. Vous la trouvez dans votre box ou dans l’app de l’appareil.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Ne répond pas, alors que votre autre appareil répond. Est-il allumé, ou votre box lui a-t-elle donné une autre adresse IP\u00A0?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Attention\u00A0: selon sa propre horloge, cette mesure date de $tijd. L’appareil reçoit-il encore des données, et son horloge est-elle à l’heure\u00A0?";
  @override
  String get koppelPoortDicht =>
      "L’appareil est là, mais il ne laisse pas entrer l’app. La connexion est sans doute encore désactivée.";
  @override
  String get koppelNacht =>
      "Il fait nuit. Certains onduleurs dorment alors et ne répondent pas. Réessayez dans la journée.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Pour un compteur P1 avec la nouvelle API (v2). Touchez Tester. Appuyez ensuite sur le bouton de votre compteur P1 quand l’app le demande.";
  @override
  String get koppelDrukKnop =>
      "Appuyez maintenant brièvement sur le bouton de votre compteur P1. L’app attend.";
  @override
  String get koppelKnopTeLaat =>
      "Le bouton n’a pas été pressé. Touchez Tester encore une fois.";
  @override
  String get koppelCertFout =>
      "Cet appareil ne peut pas prouver qu’il est un vrai compteur HomeWizard. L’app ne lui parle pas.";
  @override
  String get koppelSleutelWeg =>
      "L’app ne peut plus lire votre compteur. Touchez Tester et appuyez de nouveau sur le bouton.";
  @override
  String get koppelStapKostal =>
      "Demandez à votre installateur d’activer Modbus/SunSpec (TCP) sur votre onduleur KOSTAL. Saisissez ici l’adresse IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "En savoir plus sur l’achat";
  @override
  String get liveMinderZon =>
      "Vos panneaux produisent moins que prévu en ce moment.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Votre onduleur signale un défaut. Regardez dans son application ou appelez votre installateur.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Que ferait une batterie domestique ?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Avec une batterie de $size\u00A0kWh : environ ${oneOrRange(low, high)}\u00A0kWh par jour de la batterie pour votre foyer, sur les $n prochains jours.";
  @override
  String get batterijCheckGeen =>
      "Les prochains jours, il reste trop peu de soleil pour charger une batterie.";
  @override
  String get batterijCheckUitleg =>
      "Une estimation à partir des prévisions météo et de la consommation que l’app prend en compte (90\u00a0% utilisable, 89\u00a0% de rendement). Ce n’est pas un conseil d’achat, et rien sur l’amortissement.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "À partir des kilomètres";
  @override
  String get autoKmVeld =>
      "Kilomètres entre deux recharges";
  @override
  String get autoVerbruikVeld =>
      "Consommation de votre voiture (kWh aux 100\u00A0km, affichée sur l’écran de la voiture)";
  @override
  String get autoTweeAutos =>
      "Deux voitures sur une seule borne ? Additionnez ce qu’elles chargent.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "À quoi ressemble une journée (exemple)";
  @override
  String get voorbeeldLabel =>
      "Exemple, pas votre logement";
  @override
  String voorbeeldDag(String from, String to) =>
      "Une journée ensoleillée. Le meilleur moment pour vos appareils est entre $from et $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name : à lancer à $at";
  @override
  String get voorbeeldUitleg =>
      "Voici à quoi ressemble «\u00A0Aujourd’hui\u00A0». Une fois configurée, l’app calcule avec votre lieu, vos panneaux et vos appareils. Les montants n’apparaissent qu’avec vos propres données.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Prise connectée (Shelly)";
  @override
  String get stekkerUitleg =>
      "Allumez un appareil avec une prise Shelly sur votre propre wifi. Seulement quand vous appuyez sur le bouton, jamais toute seule. Pas pour le sèche-linge. Ne laissez tourner un appareil que si c’est sans danger. Ne fonctionne qu’avec un appareil qui reprend tout seul le programme déjà choisi après une coupure de courant. Essayez d’abord.";
  @override
  String stekkerAdres(String name) =>
      "Adresse de la prise pour $name";
  @override
  String get stekkerKnop =>
      "Allumer via la prise";
  @override
  String get stekkerFout =>
      "La prise n’a pas répondu. Allumez l’appareil vous-même.";
  @override
  String get stekkerWachtwoord =>
      "Mot de passe de la prise (seulement si vous en avez défini un)";
  @override
  String get stekkerFoutWachtwoord =>
      "La prise demande un mot de passe, ou le mot de passe est incorrect. Allumez l’appareil vous-même.";
  @override
  String get stekkerFoutGeweigerd =>
      "La prise refuse de s’allumer : elle s’est protégée (puissance trop élevée, surchauffe ou défaut de tension). L’appareil n’est pas allumé.";
  @override
  String stekkerTimer(int minutes) =>
      "La prise est allumée, mais une minuterie sur la prise l’éteindra d’elle-même dans $minutes min. Si votre programme dure plus longtemps, désactivez cette minuterie dans l’app Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Cette prise ne communique qu’en mode sécurisé (HTTPS, comme les nouvelles Shelly). L’app ne sait pas encore le faire sur iPhone et iPad. Allumez l’appareil vous-même.";
  @override
  String get stekkerFoutAnder =>
      "Un autre appareil qu’avant répond à cette adresse. Rien n’a été allumé. S’il s’agit de votre nouvelle prise, saisissez à nouveau l’adresse.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Autre onduleur SunSpec";
  @override
  String get koppelStapSma =>
      "Demandez à votre installateur d’activer Modbus sur votre onduleur SMA. Ensuite, l’app lit sans mot de passe. Saisissez ici l’adresse IP.";
  @override
  String get koppelStapSolarEdge =>
      "Demandez à votre installateur d’activer Modbus TCP sur votre onduleur SolarEdge\u00A0; cela ne fonctionne qu’avec un câble réseau. Un seul appareil peut se connecter à la fois. L’app essaie elle-même les ports 1502 et 502.";
  @override
  String get koppelStapSunSpec =>
      "Demandez à votre installateur d’activer Modbus TCP (SunSpec). Précisez\u00A0: l’app ne fait que lire.";
  @override
  String get koppelStapVictron =>
      "Sur l’écran de votre Victron GX\u00A0: Settings → Integrations → Modbus TCP Server → activé. Choisissez la lecture seule si c’est possible.";
  @override
  String get koppelStapZendure =>
      "Dans l’app Zendure, ajoutez HEMS puis refermez-le. Cela active l’API locale.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "C’est bon\u00A0: votre batterie est pleine à ${percent(pct)} maintenant.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Votre batterie sera pleine vers $tijd\u00A0; allumez vos appareils après.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Connecter votre compteur ou onduleur";
  @override
  String get koppelIntro =>
      "Un compteur intelligent ou un onduleur est sur votre wifi\u00A0? L’app montre alors ce que vous produisez vraiment en ce moment. Lecture seule, seulement à la maison.";
  @override
  String get koppelZoeken =>
      "Recherche des compteurs qui se signalent sur votre wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Chercher à nouveau";
  @override
  String get koppelNietsGevonden =>
      "Aucun compteur ne se signale sur votre wifi. La plupart des marques ne le font pas\u00A0: choisissez votre marque ci-dessous.";
  @override
  String get koppelKiesMerk =>
      "Ou choisissez votre marque";
  @override
  String get koppelIpAdres =>
      "Adresse IP";
  @override
  String get koppelIpHulp =>
      "Vous la trouvez dans l’app de votre box ou sur le petit écran de l’appareil. Elle ressemble à 192.168.1.23.";
  @override
  String get koppelTest =>
      "Tester";
  @override
  String get koppelBewaar =>
      "Enregistrer";
  @override
  String get koppelOntkoppel =>
      "Déconnecter";
  @override
  String koppelLaatstGezien(String tijd) =>
      "vu pour la dernière fois à $tijd";
  @override
  String get koppelNogNietGezien =>
      "pas encore vu";
  @override
  String koppelGeluktTerug(String kw) =>
      "C’est bon\u00A0: votre compteur dit que vous injectez $kw\u00A0kW dans le réseau en ce moment.";
  @override
  String get koppelStapHomeAssistant =>
      "Dans Home Assistant, créez un jeton d’accès longue durée sous votre profil → Sécurité et collez-le ci-dessous. Saisissez l’adresse IP de votre Home Assistant (port 8123). L’app lit le réseau, les panneaux et la batterie tels que votre tableau de bord Énergie les connaît. Créez de préférence un utilisateur à part, sans droits d’administrateur.";
  @override
  String get koppelStapYouless =>
      "Saisissez l’adresse IP de votre YouLess\u00A0; vous la trouverez dans votre box. L’app lit la puissance directement dans le YouLess, sans cloud. Il a un mot de passe\u00A0? Alors l’app ne peut pas le lire, car elle ne s’identifie pas. Laissez le mot de passe activé.";
  @override
  String get koppelStapEsphome =>
      "Saisissez l’adresse IP de votre SlimmeLezer ou d’un autre lecteur P1 ESPHome. Le serveur web d’ESPHome doit être activé\u00A0; sur le SlimmeLezer, il l’est par défaut. L’app ne lit que la puissance.";
  @override
  String get koppelStapPowerfox =>
      "Saisissez l’adresse IP de votre poweropti et, ci-dessous, l’ID de l’appareil indiqué sur l’étiquette. La connexion locale ne fonctionne qu’avec le service payant powerfox PRO et le firmware v2.02.07 ou plus récent.";
  @override
  String get koppelStapWattwaechter =>
      "Saisissez l’adresse IP de votre WattWächter. Vous avez activé la sécurité de l’API\u00A0? Alors collez ci-dessous le jeton de lecture d’Einstellungen → API-Sicherheit. S’il n’indique aucune puissance, déverrouillez d’abord le code PIN de votre compteur.";
  @override
  String get koppelStapSmaMeter =>
      "Saisissez l’adresse IP de votre SMA Energy Meter ou Sunny Home Manager. Le compteur envoie lui-même ses mesures sur votre réseau\u00A0; votre box doit laisser passer le multicast.";
  @override
  String get koppelStapFritz =>
      "Saisissez l’adresse IP de votre FRITZ!Box (en général 192.168.178.1) et un utilisateur FRITZ!Box avec le droit Smart Home\u00A0; créez-en de préférence un à part. L’app lit seulement ce que mesure votre FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Saisissez l’adresse IP de votre appareil Tasmota. Pour une prise, laissez Valeur vide. Pour une tête de lecture IR sur votre compteur, saisissez le nom indiqué dans votre script, par exemple SML.Power_curr. S’il y a un mot de passe web, saisissez-le.";
  @override
  String get koppelStapGoodwe =>
      "Activez Modbus TCP dans l’app SEMS+\u00A0; votre onduleur doit être connecté à Internet. Si cela ne marche pas, demandez à votre installateur. Saisissez ici l’adresse IP de votre onduleur. L’app ne fait que lire.";
  @override
  String get koppelStapAnker =>
      "Dans l’app Anker, activez Modbus TCP dans les réglages pour les tiers (Three-Party Control). Saisissez ici l’adresse IP de votre Solarbank ou de votre Smart Meter. Fonctionne avec Solarbank Max, XE et 4 E5000 Pro, pas avec Solarbank 1, 2 ou 3.";
  @override
  String get koppelStapPeblar =>
      "Sur la page web de votre Peblar, créez un jeton pour l’API locale dans les réglages avancés et collez-le ci-dessous. Saisissez ici l’adresse IP de la borne. Firmware 1.6 ou plus récent.";
  @override
  String get koppelStapGoE =>
      "Dans l’app go-e, activez l’API HTTP locale v2. Saisissez ici l’adresse IP de votre borne. L’app lit seulement si la voiture recharge et à quelle vitesse.";
  @override
  String get koppelStapNrgkick =>
      "Dans l’app NRGkick, activez l’API locale. Saisissez ici l’adresse IP. Si vous avez défini un nom d’utilisateur et un mot de passe pour l’API, saisissez-les.";
  @override
  String get koppelStapKebaP30 =>
      "Demandez à votre installateur d’activer l’interface UDP avec l’interrupteur DIP DSW1.3 dans la borne. Saisissez ici l’adresse IP. N’utilisez pas Modbus en même temps.";
  @override
  String get koppelStapKebaP40 =>
      "Dans l’app KEBA eMobility, activez Modbus TCP. Saisissez ici l’adresse IP de votre borne. N’utilisez pas l’interface UDP en même temps.";
  @override
  String get koppelStapCfos =>
      "Saisissez l’adresse IP de votre cFos Power Brain. Si la page web a un mot de passe, saisissez l’utilisateur et le mot de passe.";
  @override
  String get koppelStapWarp =>
      "Saisissez l’adresse IP de votre borne WARP. L’app lit son compteur intégré\u00A0; une WARP sans compteur n’indique aucune puissance.";
  @override
  String get koppelStapSessy =>
      "Saisissez l’adresse IP de votre Sessy ainsi que le nom d’utilisateur et le mot de passe imprimés sur le dongle. L’app lit la charge et la puissance de la batterie.";
  @override
  String get koppelStapSessyP1 =>
      "Saisissez l’adresse IP de votre dongle Sessy P1 ainsi que le nom d’utilisateur et le mot de passe imprimés sur le dongle. L’app lit ce que vous prélevez sur le réseau et ce que vous y injectez.";
  @override
  String get koppelStapFenecon =>
      "Saisissez l’adresse IP de votre FEMS. L’interface de lecture est fournie avec FEMS. Vous avez changé le mot de passe invité\u00A0? Alors saisissez le nouveau ci-dessous.";
  @override
  String get koppelStapIndevolt =>
      "Dans l’app Indevolt, activez l’interface locale (HTTP). Saisissez ici l’adresse IP de votre batterie.";
  @override
  String get koppelStapEcoflow =>
      "Activez Modbus TCP pour votre EcoFlow STREAM, comme EcoFlow le décrit. Saisissez ici l’adresse IP de l’unité principale de votre système. L’app ne fait que lire.";
  @override
  String get koppelStapBluetti =>
      "Activez Modbus TCP sur la page web de votre BLUETTI. Saisissez ici l’adresse IP. L’app ne fait que lire.";
  @override
  String get koppelStapBluettiMeter =>
      "Activez Modbus TCP sur la page web de votre BLUETTI S Meter. Saisissez ici l’adresse IP. L’app ne fait que lire.";
  @override
  String get koppelStapHomevolt =>
      "Demandez au support Tibber d’activer l’interface locale de votre Homevolt. Saisissez ensuite ici l’adresse IP et le mot de passe de la page web de votre Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Pourquoi passer par votre installateur\u00A0?";
  @override
  String get koppelWaaromZo =>
      "Pourquoi est-ce nécessaire\u00A0?";
  @override
  String get koppelWaaromSma =>
      "Chez SMA, Modbus est désactivé d’usine. Pour l’activer, il faut un accès installateur, dans le même menu que les réglages réseau, que SMA protège en plus par le code Grid Guard. C’est pourquoi votre installateur s’en charge. Ensuite, l’app lit sans mot de passe.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec se trouve dans les réglages avancés de votre KOSTAL. Ils ne sont pas ouverts au propriétaire\u00A0: la connexion en tant qu’installateur demande le code de service de l’installateur. Ensuite, l’app lit sans mot de passe.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP est désactivé d’usine. Il s’active dans SolarEdge Go, l’app des installateurs, dans le menu de mise en service de l’onduleur. C’est pourquoi vous le demandez à votre installateur.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Bon à savoir\u00A0: un onduleur SolarEdge n’accepte qu’une seule connexion Modbus à la fois, et seulement par câble réseau. Si une batterie domestique, un gestionnaire d’énergie, evcc ou une autre app l’utilise déjà, un seul des deux peut se connecter\u00A0: l’app ou ce système. L’app indique alors qu’elle ne joint pas l’onduleur. Dans ce cas, connectez plutôt ce système (l’app lit aussi evcc et Home Assistant) ou un compteur séparé, par exemple P1 ou Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Le port 502 pour Modbus TCP est désactivé d’usine sur le WiNet-S, et Sungrow conseille de n’activer que le nécessaire. Sungrow ne précise pas si le propriétaire peut le faire lui-même\u00A0; votre installateur, lui, le peut.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP s’active dans l’app SEMS+. GoodWe ne précise pas si un compte propriétaire ordinaire le permet. Si vous n’y arrivez pas, votre installateur peut le faire. L’app ne fait que lire.";
  @override
  String get koppelWaaromKebaP30 =>
      "L’interrupteur DIP se trouve à l’intérieur de la borne. Pour l’atteindre, il faut ouvrir le boîtier, et derrière se trouve la tension du réseau. C’est un travail d’électricien\u00A0: n’ouvrez pas la borne vous-même.";
  @override
  String get koppelWaaromHomevolt =>
      "L’interface locale du Homevolt est désactivée d’usine. Seul le support Tibber peut l’activer, après avoir vérifié que c’est possible pour votre batterie. Ensuite, vous choisissez vous-même un mot de passe pour la page web de votre Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox n’ouvre l’interface locale du poweropti qu’avec le service payant PRO. Sans PRO, l’app ne peut pas lire votre poweropti, même avec le bon ID de l’appareil.";
  @override
  String get koppelWaaromHomeAssistant =>
      "L’app ne fait que lire. Avec le jeton d’un utilisateur à part, sans droits d’administrateur, l’app n’a pas plus d’accès que nécessaire. Pour arrêter, supprimez ce jeton ou cet utilisateur dans Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Indique à l’app ce que vous injectez dans le réseau ou y prélevez en ce moment.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Indique à l’app ce que produisent vos panneaux en ce moment.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Indique à l’app le niveau de charge de votre batterie.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Indique à l’app si votre voiture est en charge.";
  @override
  String get koppelZoekMerk =>
      "Rechercher votre marque";
  @override
  String get koppelZoekGeen =>
      "Aucune marque trouvée.";
  @override
  String get koppelZoekViaHub =>
      "Votre marque n’y est pas\u00A0? Si vous utilisez evcc ou Home Assistant, connectez plutôt celui-ci\u00A0: ils lisent beaucoup d’autres marques.";
  @override
  String get koppelGHomeWizardVraag =>
      "Vous avez un compteur HomeWizard ou une Energy Socket\u00A0?";
  @override
  String get koppelGHomeWizardUitleg =>
      "L’app ne peut pas lire directement les appareils HomeWizard. Vous lisez déjà votre HomeWizard dans votre propre Home Assistant ou evcc\u00A0? Reliez-le alors\u00A0: l’app y lit votre compteur.";
  @override
  String get koppelGHomeWizardAndere =>
      "Ou connectez un autre lecteur P1 que l’app connaît\u00A0:";
  @override
  String get koppelKlaarToken =>
      "À préparer\u00A0: l’adresse IP et un jeton.";
  @override
  String get koppelKlaarWachtwoord =>
      "À préparer\u00A0: l’adresse IP et le mot de passe.";
  @override
  String get koppelKlaarLogin =>
      "À préparer\u00A0: l’adresse IP, le nom d’utilisateur et le mot de passe.";
  @override
  String get koppelKlaarApparaatId =>
      "À préparer\u00A0: l’adresse IP et l’ID de l’appareil indiqué sur l’étiquette.";
  @override
  String get koppelVraagModbusAan =>
      "Demandez à votre installateur si Modbus TCP est activé.";
  @override
  String get koppelSolarEdgeBezet =>
      "Un autre système utilise-t-il déjà la connexion Modbus\u00A0? Votre SolarEdge n’en accepte qu’une à la fois, et seulement par câble réseau.";
  @override
  String get koppelStapKostalKsem =>
      "Sur la page web de votre KOSTAL Smart Energy Meter, activez «\u00A0TCP Slave\u00A0» pour Modbus et enregistrez les réglages. Si vous n’y arrivez pas, demandez à votre installateur. Saisissez ici l’adresse IP de votre KSEM. L’app ne fait que lire. Laissez le chiffrement (TLS) de Modbus désactivé\u00A0; l’app lit sur le port 502.";
  @override
  String get koppelStapNeurio =>
      "Saisissez l’adresse IP de votre capteur Neurio ou Generac PWRview\u00A0; vous la trouverez dans votre box. L’app lit le capteur sur votre propre réseau, sans compte.";
  @override
  String get koppelStapSolakon =>
      "Votre Solakon ONE doit être sur votre réseau domestique, avec Modbus TCP activé. Saisissez ici son adresse IP\u00A0; vous la trouverez dans votre box. L’app ne voit le réseau électrique que si un compteur Solakon est raccordé. L’app ne fait que lire.";
  @override
  String get koppelStapSunEnergyXt =>
      "Dans l’app SunEnergyXT, activez le mode local de votre batterie. Saisissez ici l’adresse IP de votre batterie\u00A0; vous la trouverez dans l’app SunEnergyXT. L’app ne fait qu’écouter et n’envoie rien à la batterie. Un test peut durer jusqu’à 11\u00A0secondes. Tant que le mode local est activé, l’app SunEnergyXT ne peut pas piloter la batterie et les changements de stratégie par le cloud sont bloqués. Désactivez de nouveau le mode local pour annuler cela.";
  @override
  String get koppelLoginFout =>
      "L’appareil n’accepte pas le mot de passe ou le jeton. Vérifiez-le, saisissez-le de nouveau et touchez Tester.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Votre FRITZ!Box bloque les connexions pendant un moment après un mauvais mot de passe. Attendez quelques minutes, vérifiez le mot de passe et touchez Tester.";
  @override
  String get koppelFritzStrooilicht =>
      "Le FRITZ!Smart Energy 250 voit de la lumière parasite. Vérifiez qu’il est bien droit et bien fixé sur le port optique de votre compteur.";
  @override
  String get koppelFritzGeenWaarden =>
      "Le FRITZ!Smart Energy 250 ne reçoit pour l’instant aucune valeur de votre compteur. Est-il sur le port optique du compteur\u00A0? Réessayez dans une minute.";
  @override
  String get koppelSolakonMeter =>
      "Compteur Solakon ou pince ampèremétrique raccordé";
  @override
  String get koppelStekkerVraag =>
      "Qu’y a-t-il derrière cette prise\u00A0? L’app utilise une prise seulement pour des panneaux de balcon, jamais comme votre raccordement au réseau.";
  @override
  String get koppelStekkerBalkon =>
      "Panneaux de balcon";
  @override
  String get koppelStekkerAnders =>
      "Autre chose";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Bon à savoir\u00A0: tant que le mode local est activé, vous ne pouvez plus piloter la batterie avec l’app SunEnergyXT. Si vous désactivez à nouveau le mode local, vous le pouvez, mais cette app ne peut alors plus lire la batterie.";
  @override
  String get koppelStapMennekes =>
      "Demandez à votre installateur d’activer dans votre borne le serveur Modbus TCP pour les systèmes de gestion de l’énergie. Saisissez ici l’adresse IP de votre borne. Fonctionne avec les AMTRON 4You 500 et 4Business 700. L’app ne fait que lire.";
  @override
  String get koppelWaaromMennekes =>
      "Selon le guide rapide de MENNEKES, seul un électricien qualifié peut activer le serveur Modbus TCP dans la borne. C’est pourquoi vous le demandez à votre installateur.";
  @override
  String get koppelStapSolarAssistant =>
      "L’API locale de SolarAssistant a besoin d’un mot de passe local\u00A0: définissez-le dans «\u00A0Configuration → Configure local access\u00A0». Saisissez ici l’adresse IP de votre SolarAssistant et collez ci-dessous un jeton de votre SolarAssistant. L’app ne fait que lire.";
  @override
  String get koppelStapSunStrong =>
      "Saisissez ici l’adresse IP de votre PVS5 ou PVS6\u00A0; vous la trouverez dans votre box. Saisissez ci-dessous le numéro de série de votre PVS\u00A0; il figure dans l’app SunStrong Connect ou sur l’étiquette. Il faut le firmware 2025.06 ou plus récent sur un PVS6, 2025.11 ou plus récent sur un PVS5. L’app ne fait que lire.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong tire le mot de passe de l’API locale de votre PVS de son numéro de série. L’app le calcule elle-même à partir du numéro de série et ne l’affiche jamais. Seul ce mot de passe reste sur ce téléphone, dans le stockage sécurisé\u00A0; le numéro de série, non.";
  @override
  String get koppelStapBosch =>
      "Fonctionne avec le K 40 RF (MX400) de Bosch, Buderus et IVT, firmware 15.00.01 ou plus récent. Saisissez ici l’adresse IP de la passerelle\u00A0; vous la trouverez dans votre box. Saisissez ci-dessous Login et Pass de l’étiquette de la passerelle. Appuyez en même temps pendant 1\u00A0seconde sur les boutons WLAN et Wireless de la passerelle (les voyants clignotent en bleu) et touchez Tester dans les 5\u00A0minutes. L’app ne fait que lire.";
  @override
  String get koppelWaaromBosch =>
      "Bosch demande une seule fois Login et Pass de l’étiquette et un appui sur les boutons\u00A0: vous montrez ainsi que vous avez accès à la passerelle. L’app utilise le mot de passe de l’étiquette une seule fois pour obtenir un jeton et ne le conserve pas. Seul le jeton reste sur ce téléphone, dans le stockage sécurisé.";
  @override
  String get koppelKlaarSerienummer =>
      "À préparer\u00A0: l’adresse IP et le numéro de série de votre PVS.";
  @override
  String get koppelKlaarLabel =>
      "À préparer\u00A0: l’adresse IP ainsi que Login et Pass de l’étiquette de la passerelle. Vous appuierez aussi sur deux boutons de la passerelle.";
  @override
  String get koppelSerienummer =>
      "Numéro de série";
  @override
  String get koppelLabelLogin =>
      "Login (étiquette)";
  @override
  String get koppelLabelPass =>
      "Pass (étiquette)";
  @override
  String get koppelDrukKnoppen =>
      "Appuyez maintenant en même temps pendant 1\u00A0seconde sur les boutons WLAN et Wireless de votre passerelle. L’app attend.";
  @override
  String get koppelKnoppenTeLaat =>
      "Les boutons n’ont pas été pressés. Touchez Tester encore une fois.";
  @override
  String get koppelCertAnders =>
      "Cet appareil présente un autre certificat que la première fois. C’est pourquoi l’app ne s’y connecte pas. Avez-vous remplacé l’appareil\u00A0? Déconnectez-le puis connectez-le à nouveau.";
  @override
  String get koppelGroepWarmtepomp =>
      "Pompe à chaleur";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Indique à l’app ce que consomme votre pompe à chaleur et la température de votre chauffe-eau.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "C’est bon\u00A0: votre pompe à chaleur consomme maintenant $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "C’est bon\u00A0: l’eau de votre chauffe-eau est maintenant à $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Par Internet, avec votre propre clé";
  @override
  String get koppelGroepCloudUitleg =>
      "Pour les marques que l’app ne peut pas lire sur votre wifi, ou quand cela ne marche pas. Vous créez vous-même une clé dans votre compte chez la marque.";
  @override
  String get koppelWerktViaInternet =>
      "Passe par Internet\u00A0: l’app lit le serveur de la marque, pas l’appareil sur votre wifi.";
  @override
  String get koppelStapFoxEss =>
      "Connectez-vous à Fox ESS Cloud. Dans votre espace personnel, sous la gestion des API, créez une clé API. Choisissez ci-dessous le serveur sur lequel vous vous connectez et collez la clé. L’app ne fait que lire, une fois par minute au plus.";
  @override
  String get koppelStapSenec =>
      "Connectez-vous sur developer.senec.com avec votre compte SENEC existant. Abonnez-vous à un produit\u00A0; vous obtenez ainsi une clé d’abonnement. Collez-la ci-dessous. L’app ne fait que lire, une fois par minute au plus.";
  @override
  String get koppelStapVictronVrm =>
      "La connexion avec votre GX sur votre wifi ne marche pas, ou vous n’êtes pas chez vous\u00A0? Créez alors un access token dans VRM et collez-le ci-dessous. L’app ne fait que lire, une fois par minute au plus.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Les données vont du serveur de $merk directement à ce téléphone, avec votre propre clé. Aucun serveur à nous entre les deux. La clé reste uniquement sur ce téléphone, dans son stockage sécurisé. Vous voulez arrêter\u00A0? Déconnectez ici, ou supprimez la clé dans votre compte chez $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "À préparer\u00A0: une clé que vous créez vous-même dans votre compte chez $merk.";
  @override
  String get koppelCloudSleutel =>
      "Votre propre clé";
  @override
  String get koppelKiesInstallatie =>
      "Vous avez plus d’une installation dans VRM. Choisissez ci-dessous celle que l’app lit\u00A0; elle est testée tout de suite.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "La clé ne marche pas (ou plus). Créez-en une nouvelle dans votre compte chez $merk, collez-la ici et touchez Tester.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud sera remplacé par $nieuw. L’app lit un appareil de chaque type.";
  @override
  String get koppelAdresKloptNiet =>
      "Cette adresse n’est pas correcte. Elle ressemble à 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Votre clé fonctionne, mais votre compte chez $merk ne contient aucun système. Créez la clé dans le compte auquel votre installation est rattachée.";
  @override
  String get koppelFoxServerNakijken =>
      "Avez-vous choisi plus haut le serveur sur lequel vous vous connectez\u00A0?";
  @override
  String get koppelViaInternetKort =>
      "par Internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "La clé a été effacée de ce téléphone. Supprimez-la aussi dans votre compte chez $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Déconnecter\u00A0?";
  @override
  String get koppelOntkoppelUitleg =>
      "L’app arrête de lire et efface la clé ou le mot de passe de ce téléphone. Vous pourrez reconnecter plus tard.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "L’app arrête de lire. Vous pourrez reconnecter plus tard.";
  @override
  String get koppelToonSleutel =>
      "Afficher le texte";
  @override
  String get koppelVerbergSleutel =>
      "Masquer le texte";
  @override
  String get koppelOpslaanVraag =>
      "Le test a réussi. Voulez-vous enregistrer cet appareil avant de revenir en arrière\u00A0?";
  @override
  String koppelGekoppeld(String label) =>
      "Connecté\u00A0: $label. L’app montre maintenant vos vraies mesures.";
  @override
  String get koppelTestBezig =>
      "Test en cours…";
  @override
  String get koppelNietOpIphone =>
      "Cette marque ne fonctionne pas encore sur iPhone. L’app ne la lit pas ici.";
  @override
  String get koppelIntroCloud =>
      "Connectez votre compteur, onduleur, batterie, borne de recharge ou pompe à chaleur. L’app montre alors ce que vous produisez et consommez vraiment en ce moment. L’app ne fait que lire\u00A0: la plupart des marques sur votre propre wifi, quelques-unes par Internet avec votre propre clé.";
  @override
  String get koppelProefUitlegCloud =>
      "Nouveau\u00A0: l’app ne fait que lire, sur votre propre wifi ou par Internet avec votre propre clé. Un rapport de test nous aide.";
  @override
  String get koppelSerienummerKort =>
      "Saisissez le numéro de série complet de votre PVS, comme sur l’étiquette.";
  @override
  String get koppelGekoppeldKort =>
      "connecté";
  @override
  String koppelGeluktWatt(String w) =>
      "C’est bon\u00A0: votre compteur indique $w\u00A0W en ce moment.";
  @override
  String koppelZoekAantal(int n) =>
      "Marques trouvées\u00A0: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Le serveur de la marque ne répond pas pour l’instant. Avez-vous Internet\u00A0? Réessayez dans quelques minutes.";
  @override
  String get onlineApparaatCloud =>
      "Votre appareil connecté, via le serveur de la marque";
  @override
  String get onlineStuurtSleutel =>
      "Envoyé\u00A0: votre propre clé pour cette marque. En retour\u00A0: les mesures de votre appareil.";
  @override
  String get eigenPrijsTitel =>
      "Votre propre prix de l’électricité";
  @override
  String get eigenPrijsNiet =>
      "Avec votre propre compte Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Vous avez un contrat dynamique chez Tibber\u00A0? Connectez-vous alors avec votre propre compte Tibber. L’app planifie ensuite avec votre propre prix par quart d’heure, tout compris. C’est une bêta, uniquement dans les versions de test.";
  @override
  String get eigenPrijsWaarom =>
      "Pourquoi\u00A0?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Les prix vont de Tibber directement à ce téléphone. Aucun serveur de notre part entre les deux. Votre connexion reste chiffrée sur ce téléphone. Arrêter\u00A0? Touchez Déconnecter ici\u00A0: l’app efface alors votre connexion et vos prix. Si vous activez la sauvegarde chiffrée des clés des appareils, votre connexion va dans la sauvegarde, chiffrée avec votre phrase secrète. Pour retirer complètement votre autorisation, passez par votre compte Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Se connecter à Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Après la connexion, vous arrivez sur une page de SunMoment. Copiez l’adresse de cette page et collez-la ici.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresse après la connexion";
  @override
  String get eigenPrijsKoppel =>
      "Relier";
  @override
  String get eigenPrijsGekoppeld =>
      "Relié. L’app planifie avec votre propre prix.";
  @override
  String get eigenPrijsBron =>
      "Source\u00A0: Tibber (votre propre contrat)";
  @override
  String get eigenPrijsOntkoppel =>
      "Déconnecter";
  @override
  String get eigenPrijsOpnieuw =>
      "Reconnectez-vous à Tibber pour continuer à utiliser votre propre prix.";
  @override
  String get eigenPrijsFout =>
      "La connexion n’a pas fonctionné. Reconnectez-vous et collez la nouvelle adresse.";
  @override
  String get eigenPrijsKiesHuis =>
      "Quel logement\u00A0?";
  @override
  String get eigenPrijsGeenHuis =>
      "Votre compte Tibber ne contient aucun logement.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Votre propre prix est négatif ${isToday ? "aujourd\u2019hui" : "demain"} de $van à $tot\u00A0: vous recevez alors de l’argent pour l’électricité que vous utilisez. Ce qui doit tourner de toute façon\u00A0: à ce moment-là.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Votre propre prix est négatif en ce moment, jusqu’à $tot\u00A0: vous recevez de l’argent pour l’électricité que vous utilisez. Ce qui doit tourner de toute façon\u00A0: maintenant.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Vos prix sont connus jusqu’à $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Vos prix d’aujourd’hui sont connus. Ceux de demain arrivent en général dans l’après-midi.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Vos prix d’aujourd’hui et de demain sont connus.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Aucun prix de Tibber n’est encore arrivé. L’app réessaiera plus tard.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Votre prix Tibber est en $munt. L’app ne gère pas encore cette monnaie, elle planifie donc sans votre propre prix.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Votre prix Tibber est en $munt, mais l’app compte ici en $hier. Elle planifie donc sans votre propre prix.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Ce n’est pas l’adresse obtenue après la connexion. Copiez l’adresse de la page SunMoment et collez-la ici.";
  @override
  String get eigenPrijsGeweigerd =>
      "Vous n’avez pas donné d’autorisation à Tibber. Rien n’a été connecté.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber est injoignable pour l’instant. Réessayez dans un moment avec la même adresse.";
  @override
  String get eigenPrijsPlakken =>
      "Coller";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Déconnecter\u00A0?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "L’app efface votre connexion Tibber et vos prix sur ce téléphone. Ensuite, elle planifie de nouveau sans votre propre prix.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Avec les prix d’$bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Source\u00A0: $bron (chez vous)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planifier avec les prix d’$bron";
  @override
  String get thuisPrijsVoor =>
      "L’app planifie alors avec ces prix, et non avec les prix horaires qu’elle récupère elle-même.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "L’app lit vos prix de l’électricité sur votre propre wifi, directement dans $bron. Ils restent sur ce téléphone. L’app reprend le prix tel que $bron le donne. Les taxes et la marge n’y sont pas\u00A0? Alors elles manquent aussi dans les montants de l’app.";
  @override
  String thuisPrijsLezen(String bron) =>
      "L’app demande les prix à $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron ne donne pas de prix. Réglez-y d’abord votre prix de l’électricité.";
  @override
  String thuisPrijsVast(String bron) =>
      "Dans $bron, le prix est le même toute la journée. Pour le prix, peu importe donc quand vous allumez un appareil.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron demande un mot de passe. L’app ne peut alors pas lire les prix.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron est injoignable pour l’instant. L’app ne peut lire les prix que chez vous, sur votre propre wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "L’app ne peut pas lire la réponse d’$bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron donne les prix en $munt. L’app ne peut pas planifier avec cette monnaie.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron donne les prix en $munt, mais l’app compte ici en $hier. Vérifiez que la monnaie dans $bron est la bonne.";
  @override
  String get thuisPrijsDagNiet =>
      "Les prix de ce jour ne sont pas encore sur ce téléphone.";
  @override
  String get thuisPrijsOpen =>
      "Ouvrez l’app chez vous, sur votre propre wifi. Elle les récupère alors.";
  @override
  String get onlineEigenPrijs =>
      "Votre propre prix de l’électricité, chez Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Envoyé\u00A0: votre propre connexion Tibber. En retour\u00A0: vos propres prix.";
  @override
  String get onlineViaInternet =>
      "Un appareil connecté par Internet, avec votre propre clé, apparaît bien dans cette liste.";
  @override
  String get koppelGroepLaadpaal =>
      "Borne de recharge";
  @override
  String koppelGeluktLaden(String kw) =>
      "C’est bon\u00A0: votre borne recharge maintenant à $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Jeton";
  @override
  String get koppelSleutelHulp =>
      "Reste uniquement sur ce téléphone, dans son stockage sécurisé.";
  @override
  String get koppelApparaatId =>
      "ID de l’appareil";
  @override
  String get koppelWachtwoord =>
      "Mot de passe";
  @override
  String get koppelWachtwoordAlsAan =>
      "Mot de passe (seulement s’il est activé)";
  @override
  String get koppelGebruiker =>
      "Nom d’utilisateur";
  @override
  String get koppelMeetwaarde =>
      "Valeur";
  @override
  String get koppelMeetwaardeHulp =>
      "Vide pour une prise. Pour un lecteur de compteur, par exemple SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Saisissez d’abord la clé ou le mot de passe.";
  @override
  String koppelGeluktAf(String kw) =>
      "C’est bon\u00A0: votre compteur indique que vous prélevez $kw\u00A0kW sur le réseau en ce moment.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "C’est bon\u00A0: votre onduleur indique que vos panneaux produisent $kw\u00A0kW en ce moment.";
  @override
  String get koppelGelukt =>
      "C’est bon\u00A0: l’appareil répond.";
  @override
  String get koppelStapHomeWizard =>
      "Activez l’API locale de votre compteur P1 dans l’app HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Vous avez un Fronius GEN24\u00A0? Ouvrez la page web de votre onduleur, allez dans Communication → Solar API et activez-la. Si ça ne marche pas, demandez à votre installateur.";
  @override
  String get koppelApiUit =>
      "L’API locale est encore désactivée.";
  @override
  String get koppelNietBereikbaar =>
      "Injoignable. Êtes-vous chez vous sur votre wifi\u00A0?";
  @override
  String get koppelToestemming =>
      "L’app peut-elle utiliser votre réseau local\u00A0? Activez Réseau local dans Réglages → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Cet appareil donne une réponse que l’app ne connaît pas. La marque choisie est-elle la bonne\u00A0? Alors envoyez-nous le rapport de test ci-dessous.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Cet appareil demande un mot de passe. L’app ne se connecte pas, elle ne peut donc pas le lire pour l’instant.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Cet appareil demande un mot de passe ou un jeton. Saisissez-le ci-dessous et touchez de nouveau Tester.';
  @override
  String get amKoppelBezet =>
      'L’appareil répond, mais d’autres apps le lisent en ce moment. Réessayez dans une minute.';
  @override
  String get amKoppelMeterPin =>
      'Votre WattWächter ne reçoit encore aucune valeur de puissance de votre compteur. Est-il sur le port optique du compteur\u00A0? S’il ne donne toujours rien, déverrouillez d’abord le code PIN de votre compteur.';
  @override
  String get amKoppelEsphomeNamen =>
      'Votre lecteur ESPHome n’a pas de capteurs nommés «\u00A0Power Consumed\u00A0» et «\u00A0Power Produced\u00A0». L’app ne lit que ces noms, tels que le SlimmeLezer les a.';
  @override
  String get amKoppelLocalNaam =>
      'Le nom ne fonctionne pas\u00A0? Saisissez alors l’adresse IP\u00A0; vous la trouverez dans votre box.';
  @override
  String get amKoppelShellyGeenEm =>
      'Ce Shelly n’a pas de compteur d’énergie que l’app puisse lire. L’app lit un Shelly EM, 3EM, Pro 3EM, Pro EM ou EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'L’appareil répond, mais ne reçoit pour l’instant aucune donnée de votre compteur. Est-il bien branché sur le port du compteur\u00A0? Réessayez dans une minute.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant répond, mais votre tableau de bord Énergie ne connaît encore ni réseau, ni panneaux, ni batterie. Configurez-les-y et touchez de nouveau Tester.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'L’app ne trouve pas cette valeur dans votre appareil Tasmota. Il donne en revanche\u00A0: $paden. Saisissez l’une d’elles dans Valeur.';
  @override
  String get koppelGeenThuisAdres =>
      "Ce n’est pas une adresse de votre propre wifi. L’app n’y envoie rien.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Électroménager via Home Connect (bêta)";
  @override
  String get hcUitleg =>
      "Pour Bosch, Siemens, Neff, Gaggenau et Constructa. L’app voit quand votre lave-linge, sèche-linge ou lave-vaisselle a fini.";
  @override
  String get hcWaarom =>
      "Vous vous connectez sur la page de Home Connect, dans votre navigateur. L’app ne voit jamais votre mot de passe. La clé reste sur ce téléphone. Seulement si vous activez la sauvegarde chiffrée des clés des appareils, elle va dans la sauvegarde, chiffrée avec votre phrase secrète. L’app ne lance rien sans que vous touchiez.";
  @override
  String get hcKoppel =>
      "Connecter Home Connect";
  @override
  String get hcCodeUitleg =>
      "Connectez-vous sur la page de Home Connect. Elle demande un code\u00A0? Tapez alors ce code\u00A0:";
  @override
  String get hcOpenPagina =>
      "Ouvrir la page";
  @override
  String get hcKopieerCode =>
      "Copier le code";
  @override
  String get hcWachten =>
      "En attente de votre connexion…";
  @override
  String get hcVerlopen =>
      "Le code a expiré. Réessayez.";
  @override
  String get hcGeweigerd =>
      "Vous n’avez pas donné votre accord. Rien n’est connecté.";
  @override
  String get hcGekoppeld =>
      "Connecté à Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect n’affiche ni lave-linge, ni sèche-linge, ni lave-vaisselle.";
  @override
  String get hcKiesMachine =>
      "Quelle machine est-ce\u00A0?";
  @override
  String get hcNietGekozen =>
      "Pas encore choisi. Touchez pour choisir.";
  @override
  String get hcOntkoppelVraag =>
      "La clé de Home Connect quitte ce téléphone. Vos machines ne remarquent rien. L’autorisation que vous avez donnée reste active chez Home Connect jusqu’à ce que vous la retiriez là-bas.";
  @override
  String hcKlaarOm(String tijd) =>
      "Fini à $tijd (selon votre machine)";
  @override
  String hcStartOm(String tijd) =>
      "Départ à $tijd (selon votre machine)";
  @override
  String hcNaAdvies(String duur) =>
      "C’est $duur plus tard que conseillé.";
  @override
  String hcVoorAdvies(String duur) =>
      "C’est $duur avant le conseil.";
  @override
  String get hcZoalsAdvies =>
      "C’est exactement le conseil.";
  @override
  String get hcGeenEindtijd =>
      "Votre machine n’a pas encore d’heure de fin.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Régler l’heure de fin sur $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Régler l’heure de départ sur $tijd";
  @override
  String get hcBevestigTitel =>
      "Régler la machine\u00A0?";
  @override
  String hcBevestigEind(String tijd) =>
      "Votre machine lance le programme choisi plus tard et aura fini à $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Votre lave-vaisselle lance le programme choisi à $tijd.";
  @override
  String get hcInstellen =>
      "Régler";
  @override
  String get hcNietVerbonden =>
      "Votre machine n’est pas connectée à Home Connect en ce moment.";
  @override
  String get hcBedieningUit =>
      "Activez la commande à distance sur la machine.";
  @override
  String get hcStartUit =>
      "Activez le démarrage à distance sur la machine. Il reste actif environ 24\u00A0heures.";
  @override
  String get hcLokaalBezig =>
      "Quelqu’un utilise les touches de la machine en ce moment. Réessayez dans un instant.";
  @override
  String get hcNietKlaar =>
      "Votre machine n’est pas prête à démarrer. Allumez-la et fermez la porte.";
  @override
  String get hcGeenProgramma =>
      "Choisissez d’abord un programme sur la machine.";
  @override
  String get hcGelukt =>
      "C’est fait. Votre machine est réglée.";
  @override
  String hcFout(String tekst) =>
      "Home Connect indique\u00A0: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect est injoignable en ce moment. Réessayez plus tard.";
  @override
  String get hcOpnieuwKoppelen =>
      "La connexion ne fonctionne plus. Reconnectez Home Connect.";
  @override
  String get hcVernieuw =>
      "Relire";
  @override
  String get hcStaatWacht =>
      "Votre machine attend maintenant l’heure de départ.";
  @override
  String get hcStaatDraait =>
      "Votre machine tourne maintenant.";
  @override
  String get hcGeenStarttijd =>
      "Votre machine n’indique pas encore d’heure de départ. Vérifiez sur la machine que l’heure est réglée.";
  @override
  String get hcNietInAccount =>
      "Cette machine ne figure plus dans votre compte Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Dans Home Connect\u00A0: $machines. Ajoutez-les d’abord à vos appareils dans l’app.";
  @override
  String get hcOpslagSlot =>
      "Le stockage sécurisé de votre téléphone est illisible pour l’instant. Déverrouillez votre téléphone et réessayez.";
  @override
  String get hcOntkoppelTitel =>
      "Déconnecter\u00A0?";
  @override
  String get onlineHomeConnect =>
      "Home Connect\u00A0: votre lave-linge, sèche-linge ou lave-vaisselle (version de test uniquement)";
  @override
  String get onlineStuurtHomeConnect =>
      "Envoyé\u00A0: votre clé Home Connect, et l’heure quand vous la réglez.";
  @override
  String liveOver(String kw) =>
      "$kw\u00A0kW en trop en ce moment\u00A0: un bon moment pour allumer quelque chose.";
  @override
  String liveVanNet(String kw) =>
      "Vous prélevez $kw\u00A0kW sur le réseau en ce moment.";
  @override
  String livePanelen(String kw) =>
      "Vos panneaux produisent $kw\u00A0kW en ce moment.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Votre voiture se recharge à $kw\u00A0kW en ce moment.";
  @override
  String liveAutosLaden(String kw) =>
      "Vos voitures se rechargent ensemble à $kw\u00A0kW en ce moment.";
  @override
  String get liveAutoDuurUur =>
      "Cette recharge vient du réseau en ce moment, pendant une heure chère.";
  @override
  String get liveWachtAlsHetKan =>
      "Vos panneaux produisent beaucoup moins que prévu en ce moment. Attendez si vous le pouvez.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Mesuré maintenant\u00A0: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Votre batterie est pleine à ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Batterie pleine\u00A0: ce que vous allumez maintenant vient du soleil.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Graphiques";
  @override
  String get grafiekStroom =>
      "Électricité";
  @override
  String get grafiekGisteren =>
      "Hier";
  @override
  String get grafiekZon =>
      "Soleil, mesuré";
  @override
  String get grafiekZonVerwacht =>
      "Soleil, prévu";
  @override
  String get grafiekVanNet =>
      "Du réseau";
  @override
  String get grafiekNaarNet =>
      "Vers le réseau";
  @override
  String get grafiekHuis =>
      "Maison";
  @override
  String get grafiekHuisUitleg =>
      "La maison est calculée\u00A0: réseau plus soleil plus batterie.";
  @override
  String get grafiekBesteUren =>
      "Meilleures heures";
  @override
  String get grafiekPrijzen =>
      "Prix de l’électricité";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Plus c’est haut, plus c’est cher. Vous voyez les montants une fois votre propre prix par kWh saisi.";
  @override
  String get grafiekPrijsOnderNul =>
      "Sous la ligne, le prix est inférieur à zéro.";
  @override
  String get grafiekBatterij =>
      "Batterie";
  @override
  String get grafiekApparaten =>
      "Appareils";
  @override
  String get grafiekAuto =>
      "Recharge de la voiture";
  @override
  String get grafiekWarmtepomp =>
      "Pompe à chaleur";
  @override
  String get grafiekPerDag =>
      "Par jour";
  @override
  String get grafiek7Dagen =>
      "7 jours";
  @override
  String get grafiek30Dagen =>
      "30 jours";
  @override
  String get grafiekAlleenOpen =>
      "Mesuré pendant que l’app était ouverte.";
  @override
  String get grafiekGeenMeting =>
      "Les graphiques mesurés apparaissent dès que vous connectez un compteur, un onduleur ou une batterie.";
  @override
  String get grafiekNogNiets =>
      "Rien à afficher pour le moment.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Soleil\u00A0: maximum $kw à $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Du réseau $vanNet, vers le réseau $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batterie maintenant $nu, minimum $laag, maximum $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam\u00A0: maximum $kw, aujourd’hui $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Soleil $zon, du réseau $vanNet, vers le réseau $naarNet.";
  @override
  String get grafiekNu =>
      "Maintenant";
  @override
  String get grafiekGoedkoopsteUur =>
      "Heure la moins chère";
  @override
  String get grafiekDeelsGemeten =>
      "Mesuré en partie";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct autoconsommé";
  @override
  String get grafiekGemiddeldPerDag =>
      "Moyenne par jour";
  @override
  String get grafiekGemiddeld =>
      "Moyenne";
  @override
  String get grafiekSamenVandaag =>
      "Total aujourd’hui";
  @override
  String get grafiekTotNu =>
      "Jusqu’à présent";
  @override
  String get grafiekNietGemeten =>
      "Non mesuré";
  @override
  String get grafiekToonTabel =>
      "Afficher en tableau";
  @override
  String get grafiekVerbergTabel =>
      "Masquer le tableau";
  @override
  String get grafiekKTijd =>
      "Heure";
  @override
  String get grafiekKDag =>
      "Jour";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Mesuré par votre $bron à $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Tant que la compensation s’applique, l’heure ne fait pas gagner d’argent."
        : "Tant que la compensation s’applique, consommer vous-même ne vaut que les frais d’injection\u00A0: ${approx(kosten)} par kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu À partir de $vanaf, consommer vous-même vaut ${approx(later)} par kWh de plus qu’injecter.";
  }
  @override
  String opDag(int weekday) => const ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Votre téléphone bloque les notifications de SunMoment.";
  @override
  String get betalingNogVerwerkt => "Votre paiement est encore en cours de traitement. Cela peut prendre un moment.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Inutile de payer à nouveau. Plus tard, touchez « $opnieuwKijken ».";
  @override
  String get opnieuwKijken => "Vérifier à nouveau";
  @override
  String get winkelBezig => "En cours, un instant…";
  @override
  String get terugbetaaldTekst => "La version complète est désactivée\u00A0: la boutique n’affiche plus votre achat. Cela arrive après un remboursement, ou si la boutique est connectée avec un autre compte.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Aujourd’hui, l’heure n’a plus d’importance.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Pas cher demain\u00A0: $venster.";
  @override
  String get geenWeerbericht => "Pas de prévisions";
  @override
  String get geenWeerberichtTekst => "Dès que la prévision sera de nouveau disponible, vous verrez votre moment.";
  @override
  String get meldTochThuistijd => "Prévenir quand même, à l’heure de chez moi";
  @override
  String meldingenTijdThuis(String plaats) => "Les notifications arrivent à l’heure de $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "À partir de demain, votre batterie sera juste. Faites plutôt la lessive aujourd’hui." : "À partir de demain, votre batterie sera juste.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "À partir de demain\u00A0: $woord jusqu’à ${weekdagLang(weekday)} inclus.";
  @override
  String get zonKomtNietOp => "Le soleil ne se lève pas ici ces jours-ci.";
  @override
  String get gebruikGoedkopeUren => "Utilisez les heures creuses.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Attendez demain." : "Attendez ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Il faut le faire aujourd’hui\u00A0? $venster." : "Il faut le faire demain\u00A0? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen jours gratuits, puis un seul paiement si vous le souhaitez.";
  @override
  String get kiesEerstPlaats => "Choisissez d’abord votre ville.";
  @override
  String get kiesPlaatsUitLijst => "Touchez votre ville dans la liste.";
  @override
  String get zonVoorbijVandaag => "Plus de soleil à attendre aujourd’hui.";
  @override
  String get zonnigsteUrenVoorbij => "Les heures les plus ensoleillées du jour sont passées.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Encore $days jour gratuit', other: 'Encore $days jours gratuits');
  @override
  String get weerKort => "Météo\u00A0: service météo allemand (DWD)";
  @override
  String get prijsRedenMinstDuur => "Le moment le moins cher qui convient.";
  @override
  String get jaMeldHetMe => "Oui, prévenez-moi";
  @override
  String get eenPrijsAnders =>
      "Un autre contrat\u00A0? Modifiez-le ici.";
  @override
  String get alElders => "Déjà SunMoment ailleurs\u00A0?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Le moins cher";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Avez-vous ce tarif\u00A0: $naam\u00A0? Moins cher\u00A0: $uren.";
  @override
  String get landVraagDureUren =>
      "L’électricité vous coûte-t-elle plus cher à heures fixes\u00A0?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Moins de soleil demain.";
  @override
  String get rekenhulpTitel => "Que vaut votre propre électricité\u00A0?";
  @override
  String get rekenhulpUitleg => "Indiquez ce que coûte un kWh du réseau et ce que vous recevez pour un kWh injecté. Vous voyez alors ce que vaut un kWh de votre propre toit.";
  @override
  String get zelfGebruikGeenWinst => "Avec votre tarif, consommer vous-même ne rapporte rien. L’heure ne compte pas.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Ici, le courant solaire que vous injectez rapporte plus. Vos appareils sont donc placés aux heures les moins chères, pas au soleil.";
  @override
  String get boilerOpPrijs =>
      "Eau chaude\u00A0: laissez-la chauffer aux heures les moins chères, pas au soleil. Le courant solaire que vous injectez rapporte plus.";
  @override
  String get zonGelijkPrijsTelt =>
      "Ici, le courant solaire que vous injectez rapporte au moins autant. Vos appareils sont donc placés aux heures les moins chères, pas au soleil.";
  @override
  String get boilerOpPrijsGelijk =>
      "Eau chaude\u00A0: laissez-la chauffer aux heures les moins chères, pas au soleil. Le courant solaire que vous injectez rapporte au moins autant.";
  @override
  String get zonAllesVerkocht =>
      "Tout votre courant solaire est vendu. Ce que vous consommez chez vous vient du réseau. L’heure ne compte pas pour votre facture.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Ici, le courant que vous injectez rapporte plus que ne coûte le courant du réseau. Lancez plutôt vos appareils quand le soleil n’est pas sur vos panneaux, par exemple après le coucher du soleil${rond == null ? '' : ' (vers $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Plutôt après le coucher du soleil';
  @override
  String autoMorgenZon(String kwh) =>
      "Demain, votre toit donnera environ $kwh\u00A0kWh à la voiture. Cette nuit, chargez seulement ce dont vous avez besoin demain matin.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "vélo électrique", 'laptop' => "ordinateur portable", 'phone' => "téléphone ou batterie externe", 'tools' => "batteries d’outils", 'mower' => "robot tondeuse", _ => id };
  @override
  String get kleineApparatenVraag => "Qu’aimez-vous recharger à l’énergie solaire\u00A0?";
  @override
  String get kleineApparatenUitleg => "L’écran Aujourd’hui vous montre alors quand vos panneaux en donnent assez. La puissance de chaque chargeur est une estimation.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "De $van à $tot, vos panneaux donnent assez pour\u00A0: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit solaire de balcon";
  @override
  String get salderenKlopt => "C’est exact";
  @override
  String get salderenAnders => "Chez moi, c’est différent";
  @override
  String get salderenToch => "Vous voulez quand même profiter de votre propre soleil\u00A0?";
  @override
  String get salderenDagzinAan => "Afficher le meilleur moment";
  @override
  String get huisgenootVraag => "Vous vivez à plusieurs\u00A0? Reliez les personnes de votre foyer\u00A0: chacun voit ce qui tourne déjà.";
  @override
  String get autoThuisVraag => "Quand la voiture est-elle à la maison en journée\u00A0?";
  @override
  String get autoAlleenWeekend => "Seulement le week-end";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Peu de soleil aujourd’hui. Attendez $dag." : "Peu de soleil demain. Attendez $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculé sans batterie domestique. Vous en avez une\u00A0? Ajoutez-la dans $waar.";
  @override
  String salderenZin(String plaats) =>
      "À $plaats, vous avez en général la compensation\u00A0: ce que vous injectez est déduit de ce que vous consommez. L’heure change alors peu votre facture.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Quand voulez-vous être prévenu\u00A0?';
  @override
  String get wanneerOchtend => 'Le matin';
  @override
  String get wanneerAvond => 'La veille au soir';
  @override
  String get wanneerMoment => 'Au bon moment';
  @override
  String get wanneerAllebei => 'Le matin et la veille au soir';
  @override
  String get wanneerMomentUitleg => 'La notification arrive quand l’appareil doit démarrer.';
  @override
  String get kanaalDag => 'Notification du jour';
  @override
  String get kanaalDagUitleg => 'Le meilleur moment pour vos appareils';
  @override
  String get stilVraag => 'L’app s’est faite discrète, car vous ne l’ouvriez plus. Étiez-vous en déplacement\u00A0?';
  @override
  String get stilTerug => 'Oui, je suis de retour';
  @override
  String get stilGeen => 'Je préfère ne pas recevoir de notifications';
  @override
  String get ietsAnders => 'Autre chose\u00A0?';
  @override
  String get balkonsetTelt => 'Un kit solaire de balcon compte aussi.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Peu de soleil aujourd’hui. Heures creuses\u00A0: $venster.' : 'Peu de soleil demain. Heures creuses\u00A0: $venster.';
  @override
  String get proefVoorbijGrijs => 'Votre essai est terminé. Aujourd’hui, vous ne manquez rien\u00A0: il y a peu de soleil.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Soleil $window.';
  @override
  String redenWisselend(String window) => 'Soleil et nuages\u00A0: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Vous le réglez plus tard\u00A0? Choisissez le réglage qui le fait démarrer vers $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Faites-le démarrer vers $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Vous ne savez pas quel départ différé a votre appareil. L’app indique l’heure à laquelle il doit démarrer.';
  @override
  String regelTimerAanname(String uren) =>
      'L’app suppose un départ différé qui va jusqu’à $uren à l’avance au maximum.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Plus';
  @override
  String get grpPlaatsPanelen => 'Lieu et panneaux';
  @override
  String get grpMeldingenThuis => 'Notifications et présence';
  @override
  String get tipsTitel => 'Conseils';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Ici, votre courant solaire vous est payé plus cher que ne coûte le courant du réseau. Le consommer vous-même ne rapporte alors rien. C’est pourquoi l’app n’affiche pas de montant.';
  @override
  String get maandBlokken =>
      'Ici, votre prix dépend de la quantité de courant que vous utilisez par mois, pas de l’heure.';
  @override
  String get gratisTot24Kwh =>
      'Pendant ces heures, 24\u00A0kWh par jour au plus sont gratuits. Au-delà, vous payez le tarif le moins cher des autres heures. Vérifiez votre contrat.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Vous êtes encore en compensation jusqu’en $jaar. D’ici là, l’horaire change peu votre facture. Ensuite\u00A0: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Vous êtes encore en compensation jusqu’en $jaar. Indiquez, dans «\u00A0$tariefTerugKort\u00A0», ce que votre fournisseur paie par kWh pour le courant que vous injectez. Cela compte à partir de $jaar. Vous ne savez pas\u00A0? Laissez le champ vide.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} consommés";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Dont $kwh en plus grâce à l’horaire";
  @override
  String waaromGebruikt(String kwh) =>
      "Ce cycle consomme $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Si vous l’allumez maintenant, il tourne entièrement au soleil."
      : pct >= 50
          ? "Si vous l’allumez maintenant, il tourne en grande partie au soleil."
          : "Si vous l’allumez maintenant, il tourne en partie au soleil.";
  @override
  String get faqTitel =>
      "Questions fréquentes";
  @override
  String get faqNietErbij =>
      "Votre question n’y est pas\u00A0? Envoyez-nous un message.";
  @override
  String get faqAlleenEngels =>
      "Pour l’instant, ces réponses sont en anglais.";
  @override
  String get aannameThuis =>
      "L’app suppose que quelqu’un est à la maison en journée.";
  @override
  String kloptNietPad(String a, String b) =>
      "Ce n’est pas le cas\u00A0? Modifiez-le dans $a → $b.";
  @override
  String get perWeekAanname =>
      "Ce sont des valeurs habituelles\u00A0; vous ne les avez pas saisies vous-même. Ce n’est pas ça\u00A0? Touchez «\u00A0$voorstelAanpassen\u00A0».";
  @override
  String get perWeekUitleg =>
      "Avec ces nombres, l’app choisit pour chaque appareil les jours les plus ensoleillés de la semaine. Le plan du jour ne change pas. Un tiret (–) signifie\u00A0: pas encore de nombre, donc pas de proposition pour cet appareil.";
  @override
  String get tijdAanpassen =>
      "Modifier l’heure";
  @override
  String get anderMoment =>
      "Lancé à un autre moment";
  @override
  String get anderMomentUitleg =>
      "Choisissez l’heure. L’app compte le soleil de ce moment.";
  @override
  String dagMeesteZon(String venster) =>
      "Le plus de soleil vers $venster.";
  @override
  String get dagPlanKomt =>
      "Le plan avec les heures arrive la veille, sous «\u00A0$morgen\u00A0».";
  @override
  String get zonKaartWaarom =>
      "Sans panneaux, le soleil ne change rien à votre facture. L’app ne sait pas s’il va pleuvoir.";
  @override
  String get plaatsGeenPostcode =>
      "La recherche par code postal n’est pas possible. Tapez le nom de votre ville, ou d’une ville plus grande à proximité.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat\u00A0: sur un toit plat, inclinés sur un châssis. $dakPlatLiggend\u00A0: les panneaux sont vraiment posés à plat.";
  @override
  String widgetStart(String tijd) =>
      "début $tijd";
  @override
  String get eenHuisgenoot =>
      "quelqu’un du foyer";
  @override
  String get terugOpDieTelefoon =>
      "Seul ce téléphone peut l’annuler.";
  @override
  String get zelfInvullen =>
      "Non, je remplis moi-même";
  @override
  String get proefAppleVraagt =>
      "Apple vous demandera ensuite de confirmer un achat gratuit. Cela ne vous coûte rien.";
  @override
  String proefStartIosLater(int dagen) =>
      "Sur iPhone et iPad, vous lancez l’essai vous-même, avec le bouton «\u00A0${proefStartKnop(dagen)}\u00A0» dans $instellingen → $volledigTitel. Rien n’est jamais débité automatiquement.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Écrivez-nous via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Voir la version complète";
  @override
  String get typJePlaats =>
      "Tapez votre ville";
  @override
  String get geenGpsRegel =>
      "L’app ne demande pas votre position. Tapez simplement votre ville.";
  @override
  String get huisgenootStart =>
      "Quelqu’un du foyer a déjà SunMoment\u00A0? Scannez ou collez le code";
  @override
  String get huisgenootStartGeen =>
      "La liaison est faite. Les réglages de votre foyer ne sont pas encore là. Répondez aux questions ici.";
  @override
  String get huisgenootStartOffline =>
      "Pas d’internet. Réessayez plus tard, ou répondez vous-même aux questions.";
  @override
  String herinnerMeOm(String tijd) =>
      "Me le rappeler à $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Vous recevrez une notification à $tijd.";
  @override
  String get gewoneDagLabel =>
      "Pas de prévision météo\u00A0: voici une journée ordinaire à cette période de l’année.";
  @override
  String get verwachtingTeOud =>
      "Votre dernière prévision date de plus de trois jours\u00A0: elle n’est plus utilisée.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Départ différé sur $uren · fini vers $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Départ différé sur $uren · démarre vers $tijd";
  @override
  String get andersMenu =>
      "Autre heure";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Pas de notification aujourd’hui\u00A0: c’est normal. Un jour avec assez de soleil, l’app vous fera de nouveau signe."
          : "Pas de notification aujourd’hui\u00A0: c’est normal. L’app vous fera de nouveau signe le premier jour avec assez de soleil. Prévu\u00A0: $dag.";
  @override
  String get exportWeetJe =>
      "Savez-vous combien d’électricité vous avez injectée l’an dernier\u00A0? L’app calcule alors plus précisément.";
  @override
  String get invullen =>
      "Renseigner";
  @override
  String get welkomKlein =>
      "Pas de compte · quelques questions courtes";
  @override
  String get instellingenBewaard =>
      "Vos réglages sont enregistrés.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Vers cette heure, beaucoup de soleil arrive sur vos panneaux. Ce cycle tourne alors ${bijnaAlles ? 'presque entièrement' : 'en grande partie'} avec votre propre électricité.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Il me manque (mettez un x entre les crochets)\u00A0:\n[ ] les prix horaires dans mon pays\n[ ] charger la batterie domestique depuis le réseau\n[ ] autre chose\u00A0:\n";
  @override
  String get huisNogEenTelefoon =>
      "Relier un autre téléphone";
  @override
  String get huisWatGedeeld =>
      "Qu’est-ce qui est partagé\u00A0?";
  @override
  String get huisTelefoonNaam =>
      "Comment s’appelle ce téléphone\u00A0?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Seul votre foyer voit ce nom. Par exemple\u00A0: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Relié avec\u00A0: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Encore à faire sur ce téléphone";
  @override
  String get nieuweTelefoonUitleg =>
      "Quelques éléments ne sont pas dans le fichier. Réglez-les ici.";
  @override
  String get nieuweTelefoonHuis =>
      "Votre foyer était relié\u00A0? Si vous le pouvez encore, dissociez d’abord votre ancien téléphone. Reliez ensuite ce téléphone.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Relier ce téléphone";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "À partir du ${datumKort(eind)}, vous recevez moins pour l’électricité que vous injectez. C’est là que cette app vous aide le plus.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Aujourd’hui' : 'Demain'} $venster, l’électricité est bien plus chère que d’habitude.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Aujourd’hui' : 'Demain'}, l’heure change peu de chose.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Entre $van et $tot, injecter vous coûte de l’argent. Consommez alors le plus possible vous-même.";
  @override
  String get uurWilIk =>
      "Dites-nous que vous le voulez";
  @override
  String get contractCheckAuto =>
      "La voiture n’est pas comptée. C’est sans doute elle qui fait la plus grande différence chez vous.";
  @override
  String get contractCheckGroot =>
      "La batterie domestique et la pompe à chaleur ne sont pas comptées. Le résultat ne porte que sur le lave-linge, le lave-vaisselle et le sèche-linge.";
  @override
  String get tariefStaatOp =>
      "C’est sur votre facture annuelle.";
  @override
  String tariefResultaat(String gap) =>
      "Consommer vous-même vaut maintenant ${approx(gap)} par kWh de plus qu’injecter.";
  @override
  String get exportPerUur =>
      "Je reçois un prix différent chaque heure pour ce que j’injecte";
  @override
  String get exportPerUurUitleg =>
      "L’app compte alors, heure par heure, avec le prix de marché. Elle ne connaît pas les frais ou suppléments de votre fournisseur\u00A0: le montant est une estimation. Vous recevez un prix fixe pour ce que vous injectez\u00A0? Laissez alors cette option désactivée.";
  @override
  String get uurTerugGeenBedrag =>
      "Vous recevez un prix différent chaque heure pour ce que vous injectez. L’app ne peut calculer le montant que pour aujourd’hui, avec les prix du jour et votre propre prix par kWh. C’est pourquoi vous voyez ici des kWh et pas de montant.";
  @override
  String somUurTerug(String gap) =>
      "Vous recevez un prix différent chaque heure pour ce que vous injectez. L’app compare avec un moment ordinaire de la journée : votre propre prix, en moyenne sur la journée, moins le prix de marché pendant les heures ensoleillées, pondéré selon le soleil à ce moment-là. Aujourd’hui, cela fait $gap par kWh. L’app ne connaît pas les frais d’injection de votre fournisseur.";
  @override
  String get tariefKostenHoe =>
      "Comment payez-vous les frais d’injection\u00A0?";
  @override
  String get tariefKostenPerKwh =>
      "Par kWh";
  @override
  String get tariefKostenVast =>
      "Montant fixe par mois ou par tranche";
  @override
  String get tariefKostenVastUitleg =>
      "L’app ne compte pas un montant fixe par cycle\u00A0: une lessive au soleil n’y change rien. Injecter moins peut toutefois vous faire passer dans une tranche plus basse.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Le reste (${approxKwh(kwh)}) vient du réseau." : "Le reste (${approxKwh(kwh)})\u00A0: de $from à $to.";
  @override
  String get autoOp1FaseMeer =>
      "En monophasé, une plus grande part vient de votre toit.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Voiture\u00A0: il reste peu de soleil ${today ? 'aujourd’hui' : 'demain'}. Vous devez quand même recharger\u00A0? Les heures les plus ensoleillées vont de $from à $to.";
  @override
  String get ampMinUitleg =>
      "Vous ne pouvez pas baisser le courant de charge\u00A0? Choisissez alors le même que ci-dessus.";
  @override
  String get autoDeelsNet =>
      "Une partie vient du réseau.";
  @override
  String get autoZelf =>
      "Oui, ma borne s’en charge elle-même";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Eau chaude\u00A0: réglez le programme d’eau chaude de votre pompe à chaleur sur $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Choisi par l’app\u00A0: un jour avec des prévisions, la température compte. À partir de 18\u00A0°C, l’app ne compte rien\u00A0; en cas de gel, toute la puissance\u00A0; entre les deux, une partie.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "La voiture est quand même à la maison\u00A0? Alors de $from à $to à $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Votre batterie\u00A0: ce soir ${approxKwh(kwh)}${ochtend ? ', assez jusqu’au matin' : tot == null ? '' : ', assez jusqu’à ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Votre batterie est pleine vers $tijd. Ensuite, votre surplus solaire est injecté dans le réseau\u00A0: c’est le meilleur moment pour vos appareils.";
  @override
  String get accuVangtAlles =>
      "Votre batterie ne se remplit pas et absorbe tout. L’heure compte alors peu.";
  @override
  String accuNietVol(String kwh) =>
      "Votre batterie ne se remplit pas\u00A0: votre soleil y met ${approxKwh(kwh)}. Ce que vous lancez en journée vient directement de votre toit.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Votre voiture et votre chauffe-eau prennent d’abord ${approxKwh(kwh)} de soleil. Cela ne va pas dans votre batterie."
          : car
              ? "Votre voiture prend d’abord ${approxKwh(kwh)} de soleil. Cela ne va pas dans votre batterie."
              : "Votre chauffe-eau prend d’abord ${approxKwh(kwh)} de soleil. Cela ne va pas dans votre batterie.";
  @override
  String get omvormerGrens =>
      "Votre onduleur fournit au plus";
  @override
  String get omvormerGrensUitleg =>
      "Vide = pas de limite. La puissance est indiquée sur l’onduleur ou dans son app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "C’est beaucoup plus que vos panneaux réunis ($panels). Le chiffre est-il juste\u00A0? Une faute de frappe compte dans chaque prévision.";
  @override
  String omvormerVeelMinder(String panels) =>
      "C’est beaucoup moins que vos panneaux réunis ($panels). Le chiffre est-il juste\u00A0? L’app ne compte alors jamais plus par journée ensoleillée.";
  @override
  String get basisVerbruik =>
      "Votre maison consomme toujours environ";
  @override
  String leegIsAanname(String v) =>
      "Vide = $v (choisi par l’app).";
  @override
  String get avondVerbruik =>
      "Votre maison consomme le soir environ";
  @override
  String get boilerVermogen =>
      "Puissance de votre chauffe-eau";
  @override
  String get ogWegVerbruik =>
      "En mon absence, par jour";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Entre $van et $tot, votre kit fournit ${approx(watt)} de plus que ce que consomme votre maison. Bon moment pour recharger ou faire tourner un appareil de $watt au plus.";
  @override
  String get balkonAllesZelf =>
      "Ce que votre kit fournit aujourd’hui, votre maison l’utilise déjà elle-même (frigo, box internet). Vous n’avez rien à planifier pour cela.";
  @override
  String get aannamesTitel =>
      "Avec quoi l’app calcule-t-elle\u00A0?";
  @override
  String get aannameEigen =>
      "Choisi par l’app";
  @override
  String get aannameZelf =>
      "Saisi dans l’app";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Votre maison sans appareils\u00A0: $thuis quand quelqu’un est là, $weg quand il n’y a personne et la nuit.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Onduleur\u00A0: pas de limite saisie. L’app calcule avec la puissance de vos panneaux." : "Onduleur\u00A0: au plus $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "${percent(pct)} du courant de vos panneaux se perd dans les câbles, l’onduleur et la saleté sur les panneaux. C’est la valeur standard de PVGIS (Commission européenne).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Chauffe-eau\u00A0: $kw kW, $duur par jour.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit solaire de balcon\u00A0: pas de puissance saisie. L’app calcule avec $watt. C’est la limite pour les kits balcon, pas la puissance de votre propre kit."
          : "Kit solaire de balcon\u00A0: au plus $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Ici, votre kit peut fournir $watts watts au plus au total.";
  @override
  String get stekkerRegelsVerschilt =>
      "La puissance autorisée et le droit de le brancher vous-même varient selon le pays.";
  @override
  String get stekkerRegelsKnop =>
      "Voir les règles là où vous habitez";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit solaire de balcon\u00A0: pas de puissance saisie. L’app calcule avec $watt${usual ? ', la taille habituelle' : ''}. La puissance autorisée varie selon le pays.";
  @override
  String get aannameBron =>
      "Chiffre avec une source";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "À la maison en journée\u00A0: ${overdag == null ? 'cela varie selon le jour' : overdag ? 'oui' : 'non'}.${terug == null ? '' : " De retour vers $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "L’app compte un cycle de lave-vaisselle pour environ $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "L’app compte un cycle de sèche-linge pour environ $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Le lien ne s’est pas ouvert. L’adresse est maintenant dans votre presse-papiers.";
  @override
  String get controleTitel =>
      "Comment vérifier vous-même";
  @override
  String get controleOpbrengst =>
      "Production du jour\u00A0: comparez avec l’app de votre onduleur.";
  @override
  String get controleNet =>
      "Moins d’injection\u00A0: regardez l’index de votre compteur.";
  @override
  String get controleBesparing =>
      "Économie\u00A0: c’est une estimation. Vous ne pouvez pas la mesurer.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Ce que vous changez ici est enregistré tout de suite.';
  @override
  String get planVerandertVraag =>
      'Votre plan va changer. Continuer\u00A0?';
  @override
  String get doorgaanKnop =>
      'Continuer';
  @override
  String gewijzigd(String wat) =>
      'Modifié\u00A0: $wat';
  @override
  String get ongedaanGemaakt =>
      'Annulé.';
  @override
  String get paneelMinder =>
      'Un panneau de moins';
  @override
  String get paneelMeer =>
      'Un panneau de plus';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat\u00A0: une fois de moins par semaine';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat\u00A0: une fois de plus par semaine';
  @override
  String get anderDakVraag =>
      'Un autre toit aussi\u00A0?';
  @override
  String get anderDakJa =>
      'Oui, autre toit';
  @override
  String get zelfdePanelen =>
      'Non, mêmes panneaux';
  @override
  String get vorigeInstellingenTerug =>
      'Remettre les réglages précédents';
  @override
  String get vorigeInstellingenUitleg =>
      'Vous retrouvez les réglages d’avant la reprise. C’est possible pendant 24 heures.';
  @override
  String get terugzetten =>
      'Remettre';
  @override
  String get allesWissen =>
      'Tout effacer et recommencer';
  @override
  String get nietAllesGewist =>
      'Tout n’a pas pu être effacé. Réessayez.';
  @override
  String get allesWissenUitleg =>
      'Vos réglages et vos économies sur ce téléphone seront effacés. Votre achat reste.';
  @override
  String get wissenKnop =>
      'Effacer';
  @override
  String get nlVoorlichting =>
      'information néerlandaise aux consommateurs';
  @override
  String get woordenlijstTitel =>
      'Lexique';
  @override
  String get paarDagenWeg =>
      'Je pars quelques jours…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Compensation (net metering)',
            'L’électricité que vous injectez est déduite de celle que vous prélevez sur le réseau.'),
        ('Frais d’injection',
            'Frais que votre fournisseur compte pour l’électricité que vous injectez.'),
        ('Wc et kWc',
            'Watt-crête\u00A0: ce qu’un panneau donne lors d’un test standard, en plein soleil (1\u00A0000\u00A0W/m², 25\u00A0°C). Dehors, c’est en général un peu moins, et parfois plus par temps froid et clair. 1\u00A0kWc = 1\u00A0000\u00A0Wc.'),
        ('Onduleur',
            'Le boîtier qui rend l’électricité de vos panneaux utilisable dans la maison.'),
        ('Tarif capacitaire',
            'Vous payez aussi pour votre pic de consommation, pas seulement pour le total.'),
        ('Contrat dynamique',
            'Le prix de votre électricité change chaque heure ou quart d’heure, avec le prix de marché.'),
        ('Rachat',
            'Ce qu’on vous paie par kWh que vous injectez dans le réseau.'),
        ('Cycle',
            'Une utilisation d’un appareil, par exemple une lessive.'),
        ('Votre soleil',
            'L’électricité de vos propres panneaux, consommée tout de suite chez vous.'),
        ('Prix de marché',
            'Le prix de l’électricité à la bourse, sans taxes et sans les frais de votre fournisseur.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Le soleil est de retour';
  @override
  String get meldingenUit => 'Les notifications sont désactivées';
  @override
  String get hulpTandwiel =>
      'Ici, «\u00A0Paramètres\u00A0» désigne les paramètres de votre téléphone (la roue dentée), pas ceux de SunMoment.';
  @override
  String get hulpLaatZien =>
      'Vous n’y arrivez pas\u00A0? Montrez cet écran à quelqu’un qui vous aide.';
  @override
  String get hulpAndereTelefoons => 'Autres téléphones';
  @override
  String get testNietGezien => 'Vous ne l’avez pas vue\u00A0?';
  @override
  String get watTeldeMee => 'Ce qui a été compté';
  @override
  String get weggehaald => 'Supprimé';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} venant de votre ${balkon ? 'kit solaire de balcon' : 'toit'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} en plus venant de votre ${balkon ? 'kit solaire de balcon' : 'propre toit'} grâce à cet horaire";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Ce cycle reçoit ${approxKwh(kwh)} de votre ${balkon ? 'kit solaire de balcon' : 'toit'} : ${approxPercent(pct)} de ce qu’il consomme.";
  @override
  String waaromTijdstip(String kwh) =>
      "La différence, ${approxKwh(kwh)}, vient en plus grâce à l’horaire. Elle compte comme économie.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Ces cycles consomment ${approxKwh(kwh)} sur les ${withKwh(over)} qui restent.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Prévu ${isToday ? 'aujourd’hui' : 'demain'} : ${approxKwh(kwh)} venant de votre kit solaire de balcon";
  @override
  String get batterijNietOplost =>
      "Ce que votre batterie ne règle pas\u00A0: une fois qu’elle est pleine, le reste part vers le réseau. Par temps gris, elle ne se remplit pas ; c’est alors le soleil direct qui compte. Et un gros cycle le soir la vide avant la nuit.";
  @override
  String get batterijNetLaden =>
      "L’app ne tient pas encore compte de la charge depuis le réseau.";
  @override
  String get batterijNetLadenStand =>
      "Elle se charge la nuit depuis le réseau\u00A0? Indiquez alors le matin son niveau, sous «\u00A0$accuStandVraag\u00A0».";
  @override
  String get accuBruikbaarHulp =>
      "Dans l’app de votre batterie, cela s’appelle souvent réserve. Réserve de ${percent(10)}\u00A0? Choisissez ${percent(90)}. La taille est déjà la partie utilisable\u00A0? Choisissez ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Plus sur votre batterie";
  @override
  String get onlineThuisnetwerk =>
      "L’app lit vos appareils connectés dans votre propre réseau domestique, tant que l’app est ouverte. Cela ne passe pas par Internet. C’est pourquoi cela n’apparaît pas dans cette liste.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batterie" : "batterie ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "vide";
  @override
  String ogTegelLaagst(int pct) =>
      "au plus bas ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "vers $tijd";
  @override
  String ogRendement(int pct) =>
      "De ce qui entre dans votre batterie, environ ${percent(pct)} ressort. Ce chiffre vient d’un fabricant de batteries au lithium (Tesla Powerwall 3, fiche technique 2023).";
  @override
  String ogRendementLood(int pct) =>
      "De ce qui entre dans votre batterie au plomb, environ ${percent(pct)} ressort. Ce chiffre vient d’une étude pour le ministère américain de l’Énergie (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Choisi par l’app : sans soleil, votre maison consomme $avondKw\u00A0kW le soir et $nachtKw\u00A0kW la nuit.${warmtepompKw == null ? '' : " Votre pompe à chaleur s’y ajoute aussi après le soleil : environ $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Avec votre batterie domestique, compte comme économie : ce que votre maison prend en moins sur le réseau par rapport au même cycle à un moment ordinaire (un départ entre $van et $tot). L’app le calcule par demi-heure, batterie comprise.";
  @override
  String get geldBatterijOnbekend =>
      "Vous avez une batterie domestique, mais l’app ne connaît pas sa taille. Il n’y a donc pas de montant ici. Indiquez la taille dans $instellingen → $grpPlaatsPanelen → $grpDak ; l’app comptera alors avec votre batterie.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Pas besoin";
  @override
  String timerZetVanaf(String tijd) =>
      "Réglez le départ différé à partir de $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Rien à faire pour l’instant. Vous recevrez une notification à $tijd.";
  @override
  String get landGewijzigdPrijzen =>
      "Pays modifié. Vos prix ont été effacés.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Cette traduction n’a pas encore été relue. Une erreur\u00A0? Signalez-la.';
  @override
  String get nogNietNagekeken => 'pas encore relue';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Tout compris, vous payez alors $prijs par kWh en moyenne.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Tout compris, vous recevez alors de l’argent\u00A0: $prijs par kWh en moyenne.";
  @override
  String get autoNaApparaten =>
      "Lancez la recharge quand vos autres appareils ont fini, pas en même temps.";
  @override
  String get uurprijsGeenBedrag =>
      "Avec des prix horaires, un kWh vaut autre chose à chaque heure. L’app ne connaît pas encore ces prix pour votre région. Vous voyez donc des kWh et pas de montant.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Votre prix pendant le cycle, tout compris\u00A0: $prijs par kWh en moyenne. À un moment ordinaire ($van–$tot) ce jour-là\u00A0: $gewoon en moyenne.";
  @override
  String get tipEigenDroger =>
      "Calculé avec votre sèche-linge (voir $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Avec des panneaux, l’app planifie sur votre propre soleil\u00A0: aux heures ensoleillées, votre propre électricité est la moins chère. Les jours gris, regardez dans l’app de votre fournisseur.";
  @override
  String get uurGeenLeverancier =>
      "Pour les heures creuses, regardez dans l’app de votre fournisseur.";
  @override
  String get uurKiesZelf =>
      "Choisir moi-même mes heures creuses";
  @override
  String get salderenGestoptTitel =>
      "La compensation est terminée";
  @override
  String get salderenGestoptTekst =>
      "L’électricité solaire que vous utilisez vous-même vaut désormais plus que celle que vous injectez. Saisissez votre nouveau tarif de rachat et vos frais d’injection\u00A0: le montant sera juste.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Jours de votre essai où l’app avait un plan pour vous : $dagen. Vous n’avez encore validé aucun cycle. Aucune économie n’a donc été comptée.";
  @override
  String get nooitVanzelf =>
      "Vous n’avez rien à faire. Rien n’est jamais débité automatiquement.";
  @override
  String get koopGratisDal =>
      "Reste gratuit : les heures creuses du jour.";
  @override
  String koopVia(String winkel) =>
      "Vous payez une seule fois, via $winkel. Aucun renouvellement automatique.";
  @override
  String get proefWinkelWeg =>
      "L’App Store ne répond pas pour l’instant. L’essai ne peut donc pas encore démarrer. Vérifiez votre connexion Internet et assurez-vous que votre compte est connecté à l’App Store.";
  @override
  String get herstelNogNiets =>
      "Aucun achat trouvé pour l’instant. Réessayez dans une minute. Vérifiez aussi que le compte connecté est celui de l’achat.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Quels appareils, et quel départ différé\u00A0?";
  @override
  String get toonMijnPlan =>
      "Afficher mon plan";
  @override
  String get timerKlaarOverUitleg =>
      "Vous choisissez dans combien d’heures le programme est terminé.";
  @override
  String get timerStartOverUitleg =>
      "Vous choisissez dans combien d’heures le programme commence.";
  @override
  String get timerEindtijdUitleg =>
      "Vous choisissez l’heure à laquelle le programme est terminé.";
  @override
  String get timerGeenUitleg =>
      "Vous lancez la machine vous-même. L’app vous dit à quelle heure.";
  @override
  String get timerHulpKnop =>
      "Comment le voir sur ma machine\u00A0?";
  @override
  String get timerHulpTitel =>
      "Comment régler le départ différé\u00A0?";
  @override
  List<String> get timerHulpStappen => [
        "Remplissez la machine et choisissez le programme.",
        "Appuyez sur la touche avec la petite horloge, jusqu’à ce que le chiffre corresponde à ce que dit l’app.",
        "Appuyez sur départ. La machine attend et démarre toute seule. Touchez ensuite «\u00A0$timerGezet\u00A0» dans l’app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Pour le reconnaître\u00A0: vous ne pouvez pas choisir moins de temps que la durée du programme. Si vous choisissez 3 heures, il est terminé dans 3 heures.";
  @override
  String get timerHerkenStartOver =>
      "Pour le reconnaître\u00A0: pouvez-vous choisir moins de temps que la durée du programme, par exemple 1 heure\u00A0? Alors c’est ce type. Si vous choisissez 3 heures, il commence dans 3 heures.";
  @override
  String get timerHulpMerk =>
      "Chaque marque a son nom\u00A0: départ différé, fin différée, heure de fin, fin dans. Un doute\u00A0? Regardez la notice de votre machine.";
  @override
  String get zoLaten =>
      "Laisser ainsi";
  @override
  String get geenMeldingen =>
      "Non, pas de notifications";
  @override
  String get meldingenLaterAan =>
      "Toujours possible dans $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Voulez-vous une notification le matin pour cela\u00A0?";
  @override
  String get plaatsTypHint =>
      "Tapez les premières lettres";
  @override
  String get plaatsNietGevonden =>
      "Votre village n’est pas dans la liste\u00A0? Choisissez la ville plus grande la plus proche. C’est assez précis.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name : rien à faire ce soir. Réglez le départ différé demain matin.';
  @override
  String get testMeldingKnop => 'Envoyer une notification d’essai';
  @override
  String testMeldingTitel(String titel) => 'Exemple : $titel';
  @override
  String get testMeldingUitleg =>
      'Ceci est un essai : voici à quoi ressemble votre notification du matin.';
  @override
  String get testMeldingGestuurd =>
      'Notification d’essai envoyée. Vous ne la voyez pas ? Regardez « $hulpMelding ».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'La notification d’essai n’a pas pu être envoyée.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Présence et absences";
  @override
  String get stilleUrenTitel =>
      "Pas de planification pendant votre sommeil";
  @override
  String stilleUrenTijden(String from, String to) =>
      "De $from à $to.";
  @override
  String get thuisKortIemand =>
      "Quelqu’un à la maison en journée";
  @override
  String get thuisKortWeg =>
      "Personne à la maison en journée";
  @override
  String thuisKortVanaf(String tijd) =>
      "À la maison dès $tijd";
  @override
  String get thuisKortPerDag =>
      "Selon le jour de la semaine";
  @override
  String get stilleUrenAanKort =>
      "pas pendant le sommeil";
  @override
  String wegKort(String datum) =>
      "absence jusqu’au $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · injection $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · injection $back · frais $cost";
  @override
  String warmtepompKort(String kw) =>
      "Pompe à chaleur\u00A0: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Au Danemark, l’app ajoute elle-même le tarif réseau de votre gestionnaire pour chaque heure. Ne le saisissez pas ici.";
  @override
  String get allInNettariefKies =>
      "Au Danemark, l’app ajoute le tarif réseau de votre gestionnaire pour chaque heure. Choisissez d’abord votre gestionnaire de réseau dans $instellingen → $stroomEnPrijs. D’ici là, vous ne voyez aucun montant.";
  @override
  String get meldingOplossen =>
      "Corriger";
  @override
  String get batterijVooraf =>
      'Votre téléphone limite l’utilisation de la batterie par cette app. Une notification peut alors arriver en retard ou pas du tout. Réglez l’utilisation de la batterie de l’app sur «\u00A0Non restreinte\u00A0».';
  @override
  String proefLaterStarten({required bool zon}) =>
      "Vous pouvez aussi commencer l’essai plus tard, quand le soleil sera de retour.${zon ? ' D’ici là, le moment le plus ensoleillé du jour reste gratuit.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Votre essai de $dagen jours n’a encore compté aucun cycle ni conseil : il y a eu peu de soleil.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Votre essai de $dagen jours n’a encore compté aucun cycle ni conseil.";
  @override
  String get thuisWisselt =>
      "Ça dépend du jour";
  @override
  String get thuisWisseltDagen =>
      "Touchez les jours où quelqu’un est à la maison en journée.";
  @override
  String get thuisWisseltMeer =>
      "Vous choisissez une heure pour chaque jour dans $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Plutôt pas la nuit\u00A0?";
  @override
  String get nieuwTijden =>
      "L’app choisit maintenant vos heures de départ avec plus de précision. Elles peuvent donc différer de vos habitudes.";
  @override
  String get nieuwOverdagWeg =>
      "Personne à la maison en journée ? L’app vous dit maintenant quoi faire avant de partir et quoi faire à votre retour.";
  @override
  String get nieuwAutoZon =>
      "Votre voiture reçoit maintenant plus souvent une heure de charge sur votre propre soleil.";
  @override
  String get nieuwLangApparaat =>
      "Une pompe de piscine, ou tout autre appareil qui tourne pendant des heures, reçoit maintenant les heures les plus ensoleillées.";
  @override
  String get nieuwTimerStap =>
      "Votre départ différé se règle par paliers de 2 ou 3 heures ? Vous pouvez maintenant l’indiquer dans vos appareils. Le conseil correspond alors à votre machine.";
  @override
  String get nieuwKoppelenZon =>
      "Nouveau\u00A0: connectez votre compteur, votre onduleur ou votre batterie domestique, le plus souvent sur votre propre wifi. L’app montre alors ce que vos panneaux produisent vraiment en ce moment et ce qui reste.";
  @override
  String get nieuwKoppelenAccu =>
      "Nouveau\u00A0: connectez votre onduleur ou votre batterie, le plus souvent sur votre propre wifi. L’app montre alors à quel point votre batterie est vraiment pleine en ce moment et ce que produisent vos panneaux.";
  @override
  String get nieuwKoppelenMeter =>
      "Nouveau\u00A0: connectez votre compteur intelligent sur votre propre wifi. L’app montre alors ce que votre maison prélève sur le réseau en ce moment. Lecture seule, seulement à la maison.";
  @override
  String get nieuwGrafieken =>
      "Nouveau sous «\u00A0$meerKnop\u00A0»\u00A0: $grafiekTitel. Vous y voyez ce que vos appareils connectés ont mesuré, aussi par jour.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nouveau sous «\u00A0$meerKnop\u00A0»\u00A0: $grafiekTitel. Vous y voyez les prix de l’électricité d’aujourd’hui, et ceux de demain dès qu’ils sont connus.";
  @override
  String get nieuwHuisgenoten =>
      "Le foyer se relie maintenant avec une invitation valable 10 minutes. Un téléphone déjà relié approuve le nouveau. Ensuite, vous partagez aussi les appareils connectés et ce qu’ils mesurent.";
  @override
  String get nieuwSleutels =>
      "Nouveau\u00A0: les clés de vos appareils peuvent aller dans votre sauvegarde, chiffrées avec une phrase secrète que personne d’autre ne connaît. Vous n’aurez alors pas à reconnecter vos appareils sur un nouveau téléphone.";
  @override
  String get nieuwJapan =>
      "Nouveau au Japon\u00A0: l’app connaît maintenant les prix de l’électricité de la JEPX pour votre région. Votre prix change chaque heure\u00A0? Choisissez alors «\u00A0$contractUur\u00A0».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Quelle est la taille de votre batterie domestique\u00A0?";
  @override
  String get accuWeetNiet =>
      "Je ne sais pas";
  @override
  String get accuZonderGrootte =>
      "Sans sa taille, l’app n’estime pas la soirée. La taille figure dans l’app ou le manuel de votre batterie.";
  @override
  String get accuHint =>
      "Indiquez la taille, et l’app estimera la soirée.";
  @override
  String get accuBruikbaar =>
      "Part utilisable";
  @override
  String get accuRendement => "Rendement charge et décharge (fiche technique)";
  @override
  String get accuVermogen =>
      "Charge et décharge, jusqu’à";
  @override
  String accuStandaard(String v) =>
      "Vous ne savez pas\u00A0? Laissez ainsi\u00A0: l’app compte alors avec $v.";
  @override
  String get accuStandVraag =>
      "Quel est son niveau maintenant\u00A0?";
  @override
  String accuStand(int pct, String tijd) =>
      "Niveau\u00A0: ${percent(pct)} (à $tijd). L’app compte à partir de là.";
  @override
  String get accuUitlegTitel =>
      "Comment l’app estime votre batterie";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "L’app compte par demi-heure.\n\nVotre batterie ne se charge qu’avec le soleil que votre maison et les appareils prévus n’utilisent pas, et pas plus vite que réglé. Sans soleil, elle alimente votre maison\u00A0: le soir $avondKw\u00A0kW, la nuit $nachtKw\u00A0kW (choisi par l’app). De ce qui entre, environ ${percent(rt)} ressort. Ce chiffre vient d’un fabricant (Tesla Powerwall 3, fiche technique 2023)\u00A0; votre batterie peut différer. Si l’app ne connaît pas son niveau, elle reprend l’estimation d’hier, sinon\u00A0: vide à minuit. Tout est une estimation.";
  @override
  String accuTot(String tijd) =>
      "Suffit jusque vers $tijd.";
  @override
  String get accuTotOchtend =>
      "Suffit jusqu’au matin.";
  @override
  String accuRij(String name, String tijd) =>
      "$name\u00A0: ce soir sur votre batterie, à partir de $tijd";
  @override
  String accuAuto(String kwh) =>
      "Estimation\u00A0: environ $kwh\u00A0kWh de votre batterie. Ce que prend la voiture, votre maison ne l’a plus la nuit.";
  @override
  String accuWhyStartStand(String kwh) =>
      "À minuit, elle contenait environ $kwh\u00A0kWh\u00A0: d’après le niveau que vous avez indiqué.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "À minuit, elle contenait environ $kwh\u00A0kWh\u00A0: l’estimation d’hier.";
  @override
  String get accuWhyStartLeeg =>
      "Nous ne savons pas quel était son niveau\u00A0: nous supposons qu’elle était vide à minuit.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Votre batterie\u00A0: $kwh\u00A0kWh, ${percent(pct)} utilisable, charge et décharge jusqu’à $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Aujourd’hui, le soleil la charge d’environ $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Après le soleil, votre maison en utilise environ $kwh\u00A0kWh (réfrigérateur, éclairage).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name\u00A0: environ $kwh\u00A0kWh de votre batterie.";
  @override
  String accuOverzicht(String kwh) =>
      "De votre batterie pour vos appareils\u00A0: environ $kwh\u00A0kWh de votre propre soleil (estimation).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Reste hors de votre plan et de vos notifications aujourd’hui.';
  @override
  String get alGedaanUitleg =>
      'Pas compté comme une économie.';
  @override
  String get alGedaan =>
      'Déjà fait';
  @override
  String get alGedaanNietGeteld =>
      'Déjà fait. Pas compté comme une économie.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam\u00A0: pas de place aujourd’hui. Vous ne souhaitez rien planifier entre $van et $tot.'
          : '$naam\u00A0: pas de place demain. Vous ne souhaitez rien planifier entre $van et $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam\u00A0: personne n’est à la maison aujourd’hui pour le lancer.'
          : '$naam\u00A0: personne ne sera à la maison demain pour le lancer.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam\u00A0: ne tient pas aujourd’hui dans les heures creuses de la journée. Lancez-le quand cela vous arrange."
          : "$naam\u00A0: ne tiendra pas demain dans les heures creuses de la journée. Lancez-le quand cela vous arrange.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam\u00A0: aucun moment hors des heures pleines aujourd’hui.'
          : '$naam\u00A0: aucun moment hors des heures pleines demain.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'En triphasé, il reste trop peu de soleil aujourd’hui\u00A0: il faut au moins $kw.'
          : 'En triphasé, il restera trop peu de soleil demain\u00A0: il faut au moins $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'En monophasé, c’est possible de $van à $tot, si votre borne ou votre voiture le permet.';
  @override
  String widgetKlaar(String tijd) =>
      'fin $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop\u00A0: voilà ce que cela peut rapporter. Ce que cela vous rapporte, vous le verrez dans «\u00A0$overzichtTitel\u00A0» après quelques semaines.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Votre essai a commencé';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      "L’app peut maintenant vraiment vous aider. Votre essai gratuit de $dagen jours commence donc aujourd’hui. Vous vouliez juste essayer\u00A0? Remettez vos réglages ($pad) comme avant sous ${_plural(proberen, one: '$proberen jour', other: '$proberen jours')}, et cet essai ne compte pas. C’est possible une fois.";
  @override
  String avondNachtStil(String van, String tot) =>
      "«\u00A0$stilleUrenTitel\u00A0» est activé ($van\u2060–\u2060$tot). Vous ne recevrez donc pas cette notification\u00A0: l’app ne planifie rien la nuit.";
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      "«\u00A0$stilleUrenTitel\u00A0» est activé ($van\u2060–\u2060$tot). Cette notification ne vient que pour une nuit bon marché en dehors de ces heures.";
  @override
  String get stilleUrenAuto => 'Ne vaut pas pour la voiture\u00A0: elle se recharge sans bruit.';
  @override
  String get autoBoilerWarmtepompTitel => 'Voiture, eau chaude et pompe à chaleur';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? "Votre pompe à chaleur utilise elle-même le soleil aujourd’hui (${approx('$kw\u00A0kW')}). Il en reste trop peu pour vos appareils."
          : "Votre pompe à chaleur utilisera elle-même le soleil demain (${approx('$kw\u00A0kW')}). Il en reste trop peu pour vos appareils.")
      : 'Votre pompe à chaleur utilise ${approx('$kw\u00A0kW')} du soleil en journée. Les horaires en tiennent compte.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Pas mis à jour\u00A0: un autre logement est utilisé en ce moment.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Ce lien appartient à «\u00A0$naam\u00A0». L’app ne partage les cycles et les réglages que quand ce logement est utilisé.";
  @override
  String get huisAlleenZon =>
      "Seuls les cycles au soleil comptent. Votre foyer voit aussi «\u00A0Déjà fait\u00A0», pour aujourd’hui seulement. «\u00A0Pas aujourd’hui\u00A0» reste à vous. Ils voient aussi l’heure à laquelle vous avez lancé un appareil.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Reprendre les réglages du téléphone $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Reprendre les réglages du téléphone\u00A0: $name";
  @override
  String get huisgenootVeranderd =>
      "Quelqu’un du foyer a changé quelque chose. Le reprendre\u00A0?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Réglé autrement sur ce téléphone : $wat. Si vous reprenez, cela est aussi remplacé.';
  @override
  String get huisgenootBekijken =>
      "Voir";
  @override
  String get pauzeSamenTitel =>
      "Pause";
  @override
  String get pauzeSamenUitleg =>
      "Plus de notifications pendant un temps. Vous partez\u00A0? Alors pas de plan ni de widget non plus. Le dernier soir, la notification pour le lendemain arrive quand même.";
  @override
  String get pauzeOokPlan =>
      "Pas de plan ni de widget non plus (pendant mon absence)";
  @override
  String get huisToevoegenNog =>
      "Ajouter un autre logement";
  @override
  String get jeGegevens =>
      "Nouveau téléphone";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Les règles de calcul sont publiques';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Logements";
  @override
  String get huisToevoegen =>
      "Ajouter un deuxième logement";
  @override
  String get huisToevoegenUitleg =>
      "Une maison de vacances, par exemple. Chaque logement a son propre lieu, ses panneaux, ses appareils et son journal.";
  @override
  String get huisToevoegenKnop =>
      "Ajouter";
  @override
  String get huisNaamDit =>
      "Nom de ce logement";
  @override
  String get huisNaamNieuw =>
      "Nom du nouveau logement";
  @override
  String get huisNaamThuis =>
      "Maison";
  @override
  String get huisNaamVakantie =>
      "Maison de vacances";
  @override
  String get huisNieuwStart =>
      "Le nouveau logement démarre avec les mêmes réglages, sans journal. Choisissez ensuite son lieu et ses panneaux dans les Paramètres ($grpPlaatsPanelen).";
  @override
  String huisWisselMislukt(String name) =>
      "Le changement n’a pas marché. Vous restez dans $name. Réessayez plus tard.";
  @override
  String huisWisselVraag(String name) =>
      "Passer à $name\u00A0? L’app redémarre avec les réglages et le journal de ce logement.";
  @override
  String get huisWisselen =>
      "Changer";
  @override
  String get huisInGebruik =>
      "En cours";
  @override
  String get huisHernoemen =>
      "Renommer";
  @override
  String get huisVerwijderen =>
      "Supprimer le logement";
  @override
  String huisVerwijderVraag(String name) =>
      "Supprimer $name\u00A0? Les réglages et le journal de ce logement seront effacés. Impossible d’annuler.";
  @override
  String huisOpties(String naam) =>
      "Options pour $naam";
  @override
  String get huisAppBreed =>
      "La langue, les notifications et votre achat valent pour tous les logements. Le foyer est lié à un seul logement. Un fichier pour un nouveau téléphone contient tous les logements.";
  @override
  String batterijAvond(String kwh) =>
      "Estimation\u00A0: après le soleil, votre batterie fournit environ $kwh\u00A0kWh pour la soirée.";
  @override
  String get batterijWhyTitel =>
      "Comment nous estimons votre batterie";
  @override
  String get batterijWhyRendement =>
      "Du soleil qui entre, environ 89\u00A0% ressort\u00A0: une part se perd à la charge, une part à la décharge. Ce chiffre vient d’un fabricant (Tesla Powerwall 3, fiche technique 2023). Votre batterie peut être différente.";
  @override
  String get batterijWhyOnzeker =>
      "C’est une estimation\u00A0: le soleil, votre consommation réelle et le niveau de votre batterie peuvent différer.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Pompe de piscine";
  @override
  String get ogGeneratorKnop =>
      "Groupe électrogène";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Je fais tourner le groupe électrogène $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Combien de temps\u00A0?";
  @override
  String get ogGeneratorKw =>
      "Combien de kW vont dans la batterie\u00A0?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Compte ce jour-là comme +$kwh\u00A0kWh, au moment où la batterie est la plus vide. Ce sont vos propres chiffres.";
  @override
  String ogGenerator(String kwh) =>
      "Groupe électrogène\u00A0: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "En %";
  @override
  String get ogInVolt =>
      "En volts";
  @override
  String get ogVoltUitleg =>
      "Mesurez la tension quand la batterie n’a ni chargé ni fourni de courant depuis 6\u00A0heures. Par exemple tôt le matin, avant que le soleil n’arrive sur les panneaux, avec le plus d’appareils possible éteints. Sous charge, la batterie paraît plus vide qu’elle ne l’est. Le tableau est celui de Trojan, pour les batteries plomb ouvert à 25\u00A0°C. Pour l’AGM ou le gel, c’est une estimation.";
  @override
  String get inAgenda =>
      "Ajouter à l’agenda";
  @override
  String agendaTitel(String apparaat) =>
      "Allumer\u00A0: $apparaat";
  @override
  String get agendaMislukt =>
      "Aucun agenda trouvé sur ce téléphone.";
  @override
  String get csvKnop =>
      "Journal en tableur (CSV)";
  @override
  String get fooiUitleg =>
      "Un pourboire aide à payer les serveurs de la météo, des prix de l’électricité et du partage avec le foyer, ainsi que les frais de développement eux-mêmes, comme GitHub. Ainsi, SunMoment reste sans publicité et sans compte, et gratuit pour qui ne peut pas payer. Le pourboire est facultatif\u00A0: il ne débloque rien de plus dans l’app.";
  @override
  String fooiKnop(String prijs) =>
      "Pourboire de $prijs";
  @override
  String get fooiDank =>
      "Merci pour votre pourboire.";
  @override
  String get fooiMinder =>
      "Un de moins";
  @override
  String get fooiMeer =>
      "Un de plus";
  @override
  String get fooiAantal =>
      "Nombre de pourboires";
  @override
  String get fooiAantalInPlay =>
      "Plusieurs ? Choisissez le nombre sur l’écran de paiement de Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Votre propre prix par kWh";
  @override
  String get allInUitleg =>
      "Avec des prix horaires, vous payez plus que le prix de marché. Indiquez ce qui s’ajoute par kWh, comme sur votre facture ou votre contrat\u00A0: les taxes et la marge de votre fournisseur, toutes deux hors TVA. Vous voyez alors ce que coûte chaque cycle, en centimes. Sans ces chiffres, vous ne voyez que bon marché et cher. Videz les champs pour effacer votre prix.";
  @override
  String get allInBelasting =>
      "Taxes par kWh (hors TVA)";
  @override
  String get allInOpslag =>
      "Marge du fournisseur par kWh (hors TVA)";
  @override
  String get allInBtw =>
      "TVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Exemple\u00A0: à un prix de marché de $beurs par kWh, vous payez $prijs par kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag avec votre prix";
  @override
  String get vergelijkFormule =>
      "Calculer la moyenne avec votre propre prix";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Moyenne des $uren heures que l’app connaît, chaque heure comptant autant. Votre facture annuelle est plus précise\u00A0: elle tient compte du moment où vous avez vraiment consommé.";
  @override
  String get voorproefTitel =>
      "Injection par an";
  @override
  String get voorproefVeld =>
      "kWh injectés l’an dernier (sur votre facture annuelle)";
  @override
  String voorproefTekst(String kwh) =>
      "Vous injectez ${approxKwh(kwh)} par an.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Avec ${_plural(n, one: '$n cycle', other: '$n cycles')} par semaine au soleil, vous injectez ${approxKwh(kwh)} de moins par an. C’est une estimation.";
  @override
  String get voorproefStaffels =>
      "Certains fournisseurs facturent les frais d’injection par paliers\u00A0: au-delà d’un certain nombre de kWh, vous payez un montant plus élevé. Votre propre fournisseur peut vous dire comment cela fonctionne pour vous.";
  @override
  String balkonTitel(int watt) =>
      "Que donneraient $watt W sur mon balcon\u00A0?";
  @override
  String get balkonUitleg =>
      "Un simple essai : vos réglages ne changent pas. L’app compte avec des panneaux solaires ordinaires de 430\u00A0Wc chacun. Choisissez ci-dessous la puissance de votre kit.";
  @override
  String get balkonRechtop =>
      "Vertical (sur la rambarde du balcon)";
  @override
  String get balkonSchuin =>
      "Incliné (au sol ou sur un toit plat)";
  @override
  String balkonJaar(String kwh) =>
      "Sur une année normale\u00A0: ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Aujourd’hui, avec la météo actuelle\u00A0: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Voici ce que produisent les panneaux. Vous n’économisez que sur ce que votre maison consomme à ce moment-là\u00A0; le reste part souvent sur le réseau sans rémunération.";
  @override
  String get balkonNietOpgeslagen =>
      "C’est une estimation en kWh. Rien n’a été enregistré. L’app compte avec un balcon sans ombre. S’il y a de l’ombre, ce sera moins.";
  @override
  String get stroomkaartTitel =>
      "Prix heure par heure";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Prix heure par heure. Bon marché\u00A0: $goedkoop. Cher\u00A0: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Avec votre prix\u00A0: de ${approx(laag)} à ${approx(hoog)} par kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "À la maison, jour par jour";
  @override
  String get weekroosterUitleg =>
      "Par exemple à la maison le lundi et au travail le mercredi. Le sèche-linge et les appareils sans départ différé attendent alors que quelqu’un soit à la maison.";
  @override
  String get weekroosterThuis =>
      "À la maison";
  @override
  String get weekroosterWegWisselt =>
      "Absence, l’heure varie";
  @override
  String weekroosterWegTot(String tijd) =>
      "Absence, retour à $tijd";
  @override
  String get weekroosterGelijk =>
      "Pareil tous les jours";
  @override
  String get huisInstellingenOvernemen =>
      "Reprendre les réglages du foyer";
  @override
  String get huisInstellingenVraag =>
      "Reprendre les réglages de votre foyer ?";
  @override
  String get huisInstellingenUitleg =>
      "Votre lieu, toit, appareils, départs différés, contrat et prix, gestionnaire de réseau et voiture deviennent ceux de l’autre téléphone. Vos notifications, votre langue, «\u00A0$grpThuisWeg\u00A0», votre achat et la liaison restent les vôtres.";
  @override
  String get huisInstellingenKnop =>
      "Reprendre";
  @override
  String get huisInstellingenKlaar =>
      "Réglages repris";
  @override
  String get huisInstellingenFout =>
      "Cela n’a pas marché. Réessayez plus tard.";
  @override
  String get huisInstellingenDelen =>
      "Votre foyer reçoit aussi votre lieu, toit, appareils, départs différés, contrat, prix et voiture, chiffrés, pour pouvoir les reprendre. Cela ne se fait jamais tout seul. Il voit aussi le nom de ce téléphone.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Partager mes réglages avec mon foyer";
  @override
  String wegVanTot(String van, String tot) =>
      "Absence du $van au $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Absence prévue jusqu’au $tot. Pas de plan ni de notifications d’ici là.${offGrid ? " L’app suit seulement la batterie." : ""}";
  @override
  String get wegTerug =>
      "Je suis de retour";
  @override
  String get wegWidget =>
      "Mode absence";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Absence dès demain";
  @override
  String get dakPlatLiggend =>
      'À plat (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Toit plat avec est et ouest\u00A0? Faites-en deux parties';
  @override
  String get warmtepompVraag =>
      'Pompe à chaleur pour le chauffage';
  @override
  String warmtepompKw(String kw) =>
      'En journée en hiver\u00A0: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Une estimation. En hiver, une pompe à chaleur consomme aussi de l’électricité en journée. Cette électricité va d’abord à la pompe à chaleur\u00A0: il reste donc moins de soleil pour vos appareils. Les jours plus doux, l’app compte moins, les jours chauds rien. L’app de votre pompe à chaleur indique peut-être combien elle consomme en journée. Ne comptez pas l’eau chaude ici. L’app la demande au chauffe-eau.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Moins cher cette nuit\u00A0: $venster';
  @override
  String get avondmeldingNacht =>
      'Notification du soir\u00A0: nuit moins chère';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Ce que l’app envoie";
  @override
  String get privacyKopWeer =>
      "Météo";
  @override
  String get privacyKopHuisgenoten =>
      "Foyer";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Pas de compte. L’app ne nous envoie rien que nous puissions lire.",
        "Seul un message que vous nous envoyez vous-même nous parvient.",
        "Tous vos réglages restent sur votre téléphone, sauf si vous reliez votre foyer. Avec un contrat dynamique, votre téléphone récupère aussi chez Bunny.net le fichier des prix de votre zone de prix.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Votre téléphone demande lui-même la prévision (données de services météo comme le service allemand DWD). Comme pour toute requête Internet, la source météo voit votre adresse IP.",
        "Votre prévision est faite pour votre propre emplacement. Votre téléphone télécharge une grande région depuis nos fichiers météo chez Bunny.net et y choisit lui-même votre emplacement\u00A0: personne ne sait où vous habitez. Comme pour toute requête Internet, Bunny.net voit votre adresse IP, mais pas votre emplacement ni vos réglages.",
        "Bright Sky sert seulement de secours\u00A0: si nos propres fichiers météo ne répondent pas, un téléphone Android lui demande la météo. Bright Sky reçoit alors votre position, arrondie à une zone d’environ 10\u00A0km. Pas sur iPhone ni iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Seulement si vous reliez votre foyer.",
        "Votre liste des appareils lancés, avec l’heure, ainsi que les réglages de votre maison (ville, toit, appareils, contrat), passent alors chiffrés par notre petit script chez Bunny.net. S’y ajoute l’appareil pour lequel vous avez touché «\u00A0Déjà fait\u00A0» aujourd’hui. Cela ne compte jamais comme une économie.",
        "Nous ne pouvons pas les lire. Un membre du foyer ne peut reprendre vos réglages qu’en touchant un bouton, jamais automatiquement.",
      ];
  @override
  String get privacyAllesLezen =>
      "Tout lire";
  @override
  String get beloftesKop =>
      "Des promesses que vous pouvez vérifier";
  @override
  String get belofteAccount =>
      "Pas de compte";
  @override
  String get belofteAccountCheck =>
      "Vous ne créez aucun compte chez nous et ne vous connectez jamais chez nous.";
  @override
  String get belofteTracking =>
      "Pas de pistage";
  @override
  String belofteTrackingCheck(String online) =>
      "Dans «\u00A0$online\u00A0», vous voyez les dernières requêtes de l’app, et où elles sont allées.";
  @override
  String get belofteData =>
      "Vos données sont à vous";
  @override
  String belofteDataCheck(String waar) =>
      "$waar\u00A0: toutes vos données dans un seul fichier.";
  @override
  String get belofteSom =>
      "Chaque économie a son calcul";
  @override
  String get belofteSomCheck =>
      "Touchez le (i) à côté d’une économie.";
  @override
  String get belofteOnafhankelijk =>
      "Indépendante";
  @override
  String get belofteOnafhankelijkCheck =>
      "Aucun accord avec des fournisseurs d’énergie. Pas de publicité, pas d’abonnement.";
  @override
  String get helpVerbeterenTitel =>
      "Aider à améliorer SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Envoyez quelques chiffres, après les avoir lus vous-même";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment n’a aucun logiciel de pistage. Vous voulez aider\u00A0? Envoyez alors ces chiffres. Vous les voyez ci-dessous, exactement comme ils iront dans l’e-mail. Rien ne part tout seul\u00A0: vous envoyez l’e-mail vous-même, et vous pouvez d’abord supprimer ce que vous voulez.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'environ\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Tout est gratuit pour vous";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Vous n’avez pas de panneaux solaires et vous payez le même prix toute la journée. Il n’y a donc rien de payant : tout reste gratuit dans l’app. Si vous ajoutez des panneaux, des heures creuses ou des prix horaires, vous pourrez lancer vous-même ici l’essai gratuit de $dagen jours."
      : "Vous n’avez pas de panneaux solaires et vous payez le même prix toute la journée. Il n’y a donc rien de payant : tout reste gratuit dans l’app. Si vous ajoutez des panneaux, des heures creuses ou des prix horaires, l’essai gratuit de $dagen jours commencera alors.";
  @override
  String get koopMens =>
      "Votre achat paie les prévisions météo et garde l’app sans publicité et sans compte SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Vous payez le même prix toute la journée. Un contrat avec heures creuses vous ferait-il économiser ? Saisissez les prix d’une offre que vous avez trouvée vous-même.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Votre prix actuel : $prijs par kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Prix en heures creuses, tout compris";
  @override
  String get vergelijkDuur =>
      "Prix en heures pleines, tout compris";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Saisissez d’abord votre propre prix par kWh. L’app pourra alors comparer.";
  @override
  String get vergelijkEenAltijd =>
      "Avec ces prix, votre propre prix est toujours moins cher.";
  @override
  String get vergelijkUrenAltijd =>
      "Avec ces prix, l’offre heures creuses est toujours moins chère. Même son prix en heures pleines est plus bas que votre propre prix.";
  @override
  String vergelijkDrempel(int procent) =>
      "Les heures creuses ne font économiser que si vous utilisez plus de ${percent(procent)} de votre électricité en heures creuses.";
  @override
  String get vergelijkUurUitleg =>
      "Vous avez un contrat à prix horaires. Comparez ce que vous avez payé en moyenne avec un prix fixe.";
  @override
  String get vergelijkGemiddeld =>
      "Payé en moyenne par kWh, tout compris (sur votre facture)";
  @override
  String get vergelijkVast =>
      "Prix fixe à comparer, tout compris";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Avec les prix horaires, vous avez payé environ $verschil de moins par kWh qu’avec ce prix fixe.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Ce prix fixe est inférieur d’environ $verschil par kWh à ce que vous avez payé avec les prix horaires.";
  @override
  String get vergelijkGelijk =>
      "Avec ces prix, cela revient à peu près au même.";
  @override
  String get vergelijkZonderPrijzen =>
      "Remplissez les deux prix ci-dessus, puis l’app compare.";
  @override
  String get vergelijkGrens =>
      "Seul le prix par kWh compte ici. L’abonnement mensuel et les remises ne sont pas comptés ; comparez-les vous-même. L’app ne cite aucun fournisseur.";
  @override
  String get prijzenVeranderdTitel =>
      "Vos prix ont-ils changé ?";
  @override
  String get prijzenVeranderdTekst =>
      "Les prix peuvent changer, par exemple avec une nouvelle année ou un nouveau contrat. Jetez un œil à votre dernière facture. Avec les bons prix, les montants de l’app sont justes.";
  @override
  String get prijzenNakijken =>
      "Vérifier les prix";
  @override
  String get prijzenKloppen =>
      "Toujours à jour";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Règles et montants de votre pays vérifiés pour la dernière fois le ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Électricité et prix';
  @override
  String get zonnepanelenGeen =>
      'Panneaux solaires\u00A0: aucun';
  @override
  String get geenAuto =>
      'Pas de voiture';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Voiture\u00A0: $phases phase, $amps\u00A0A', other: 'Voiture\u00A0: $phases phases, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 voitures';
  @override
  String get kwhPerBeurtVraag =>
      'Combien d’électricité consomme un cycle\u00A0?';
  @override
  String kwhStandaard(String v) =>
      'Vous ne savez pas\u00A0? Laissez $v.';
  @override
  String get drogerSoortVraag =>
      'Quel type de sèche-linge avez-vous\u00A0?';
  @override
  String get drogerCondens =>
      'Sèche-linge à condensation ou à évacuation';
  @override
  String get drogerWarmtepomp =>
      'Sèche-linge à pompe à chaleur';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Un sèche-linge à pompe à chaleur consomme beaucoup moins. Nous comptons environ $kwh par cycle. C’est une estimation\u00A0: si vous connaissez le chiffre exact, modifiez-le ci-dessous.';
  @override
  String get stilleUrenUitleg =>
      'L’app ne prévoit aucun cycle pendant ces heures, même si l’électricité est alors la moins chère. Pratique pour ne pas déranger les voisins.';
  @override
  String get stilleUrenVan =>
      'De';
  @override
  String get wakkerUrenTitel =>
      'Quand ne dormez-vous pas ?';
  @override
  String get stilleUren2Titel =>
      'Aussi une pause dans la journée';
  @override
  String get stilleUrenTot =>
      'À';
  @override
  String get resetTitel =>
      'Un réglage a été réinitialisé';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Au démarrage, l’app n’a pas pu lire un réglage. Il est revenu à sa valeur de départ. Vérifiez dans les Paramètres que tout est correct.' : 'Au démarrage, l’app n’a pas pu lire un réglage dans «\u00A0$groep\u00A0». Il est revenu à sa valeur de départ. Vérifiez dans les Paramètres que tout y est correct.';
  // r4-c
  @override
  String get crashKaartTitel => 'Un problème est survenu';
  @override
  String get crashKaartTekst =>
      'Voulez-vous envoyer un rapport\u00A0? Vous voyez d’abord ce qu’il contient. Rien n’est envoyé tout seul.';
  @override
  String get crashKaartKnop => 'Voir le rapport';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Pas aujourd\u2019hui';
  @override
  String get vandaagNietAlle => 'Tous\u00A0: pas aujourd\u2019hui';
  @override
  String get alGedaanNietOpZon => 'Déjà fait (pas au soleil)';
  @override
  String get alGedaanTeltNiet => 'Déjà fait, pas au soleil. Pas compté comme une économie.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam\u00A0: pas aujourd\u2019hui ou déjà fait';
  @override
  String drogerMorgen(String tijd) => 'Demain à $tijd, le sèche-linge trouve sa place au soleil.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'En hiver\u00A0: le dimanche soir, le meilleur jour de lessive de la semaine, s’il y en a un. Et un jour de soleil, une notification le matin.';
  @override
  String get meldingAvondSub =>
      'La veille d’un jour ensoleillé\u00A0: ce qu’il faut préparer pour demain.';
  @override
  String meldingGemist(int n) =>
      'Ces derniers jours, votre notification du matin n’est pas arrivée ${_plural(n, one: 'à une reprise', other: 'à $n reprises')}. Souvent, le téléphone arrête l’app pour économiser la batterie.';
  @override
  String get balkUitlegKnop => 'Que signifient les barres\u00A0?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Soleil et température';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Aujourd’hui, le plus de soleil entre $from et $to.'
          : 'Demain, le plus de soleil entre $from et $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Peu de soleil aujourd’hui.' : 'Peu de soleil demain.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Jusqu’à $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'jusqu’à $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Vous étendez le linge dehors\u00A0? Le soleil et la chaleur aident. L’app ne sait pas s’il va pleuvoir.';
  @override
  String somInJaar(int jaar, String som) => 'En $jaar\u00A0: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Vos données dans un seul fichier';
  @override
  String get verhuisUitleg =>
      'Mettez vos réglages et votre journal dans un seul fichier. Envoyez-le à vous-même, par exemple par e-mail ou dans votre cloud. Ouvrez-le ensuite ici sur votre nouveau téléphone. Le fichier est aussi une copie lisible de vos données.\n\nLe fichier contient votre ville\u00A0: gardez-le pour vous. La clé de votre foyer n’y est pas\u00A0: reliez à nouveau le nouveau téléphone. Votre achat revient avec «\u00A0$herstelKnop\u00A0» dans $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Créer et partager le fichier';
  @override
  String get verhuisOpenen =>
      'Ouvrir un fichier';
  @override
  String get verhuisVervangVraag =>
      'Transférer les données\u00A0?';
  @override
  String get verhuisOverzetten =>
      'Transférer';
  @override
  String get verhuisKlaar =>
      'C’est fait\u00A0: vos données sont maintenant sur ce téléphone.';
  @override
  String get verhuisFoutGeenBestand =>
      'Ce n’est pas un fichier de SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Ce fichier vient d’une version plus récente de SunMoment. Mettez d’abord l’app à jour.';
  @override
  String get verhuisFoutKapot =>
      'Ce fichier est endommagé. Choisissez un autre fichier de SunMoment, par exemple une sauvegarde plus ancienne, ou créez un nouveau fichier.';
  @override
  String get verhuisGeenDeelscherm =>
      'Le partage ne fonctionne pas sur ce téléphone.';
  @override
  String get verhuisHuizenOntbreken =>
      "Attention\u00A0: seul le logement en cours est dans ce fichier.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment\u00A0: mes données';
  @override
  String get verhuisNotitie =>
      'Vos réglages et votre journal de SunMoment. Ouvrez SunMoment sur votre nouveau téléphone et touchez «\u00A0$alElders → $verhuisStart\u00A0» sur le premier écran. Ou plus tard\u00A0: $instellingen → $grpApp → $jeGegevens. Le fichier contient votre ville\u00A0: gardez-le pour vous.';
  @override
  String get verhuisStart =>
      'Nouveau téléphone ou sauvegarde\u00A0? Restaurez vos données';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'De l’ombre sur votre panneau de balcon\u00A0?'
      : 'De l’ombre sur votre toit\u00A0?';
  @override
  String get schaduwUitleg =>
      'Un arbre ou une maison cache-t-il le soleil\u00A0? Choisissez jusqu’à quelle heure ou à partir de quelle heure vos panneaux sont à l’ombre. Pendant ces heures, l’app ne compte que la lumière du ciel, pas le soleil lui-même. L’ombre bouge avec les saisons\u00A0: c’est donc une estimation.';
  @override
  String get schaduwTot =>
      'Ombre jusqu’à env.';
  @override
  String get schaduwVanaf =>
      'Ombre à partir d’env.';
  @override
  String get schaduwGeen =>
      'Aucune';
  @override
  String ampSpoken(int amps) => '$amps ampères';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilowattheure', other: 'kilowattheures')}';
  @override
  String get autoKlaarVraag =>
      'À quelle heure la voiture doit-elle être pleine\u00A0?';
  @override
  String get autoKwhVraag =>
      'Combien rechargez-vous en général\u00A0?';
  @override
  String get autoKwhUitleg =>
      'Environ combien de kWh une recharge habituelle ajoute à la batterie. Beaucoup de voitures et de bornes l’affichent après la recharge. Si vous ne savez pas, l’app indique tout le créneau bon marché.';
  @override
  String get autoKwhWeetNiet =>
      'Je ne sais pas';
  @override
  String get autoKwhAnders =>
      "Autre quantité";
  @override
  String get autoZelfZetten =>
      'L’app ne lance pas la recharge elle-même. Réglez cette heure dans l’app de votre voiture ou sur votre borne.';
  @override
  String get autoTijdMaaktNietUit =>
      "Voiture\u00A0: les prix changent à peine d’une heure à l’autre. L’heure ne change (presque) rien à votre facture.";
  @override
  String get autoPrijzenNogNiet =>
      "Voiture\u00A0: les prix horaires jusqu’à l’heure où la voiture doit être pleine ne sont pas encore connus. Ils arrivent en général dans l’après-midi ou la soirée.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Les réglages et le journal de ce téléphone seront remplacés par ceux du fichier.'
      : 'Les réglages et le journal de ce téléphone seront remplacés par ceux du fichier du ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Les autres personnes du foyer le remarqueront\u00A0: les cycles de ce téléphone sont remplacés.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Seul le logement $naam est remplacé. Vos autres logements restent tels quels.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Les autres logements du fichier ne sont pas ajoutés\u00A0: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Les autres logements du fichier sont ajoutés\u00A0: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Voiture\u00A0: rechargez de $from à $to. C’est là que l’électricité est la moins chère.'
          : 'Voiture\u00A0: rechargez de $from à $to ($kwh\u00A0kWh). C’est là que l’électricité est la moins chère.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Voiture\u00A0: jusqu’à $to, l’électricité est au même prix bas à toute heure. Rechargez quand cela vous convient.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Voiture\u00A0: rechargez de $from à $to ($kwh\u00A0kWh). Les heures creuses seules ne suffisent pas.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Voiture\u00A0: d’ici $to, le temps manque pour $kwh\u00A0kWh. Rechargez de $from à $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Environ $fits\u00A0kWh tiennent dans ce temps. Vous voulez plus\u00A0? Dans $waar, mettez plus tard l’heure à laquelle la voiture doit être pleine.';
  // top10-c
  @override
  String get feedbackZin =>
      'Cette phrase est fausse';
  @override
  String get feedbackZinUitleg =>
      'Une phrase de l’app est fausse ou sonne bizarre\u00A0? Recopiez-la ci-dessous et indiquez comment l’améliorer. Votre langue et les noms des derniers écrans sont joints\u00A0; vous les voyez ci-dessous.';
  @override
  String get feedbackZinSjabloon =>
      'La phrase dans l’app\u00A0:\n\nCe serait mieux ainsi\u00A0:\n';
  @override
  String get maandDelenTip =>
      'Partager en image';
  @override
  String get deelPlaatjeUitleg =>
      'Voici l’image que vous partagez. Elle ne montre ni nom ni ville.';
  @override
  String get deelOpPlay =>
      'SunMoment · sur Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · sur l’App Store';
  @override
  String get weerdataKortZonder =>
      'Météo\u00A0: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'À partir de ${weekdagLang(weekday)}, votre batterie sera juste.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'À partir de ${weekdagLang(weekday)}, votre batterie sera juste. Faites plutôt la lessive ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Un kWh coûte alors $at, à un moment ordinaire $normal. Ce n’est pas moins cher, donc l’app ne compte aucune économie ici.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Hiver\u00A0: peu de soleil';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Votre kit solaire de balcon reçoit peu de soleil jusqu’en ${maandNaam(maand)} environ. Par un jour de soleil, vous voyez quand même ici le meilleur moment.'
      : 'Vos panneaux reçoivent peu de soleil jusqu’en ${maandNaam(maand)} environ. Par un jour de soleil, vous voyez quand même ici le meilleur moment.';
  @override
  String netTip(String van, String tot) =>
      "Bon pour le réseau\u00A0: entre $van et $tot, consommez aussi peu d’électricité que possible. L’éclairage, la télé et l’ordinateur portable ne posent pas de problème.";
  @override
  String get netTipBron =>
      'Source\u00A0: gouvernement néerlandais (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'S’ouvre dans votre navigateur';
  @override
  String get nieuwTitel =>
      'Quoi de neuf';
  @override
  String get nieuwTekst =>
      "Vous pouvez maintenant connecter votre compteur, votre onduleur ou votre batterie domestique, le plus souvent sur votre propre wifi. Vous voyez alors ce qui se passe vraiment en ce moment, aussi en graphiques sous «\u00A0$meerKnop\u00A0».";
  @override
  String get onlineTitel =>
      'Qu’a fait l’app en ligne\u00A0?';
  @override
  String get onlineUitleg =>
      'Les 50 dernières fois où l’app a récupéré ou envoyé quelque chose sur Internet. Cette liste reste sur votre téléphone. Vous voyez «\u00A0Échec\u00A0»\u00A0? C’est normal si vous n’aviez pas Internet un moment. L’app réessaie plus tard. Bunny.net et Bright Sky sont les serveurs où l’app récupère la météo et les prix. Pas dans cette liste\u00A0: les achats, les pourboires et les avis. Votre téléphone les gère lui-même avec Google Play ou l’App Store.';
  @override
  String get onlineLeeg =>
      'Rien pour l’instant.';
  @override
  String get onlineWissen =>
      "Effacer la liste";
  @override
  String get onlineVaakGelezen =>
      "Ce que l’app lit en ligne chaque minute, comme un appareil via internet, n’apparaît ici que pour les 10 dernières fois.";
  @override
  String get onlineWeerBestanden =>
      'Météo (nos fichiers météo, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Météo (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Prix de l’électricité (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tarif réseau (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Envoyé\u00A0: une grande zone autour de votre ville (à peu près la taille d’un pays). Pas l’endroit où vous habitez.';
  @override
  String get onlineStuurtPlaats =>
      'Envoyé\u00A0: votre ville, arrondie à environ 10\u00A0km, et la date';
  @override
  String get onlineStuurtZone =>
      'Envoyé\u00A0: votre zone de prix et la date';
  @override
  String get onlineStuurtNetbedrijf =>
      'Envoyé\u00A0: votre gestionnaire de réseau';
  @override
  String get onlineStuurtNiets =>
      'Envoyé\u00A0: rien sur vous';
  @override
  String get onlineStuurtHuis =>
      'Envoyé\u00A0: un code aléatoire pour votre foyer et pour ce téléphone (pas votre numéro de téléphone), et un nombre de contrôle. Le reste est chiffré.';
  @override
  String get onlineGelukt =>
      'Réussi';
  @override
  String get onlineNietNieuw =>
      'Réussi, rien de nouveau';
  @override
  String get onlineMislukt =>
      'Échec';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Frais d’injection par kWh';
  @override
  String get tariefKostenVraag =>
      'Combien payez-vous par kWh injecté\u00A0? Si vous ne payez rien, laissez vide.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'C’est plus que votre prix de l’électricité. Vous voulez dire $amount\u00A0?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Tant que vous êtes en compensation, chaque kWh consommé vous-même vous évite les frais d’injection\u00A0: environ $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Tant que vous êtes en compensation, bien choisir l’heure change peu. Vous payez des frais d’injection\u00A0? Indiquez-les dans «\u00A0Votre prix de l’électricité\u00A0».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Avec votre tarif, chaque kWh consommé vous-même économise $now maintenant (frais d’injection), et $later à partir de $fromYear.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Avec votre tarif\u00A0: acheter coûte $prijs par kWh, injecter rapporte $terug et coûte $kosten. Chaque kWh consommé vous-même économise donc $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Tant que vous êtes en compensation, ce que vous injectez est déduit de ce que vous prélevez. Mais les frais d’injection portent sur tout ce que vous injectez. Chaque kWh consommé vous-même économise donc $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Frais d’injection\u00A0: le montant que vous avez saisi, tiré de votre facture annuelle ou grille tarifaire.';
  @override
  String get waarom =>
      'Pourquoi\u00A0?';
  @override
  String get waaromMoment =>
      'Pourquoi ce moment\u00A0?';
  @override
  String waaromVan(String naam) =>
      '$naam\u00A0: pourquoi ce moment\u00A0?';
  @override
  String get zoRekenenWe =>
      'Notre calcul';
  @override
  String get bronnenKop =>
      'Sources';
  @override
  String get weerBronHint => 'Affiche la source météo';
  @override
  String get alleBronnen =>
      'Toutes les sources';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'À un moment ordinaire (un départ entre $van et $tot), c’est ${approxKwh(kwh)} en moyenne (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'L’app compare des heures de départ espacées d’une demi-heure et choisit le départ où le soleil couvre le mieux les cycles.';
  @override
  String get regelNaWas =>
      'Le sèche-linge ne démarre que quand le lave-linge a fini.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Il ne tient plus dans la partie la plus ensoleillée de la journée. Ensuite, le soleil couvre encore ${approxPercent(pct)}\u00A0; à partir de ${percent(min)}, l’app le planifie quand même.';
  @override
  String get regelNaElkaar =>
      'Deux appareils ne chauffent jamais en même temps\u00A0: le suivant démarre après la chauffe du précédent.';
  @override
  String regelTimerPast(String uren) =>
      'Votre départ différé va au plus $uren à l’avance\u00A0; ce moment est dedans.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Votre départ différé va au plus $uren à l’avance. Vous le réglez donc à partir de $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Vous avez dit qu’il y a quelqu’un à la maison en journée.'
      : 'Vous avez dit qu’il n’y a personne à la maison en journée. Le départ différé lance donc le cycle, et le sèche-linge ne tourne que si quelqu’un est là.';
  @override
  String regelThuiskomst(String tijd) =>
      'Vous rentrez vers $tijd\u00A0: le cycle vient alors de finir.';
  @override
  String get regelOffGrid =>
      'Hors réseau\u00A0: l’app ne planifie que ce que votre batterie et votre onduleur supportent.';
  @override
  String waaromSchatting(String tijd) =>
      'Estimation d’après la météo de $tijd. Plus c’est loin, moins c’est sûr.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Au meilleur moment, vos panneaux ne donnent qu’environ ${withKwh(kwh)} de soleil en plus qu’à un moment ordinaire. Sous $grens\u00A0kWh, l’app n’indique pas d’heure.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag, une lessive peut recevoir ${approxKwh(kwhDag)} de soleil, ${isToday ? 'aujourd’hui' : 'demain'} ${approxKwh(kwhNu)}. L’app ne dit «\u00A0gardez\u00A0» que si un jour plus tard donne au moins $grens\u00A0kWh de plus.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Avec votre tarif\u00A0: acheter coûte $prijs par kWh, injecter rapporte $terug. Chaque kWh consommé vous-même économise donc $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Vous n’avez pas saisi votre tarif. L’app compte avec l’estimation pour votre pays\u00A0: un kWh consommé vous-même économise $bereik. Nous prenons le bas de la fourchette\u00A0: $laag.';
  @override
  String get bronSchatting =>
      'Estimation pour votre pays\u00A0: recherche de SunMoment sur les prix de l’électricité et la rémunération de l’injection (octobre–novembre 2026).';
  @override
  String get somNietGeteld =>
      'Non compté\u00A0: le reste de votre consommation, et ce que fait une batterie domestique.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Seuls les cycles marqués «\u00A0$aan\u00A0» ou «\u00A0$timer\u00A0» comptent.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n cycle\u00A0: ${approxKwh(kwh)} de soleil en plus au total.', other: '$n cycles\u00A0: ${approxKwh(kwh)} de soleil en plus au total.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Moment ordinaire ($van–$tot)\u00A0: $prijs par kWh en moyenne.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Votre habitude ($uren)\u00A0: $prijs par kWh en moyenne.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam au moment prévu\u00A0: $prijs par kWh en moyenne.';
  @override
  String get somPrijzenEigen =>
      'Prix\u00A0: ceux que vous avez saisis.';
  @override
  String somPrijzenVast(String bron) =>
      'Prix\u00A0: les prix fixes liés à ces heures ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Aujourd\u2019hui" : "Demain"} de $van à $tot, le prix pourrait être négatif. C’est une estimation, donc rien n’est sûr. Ce qui doit tourner de toute façon\u00A0: à ce moment-là.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Le prix pourrait être négatif en ce moment, jusqu’à $tot. C’est une estimation, donc rien n’est sûr. Ce qui doit tourner de toute façon\u00A0: maintenant.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Entre $van et $tot, le prix pourrait être négatif\u00A0: injecter pourrait alors vous coûter de l’argent. Consommez alors le plus possible vous-même.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Prix estimé pendant le cycle\u00A0: $prijs par kWh en moyenne, probablement entre $lo et $hi. À un moment ordinaire ($van–$tot) ce jour-là\u00A0: $gewoon en moyenne. Une estimation, pas le prix de marché.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Prix de marché pendant le cycle\u00A0: $prijs par kWh en moyenne. À un moment ordinaire ($van–$tot) ce jour-là\u00A0: $gewoon en moyenne.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Avec le tarif réseau de votre gestionnaire, sans taxes ni marge du fournisseur.'
      : 'Sans taxes, coûts de réseau ni marge du fournisseur.';
  @override
  String regelWakker(String van, String tot) =>
      'Ce que vous allumez vous-même, et le sèche-linge, l’app ne le planifie qu’entre $van et $tot.';
  @override
  String get regelGoedkoopst =>
      'L’app choisit le moment le moins cher encore possible.';
  @override
  String get somGoedkoopBeurt =>
      'Pour chaque cycle, on regarde l’écart de prix\u00A0: le prix de comparaison moins le prix à ce moment-là. Cet écart multiplié par les kWh du cycle donne votre économie. On compte avec vos propres prix au moment où vous l’avez marqué.';
  @override
  String get somTip =>
      'Par conseil\u00A0: les kWh de la source × votre propre prix.';
  @override
  String somMetUren(String som) =>
      'Avec vos heures creuses\u00A0: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Avec un seul prix\u00A0: $som';
  @override
  String somOpZon(String som) =>
      'Sur votre propre soleil\u00A0: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Heures creuses et conseils\u00A0: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Soleil\u00A0: ${approxKwh(zon)}. Consommation fixe\u00A0: ${approxKwh(vast)}. Cycles prévus\u00A0: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batterie\u00A0: ${approxKwh(begin)} en début de journée, ${approxKwh(eind)} à la fin.';
  @override
  String ogSomKrap(String reserve) =>
      '«\u00A0Juste\u00A0» veut dire\u00A0: la batterie finit la journée sous ${approxKwh(reserve)}, ou se vide. L’app garde elle-même cette quantité en réserve.';
  @override
  String get taalLandWijzig => 'Modifier';
  @override
  String get beveiligingMail =>
      'Problème de sécurité\u00A0? Écrivez-nous.';
  @override
  String get meldingAanzetten => 'Activer';
  @override
  String get urenOntbreken =>
      'Choisissez encore les heures creuses. D’ici là, l’app compte avec un seul prix.';
  @override
  String urenVerlopen(String naam) =>
      'L’app ne sait pas avec certitude si vos heures ($naam) sont encore exactes. Mettez l’app à jour, ou saisissez vous-même vos heures creuses. D’ici là, l’app compte avec un seul prix.';
  @override
  String get urenKiezen =>
      'Choisir vos heures creuses';
  @override
  String get uurprijzenNogNiet =>
      "Les prix horaires de ce jour ne sont pas encore là. Ceux du lendemain arrivent en général dans l’après-midi ou la soirée.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Faute de connexion, les prix horaires de ce jour ne sont pas arrivés.";
  @override
  String dektMetZon(int pct) => 'Le soleil couvre ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} soleil';
  @override
  String morgenTijd(String tijd) => 'demain $tijd';
  @override
  String startMorgenRond(String tijd) => 'Démarre demain vers $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Votre gestionnaire de réseau est dans l’est du Danemark (DK2), votre ville dans l’ouest (DK1). L’app utilise les prix de votre gestionnaire de réseau.'
      : 'Votre gestionnaire de réseau est dans l’ouest du Danemark (DK1), votre ville dans l’est (DK2). L’app utilise les prix de votre gestionnaire de réseau.';
  @override
  String get teWeinigZonKort =>
      'Vos panneaux produisent trop peu pour vos appareils.';
  @override
  String get huisOnder16 =>
      'Vous avez moins de 16\u00A0ans\u00A0? Demandez d’abord à un parent.';
  @override
  String get huisQrUitleg =>
      'Côte à côte\u00A0? Scannez ce code avec l’autre téléphone\u00A0: «\u00A0J’ai un code\u00A0», puis «\u00A0Scanner le code\u00A0».';
  @override
  String get huisQrLabel =>
      'Code QR de liaison. Scannez-le avec l’autre téléphone';
  @override
  String get huisScan =>
      'Scanner le code';
  @override
  String get huisScanUitleg =>
      'Dirigez l’appareil photo vers le code QR de l’autre téléphone.';
  @override
  String get huisGeenCamera =>
      'L’appareil photo ne fonctionne pas ici. Collez ou tapez le code.';
  @override
  String get kwhWatIs =>
      'C’est quoi, un kWh\u00A0?';
  @override
  String kwhUitleg(String wasKwh) =>
      'Le kWh est une quantité d’électricité. L’app compte une lessive pour environ $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Plus la barre est longue, plus il y a de soleil ce jour-là.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name\u00A0: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Vos panneaux produisent trop peu ${isToday ? 'aujourd’hui' : 'demain'} pour vos appareils. Lancez-les quand cela vous convient.';
  @override
  String get zonVergelijk =>
      clockTexts('Par rapport à un moment ordinaire entre 07:00 et 22:00\u00A0: seule l’électricité en plus de votre propre soleil compte comme économie.');
  @override
  String get checkMeldingKlaar => 'La prochaine notification est programmée';
  @override
  String get checkMeldingGeen =>
      'Aucune notification programmée pour l’instant. C’est normal si aucun bon moment n’arrive, ou si ce n’est pas l’un de vos jours de notification.';
  @override
  String get checkGeplandGeenPanelen =>
      'Aucune notification du matin programmée. C’est normal s’il ne reste plus de moment bon marché aujourd’hui, ou si aujourd’hui n’est pas l’un de vos jours de notification.';
  @override
  String proefStartKort(int dagen) =>
      'L’essai commence quand vous touchez le bouton et dure $dagen jours.';
  @override
  String get plaatsVraag =>
      'Où habitez-vous\u00A0?';
  @override
  String get apparatenVraag =>
      'Quels appareils utilisez-vous\u00A0?';
  @override
  String get meldingGoedkoop =>
      'Me prévenir des heures creuses';
  @override
  String get ogOpHetNet =>
      'Raccordé au réseau';
  @override
  String get koopGeeftJe =>
      'En achetant une fois, vous avez\u00A0:';
  @override
  String get netbedrijfGeen =>
      'Aucun gestionnaire de réseau à ce nom.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Par rapport à votre habitude : le prix moyen de $uren ce jour-là.';
  @override
  String planScheeltGewoonte(String money) =>
      'Par rapport à votre habitude, ce plan vous fait économiser environ $money';
  @override
  String get netbedrijfVraag =>
      'Votre gestionnaire de réseau';
  @override
  String get netbedrijfHint =>
      'Le nom figure sur votre facture.';
  @override
  String get netbedrijfZoek =>
      'Rechercher';
  @override
  String get netbedrijfNietGeladen =>
      'La liste n’a pas pu être chargée. Vérifiez votre connexion Internet et réessayez.';
  @override
  String get contractCheckTitel =>
      'Votre contrat vous convient-il ?';
  @override
  String get contractCheckKanNiet =>
      'Votre contrat vous convient-il\u00A0? L’app ne peut pas encore le calculer pour ce contrat.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Cycles le mois dernier : $beurten. Avec vos heures creuses, ils ont coûté ${approx(eigen)}, avec un seul prix ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Cycles depuis le $sinds : $beurten. Avec vos heures creuses, ils ont coûté ${approx(eigen)}, avec un seul prix ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Cycles le mois dernier : $beurten sur $nodig. La vérification du contrat apparaît à partir de $nodig cycles.';
  @override
  String get contractCheckPast =>
      'Pour ces appareils, votre contrat vous convient.';
  @override
  String get contractCheckNiet =>
      'Pour ces appareils, un seul prix aurait été moins cher.';
  @override
  String get contractCheckScope =>
      'Seulement pour votre lave-linge, votre lave-vaisselle et votre sèche-linge. Le reste de votre électricité ne compte pas.';
  @override
  String get prijsEenVergelijk =>
      'Un seul prix toute la journée (pour comparer)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notification quand ça devient moins cher';
  @override
  String get nuGoedkoopUitleg =>
      'Quand les heures creuses commencent et que vous n’avez pas encore indiqué que votre machine est lancée.';
  @override
  String get nuGoedkoopTitel =>
      'Moins cher maintenant';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Bon moment pour : $apparaten. Moins cher jusqu’à $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Essayez SunMoment gratuitement pendant $dagen jours';
  @override
  String proefStartUitleg(int dagen) =>
      'L’essai commence quand vous touchez le bouton et dure $dagen jours. Ensuite, seul le moment le plus ensoleillé du jour reste gratuit.';
  @override
  String get proefStartDicht =>
      'Après l’essai, ces fonctions sont verrouillées jusqu’à votre achat\u00A0:';
  @override
  String proefStartPrijs(String prijs) =>
      'La version complète coûte $prijs, en un seul paiement. Sans abonnement.';
  @override
  String proefStartKnop(int dagen) =>
      'Commencer $dagen jours gratuits';
  @override
  String proefGestart(int dagen) =>
      'Votre essai a commencé\u00A0: tout est ouvert pendant $dagen jours.';
  @override
  String proefUitlegVast(int dagen) =>
      'L’essai dure $dagen jours à partir du jour où vous l’avez commencé.';
  @override
  String get winkelWegIos =>
      'L’App Store n’est pas joignable pour l’instant. Ouvrez l’App Store, vérifiez que votre compte est connecté, puis réessayez.';
  @override
  String get geenAankoopIos =>
      'Aucun achat trouvé sur ce compte Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Dernière mise à jour automatique\u00A0: $tijd. Ouvrez SunMoment de temps en temps pour garder vos notifications à jour.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'La notification de $tijd n’est pas encore arrivée.';
  @override
  String get hulpIntroIos =>
      'Voici comment continuer à recevoir vos notifications\u00A0:';
  @override
  List<String> get hulpStappenIos => const [
        'Ouvrez SunMoment de temps en temps. L’app prépare alors les notifications des prochains jours.',
        'Vérifiez que les notifications sont activées\u00A0: Réglages → Notifications → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Activez l’actualisation en arrière-plan\u00A0: Réglages → Général → Actualisation en arrière-plan → SunMoment. Le mode Économie d’énergie la met en pause.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Touchez longuement un espace libre de l’écran d’accueil. Ajoutez ensuite le widget SunMoment.';
  @override
  String get vooruitTitel =>
      'Peut-être du soleil aujourd’hui';
  @override
  String get vooruitTekst =>
      'La météo n’est plus récente. Ouvrez SunMoment pour voir le plan du jour.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Pendant votre essai : ${[
        if (beurten > 0) _plural(beurten, one: '$beurten cycle', other: '$beurten cycles'),
        if (tips > 0) _plural(tips, one: '$tips conseil', other: '$tips conseils'),
      ].join(' et ')}, ${approxKwh(kwh)} consommés${geld == null ? '' : '. Cela vous a fait économiser environ $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Encore $approxPrefix${_plural(beurten, one: '$beurten cycle', other: '$beurten cycles')} et vous aurez récupéré $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Selon notre estimation, c’est déjà plus que les $prijs que coûte SunMoment.';
  @override
  String get terugverdiendTitel =>
      'SunMoment est rentabilisé (estimation)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Depuis vos débuts, il vous a fait économiser ${approx(bespaard)}. SunMoment a coûté $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Comment ça marche\u00A0: l’app choisit les jours les plus ensoleillés, environ 2 ou 3 par semaine, ${timer ? 'et vous dit sur combien d’heures régler le départ différé' : 'et vous dit à quelle heure lancer votre appareil'}. Journée grise\u00A0? Elle vous dit s’il vaut la peine d’attendre.${knop ? ' Touchez «\u00A0${timer ? timerGezet : gedaan}\u00A0» quand vous le faites\u00A0; c’est tout ce qu’il faut retenir.' : ''}'
      : 'Comment ça marche : chaque jour, vous voyez ce que vous pouvez faire aujourd’hui pour économiser. Touchez le bouton quand vous le faites : l’app compte alors ce que vous économisez.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Moins cher aujourd’hui' : 'Moins cher demain'}\u00A0: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Peu importe l’heure';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batterie ce soir ${approxPercent(pct)}' : 'Batterie demain soir ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Avec votre prix de l’électricité, l’heure ne compte pas. L’app n’envoie donc pas de notifications.';
  @override
  String get ritmeElkeDag => 'Chaque jour';
  @override
  String get panelenOngeveer => 'Environ combien de panneaux\u00A0?';
  @override
  String panelenGeschat(String panelen) =>
      'L’app compte alors avec $panelen. Le plan est alors une estimation.';
  @override
  String get meerDetails => 'Plus de détails';
  @override
  String get meesteZon => 'le plus de soleil';
  @override
  String get panelenVraag =>
      'Avez-vous des panneaux solaires\u00A0?';
  @override
  String get contractVraag =>
      'Comment payez-vous votre électricité\u00A0?';
  @override
  String get contractEen =>
      'Le même prix toute la journée';
  @override
  String get contractVast =>
      'Moins cher à heures fixes';
  @override
  String get contractUur =>
      'Un prix différent chaque heure ou quart d’heure';
  @override
  String get contractHint =>
      "Regardez votre facture. Deux prix différents par kWh (heures pleines/heures creuses, jour/nuit)\u00A0: moins cher à heures fixes. Un seul prix, ou deux fois le même\u00A0: le même prix toute la journée.";
  @override
  String get contractDk =>
      clockTexts('Presque tous les gestionnaires de réseau facturent plus de 17:00 à 21:00. L’app en tient compte.');
  @override
  String get contractUurGeen =>
      "L’app ne peut pas afficher les prix horaires pour votre région. Consultez l’app de votre fournisseur.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Pour l’instant, l’app n’affiche plus les prix horaires ici : nous ne pouvons plus utiliser ces prix. Consultez l’app de votre fournisseur.";
  @override
  String get welkeUren =>
      'Quelles heures sont moins chères\u00A0?';
  @override
  String get eigenUren =>
      'Mes propres heures';
  @override
  String get goedkoopVan =>
      'Moins cher de';
  @override
  String get goedkoopTot =>
      'à';
  @override
  String get weekendGoedkoop =>
      'Moins cher tout le week-end';
  @override
  String get extraBlok =>
      'Une autre plage moins chère';
  @override
  String get weekendEigenUren =>
      'Autres heures moins chères le week-end';
  @override
  String get seizoenEigenUren =>
      'Autres heures moins chères en été ou en hiver';
  @override
  String get seizoenUitleg =>
      'Choisissez les mois avec d’autres heures. Les autres mois, les heures ci-dessus s’appliquent.';
  @override
  String get seizoenMaanden =>
      'Quels mois\u00A0?';
  @override
  String get seizoenGeenMaand =>
      'Choisissez au moins un mois. Sans mois, ces heures ne s’appliquent jamais.';
  @override
  String get seizoenWeekendVoorrang =>
      'Le week-end, ce que vous avez choisi pour le week-end s’applique, aussi pendant ces mois.';
  @override
  String get nlVoorstel =>
      'C’est le cas le plus souvent. Dans certaines régions, c’est différent\u00A0: regardez votre contrat.';
  @override
  String get prijzenVraag =>
      'Combien coûte un kWh\u00A0? Vous pouvez laisser vide.';
  @override
  String get bandLaag =>
      'Gratuit ou très bon marché';
  @override
  String get bandDal =>
      'Heures creuses';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Une partie du programme tourne pendant les heures moins chères ($tijd).";
  @override
  String get bandMidden =>
      'Heures normales';
  @override
  String get bandPiek =>
      'Heures pleines';
  @override
  String get prijsPerKwh =>
      'Prix par kWh';
  @override
  String get geenGoedkoopMoment =>
      'Aujourd’hui, plus aucun moment bon marché ne convient.';
  @override
  String get heleDagGoedkoop =>
      'Aujourd’hui, votre tarif réduit s’applique toute la journée. L’heure ne compte pas.';
  @override
  String get eenPrijs =>
      'Vous payez le même prix toute la journée. L’heure ne compte donc pas.';
  @override
  String get prijsUitnodiging =>
      'Indiquez vos prix pour voir ce que vous économisez.';
  @override
  String get prijzenInvullen =>
      'Indiquer les prix';
  @override
  String get goedkoopTitel =>
      'Heures creuses et conseils';
  @override
  String get goedkoopUitleg =>
      clockTexts('Par rapport au prix moyen de 07:00 à 22:00 ce jour-là.');
  @override
  String get tipKop =>
      'Conseil';
  @override
  String get tipWas30 =>
      'Lavez à 30\u00A0°C au lieu de 40\u00A0°C. La machine consomme alors 2 à 3 fois moins d’électricité.';
  @override
  String get tipWasEco =>
      'Choisissez le programme éco 40-60. Il consomme en moyenne 25\u00A0% d’électricité en moins que le coton.';
  @override
  String get tipWasVol =>
      'Lavez toujours avec un tambour plein.';
  @override
  String get tipVaatEco =>
      'Mettez le lave-vaisselle en mode éco. Cela économise plus de 25\u00A0% d’électricité.';
  @override
  String get tipVaatVol =>
      'Ne lancez le lave-vaisselle que s’il est complètement plein. Il tourne alors moins souvent\u00A0: toujours plein au lieu de rempli aux trois quarts, cela économise près de 20\u00A0% d’électricité.';
  @override
  String get tipVoorspoelen =>
      'Ne prérincez pas la vaisselle à l’eau chaude.';
  @override
  String get tipLijn =>
      'Il fait beau aujourd’hui. Étendez le linge dehors au lieu d’utiliser le sèche-linge.';
  @override
  String get tipWarmtepomp =>
      'Un sèche-linge à pompe à chaleur consomme environ 70\u00A0% d’électricité en moins qu’un sèche-linge classique.';
  @override
  String get doeIk =>
      'Je le fais';
  @override
  String get nietVoorMij =>
      'Pas pour moi';
  @override
  String get tipGeteld =>
      'Compté';
  @override
  String contractHintLand(String naam) =>
      'Sur votre facture, cela s’appelle\u00A0: $naam.';
  @override
  String bron(String b) =>
      'Source\u00A0: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} aux heures creuses';
  @override
  String tipScheelt(String x) =>
      'Économise ${approx(x)} à chaque fois.';
  @override
  String goedkoopWeek(int n) =>
      'Cette semaine $n× aux heures creuses';
  @override
  String tipsAantal(int n) =>
      'Conseils suivis\u00A0: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Moins cher\u00A0: $uren${weekend ? ', tout le week-end' : ''}${zondag ? ', tout le dimanche' : ''}${feestdagen ? ' et les jours fériés' : ''}';
  @override
  String get huisNieuweCode =>
      'Créer un nouveau code de liaison';
  @override
  String get huisNieuweCodeVraag =>
      'Faites-le si quelqu’un a le code et ne devrait pas voir vos cycles, par exemple sur un ancien téléphone. Ce téléphone n’utilise ensuite plus que le nouveau code. Faites saisir le nouveau code une fois, rapidement, sur les autres téléphones du foyer : d’ici là, qui a l’ancien code voit encore ce qu’ils partagent.';
  @override
  String get huisNieuweCodeKnop =>
      'Créer un nouveau code';
  @override
  String get huisNieuweCodeGemaakt =>
      'Nouveau code créé. Envoyez-le aux autres téléphones du foyer.';
  @override
  String get huisVerhuisd =>
      'Quelqu’un de votre foyer a créé un nouveau code. Demandez le nouveau code et saisissez-le ci-dessous.';
  @override
  String get huisOpnieuwKoppelen =>
      'Après la restauration d’une sauvegarde, ce téléphone n’est plus relié. Reliez-le à nouveau.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notification prévue à $tijd.',
        DayNote.sent => 'Notification envoyée à $tijd.',
        DayNote.heldBack => 'La notification de $tijd n’est pas encore arrivée\u00A0: Android la retient.',
        DayNote.off => 'Pas de notification\u00A0: la notification du matin est désactivée.',
        DayNote.quiet => 'Pas de notification\u00A0: les notifications sont en pause.',
        DayNote.noForecast => 'Pas de notification\u00A0: il n’y avait pas encore de prévisions.',
        DayNote.trialOver => 'Pas de notification\u00A0: l’essai est terminé.',
        DayNote.trialNotStarted => 'Pas de notification\u00A0: l’essai n’a pas encore commencé.',
        DayNote.otherZone => 'Pas de notification\u00A0: votre téléphone était dans un autre fuseau horaire.',
        DayNote.noGoodMoment => 'Pas de notification\u00A0: pas de bon moment avec du soleil.',
        DayNote.rhythm => 'Pas de notification\u00A0: pas un de vos jours les plus ensoleillés.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Pas de notification\u00A0: le même soleil que les jours précédents, où vous en avez déjà reçu une.',
        DayNote.notRun => 'Pas de notification\u00A0: l’app n’a pas pu planifier.',
      };
  @override
  String get meldingPerDag => 'Par jour';
  @override
  String get checkAllesGoed => 'Sur ce téléphone, tout est prêt pour la notification.';
  @override
  String get fixMeldingen => 'Activer les notifications';
  @override
  String get fixBatterij => 'Ouvrir le réglage de batterie';
  @override
  String fixUitleg(String merk) => 'Aide pour $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} d’électricité de vos propres panneaux';
  @override
  String planScheelt(String money) => 'Ce plan vous fait économiser environ $money';
  @override
  String get overzichtTitel =>
      "Vos économies";
  @override
  String get dezeWeek => 'Cette semaine';
  @override
  String get dezeMaand => 'Ce mois-ci';
  @override
  String get sindsBegin => 'Depuis le début';
  @override
  String waardVanaf(String money, int year) =>
      'Quand la compensation s’arrête ($year), la même quantité de votre propre soleil vaut ${approx(money)}. Ce que vous faites d’ici là relève encore de la compensation.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimation\u00A0: ce que chaque cycle consomme environ. Argent\u00A0: l’électricité en plus de votre propre soleil, multipliée par ce qu’un kWh de celle-ci vaut de plus qu’un kWh injecté.'
      : 'Estimation\u00A0: ce que chaque cycle consomme environ.';
  @override
  String get overzichtSamen =>
      'La semaine et le mois comptent votre foyer. Depuis le début\u00A0: seulement vos cycles.';
  @override
  String get voorwaarden => 'Conditions';
  @override
  String get koopGeldTerug =>
      "Cela ne vous convient pas\u00A0? Remboursé sur simple demande dans les 14\u00A0jours suivant l’achat.";
  @override
  String get ogVraag =>
      "Pas de raccordement au réseau électrique (maison, chalet, bateau, camping-car)";
  @override
  String get ogVraagUitleg =>
      'Pour un chalet, un bateau, un camping-car ou une maison avec seulement des panneaux et une batterie. L’app compte alors en kWh et en batterie, pas en argent.';
  @override
  String get ogTitel =>
      'Hors réseau et batterie';
  @override
  String ogKort(String kwh, int pct) =>
      'Batterie $kwh\u00A0kWh, ${percent(pct)} utilisable';
  @override
  String get ogBatterijKwh =>
      'Quelle est la taille de votre batterie\u00A0?';
  @override
  String get ogBatterijKwhHint =>
      'Volts × Ah ÷ 1\u00A0000. Par exemple\u00A0: 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Type de batterie';
  @override
  String get ogLithium =>
      'Lithium (LiFePO4)';
  @override
  String get ogLood =>
      'Plomb, AGM ou gel';
  @override
  String ogBruikbaar(int pct) =>
      'Vous utilisez au plus ${percent(pct)} de la batterie';
  @override
  String get ogBruikbaarUitleg =>
      'Une batterie au plomb dure bien moins si vous la videz sous la moitié. Elle s’use aussi si elle reste longtemps sans être pleine. Rechargez-la donc complètement de temps en temps.';
  @override
  String get ogVerbruik =>
      'Consommation par jour sans les gros appareils';
  @override
  String get ogVerbruikUitleg =>
      'Frigo, lampes, pompe, recharges et votre onduleur lui-même. Pas le lave-linge\u00A0: l’app le planifie.';
  @override
  String get ogSchatten =>
      'Aidez-moi à estimer';
  @override
  String ogApparaat(int n) =>
      'Appareil $n';
  @override
  String get ogWatt =>
      'Watts';
  @override
  String get ogUren =>
      'Heures par jour';
  @override
  String ogSchatting(String kwh) =>
      'Au total ${approxKwh(kwh)} par jour';
  @override
  String get ogOmvormer =>
      'Combien de watts votre onduleur peut-il fournir\u00A0?';
  @override
  String get ogOmvormerUitleg =>
      'C’est sur la plaque signalétique. Laissez vide si vous ne savez pas.';
  @override
  String get ogWaarschuw =>
      'Me prévenir la veille d’un jour où la batterie sera juste';
  @override
  String get ogKaartTitel =>
      'Votre batterie';
  @override
  String ogNu(int pct) =>
      'Maintenant ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Ce soir ${approxPercent(pct)}' : 'Demain soir ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'En plus aujourd’hui\u00A0: ${approxKwh(kwh)} pour la lessive.' : 'En plus demain\u00A0: ${approxKwh(kwh)} pour la lessive.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Assez aujourd’hui pour l’usage courant, peu de reste pour les gros appareils.' : 'Assez demain pour l’usage courant, peu de reste pour les gros appareils.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Batterie juste aujourd’hui\u00A0: économisez ou prévoyez le groupe électrogène.' : 'Batterie juste demain\u00A0: économisez ou prévoyez le groupe électrogène.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'À partir de ${weekdagLang(weekday)}, votre batterie sera juste. Faites plutôt la lessive avant.';
  @override
  String get ogGeschat =>
      'Estimation\u00A0: l’app ne sait pas à quel point votre batterie est pleine.';
  @override
  String get ogStandKnop =>
      'Niveau actuel\u00A0?';
  @override
  String get ogStandVraag =>
      'Quel est le niveau de votre batterie\u00A0?';
  @override
  String get ogStandUitleg =>
      'Regardez votre moniteur de batterie ou votre onduleur.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Ne tient pas dans votre batterie aujourd’hui\u00A0: $names.' : 'Ne tient pas dans votre batterie demain\u00A0: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Trop puissant pour votre onduleur\u00A0: $names.';
  @override
  String get ogKoudeWas =>
      "Un lavage à froid ne chauffe pas l’eau et demande bien moins d’électricité.";
  @override
  String get ogMeldingTitel =>
      'Demain, la batterie sera juste';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Votre batterie sera sans doute vide demain vers $tijd. Économisez l’énergie ou prévoyez le groupe électrogène.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Votre batterie sera sans doute vide demain. Économisez l’énergie ou prévoyez le groupe électrogène.' : 'Demain, votre batterie descendra à ${approxPercent(pct)}. Économisez l’énergie.';
  @override
  String get prijsKop => 'Contrat dynamique';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Moment le moins cher${nacht ? ' (cette nuit)' : ''}\u00A0: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'L\u2019électricité est chère ${isToday ? 'aujourd\u2019hui' : 'demain'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Le prix de marché est négatif ${isToday ? "aujourd\u2019hui" : "demain"} de $van à $tot. L’électricité est alors la moins chère de la journée. Ce qui doit tourner de toute façon\u00A0: à ce moment-là.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Le prix de marché est négatif en ce moment, jusqu’à $tot. L’électricité est maintenant la moins chère de la journée. Ce qui doit tourner de toute façon\u00A0: maintenant.";
  @override
  String get prijsBron =>
      'Prix de marché (contrat dynamique)\u00A0: Energinet (www.energidataservice.dk), CC BY 4.0. L\u2019app les classe par jour.';
  @override
  String get schattingLabel =>
      "Estimation";
  @override
  String get schattingLabelUitleg =>
      "Estimation, pas le prix de marché. Touchez pour en savoir plus.";
  @override
  String get schattingUitlegTitel =>
      "Comment nous faisons cette estimation";
  @override
  String get schattingKopEigen =>
      "Notre propre calcul";
  @override
  String get schattingKopHoe =>
      "Comment nous calculons";
  @override
  String get schattingKopGoed =>
      "Quelle est la qualité de l’estimation\u00A0?";
  @override
  String get schattingKopBronnen =>
      "Sources";
  @override
  String get schattingKopNiet =>
      "Ce que nous n’utilisons pas";
  @override
  String get schattingEigen =>
      "Les prix horaires dans l’app sont une estimation faite par SunMoment. Ce n’est pas le vrai prix de marché, et le vrai prix peut être différent. C’est pourquoi, avec une estimation, vous ne voyez aucun montant pour ce que vous coûte un kWh.";
  @override
  String get schattingMethodeNu =>
      "La bourse de l’électricité publie chaque jour les prix horaires du lendemain. L’app n’a pas ces prix pour votre pays, alors nous les calculons nous-mêmes. Nous partons des prix de marché des pays voisins, tels qu’Energinet les publie sous licence ouverte, et nous les ajustons avec les prévisions de vent, de soleil et de consommation d’électricité en Allemagne et au Danemark.";
  @override
  String get schattingMethodeVooruit =>
      "Pour les jours qui n’ont pas encore de prix, nous calculons à l’avance. Nous regardons seulement les vrais prix des derniers jours dans cette zone, ainsi que le jour et l’heure. Nous n’utilisons pas ici de prévisions météo. Plus c’est loin, moins c’est sûr.";
  // French: the plural starts at 2, so "1,9 centime" but "2,1 centimes".
  static String _centimes(String cent) {
    final value = double.tryParse(cent.replaceAll(',', '.')) ?? 0;
    return value >= 2 ? '$cent centimes' : '$cent centime';
  }

  @override
  String schattingFout(String cent) =>
      "En moyenne, l’estimation s’écartait du vrai prix d’environ ${_centimes(cent)} par kWh.";
  @override
  String schattingTop3(int n) =>
      "Si l’on regarde les 3 heures les moins chères d’une journée, l’estimation en avait en moyenne $n sur 10 de justes.";
  @override
  String schattingBand(int n) =>
      "Vous voyez parfois une fourchette\u00A0: «\u00A0probablement entre … et …\u00A0». Dans $n cas sur 10, le vrai prix était dans cette fourchette.";
  @override
  String get schattingNietTeMeten =>
      "Nous ne pouvons pas le mesurer pour votre pays lui-même, car nous n’avons pas le vrai prix. Nous le mesurons donc dans des zones semblables où nous connaissons le vrai prix. Dans votre pays, l’écart peut être plus grand.";
  @override
  String get schattingAchterafGemeten =>
      "Nous le mesurons en comparant ensuite l’estimation au vrai prix.";
  @override
  String schattingGemetenOp(String waar) =>
      "Mesuré sur\u00A0: $waar.";
  @override
  String get schattingZekerHoog =>
      "Niveau de confiance\u00A0: élevé.";
  @override
  String get schattingZekerMiddel =>
      "Niveau de confiance\u00A0: moyen. Utilisez l’estimation comme repère, pas comme promesse.";
  @override
  String get schattingZekerLaag =>
      "Niveau de confiance\u00A0: faible. Utilisez l’estimation seulement comme repère approximatif.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Ces chiffres ont été mis à jour le $datum.";
  @override
  String get schattingBronnenUitleg =>
      "L’estimation est notre propre travail, faite à partir de données ouvertes. Nous avons modifié ces données. Leurs auteurs n’ont ni fait ni approuvé l’estimation.";
  @override
  String get schattingNiet =>
      "Rien sur vous n’est envoyé\u00A0: l’app récupère seulement le fichier de votre zone de prix, le même pour tout le monde là-bas. Comme pour toute requête, le serveur voit votre adresse IP (voir la déclaration de confidentialité). Nous n’utilisons aucune donnée payante de la bourse de l’électricité, seulement des données ouvertes sous licence ou avec une autorisation écrite.";
  @override
  String get schattingTwijfel =>
      "Un doute\u00A0? Regardez l’app de votre fournisseur\u00A0: votre vrai prix y figure.";
  @override
  String get schattingWebsite =>
      "Plus d’explications sur notre site";
  @override
  String get schattingNietBeschikbaar =>
      "Il n’y a pas d’estimation du prix horaire pour votre zone en ce moment. L’app n’utilise alors pas de prix horaires.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Dans des zones semblables à la vôtre, l’estimation s’écartait en moyenne d’environ ${_centimes(cent)} par kWh du vrai prix de marché.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Quelles heures seront exactement les moins chères, c’est difficile à dire quelques jours à l’avance. Sur les 3 heures les moins chères d’une journée, l’estimation n’en avait en moyenne que $n sur 10 de justes, à peu près aussi souvent qu’en regardant simplement la semaine précédente. L’estimation dit surtout si une journée sera bon marché ou chère.";
  @override
  String get schattingAchtervoegsel =>
      " (estimation)";
  @override
  String get uurprijzenNzOpDeDag =>
      "En Nouvelle-Zélande, les prix horaires n’arrivent que le jour même, en général dans la matinée.";
  @override
  String get prijsBronNz =>
      "Prix horaires en Nouvelle-Zélande\u00A0: prévision de l’Electricity Authority, CC BY 4.0. L’app les classe par jour.";
  @override
  String prijsBronPse(String dag) =>
      "Prix horaires en Pologne\u00A0: RCE de PSE S.A. (raporty.pse.pl), récupérés le $dag. L’app a traité ces données et les classe par jour.";
  @override
  String get prijsOntarioRpp =>
      "La plupart des ménages de l’Ontario paient un tarif fixe selon l’heure. Ne choisissez ceci que si votre prix de l’électricité suit le marché heure par heure.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Prévu bon marché${nacht ? ' (cette nuit)' : ''}\u00A0: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Le prix de gros prévu est négatif ${isToday ? "aujourd\u2019hui" : "demain"} de $van à $tot. L’électricité sera alors probablement la moins chère de la journée. Ce qui doit tourner de toute façon\u00A0: à ce moment-là.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Le prix de gros prévu est négatif en ce moment, jusqu’à $tot. L’électricité est maintenant probablement la moins chère de la journée. Ce qui doit tourner de toute façon\u00A0: maintenant.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Prix de gros prévu pendant le cycle\u00A0: $prijs par kWh en moyenne. À un moment ordinaire ($van–$tot) ce jour-là\u00A0: $gewoon en moyenne.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Prix de gros prévu sous 0\u00A0: $venster";
  @override
  String get prijsBronIeso =>
      "Prix horaires en Ontario\u00A0: IESO. © Independent Electricity System Operator\u00A0; voir les conditions d’utilisation sur www.ieso.ca. L’app les classe par jour.";
  @override
  String get prijsSchattingBron =>
      'Prix horaires estimés\u00A0: notre propre estimation, pas un prix de marché. Établie à partir des prix de marché des pays voisins (Source\u00A0: Energinet, www.energidataservice.dk) et de prévisions allemandes (Source\u00A0: Bundesnetzagentur | SMARD.de), CC BY 4.0, modifiés. Le prix réel peut être différent.';
  @override
  String get prijsBronAemo =>
      'Prix de marché (contrat dynamique) en Australie. Source\u00A0: AEMO. L\u2019app les classe par jour.';
  @override
  String tariefBedoelJe(String amount) =>
      'C’est trop pour 1\u00A0kWh. Vous voulez dire $amount\u00A0?';
  @override
  String get tariefTitel =>
      'Votre prix de l’électricité';
  @override
  String get tariefPrijsKort =>
      'Prix par kWh';
  @override
  String get tariefPrijsVraag =>
      'Combien payez-vous par kWh\u00A0? Taxes et TVA comprises. C’est sur votre facture.';
  @override
  String get tariefTerugKort =>
      'Rachat par kWh injecté';
  @override
  String get tariefTerugVraag =>
      'Combien touchez-vous par kWh injecté\u00A0? Si vous ne touchez rien, indiquez 0.';
  @override
  String get tariefSaldeerVraag =>
      'Mon compteur tourne à l’envers (compensation)';
  @override
  String get tariefSaldeerUitleg =>
      'Le courant que vous injectez est compensé avec celui que vous prélevez.';
  @override
  String get tariefSaldeerTot =>
      'Jusqu’à la fin de quelle année\u00A0?';
  @override
  String get tariefWeetNiet =>
      'Je ne sais pas';
  @override
  String get btwFout =>
      "Saisissez un pourcentage de 0 à 50, par exemple 20 ou 5,5.";
  @override
  String get tariefFout =>
      'Indiquez un montant par kWh, avec une virgule ou un point.';
  @override
  String tariefSchatting(String gap) =>
      'Estimation pour votre pays\u00A0: un kWh utilisé vous-même vaut environ $gap de plus qu’un kWh injecté.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Vous recevez quand même une rémunération pour ce que vous injectez\u00A0? Indiquez alors votre propre tarif.';
  @override
  String get tariefUitnodiging =>
      'Indiquez votre prix de l’électricité pour voir ce que cela rapporte.';
  @override
  String get tariefInvullen =>
      'Indiquer le prix';
  @override
  String get metJouwTarief =>
      'avec votre tarif';
  @override
  String get tariefSaldeert =>
      'Tant que vous êtes en compensation, bien choisir l’heure change peu votre facture.';
  @override
  String get tariefGeenVerschil =>
      'Avec votre tarif, consommer vous-même ne vaut pas plus qu’injecter. Bien choisir l’heure rapporte alors peu.';
  @override
  String maandBespaard(String money) =>
      'Cela vous a fait économiser ${approx(money)}';
  @override
  String get tariefWissen =>
      'Effacer';
  @override
  String maandNaam(int month) => const [
        'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet',
        'août', 'septembre', 'octobre', 'novembre', 'décembre'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} au soleil';
  }
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Ensemble\u00A0: ' : ''}$runs× au soleil, '
      'sur ${_plural(days, one: '$days jour', other: '$days jours')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Environ $kwh\u00A0kWh utilisés au bon moment (estimation)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Ensemble\u00A0: ' : ''}$runs× au soleil cette semaine, '
      'sur ${_plural(days, one: '$days jour', other: '$days jours')}';
  @override
  String get kaartSluiten => 'Fermer';
  @override
  String datumKort(DateTime d) => '${d.day == 1 ? '1er' : d.day} ${const [
        'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août',
        'sept.', 'oct.', 'nov.', 'déc.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()}. ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 jours';
  @override
  String get pauzeWeek => '1 semaine';
  @override
  String get pauze2Weken => '2 semaines';
  @override
  String get pauzeDatum => 'Choisir une date…';
  @override
  String pauzeTot(String datum) => 'En pause jusqu’au $datum';
  @override
  String pauzeKort(String datum) => 'en pause jusqu’au $datum';
  @override
  String pauzeVandaag(String datum) =>
      'Notifications en pause jusqu’au $datum';
  @override
  String pauzeCheck(String datum) =>
      'Vos notifications sont en pause jusqu’au ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Réactiver';
  @override
  String get snelMorgenKort => 'Demain';
  @override
  String get snelMorgenLang => 'Plan de demain';
  @override
  String get snelDelenKort => 'Partager';
  @override
  String get snelDelenLang => 'Partager le plan';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Votre kit solaire de balcon n’a pas eu autant de soleil depuis le '
          '${d.day == 1 ? '1er' : d.day} ${maandNaam(d.month)}.'
      : 'Votre toit n’a pas eu autant de soleil depuis le '
      '${d.day == 1 ? '1er' : d.day} ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Votre kit solaire de balcon n’a pas eu autant de soleil depuis $maanden mois.'
      : 'Votre toit n’a pas eu autant de soleil depuis $maanden mois.';
  @override
  String get perWeekKop => 'Par semaine';
  @override
  String get perWeekGeleerd =>
      'C’est le nombre de fois où vous les avez allumés.';
  @override
  String get kloptGisteren => 'Hier, c’était juste ?';
  @override
  String get weetJePrecies =>
      'Vous connaissez le chiffre exact ? Saisissez les kWh';
  @override
  String get nietPerWeek => 'jamais';
  @override
  String zetTimerOp(String uren) => 'Réglez sur $uren le départ différé';
  @override
  String klaarRondZin(String tijd) => 'Fini vers $tijd.';
  @override
  String startZelfRond(String tijd) =>
      'L’appareil démarre tout seul vers $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Réglez ${_plural(n, one: 'le départ différé', other: 'les départs différés')} '
      '${vanaf == null ? 'demain matin' : 'demain, à partir de $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Votre plan pour ${isToday ? 'aujourd’hui' : 'demain'}';
  @override
  String get kiesEerstTimer => 'Choisissez d’abord votre départ différé';
  @override
  String voorstelLabel(String namen) => 'proposition : $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Enregistré. Encore $n ${_plural(n, one: 'jour', other: 'jours')}, puis la prévision s’adapte à vos panneaux.';
  @override
  String get opbrengstLeert =>
      'Enregistré. La prévision s’adapte à vos panneaux.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'L’app prévoit maintenant ${percent(pct)} ${lager ? 'de moins' : 'de plus'}. Elle l’a appris de $dagen jours que vous avez saisis.';
  // begin il
  @override
  String get ilTitel =>
      'Apprendre de votre onduleur';
  @override
  String get ilUitleg =>
      'Le soir, l’app lit combien d’électricité vos panneaux ont produite dans la journée. La prévision correspond ainsi de mieux en mieux à votre toit. L’appareil doit mesurer tous vos panneaux.';
  @override
  String get ilWacht =>
      'Aucune journée entière mesurée pour l’instant. Ouvrez l’app deux soirs de suite, après le coucher du soleil et chez vous.';
  @override
  String ilControle(int n) =>
      'Jours mesurés\u00A0: $n sur 5. Ensuite, l’app en tire des leçons.';
  @override
  String ilAnders(String paneel) =>
      'La mesure est très loin de ce que l’app prévoit. L’app n’en tient donc pas compte. L’appareil mesure-t-il tous vos panneaux\u00A0? Vos données sous «\u00A0$paneel\u00A0» sont-elles justes\u00A0?';
  @override
  String ilLeert(int n) =>
      'L’app apprend de vos panneaux. Jours mesurés\u00A0: $n.';
  @override
  String get ilWeg =>
      'Les jours mesurés sont supprimés. Vos propres saisies restent.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'L’app prévoit maintenant ${percent(pct)} ${lager ? 'de moins' : 'de plus'}. Elle l’a appris de votre production mesurée.';
  @override
  String get ilFactorGoed =>
      'La prévision correspond bien à votre production mesurée.';
  @override
  String ilMarge(int pct) =>
      '4 jours sur 5, vos panneaux ont produit au plus ${percent(pct)} de plus ou de moins que prévu.';
  @override
  String ilWaakhond(String titel) =>
      '«\u00A0$titel\u00A0» est activé\u00A0? Alors ce que l’app mesure elle-même compte aussi. Vos propres saisies passent en premier.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'La prévision correspond bien à vos saisies ($dagen jours).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Profitez ${isToday ? 'd’aujourd’hui' : 'de demain'}\u00A0: ensuite, probablement '
      '${switch (n) { 2 => 'deux', 3 => 'trois', _ => 'quelques' }} jours avec beaucoup moins de soleil.';
  @override
  String get grijsNa => ' Ensuite, moins de soleil.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Par semaine\u00A0: $lijst.${geleerd ? ' C’est le nombre de fois où vous les avez allumés.' : ''}';
  @override
  String get voorstelAanpassen => 'Modifier';
  @override
  String get hoeVaakPerWeek =>
      'Combien de fois par semaine chaque appareil tourne-t-il\u00A0?';
  @override
  String get geenVoorstel => 'Pas de proposition';
  @override
  String heroTimerNu(String namen) =>
      'Réglez le départ différé maintenant : $namen';
  @override
  String heroAanNu(String namen) => 'Allumez maintenant : $namen';
  @override
  String get statusTimerNu => 'Régler maintenant';
  @override
  String get statusAanNu => 'Allumer maintenant';
  @override
  String get timerGezet => 'Départ différé réglé';
  @override
  String timerGezetRond(String tijd) =>
      'Départ différé réglé · démarre vers $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) =>
      '$apparaat : le départ différé est réglé';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Prévu ${isToday ? 'aujourd’hui' : 'demain'} : ${approxKwh(kwh)} venant de votre toit';
  @override
  String get koopGratis =>
      'Reste gratuit : le moment le plus ensoleillé du jour.';
  @override
  String get koopOok => 'En achetant une fois, vous avez aussi :';
  @override
  List<String> get koopPunten => const [
        'Votre plan avec les réglages du départ différé',
        'Les notifications',
        'Demain et les prochains jours',
        'Le widget',
        'La voiture et le chauffe-eau',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat : c’est lancé';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. C’est noté.'
          : '$apparaat : c’est lancé et noté.';
  @override
  String aangezetOm(String tijd) => 'Lancé à $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat\u00A0: c’est lancé';
  @override
  String get opbrengstFout => 'Saisissez un nombre, par exemple 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Hier, l’app prévoyait $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "C’est plus que ce que vos panneaux peuvent donner en un jour. Est-ce écrit Wh ? Divisez alors par 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Heures de $plaats. Les notifications sont en pause tant que votre téléphone est dans un autre fuseau horaire.';
  @override
  String zonweekBespaard(String money) => 'Économisé depuis le début\u00A0: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'À partir de $year, cela vous fait économiser environ $money';
  @override
  String get waakhond => 'Surveillance de production';
  @override
  String get waakhondUnknown =>
      'Pas encore assez de données. Saisissez de temps en temps votre production du jour, et l’app vérifiera si vos panneaux produisent ce qu’ils devraient.';
  @override
  String waakhondHealthy(int pct) =>
      'Vos panneaux produisent environ ${percent(pct)} de ce que prévoit l’app. Tout semble normal.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Vos panneaux produisent environ ${percent(pct)} de ce que prévoit l’app, un peu moins que d’habitude. Surveillez-les (ombre, saleté\u00A0?).';
  @override
  String waakhondCheck(int pct) =>
      'Depuis un moment, vos panneaux ne produisent qu’environ ${percent(pct)} de ce que prévoit l’app. Vérifiez votre installation\u00A0: regardez l’app de votre onduleur et appelez votre installateur tant que la garantie court.';
  @override
  String get voerOpbrengstIn => 'Saisir la production d’hier';
  @override
  String get opbrengstVraag =>
      'Combien de kWh l’app de votre onduleur indiquait-elle pour hier\u00A0?';
  @override
  String get opbrengstVeld =>
      'Production d’hier';
  @override
  String get waakhondUitlegTitel =>
      'À quoi sert la surveillance\u00A0?';
  @override
  String get waakhondUitleg =>
      'Chaque jour, l’app calcule combien d’électricité vos panneaux devraient produire.\n\nDe temps en temps, saisissez ce qu’indique l’app de votre onduleur. La surveillance compare alors ces deux chiffres. Seuls les jours avec assez de soleil comptent.\n\nDès que vous avez saisi au moins 5 de ces jours, la surveillance compare la moyenne des derniers jours saisis (20 au plus) avec ce qui était prévu. Vous voyez le résultat ici, sur l’écran Aujourd’hui. Si c’est nettement trop bas, il y a peut-être un problème\u00A0: un onduleur qui se coupe souvent, un panneau abîmé, de la saleté ou une nouvelle ombre.\n\nCe que vous saisissez sert aussi à ajuster la prévision. Les jours récents comptent le plus.\n\nSi vous ne saisissez rien, la surveillance ne fait rien.';
  @override
  String get begrepen =>
      'Compris';
  @override
  String get opslaan => 'Enregistrer';
  @override
  String get annuleren => 'Annuler';
  @override
  String get opbrengstBedankt => 'Enregistré. La surveillance s’en occupe.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Aujourd’hui' : 'Demain';
    final dayLower = isToday ? 'aujourd’hui' : 'demain';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day, ${approxPercent(pct)} de moins à cause de la chaleur sur votre kit solaire de balcon (estimation).'
          : '$day, ${approxPercent(pct)} de moins à cause de la chaleur sur votre toit (estimation).',
      ExplanationKind.heavyClouds =>
        'Nuages épais $dayLower\u00A0: vos panneaux produisent peu.',
      ExplanationKind.mixedClouds =>
        '$day, probablement nuageux par moments : le soleil va et vient.',
      ExplanationKind.evenGrey =>
        '$day, probablement gris uniforme (brouillard ou fine couche nuageuse)\u00A0: vos panneaux produisent moins toute la journée.',
      ExplanationKind.clearCool =>
        'Ciel clair et assez frais — conditions idéales pour vos panneaux.',
      ExplanationKind.clearLowSun => balkon
          ? '$day\u00A0: ciel clair, mais à cette période de l’année le soleil est trop bas pour votre kit solaire de balcon.'
          : '$day\u00A0: ciel clair, mais à cette période de l’année le soleil est trop bas pour votre toit.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Ensoleillé aujourd’hui' : 'Soleil et nuages'}\u00A0: $window';
  @override
  String get tikVoorPlan => ' Touchez pour voir tout votre plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Ensoleillé demain' : 'Soleil et nuages demain'}\u00A0: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name : réglez sur $uren le départ différé, ce soir. L’appareil aura fini demain vers $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name : réglez sur $uren le départ différé, ce soir. L’appareil démarrera demain vers $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name : ce soir, réglez l’heure de fin sur $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name\u00A0: à allumer demain à $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name\u00A0: délai trop long pour le départ différé — à régler demain matin.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name\u00A0: délai trop long pour le départ différé — à régler à partir de $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Peu de soleil aujourd’hui' : 'Peu de soleil demain';
  @override
  String get widgetOud => 'Ouvrez SunMoment pour un nouveau plan';
  @override
  String widgetBijgewerkt(String tijd) => 'mis à jour\u00A0: $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'mis à jour ${opDag(weekday)} à $tijd';
  @override
  String get widgetPinTitel => 'Ajoutez SunMoment à votre écran d’accueil';
  @override
  String get widgetPinUitleg => 'Voyez le plan du jour sans ouvrir l’app.';
  @override
  String get widgetPinKnop => 'Ajouter le widget';
  @override
  String get nietNu => 'Pas maintenant';

  @override
  String get feedbackTitel => 'Avis et aide';
  @override
  String get feedbackRij => 'Envoyez-nous un message';
  @override
  String feedbackNaar(String email) => 'Notre adresse e-mail\u00A0: $email';
  @override
  String get feedbackUitleg =>
      'Quelque chose ne va pas, ou une idée\u00A0? Votre message part avec votre propre app d’e-mail ou de messagerie. Écrivez en français, sans souci.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Quelque chose ne va pas',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idée',
    FeedbackKind.melding => 'La notification n’arrive pas',
    FeedbackKind.anders => 'Autre chose',
  };
  @override
  String get feedbackBericht => 'Votre message';
  @override
  String get feedbackTechInfo => 'Joindre les infos techniques';
  @override
  String get feedbackTechUitleg =>
      'Cela nous aide à corriger les problèmes. Ni nom ni adresse, mais votre lieu et vos réglages\u00A0: vous voyez ci-dessous exactement ce qui est joint. Votre app d’e-mail envoie toutefois votre adresse e-mail.';
  @override
  String get feedbackVersturen => 'Envoyer';
  @override
  String get feedbackKopieer => 'Copier';
  @override
  String get feedbackGekopieerd => 'Copié. Collez-le dans un e-mail ou un message.';
  @override
  String get feedbackGeenApp =>
      'Aucune app trouvée pour l’envoyer. Le texte est copié\u00A0; collez-le dans un e-mail ou un message.';
  @override
  String get feedbackGeenAppVraag =>
      'Aucune app trouvée pour l’envoyer. Copier le texte pour le coller vous-même dans un e-mail ou un message\u00A0?';
  @override
  String get techInfoKop => 'Infos techniques (vous pouvez les supprimer)';
  @override
  String get beoordeel => 'Noter SunMoment';
  @override
  String get checkTitel => 'Vérifier les notifications';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Les notifications sont activées pour SunMoment'
      : 'Les notifications sont désactivées pour SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'La catégorie «\u00A0$naam\u00A0» est activée'
      : 'La catégorie «\u00A0$naam\u00A0» est désactivée dans Android';
  @override
  String get checkBatterijOfStop =>
      'L’économiseur de batterie peut bloquer la notification. Ou avez-vous forcé l’arrêt de SunMoment dans les réglages du téléphone ? Les notifications prévues sont alors supprimées jusqu’à ce que vous rouvriez l’app.';
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batterie\u00A0: non restreinte'
      : 'L’économie de batterie peut bloquer la notification';
  @override
  String checkGepland(bool ok) => ok
      ? 'La prochaine notification du matin est programmée'
      : 'Aucune notification du matin programmée. C’est normal s’il y a peu de soleil, ou si ce n’est pas l’un de vos jours les plus ensoleillés.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'L’app ne s’est pas encore mise à jour d’elle-même. Cela se fait d’ici un jour.'
      : 'Dernière mise à jour automatique\u00A0: $tijd';
  @override
  String get openAppInstellingen => 'Ouvrir les paramètres de l’app';

  @override
  String weetjesTitel(Country c) => 'Bon à savoir';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Allumez les appareils l’un après l’autre', 'Les lave-linge et lave-vaisselle consomment le plus quand ils chauffent. L’un après l’autre, une plus grande part est couverte par votre électricité solaire.');
  static const _weetje2 = ('Batterie domestique\u00A0: calculez d’abord', 'Une batterie met souvent de nombreuses années à être rentable. Faites le calcul avec votre propre consommation.');
  static const _weetje3 = ('Sèche-linge seulement quand quelqu’un est là', 'Les experts en sécurité conseillent de ne pas faire tourner le sèche-linge quand personne n’est à la maison. Installez un détecteur de fumée dans la pièce où il se trouve.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'La compensation prend fin d’un coup le 1er\u00A0janvier 2027',
        'Il n’y a pas de baisse progressive. Ensuite, le courant que vous utilisez vous-même vaut beaucoup plus que celui que vous injectez.',
      ),
      (
        'Un contrat fixe ne garde en général pas la compensation',
        'À partir de 2027, vous payez la taxe sur l’énergie et la TVA sur tout le courant du réseau, même avec un contrat fixe. C’est peut-être différent seulement si votre contrat promet la compensation noir sur blanc. Lisez-le.',
      ),
      (
        'À partir de 2027 : consommer soi-même vaut environ 0,22⁠–⁠0,30 € par kWh',
        'Avec la plupart des contrats fixes, injecter ne rapporte presque rien en net : de 0 à 3 centimes par kWh.',
      ),
      (
        'N’éteignez pas vos panneaux',
        'Avec un contrat fixe, cela ne rapporte rien. Cela peut être utile seulement avec un contrat dynamique, quand les prix sont négatifs.',
      ),
      (
        'Une batterie domestique n’est en général pas (encore) rentable',
        'Elle dure souvent environ 10 ans, mais la rembourser peut prendre 15 ans ou plus. Il n’y a pas de subvention.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Le réseau est le plus chargé de 16:00 à 21:00',
        'Le gouvernement demande d’utiliser moins d’électricité pendant ces heures. L’éclairage, l’ordinateur, la télé et la cuisine ne posent alors pas de problème.',
      ),
      (
        'Panneaux sur votre toit\u00A0: en général pas de permis',
        'Les panneaux doivent avoir la même pente que le toit. Parfois un permis est quand même nécessaire, par exemple si le plan local ne le permet pas. Votre commune le sait.',
      ),
      (
        'Déclarez vos panneaux solaires',
        'C’est obligatoire par la loi et se fait sur energieleveren.nl. Le gestionnaire de réseau a besoin de cette information.',
      ),
      (
        'Déclarez aussi votre batterie domestique',
        'Votre batterie est raccordée au réseau et a une puissance de 0,8\u00A0kW ou plus\u00A0? Enregistrez-la alors vous-même sur energieleveren.nl.',
      ),
      (
        'Panneaux solaires sur votre maison\u00A0: 0\u00A0% de TVA',
        'La pose est aussi sans TVA. Les panneaux à plusieurs fonctions, comme les panneaux PVT, les capteurs solaires ou les panneaux dans les fenêtres, ont bien 21\u00A0% de TVA.',
      ),
      (
        'TVA sur l’électricité injectée\u00A0: en général rien à faire',
        'Qui injecte de l’électricité est officiellement assujetti à la TVA. Sans numéro de TVA et avec au plus 15\u00A0000 watts-crête de panneaux, vous n’avez rien à faire.',
      ),
      (
        'Mai est le mois le plus ensoleillé',
        'En mai, le soleil brille en moyenne 223 heures aux Pays-Bas, plus que pendant tout autre mois.',
      ),
      (
        'En décembre, dix fois moins de soleil qu’en juin',
        'Sur une journée entière, le rayonnement solaire en décembre n’est qu’un dixième de celui de juin. Vos panneaux produisent donc beaucoup moins en hiver.',
      ),
      (
        'C’est sur la côte ouest que le soleil brille le plus',
        'Aussi sur les îles des Wadden de l’ouest. Avec un vent de mer, l’eau de mer froide fait que moins de cumulus se forment.',
      ),
      (
        'En été, le soleil est le plus fort vers une heure et demie',
        'Pas à midi\u00A0: aux Pays-Bas, le soleil est au plus haut vers une heure et demie en été. C’est là qu’il est le plus fort.',
      ),
      (
        'En 2025, l’électricité a eu un prix négatif 581 heures',
        'C’était sur la bourse de l’électricité, environ 7\u00A0% de l’année. La cause\u00A0: plus d’électricité solaire et éolienne que nécessaire, les jours de soleil et de vent au printemps et en été.',
      ),
      (
        'Lave-vaisselle\u00A0: choisissez le programme éco',
        'Il dure plus longtemps, mais consomme plus de 25\u00A0% d’électricité en moins que le programme standard. Toujours plein au lieu de rempli aux trois quarts économise encore près de 20\u00A0%.',
      ),
    ],
    Country.be => const [
      (
        'Injecter rapporte peu',
        'Vous ne recevez que quelques centimes par kWh injecté sur le réseau. Le courant du réseau coûte facilement 25 centimes ou plus. Utiliser votre propre électricité solaire économise le plus.',
      ),
      (
        'Tarif capacitaire\u00A0: évitez les gros pics',
        'Chaque mois, votre gestionnaire de réseau mesure le quart d’heure où vous prélevez le plus sur le réseau. Vous payez sur la moyenne de ces pics mensuels sur 12 mois, au moins 2,5\u00A0kW. Allumez les appareils l’un après l’autre, pas en même temps.',
      ),
      (
        'Heures réseau bon marché de 11\u00A0h à 17\u00A0h',
        'Depuis 2026, le tarif jour/nuit a des heures creuses chaque jour de 11\u00A0h à 17\u00A0h, en plus de la nuit. Cela correspond aux heures ensoleillées.',
      ),
      (
        'Anciennes installations\u00A0: compteur qui tourne à l’envers jusqu’en 2030',
        'Les installations de 10\u00A0kW au plus d’avant 2024 le gardent jusqu’à fin 2030, même avec un compteur numérique. Pour elles, le timing rapporte peu pour l’instant. Les installations plus récentes ou plus grandes ne l’ont pas.',
      ),
      (
        'Panneaux solaires à brancher\u00A0: restez sous 800\u00A0W',
        'Sous 800\u00A0W avec un compteur numérique, vous n’avez pas besoin de les déclarer. Avec un ancien compteur, vous devez prévenir Fluvius dans les 30 jours.',
      ),
      (
        'Suivez votre consommation dans Mijn Fluvius',
        'Avec un compteur numérique, vous y voyez par quart d’heure ce que vous prélevez sur le réseau et ce que vous y injectez.',
      ),
      (
        'Bruxelles\u00A0: nouveaux tarifs réseau en 2028 et 2030',
        'Dès le 1er janvier 2028, une partie du tarif réseau dépend de la puissance mise à disposition, pas du moment où vous consommez. Dès le 1er janvier 2030, trois plages\u00A0: pointe 17:00\u2060–\u206022:00, jour 07:00\u2060–\u206017:00, nuit 22:00\u2060–\u206007:00.',
      ),
      (
        'Le tarif exclusif de nuit s’arrête le 1er janvier 2028',
        'Le tarif exclusif de nuit pour un chauffe-eau ou un chauffage à accumulation s’arrête alors, comme le signal qui les allume. D’ici là, le réseau allume ce chauffe-eau\u00A0: il n’a pas besoin de minuterie.',
      ),
      _weetje2,
      (
        'Sèche-linge seulement quand vous êtes là',
        'Les pompiers le conseillent. Ayez un détecteur de fumée qui fonctionne.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juillet est le mois le plus ensoleillé, pas juin',
        'En juin, les jours sont les plus longs, mais c’est en juillet que le soleil brille le plus en moyenne. C’est ce que mesure l’IRM à Uccle.',
      ),
      (
        'Contrat dynamique\u00A0: un prix par quart d’heure',
        'Avec un contrat dynamique, le prix de votre électricité change chaque quart d’heure. Les prix du lendemain sont connus un jour à l’avance. Il vous faut un compteur numérique.',
      ),
      (
        'Boiler thermodynamique\u00A0: eau chaude au soleil',
        'Un boiler thermodynamique consomme beaucoup moins qu’un boiler électrique ordinaire. Faites-le chauffer l’eau quand vos panneaux produisent, vers midi.',
      ),
      (
        'L’injection ne compte pas pour votre pic',
        'Pour le tarif capacitaire, seule l’électricité que vous prélevez sur le réseau compte. Si vos panneaux injectent beaucoup, votre pic n’augmente pas.',
      ),
      (
        'Tarifs réseau 2027\u00A0: environ 498\u00A0€ par an',
        'En 2027, un ménage moyen en Flandre paie environ 498\u00A0€ de tarifs réseau pour l’électricité, TVA comprise. C’est 35\u00A0€ de plus qu’en 2026.',
      ),
      (
        'Un compteur numérique pour tous d’ici juillet 2029',
        'Au plus tard le 1er\u00A0juillet 2029, tous les anciens compteurs en Flandre doivent être remplacés par un compteur numérique.',
      ),
      (
        'Le Stroomvoorspeller montre le soleil et le vent',
        'Ce site du gouvernement flamand estime chaque heure quelle part de l’électricité vient du soleil et du vent, aussi par commune. Il y a aussi une prévision pour demain.',
      ),
      (
        'Tarif Impact\u00A0: trois prix par jour',
        'Avec un compteur numérique, vous pouvez demander le tarif Impact à votre fournisseur. Le réseau coûte alors le moins de 1\u00A0h à 7\u00A0h et de 11\u00A0h à 17\u00A0h, et le plus de 17\u00A0h à 22\u00A0h.',
      ),
      (
        'Le week-end a aussi des heures chères',
        'Depuis 2026, le week-end n’est plus entièrement en heures creuses avec le bihoraire. Le samedi et le dimanche aussi, l’électricité coûte plus cher de 7\u00A0h à 11\u00A0h et de 17\u00A0h à 22\u00A0h.',
      ),
      (
        'Compteur numérique\u00A0: gratuit, pour tous fin 2029',
        'Remplacer un ancien compteur par un compteur numérique est gratuit. D’ici le 31\u00A0décembre 2029, tous les compteurs de Wallonie devraient être numériques.',
      ),
      (
        'Bruxelles\u00A0: compteur intelligent sur demande, sans frais',
        'Chaque ménage bruxellois peut demander à Sibelga de placer un compteur intelligent sans frais supplémentaires. Vous ne payez que pour un nouveau raccordement ou un compteur en plus.',
      ),
      (
        'Bruxelles\u00A0: tout le week-end en heures creuses',
        'Avec un compteur jour/nuit à Bruxelles, vous payez le tarif bas la nuit, tout le week-end et les jours fériés légaux. Le tarif haut ne vaut que les jours ouvrables, en journée.',
      ),
    ],
    Country.de => const [
      (
        'Utiliser votre propre courant rapporte le plus',
        'Les nouvelles petites installations touchent environ 7,7 centimes par kWh injecté (2026). Le courant du réseau coûte en moyenne environ 37 centimes. Chaque kWh que vous utilisez vous-même vaut donc beaucoup plus.',
      ),
      (
        'Loi sur les pics solaires\u00A0: utilisez le courant à midi',
        'Depuis le 25\u00A0février 2025, les nouvelles installations sans compteur intelligent peuvent envoyer au plus 60\u00A0% de leur puissance crête sur le réseau. Avec un compteur intelligent, rien n’est payé quand les prix de marché sont négatifs.',
      ),
      (
        'Panneaux solaires à brancher\u00A0: le courant injecté ne rapporte presque rien',
        'Ces installations de balcon peuvent avoir jusqu’à 800\u00A0W d’onduleur et 2\u00A0000\u00A0W de panneaux. Déclarez-les dans le Marktstammdatenregister. Le courant qui part sur le réseau n’est presque jamais payé.',
      ),
      _weetje1,
      (
        'Batterie domestique\u00A0: calculez d’abord',
        'Une batterie n’est pas rentable dans chaque foyer. Cela dépend de votre prix de l’électricité, de votre rémunération d’injection et de votre consommation le soir.',
      ),
      (
        'Sèche-linge seulement quand quelqu’un est là',
        'Stiftung Warentest conseille de ne pas faire tourner le sèche-linge sans surveillance, par exemple en votre absence. Installez un détecteur de fumée dans la pièce où il se trouve.',
      ),
      (
        'Borne ou pompe à chaleur\u00A0: le réseau peut la brider',
        'Le gestionnaire de réseau peut réduire la puissance des nouvelles bornes, pompes à chaleur et batteries, mais jamais les couper. Un tarif réseau selon l’heure n’existe qu’avec un tel appareil, pour tout le courant du même compteur.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Pas de TVA sur les panneaux solaires et la batterie',
        'Vous ne payez pas de TVA sur les panneaux solaires sur ou près de votre logement. L’onduleur, la pose et une batterie domestique sont aussi concernés.',
      ),
      (
        'Locataire ou copropriétaire\u00A0: demander un kit solaire',
        'Un bailleur doit en principe accepter un kit solaire de balcon\u00A0; un autre aspect ne suffit pas pour refuser, a jugé la Cour fédérale de justice. En copropriété, les propriétaires doivent aussi l’accepter, mais décident du comment.',
      ),
      (
        'Pas d’impôt sur le revenu pour votre électricité solaire',
        'Ce que rapportent des panneaux jusqu’à 30\u00A0kWc sur une maison individuelle est exonéré d’impôt sur le revenu. Cela vaut aussi pour la rémunération du courant envoyé sur le réseau.',
      ),
      (
        'Chaque fournisseur doit proposer un tarif dynamique',
        'Depuis 2025, chaque fournisseur d’électricité doit proposer un tarif dynamique. Il faut pour cela un compteur intelligent. Vous pouvez le demander vous-même\u00A0; un montant unique jusqu’à 100\u00A0euros est jugé raisonnable.',
      ),
      (
        'Le prix de bourse change chaque quart d’heure',
        'Depuis octobre 2025, la bourse de l’électricité fixe un prix par quart d’heure. Les offres pour le lendemain doivent arriver avant 12:00, donc l’après-midi les prix de demain sont connus.',
      ),
      (
        '573 heures à prix négatif',
        'En 2025, le prix de bourse de l’électricité était négatif pendant 573 heures, plus qu’en 2024 (457 heures). Avec un tarif dynamique, ces heures sont le moment le moins cher pour laver.',
      ),
      (
        'Beaucoup moins de soleil en hiver',
        'En juin et juillet, plus de 160\u00A0kWh de lumière solaire tombent en moyenne par mois sur chaque mètre carré, en décembre moins de 20\u00A0kWh. Vos panneaux produisent donc beaucoup moins en hiver.',
      ),
      (
        'Les jours froids et ensoleillés sont bons pour les panneaux',
        'Les panneaux solaires sont plus efficaces quand il fait froid. Une journée claire et froide donne donc pas mal de courant.',
      ),
      (
        'Un lavage court n’économise pas d’électricité',
        'Un programme court fait gagner du temps, pas de l’énergie. La température compte bien plus que la durée. Pour le linge normal, choisissez le programme Eco.',
      ),
      (
        'Lave-vaisselle\u00A0: ne rincez pas avant',
        'Un lave-vaisselle plein en programme Eco consomme moins que la vaisselle à la main. Ne rincez pas la vaisselle avant, surtout pas à l’eau chaude.',
      ),
      (
        '2025\u00A0: année record pour l’électricité solaire',
        'En 2025, 16\u00A0% de l’électricité produite en Allemagne venait du photovoltaïque\u00A0: 70,1\u00A0milliards de kWh. C’est le plus haut sur une année entière depuis le début du comptage en 2018.',
      ),
      (
        'Partager votre électricité solaire',
        'Depuis le 1er\u00A0juin 2026, votre gestionnaire de réseau doit permettre de partager l’électricité de votre installation avec d’autres dans sa zone de réseau (energy sharing). Le reste de leur électricité, ils l’achètent toujours à un fournisseur.',
      ),
    ],
    Country.at => const [
      (
        'L’autoconsommation vaut en général plus',
        'Beaucoup de fournisseurs ne paient qu’environ 2\u2060–\u20606 centimes par kWh injecté (2026). L’OeMAG paie le prix de marché, fixé à nouveau chaque mois. Le courant du réseau coûte beaucoup plus.',
      ),
      (
        'Nouvelles installations\u00A0: injection limitable à 70\u00A0%',
        'Pour une installation nouvelle ou agrandie, le gestionnaire de réseau peut limiter l’injection à 70\u00A0% de la puissance des panneaux. Un foyer injecte alors seulement environ 2\u00A0% de moins par an. Consommez plus vous-même à midi quand il fait beau.',
      ),
      _weetje1,
      (
        'Batterie domestique\u00A0: calculez d’abord',
        'Une batterie met souvent de nombreuses années à être rentable. Certains Länder donnent une subvention, par exemple le Burgenland. Faites le calcul avec votre propre consommation.',
      ),
      _weetje3,
      (
        'Été\u00A0: réseau moins cher de 10:00 à 16:00',
        'Du 1er avril au 30 septembre, le tarif réseau par kWh est 20\u00A0% plus bas chaque jour de 10:00 à 16:00 (2026). Cette plage horaire revient en 2027. Il faut un compteur intelligent qui mesure votre consommation au quart d’heure.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Partager l’électricité solaire sans association',
        'Avec la nouvelle loi sur l’électricité (ElWG), vous pouvez aussi partager votre électricité solaire par un contrat pair-à-pair. Plus besoin de créer une association. Vous fixez le prix vous-même, même gratuit.',
      ),
      (
        'Communauté d’énergie\u00A0: moins de taxes sur le courant partagé',
        'Dans une communauté d’énergie renouvelable (EEG), le courant partagé est exempté de la taxe sur l’électricité et de la contribution aux renouvelables. Dans la zone locale ou régionale, le tarif réseau est aussi plus bas.',
      ),
      (
        'Un pic court à l’allumage ne compte pas d’office',
        'Pour le nouveau prix de votre pic le plus élevé, c’est la moyenne d’un quart d’heure entier qui compte. Quelques minutes de forte puissance à l’allumage d’un appareil ne rendent pas d’office ce quart d’heure cher.',
      ),
      (
        'Dès octobre 2027\u00A0: réseau moins cher les nuits d’hiver',
        'Du 1er octobre au 31 mars, le tarif réseau sera plus bas chaque nuit de 23:00 à 05:00, pour la première fois en octobre 2027. Votre gestionnaire de réseau doit pouvoir lire votre compteur intelligent chaque quart d’heure.',
      ),
      (
        'Mesure au quart d’heure\u00A0: souvent à activer vous-même',
        'Pour le tarif réseau moins cher en été, il faut un compteur intelligent qui mesure chaque quart d’heure. Vous pouvez en général l’activer vous-même dans l’espace client.',
      ),
      (
        'Un contrat dynamique ne convient pas à tout le monde',
        'Avec un contrat dynamique, le prix change chaque heure, voire chaque quart d’heure, et vous ne connaissez les prix que la veille. Si vous consommez surtout tôt le matin et le soir, un tarif fixe est sans doute meilleur, selon le ministère.',
      ),
      (
        'Tarif social\u00A0: 6 centimes par kWh pour l’énergie',
        'Si vous êtes exempté de la redevance ORF (pas en tant qu’étudiant), vous ne payez que 6 centimes par kWh pour l’énergie, pour 2\u00A0900 kWh par an au maximum. Le réseau, les taxes et les prélèvements s’ajoutent.',
      ),
      (
        'Pompe à chaleur\u00A0: jusqu’à 5\u00A0000\u00A0€ d’aide en 2027',
        'Si vous remplacez un chauffage au fioul, au gaz, au charbon ou des radiateurs à accumulation par une pompe à chaleur, vous recevez jusqu’à 5\u00A0000\u00A0€ en 2027, selon le budget. Demandez avant de commander\u00A0: les travaux déjà faits ne comptent pas.',
      ),
      (
        'Le soleil varie beaucoup selon la région',
        'À Neusiedl am See, le soleil brille en moyenne environ 2\u00A0100 heures par an, à Krimml seulement environ 1\u00A0360 heures. Votre production solaire dépend donc beaucoup de l’endroit où vous vivez.',
      ),
      (
        'Environ 11 GW de panneaux solaires',
        'Fin 2025, l’Autriche comptait environ 11 GW de panneaux solaires. Rien qu’en 2025, environ 1,8 GW s’y est ajouté.',
      ),
      (
        'Plus de voitures électriques que d’essence et diesel réunies',
        'En octobre 2026, 8\u00A0434 voitures électriques neuves ont été immatriculées en Autriche. Pour le deuxième mois de suite, c’était plus que les voitures neuves essence et diesel réunies.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Panneaux solaires à brancher\u00A0: moins de 800\u00A0W',
        'Sous 800 watts, vous n’avez pas besoin de contrat d’accès au réseau. Prévenez votre gestionnaire de réseau deux semaines avant la mise en marche.',
      ),
      (
        'Dès 2027\u00A0: votre quart d’heure le plus élevé comptera',
        'Dès 2027, votre gestionnaire de réseau facture aussi selon votre quart d’heure le plus élevé du mois. La date de début varie selon la zone de réseau. Au plus tard le 1er juillet 2028, cela vaut pour tous. Faites tourner les gros appareils l’un après l’autre\u00A0: la pointe reste basse.',
      ),
    ],
    Country.ch => const [
      (
        'Consommer votre courant rapporte environ 15⁠–⁠20\u00A0ct. de plus par kWh que l’injecter',
        'En 2026, le courant du réseau coûte environ 27,7\u00A0ct. par kWh (médiane). Le courant solaire injecté rapporte 6\u2060–\u206013\u00A0ct., selon votre fournisseur.',
      ),
      (
        'Utiliser votre propre courant rapporte le plus',
        'Dès le 1er janvier 2027, le courant du réseau coûte environ 26,5\u00A0ct. par kWh (médiane). Le courant injecté rapporte bien moins, donc consommer vous-même fait le plus économiser.',
      ),
      (
        "Beaucoup de gestionnaires de réseau\u00A0: 70\u00A0% d’injection au maximum",
        "Beaucoup de gestionnaires de réseau (comme CKW et WWZ) limitent l’injection des nouvelles installations, et de celles avec un nouvel onduleur, à 70\u00A0% de la puissance des panneaux. Depuis le 1er janvier 2026, la loi leur permet ainsi d’écrêter au plus 3\u00A0% de la production annuelle. Consommez plus vous-même à midi quand il fait beau.",
      ),
      (
        'Dès 2027, l’injection peut être payée au prix de marché',
        'À partir du 1er\u00A0janvier 2027, votre fournisseur peut payer le prix du moment où vous injectez. À midi par beau temps, ce prix est souvent bas. Les petites installations gardent un minimum légal.',
      ),
      (
        'Vérifiez votre tarif de nuit et de midi',
        'Beaucoup de fournisseurs suppriment le tarif de nuit bon marché. Certains rendent maintenant plutôt midi moins cher. Regardez votre fiche tarifaire avant de faire tourner des machines la nuit.',
      ),
      (
        'Panneaux solaires à brancher\u00A0: jusqu’à 600\u00A0W',
        'Les petites installations solaires à brancher sont autorisées jusqu’à 600 watts. Prévenez votre gestionnaire de réseau avant de les mettre en marche.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Partager le solaire entre voisins\u00A0: 40\u00A0% de moins sur le réseau",
        "Depuis le 1er janvier 2026, vous pouvez former avec des voisins du même réseau une communauté électrique locale (CEL). Pour le courant solaire partagé, vous payez 40\u00A0% de moins sur le tarif du réseau, ou 20\u00A0% s’il doit passer par un transformateur.",
      ),
      (
        "Petites installations\u00A0: au moins 6\u00A0ct. par kWh",
        "Les installations de moins de 30 kW reçoivent selon la loi au moins 6\u00A0ct. par kWh pour le courant solaire injecté. Si le prix de marché est plus bas, votre gestionnaire de réseau paie la différence chaque trimestre.",
      ),
      (
        "Panneaux très inclinés\u00A0: un bonus",
        "Vos panneaux sont inclinés d’au moins 75 degrés, comme sur une façade\u00A0? Pronovo ajoute alors un bonus à la rétribution unique\u00A0: 400 CHF par kW s’ils sont intégrés à la façade, 200 CHF par kW s’ils y sont fixés.",
      ),
      (
        "Rétribution unique dès 2 kW",
        "La rétribution unique de Pronovo n’est versée qu’aux installations d’au moins 2 kW à un emplacement fixe. Un petit panneau à brancher n’y a pas droit.",
      ),
      (
        "2027\u00A0: énergie et réseau coûtent presque autant",
        "En 2027, un ménage type paie environ 11,35\u00A0ct. par kWh pour l’énergie et 10,94\u00A0ct. pour le réseau (médiane). Le tarif de votre commune est sur strompreis.elcom.admin.ch.",
      ),
      (
        "Les tarifs de réseau dynamiques sont permis",
        "Depuis 2026, votre gestionnaire de réseau peut appliquer un tarif de réseau dynamique qui récompense la consommation quand le réseau est calme. Si c’est son tarif standard, il doit aussi proposer un tarif sans partie dynamique.",
      ),
      (
        "Lave-linge\u00A0: environ 10\u00A0% de votre courant",
        "Un lave-linge consomme en moyenne environ 10\u00A0% de l’électricité d’un ménage. Choisissez le programme éco à 20\u2060–\u206030 degrés\u00A0: il dure plus longtemps, mais le programme court consomme bien plus de courant et d’eau.",
      ),
      (
        "Le lave-vaisselle bat la vaisselle à la main",
        "Pour la même vaisselle, un lave-vaisselle moderne utilise moitié moins d’eau et un quart de courant en moins qu’un lavage à la main. Lancez-le seulement quand il est plein, sans prérincer.",
      ),
      (
        "Le solaire couvre près de 14\u00A0% de la consommation",
        "En 2025, les panneaux solaires ont produit 7948 GWh en Suisse. C’est 13,7\u00A0% de toute l’électricité consommée dans le pays cette année-là.",
      ),
      (
        "En avril, le solaire ne valait que 2,3\u00A0ct.",
        "En avril 2026, le courant solaire ne valait en moyenne que 2,3\u00A0ct. par kWh sur le marché (hors TVA). Le courant du réseau coûte plus de dix fois plus. Consommer vous-même rapporte donc encore plus au printemps.",
      ),
      (
        "Voyez combien de soleil reçoit votre toit",
        "Sur sonnendach.ch, la Confédération montre pour chaque toit combien d’électricité et de chaleur il peut produire. Il existe aussi une version pour les façades.",
      ),
      (
        "Une voiture reste immobile 23 heures par jour",
        "Selon SuisseEnergie, une voiture reste immobile 23 heures par jour en moyenne. Il y a donc souvent le temps de recharger une voiture électrique quand le soleil brille.",
      ),
    ],
    Country.li => const [
      (
        'Demandez ce que rapporte le courant injecté',
        'Comparez ce que vous touchez pour le courant injecté avec votre prix de l’électricité. Si le courant du réseau coûte plus, l’utiliser vous-même économise le plus.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Dès 2027\u00A0: votre quart d’heure le plus élevé compte',
        'Dès le 1er janvier 2027, chez Liechtensteinische Kraftwerke (LKW), vous payez aussi pour le quart d’heure du mois où vous utilisez le plus de courant en même temps\u00A0: 2,10 CHF par kW. De 17:00 à 22:00, chaque kWh coûte 2,10\u00A0ct. de plus.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Injection\u00A0: le prix de marché à chaque quart d’heure',
        'Avec la rétribution au prix de marché de LKW, le courant injecté reçoit le prix de marché de chaque quart d’heure, mais jamais moins de zéro. Les après-midi ensoleillés, ce prix est souvent bas\u00A0: consommer vous-même rapporte alors le plus.',
      ),
      (
        '303 heures avec un prix sous zéro',
        'En 2025, le prix à la bourse de l’électricité a été sous zéro pendant 303 heures. Avec tant de panneaux solaires, cela arrive de plus en plus. Le plus bas, c’était le 11 mai entre 13:00 et 14:00.',
      ),
      (
        'Le réseau coûte moins cher en été',
        'En 2027, le réseau de LKW coûte 6,70\u00A0ct. par kWh du 1er avril au 30 septembre. D’octobre à mars, c’est 8,80\u00A0ct. par kWh (hors TVA).',
      ),
      (
        'LKWfree\u00A0: dès 2027, un prix par quart d’heure',
        'Dès 2027, le tarif dynamique LKWfree suit le prix de marché de chaque quart d’heure, plus 1,40\u00A0ct. par kWh. Vous voyez les prix du lendemain un jour à l’avance.',
      ),
      (
        'Changer de tarif\u00A0? Seulement au 1er janvier ou au 1er juillet',
        'Chez LKW, vous ne pouvez changer de tarif qu’au 1er janvier ou au 1er juillet. Prévenez deux mois avant\u00A0: pour le 1er juillet, au plus tard fin avril.',
      ),
      (
        'Panneaux solaires\u00A0: 650\u00A0CHF par kWc de l’État',
        'Sur un toit existant, l’État donne 650\u00A0CHF par kWc, soit 6500\u00A0CHF pour 10\u00A0kWc. La commune ajoute le plus souvent jusqu’au même montant. Renseignez-vous auprès de votre commune.',
      ),
      (
        'Subvention\u00A0? D’abord l’accord, ensuite les travaux',
        'Ne commencez les panneaux solaires ou la pompe à chaleur qu’une fois la subvention accordée. Si vous commencez avant, vous perdez votre droit à la subvention.',
      ),
      (
        'Chauffe-eau thermodynamique\u00A0: 750\u00A0CHF d’aide',
        'Pour un chauffe-eau thermodynamique, l’État donne 750\u00A0CHF. Un seul chauffe-eau par logement est subventionné.',
      ),
      (
        'Un bâtiment sur trois produit du solaire',
        'Fin 2025, le Liechtenstein comptait 3852 installations solaires, pour 87,1\u00A0MWc au total. Environ un tiers des bâtiments produit ainsi son propre courant solaire.',
      ),
      (
        'Lavez à 20\u00A0degrés',
        'Le linge peu sale devient bien propre à 20\u00A0degrés, dit LKW. Cela économise jusqu’à 70\u00A0% d’énergie par rapport à un lavage à 60\u00A0degrés.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Panneaux solaires à brancher\u00A0: jusqu’à 600\u00A0W',
        'Les petites installations solaires à brancher sont autorisées jusqu’à 600 watts. Déclarez la vôtre auprès de LKW. LKW adapte votre compteur gratuitement.',
      ),
    ],
    Country.lu => const [
      (
        'Injecter ou consommer vous-même\u00A0?',
        'Vérifiez ce que vous touchez pour le courant injecté et comparez avec votre prix de l’électricité. Si le courant du réseau coûte plus, l’utiliser vous-même rapporte le plus.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Tarif d’injection fixe pour un début en 2027',
        'Si votre installation jusqu’à 10\u00A0kWc commence à injecter en 2027, le tarif fixe est de 0,1293\u00A0euro par kWh. De 10 à 30\u00A0kWc, il est de 0,1215\u00A0euro.',
      ),
      (
        'Klimabonus ou tarif d’injection fixe',
        'Si vous recevez le Klimabonus pour de nouveaux panneaux solaires, vous renoncez à une rémunération fixe pour l’électricité injectée. Vous pouvez quand même vendre votre surplus au prix de marché.',
      ),
      (
        'Klimabonus déduit directement de la facture',
        'À partir du 1er janvier 2027, le Klimabonus pour de nouveaux panneaux solaires, avec ou sans batterie, peut être déduit directement de la facture. L’entreprise doit vous le répercuter en entier sous forme de réduction.',
      ),
      (
        'Batterie domestique\u00A0: jusqu’à 2\u00A0250\u00A0euros de Klimabonus',
        'Une batterie domestique avec vos panneaux solaires donne droit au Klimabonus. Elle doit faire au moins 2\u00A0kWh\u00A0; à partir de 9\u00A0kWh, vous recevez le maximum de 2\u00A0250\u00A0euros.',
      ),
      (
        'Pompe à chaleur\u00A0: Klimabonus majoré jusqu’à fin juin 2027',
        'Si vous commandez une pompe à chaleur pour un logement existant au plus tard le 30\u00A0juin 2027, le Klimabonus est plus élevé. La facture doit alors être établie au plus tard le 31\u00A0décembre 2028.',
      ),
      (
        'Votre compteur intelligent mesure chaque quart d’heure',
        'Le compteur Smarty de Creos enregistre votre consommation d’électricité chaque quart d’heure. Il a une prise pour un écran séparé ou un système smart home.',
      ),
      (
        'Juillet\u00A0: six fois plus de soleil qu’en décembre',
        'Selon MeteoLux, le soleil brille en moyenne environ six fois plus longtemps en juillet qu’en décembre. Vos panneaux produisent donc beaucoup moins en hiver.',
      ),
      (
        'Le soleil, première source d’électricité',
        'En 2025, 34\u00A0% de l’électricité produite au Luxembourg venait du soleil. Pour la première fois, le solaire a dépassé l’éolien.',
      ),
      (
        'Ancienne installation\u00A0: autoconsommation sans frais',
        'Votre ancienne installation injecte toute son électricité dans le réseau\u00A0? Vous pouvez passer à l’autoconsommation sans frais supplémentaires. Contactez pour cela votre gestionnaire de réseau.',
      ),
      (
        'Sèche-linge\u00A0: choisissez «\u00A0prêt à repasser\u00A0»',
        'Le programme «\u00A0prêt à repasser\u00A0» consomme moins d’énergie que «\u00A0prêt à ranger\u00A0». Encore mieux\u00A0: séchez votre linge à l’air libre après un essorage vigoureux.',
      ),
      (
        'Aide sur le prix de l’électricité aussi en 2027',
        'Le gouvernement a convenu de continuer à payer 4\u00A0centimes par kWh (TTC) de votre prix de l’électricité en 2027. Cela vaut pour les ménages qui consomment moins de 25\u00A0000\u00A0kWh par an.',
      ),
      (
        'Frais de réseau\u00A0: attention à votre puissance',
        'Depuis le 1er janvier 2025, chaque ménage a une puissance de référence. Si vous utilisez plus de courant en même temps, cette part en plus coûte plus cher par kWh. Pour la plupart des ménages, cela change peu pour l’instant. Faire tourner les appareils l’un après l’autre aide.',
      ),
    ],
    Country.gb => const [
      (
        'Votre électricité solaire vaut plus que l’export',
        'Chaque unité (kWh) que vous utilisez vous-même économise environ 33p avec le plafond de prix (price cap) de janvier\u2060–\u2060mars 2027. La plupart des tarifs d’export paient entre 3p et 15p par unité.',
      ),
      (
        'Vérifiez ce que paie votre tarif d’export',
        'Les grands fournisseurs doivent vous payer plus de 0p par unité exportée. Certains ne paient qu’environ 3p\u00A0; les tarifs pour leurs propres clients paient souvent 12p à 15p. Votre fournisseur pour l’export n’est pas forcément votre fournisseur d’électricité.',
      ),
      (
        'Ancien Feed-in Tariff\u00A0? Chaque unité utilisée compte',
        'Avec un ancien Feed-in Tariff et sans compteur d’export, votre export est en général compté comme la moitié de ce que produisent vos panneaux. Consommer plus à la maison ne réduit pas ce paiement.',
      ),
      (
        'Les kits solaires à brancher sont autorisés depuis le 27\u00A0août 2026',
        'En Angleterre, en Écosse et au pays de Galles, vous pouvez utiliser un kit solaire à brancher homologué de 800\u00A0W au plus par logement. Achetez un kit complet. Ce n’est pas encore autorisé en Irlande du Nord.',
      ),
      (
        'Pas de TVA sur l’électricité jusqu’au 31\u00A0mars 2027',
        'Il n’y a pas de TVA sur l’électricité des logements du 1er\u00A0octobre 2026 au 31\u00A0mars 2027. Les panneaux solaires et les batteries posés par un installateur ont aussi 0\u00A0% de TVA jusque-là.',
      ),
      (
        'Irlande du Nord\u00A0: consommer vous-même rapporte le plus',
        'Power NI facture environ 34p par unité TVA comprise depuis juillet 2026. Pour l’export, il paie 11,88p par unité du 1er octobre 2026 au 30 septembre 2027, versés une fois par an.',
      ),
      (
        'Voiture électrique\u00A0: la borne peut démarrer plus tard',
        'Les nouvelles bornes à domicile évitent par défaut les heures de pointe en semaine. Vous pouvez changer cela. Elles peuvent aussi démarrer jusqu’à une demi-heure plus tard. La charge peut donc commencer après l’heure affichée.',
      ),
      (
        'Sèche-linge seulement quand quelqu’un est là',
        'Les pompiers de Cornouailles conseillent de ne jamais laisser tourner un lave-linge ou un sèche-linge la nuit ou sans surveillance. Les pompiers de Londres conseillent de nettoyer le filtre du sèche-linge après chaque cycle.',
      ),
      (
        'Sèche-linge à pompe à chaleur\u00A0? Vérifiez le rappel',
        'Les pompiers de Londres demandent d’arrêter certains sèche-linge à pompe à chaleur Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona et Montpellier. Vérifiez le vôtre et faites-le modifier.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7\u00A0: heures moins chères surtout la nuit',
        'Avec Economy 7, vous avez sept heures moins chères chaque nuit, en général de 00:00 à 07:00. Les heures exactes dépendent de votre fournisseur et de votre compteur. Regardez votre facture.',
      ),
      (
        'L’électricité coûte le plus en début de soirée',
        'Sur le marché de gros, l’électricité coûte en général le plus cher pendant la pointe du soir et le moins cher la nuit. Ofgem cite 16:00 à 19:00 comme pointe du soir.',
      ),
      (
        'Être payé pour consommer moins aux heures chargées',
        'Avec le Demand Flexibility Service de NESO, qui gère le système électrique, votre fournisseur peut vous récompenser si vous consommez moins aux heures chargées. Il faut un compteur intelligent. Passer son tour ne coûte rien.',
      ),
      (
        'Votre électricité est-elle propre\u00A0? Voyez à l’avance',
        'NESO prévoit, pour chaque région de Grande-Bretagne, à quel point l’électricité est propre, plus de quatre jours à l’avance, sur carbonintensity.org.uk. Faites tourner vos appareils quand elle est la plus propre.',
      ),
      (
        'Départ différé\u00A0: un jour à l’avance au maximum',
        'Selon la loi, le départ différé d’un lave-linge, d’un lave-linge séchant ou d’un lave-vaisselle neuf ne peut pas être réglé plus d’un jour à l’avance. Programmez-le donc au plus tôt la veille des heures de soleil.',
      ),
      (
        'Solaire à brancher en Angleterre\u00A0: pas sur du bois',
        'Sans permis de construire, un kit solaire à brancher ne peut pas être fixé en Angleterre sur un mur, un balcon, une clôture ou un portail en bois, ni sur un bardage en bois. Choisissez un endroit qui n’est pas en bois.',
      ),
      (
        'Pas d’impôt sur le revenu pour l’électricité solaire vendue',
        'Vous ne payez pas d’impôt sur le revenu sur l’électricité que vous vendez depuis des panneaux chez vous. Condition\u00A0: ne pas prévoir de produire beaucoup plus que ce que votre logement consomme.',
      ),
      (
        'Shetland\u00A0: mai est plus ensoleillé que juin',
        'À Lerwick, aux Shetland, le soleil brille en moyenne environ 192 heures en mai, plus qu’en juin (148 heures). En décembre, ce n’est qu’environ 21 heures.',
      ),
      (
        'Irlande du Nord\u00A0: Economy 7 suit le changement d’heure',
        'Chez Power NI, les sept heures moins chères vont de 01:00 à 08:00 à l’heure d’hiver et de 02:00 à 09:00 à l’heure d’été. Elles bougent quand on change d’heure.',
      ),
      (
        'Irlande du Nord\u00A0: mai est le mois le plus ensoleillé',
        'En Irlande du Nord, le soleil brille le plus en mai et le moins en décembre. Juillet et août ont souvent moins de soleil qu’on ne le pense, avec plus de nuages et de vent d’ouest.',
      ),
    ],
    Country.fr => const [
      (
        'Votre électricité solaire vaut environ 0,19\u00A0€ par kWh',
        'Le courant du réseau coûte environ 0,20\u00A0€ par kWh (Tarif Bleu, option Base, depuis le 1er\u00A0août 2026). Les nouvelles installations (à partir du 5\u00A0juin 2026) ne touchent que 0,011\u00A0€ par kWh injecté.',
      ),
      (
        'Plus de prime solaire pour les nouvelles installations',
        'Depuis le 5\u00A0juin 2026, les nouvelles installations ne reçoivent plus la «\u00A0prime à l’autoconsommation\u00A0», et le rachat du surplus est tombé à 0,011\u00A0€ par kWh. Les anciens contrats gardent leur tarif pendant 20 ans.',
      ),
      (
        'Les heures creuses passent en partie l’après-midi',
        'Enedis déplace une partie des heures creuses vers l’après-midi, selon la saison. Regardez votre facture\u00A0: vos horaires ont peut-être changé.',
      ),
      (
        'Kit solaire à brancher\u00A0: déclarez-le d’abord à Enedis',
        'Un kit solaire «\u00A0plug and play\u00A0» doit être déclaré à Enedis avec la convention CACSI, gratuite. Le courant qu’il injecte n’est pas payé. Faites donc tourner vos machines pendant que le kit produit.',
      ),
      (
        'Tempo\u00A0: gardez le solaire pour les jours rouges',
        'Avec l’option Tempo, le courant en heures pleines coûte plus de 0,70\u00A0€ par kWh pendant les 22 jours rouges. Un jour rouge, faites tourner vos machines à l’électricité solaire ou en heures creuses (environ 0,16\u00A0€ par kWh), ou attendez un jour bleu.',
      ),
      (
        'Sèche-linge seulement quand vous êtes là',
        'Un pompier conseille de ne pas faire tourner le sèche-linge pendant votre absence ou votre sommeil. Nettoyez le filtre à peluches après chaque utilisation. Chaque logement doit avoir un détecteur de fumée.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Panneaux sur le toit\u00A0? D’abord la mairie',
        'Pour poser des panneaux solaires sur un toit, il faut d’abord déposer une déclaration préalable en mairie. Quand le dossier est complet, la mairie a 1\u00A0mois pour répondre. Sans réponse dans les délais, c’est en général accordé.',
      ),
      (
        'TVA à 5,5\u00A0% pour les petites installations',
        'Des panneaux de 9\u00A0kW au plus sur un logement ont une TVA de 5,5\u00A0% au lieu de 20\u00A0%. L’installateur doit être qualifié et l’électricité consommée sur place. Une batterie n’est pas concernée.',
      ),
      (
        'Jusqu’à 3\u00A0kWc\u00A0: pas d’impôt sur le courant vendu',
        'Les revenus d’une installation de 3\u00A0kWc au plus sont exonérés d’impôt sur le revenu et de prélèvements sociaux. Cela vaut pour la vente totale ou du surplus, si l’installation ne sert pas à un métier.',
      ),
      (
        'Tempo\u00A0: la couleur du lendemain à 10\u00A0h\u00A030',
        'Chaque jour à 10\u00A0h\u00A030, RTE publie la couleur Tempo du lendemain. Vous savez ainsi à temps s’il vaut mieux lancer la machine à laver aujourd’hui ou demain.',
      ),
      (
        'Les 24 et 31 décembre ne sont jamais rouges',
        'Depuis le 1er\u00A0novembre 2026, les 24 et 31\u00A0décembre ne peuvent plus être des jours Tempo rouges. Ils peuvent encore être bleus ou blancs.',
      ),
      (
        'Toujours au moins 5\u00A0heures creuses la nuit',
        'Même avec des heures creuses l’après-midi, vous gardez au moins 5\u00A0heures creuses de suite la nuit, entre 23\u00A0h et 7\u00A0h.',
      ),
      (
        'Ballon d’eau chaude programmé\u00A0? Réglez-le vous-même',
        'Un ballon relié au compteur suit seul les nouvelles heures creuses. Si vous utilisez un programmateur manuel, pensez à le mettre à jour quand vos horaires changent.',
      ),
      (
        'Le tarif réglementé change en février et en août',
        'Le tarif Bleu évolue deux fois par an, en février et en août. Vérifiez alors si décaler vos usages fait toujours autant économiser.',
      ),
      (
        'À midi, le courant vaut parfois moins que rien',
        'En 2025, le prix de gros a été négatif pendant 513\u00A0heures, surtout vers midi d’avril à août. Avec un prix fixe, cela ne se voit pas sur votre facture.',
      ),
      (
        'Le sud a presque deux fois plus de soleil',
        'Brest et Rouen ont environ 1\u00A0500\u00A0heures de soleil par an, Marseille environ 2\u00A0800. Plus vous habitez au sud, plus vos panneaux produisent.',
      ),
      (
        'EcoWatt\u00A0: la météo de l’électricité',
        'EcoWatt, de RTE et de l’ADEME, montre l’état du réseau. Vert\u00A0: pas d’alerte. Orange\u00A0: le réseau est tendu. Rouge\u00A0: très tendu, et des coupures sont à craindre sans baisse de la consommation.',
      ),
      (
        'Batterie\u00A0: rarement rentable en France',
        'Selon photovoltaique.info, une batterie pour votre propre courant solaire est rarement rentable en France, car elle coûte cher. Faites plutôt tourner vos appareils au soleil.',
      ),
    ],
    Country.dk => const [
      (
        'Mieux vaut utiliser votre électricité solaire que la vendre',
        'Le surplus est payé au prix de marché heure par heure, souvent seulement environ 20\u00A0øre par kWh vers midi au printemps. Acheter du courant coûte bien plus, car les tarifs de réseau et la TVA s’ajoutent.',
      ),
      (
        'Évitez 17\u2060–\u206021\u00A0h en hiver',
        'Du 1er\u00A0octobre au 31\u00A0mars, la plupart des gestionnaires de réseau appliquent leur tarif le plus élevé de 17\u00A0h à 21\u00A0h. Chez Radius, c’est environ 100\u00A0øre par kWh à l’hiver 2026\u2060–\u206027, contre environ 11\u00A0øre la nuit.',
      ),
      (
        'La taxe sur l’électricité est presque nulle en 2026 et 2027',
        'L’elafgift est d’environ 1\u00A0øre par kWh du 1er\u00A0janvier 2026 au 31\u00A0décembre 2027. Avant, elle était d’environ 90\u00A0øre. Le courant est moins cher, donc déplacer votre consommation vers le soleil économise un peu moins.',
      ),
      (
        'Panneaux solaires à brancher\u00A0: pas sur une prise normale',
        'Au Danemark, les panneaux solaires ne peuvent pas être branchés avec une fiche sur une prise ordinaire. Les panneaux de balcon sont autorisés seulement si un électricien agréé les raccorde comme une installation normale.',
      ),
      (
        'Sèche-linge\u00A0: détecteur de fumée et filtre propre',
        'Selon Bolius, un détecteur de fumée qui fonctionne peut sauver des vies en cas d’incendie\u00A0: testez-le régulièrement. Nettoyez le filtre à peluches du sèche-linge après chaque cycle.',
      ),
      (
        'Le tarif réseau change au fil de la journée',
        'Selon Forbrugerrådet Tænk, le tarif réseau change au fil de la journée, avec un prix fixe comme avec un prix variable. En hiver, il est en général le plus élevé de 17\u00A0h à 21\u00A0h. Décalez ce que vous pouvez vers les heures les moins chères.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Ne coupez pas le congélateur aux heures chères',
        'L’agence danoise de l’énergie le dit\u00A0: ne coupez pas le congélateur pour économiser quelques couronnes. Vos aliments se conservent moins bien, et ensuite il consomme plus pour refroidir.',
      ),
      (
        'Un long programme éco consomme moins',
        'Un programme court de lave-vaisselle consomme souvent plus d’énergie qu’un long programme éco, selon Sparenergi. Choisissez éco et laissez-le tourner tranquillement au soleil.',
      ),
      (
        'Le départ différé ne coûte presque rien',
        'Un lave-linge qui attend son heure de départ ne consomme que quelques watts, selon Sparenergi. Démarrer plus tard est payant même avec un prix fixe par kWh\u00A0: le transport du courant coûte moins cher la nuit.',
      ),
      (
        'Le plus de soleil autour du Kattegat et à Bornholm',
        'Au Danemark, le soleil brille en moyenne environ 1\u00A0669\u00A0heures par an (1991–2020). La région du Kattegat et Bornholm en reçoivent le plus, le centre du Jutland le moins.',
      ),
      (
        'Cinq fois plus de soleil en juin qu’en décembre',
        'Normalement, le soleil brille environ 227\u00A0heures en juin et seulement environ 43\u00A0heures en décembre (DMI, 1991–2020). En hiver, les panneaux produisent donc beaucoup moins.',
      ),
      (
        'Les panneaux marchent aussi sans soleil visible',
        'Le Danemark n’est pas le pays le plus ensoleillé. Pourtant, le solaire y fonctionne bien, selon l’Energistyrelsen\u00A0: le soleil n’a pas besoin d’être visible pour que les panneaux produisent.',
      ),
      (
        'Le premier parc éolien en mer du monde',
        'Le premier parc éolien en mer du monde est danois\u00A0: Vindeby, au large de Lolland, en 1991. Aujourd’hui, plus de 40\u00A0% de l’électricité danoise vient des éoliennes.',
      ),
      (
        'Environ 175\u00A0000 installations solaires',
        'Au 30\u00A0septembre 2026, le Danemark comptait 175\u00A0455 installations solaires raccordées au réseau, soit environ 5\u00A0468\u00A0MW au total.',
      ),
      (
        'Une voiture sur quatre est électrique',
        'Fin octobre 2026, le Danemark comptait 741\u00A0200 voitures électriques\u00A0: 24,9\u00A0% de toutes les voitures. Près de 9 sur 10 appartiennent à des ménages.',
      ),
      (
        'Voiture sur une prise\u00A0: 6\u00A0A au plus',
        'Une prise danoise ordinaire ne supporte que 6\u00A0A dans la durée, dit Sikkerhedsstyrelsen. Mieux\u00A0: un circuit de recharge avec son propre différentiel, posé par un électricien agréé (Bolius).',
      ),
      (
        'Déduction pour la pose de panneaux ou d’une pompe à chaleur',
        'La main-d’œuvre pour des panneaux solaires (aussi avec batterie) ou une pompe à chaleur ouvre droit au håndværkerfradrag\u00A0: jusqu’à 9\u00A0200\u00A0kr. par personne en 2027 (9\u00A0000\u00A0kr. en 2026). Pas le matériel, et pas d’espèces.',
      ),
      (
        'Vendre son courant solaire\u00A0: exonéré jusqu’à 7\u00A0000\u00A0kr.',
        'Le courant que vous consommez vous-même n’est pas imposé. Si vous vendez pour plus de 7\u00A0000\u00A0kr. par an, 60\u00A0% de la part au-delà compte en général comme revenu (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Consommer sa propre électricité solaire rapporte souvent le plus',
        'Regardez ce que vous recevez pour l’électricité injectée et ce que vous payez pour celle du réseau. L’achat coûte plus cher\u00A0? Utilisez alors votre propre électricité quand le soleil brille.',
      ),
      (
        'Les règles diffèrent selon le pays',
        'Compensation, tarif de rachat, panneaux solaires à brancher et tarifs de réseau diffèrent selon le pays, parfois selon la région. Demandez à votre gestionnaire de réseau ou à votre fournisseur ce qui s’applique à vous.',
      ),
      (
        'Panneaux solaires à brancher\u00A0: vérifiez d’abord les règles',
        'Dans certains pays, on peut brancher de petits panneaux sur une prise. Dans d’autres, seul un électricien peut les raccorder.',
      ),
      (
        'Sèche-linge\u00A0: seulement quand vous êtes là',
        'Ne faites tourner le sèche-linge que si quelqu’un est à la maison et ne dort pas. Nettoyez le filtre à peluches après chaque utilisation. Ayez un détecteur de fumée qui fonctionne.',
      ),
      (
        'La prévision peut être moins précise ici',
        'Ici, la prévision vient d’un modèle météo, pas de mesures proches. Un nuage peut arriver plus tôt ou plus tard que ce que montre le modèle. Regardez aussi le ciel vous-même.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Hémisphère sud\u00A0: l’été vers décembre',
        'Vous vivez au sud de l’équateur\u00A0? L’été y arrive vers décembre et l’hiver vers juin. Les mois les plus ensoleillés tombent donc autour du Nouvel An.',
      ),
      (
        'En janvier, la Terre est au plus près du soleil',
        'Pourtant, c’est l’hiver dans le nord. Les saisons viennent de l’inclinaison de la Terre, pas de sa distance au soleil.',
      ),
      (
        'Le midi solaire se déplace dans l’année',
        'Le moment où le soleil est au plus haut s’appelle le midi solaire. Il se décale au fil de l’année et ne tombe pas chaque jour à la même heure.',
      ),
      (
        'Les panneaux solaires aiment le froid',
        'Les cellules solaires fonctionnent en général mieux à basse température. Une journée ensoleillée et fraîche est donc bonne pour vos panneaux.',
      ),
      (
        'Lessive\u00A0: l’essentiel chauffe l’eau',
        'Environ 90\u00A0% de l’énergie d’un lave-linge sert à chauffer l’eau. Un lavage plus froid consomme bien moins d’électricité.',
      ),
      (
        'Lave-vaisselle\u00A0: plein, sans prérinçage',
        'Un lave-vaisselle consomme à peu près autant d’électricité et d’eau à moitié plein que plein. Le prérinçage ajoute de l’eau et de l’énergie\u00A0: raclez juste les restes.',
      ),
      (
        'Sèche-linge à pompe à chaleur\u00A0: bien plus sobre',
        'Un sèche-linge à pompe à chaleur consomme environ 70\u00A0% d’énergie en moins qu’un sèche-linge classique.',
      ),
      (
        'La première vraie cellule solaire date de 1954',
        'Des chercheurs de Bell Telephone aux États-Unis ont créé en 1954 la première cellule solaire vraiment utilisable. Vos panneaux en descendent.',
      ),
      (
        'En 2025, le solaire a dépassé l’éolien',
        'En 2025, les panneaux solaires ont produit pour la première fois plus d’électricité que les éoliennes dans le monde\u00A0: 2\u00A0778\u00A0TWh, 30\u00A0% de plus qu’en 2024.',
      ),
      (
        'Presque partout 3 à 5\u00A0kWh par jour',
        '93\u00A0% des gens vivent dans un pays où 1\u00A0kWc de panneaux donne en moyenne 3 à 5\u00A0kWh par jour. Dans les pays ensoleillés, la production varie souvent peu dans l’année.',
      ),
      (
        'Espagne\u00A0: tout le week-end en heures creuses',
        'Avec le tarif espagnol 2.0TD, samedi, dimanche et jours fériés nationaux à date fixe sont en heures creuses toute la journée. En semaine, l’électricité est la plus chère de 10:00 à 14:00 et de 18:00 à 22:00 (Ceuta et Melilla\u00A0: une heure plus tard).',
      ),
      (
        'Ontario\u00A0: électricité très bon marché la nuit',
        'Avec le tarif Ultra-Low Overnight en Ontario (Canada), l’électricité coûte 3,7\u00A0cents le kWh chaque nuit de 23:00 à 07:00. En semaine de 16:00 à 21:00, c’est 37,7\u00A0cents. Prix en cents canadiens, fixés par la CEO au 1er novembre 2026.',
      ),
      (
        'États-Unis\u00A0: fin du crédit d’impôt solaire',
        'Aux États-Unis, le crédit d’impôt fédéral de 30\u00A0% ne s’applique pas aux panneaux solaires ni aux batteries domestiques mis en service après le 31\u00A0décembre 2025.',
      ),
      (
        'Éclipse totale de soleil le 2\u00A0août 2027',
        'Le 2\u00A0août 2027, le soleil est entièrement caché jusqu’à 6\u00A0minutes et 23\u00A0secondes, entre autres au Maroc, en Espagne, en Égypte et en Arabie saoudite. Vos panneaux produisent alors bien moins pendant un moment.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'La notification n’arrive pas\u00A0?';
  @override
  String get hulpIntro =>
      'Android limite les apps que vous n’avez pas ouvertes depuis un moment. '
      'Voici comment continuer à recevoir vos notifications\u00A0:';
  @override
  String get hulpAlleTelefoons => 'Tous les téléphones';
  @override
  List<String> get hulpAlleStappen => const [
    'Ouvrez SunMoment de temps en temps — ainsi l’app reste «\u00A0active\u00A0» pour Android.',
    'Paramètres → Applications → SunMoment → Batterie → choisissez «\u00A0Non restreinte\u00A0», ou désactivez «\u00A0Suspendre l’activité si l’app est inutilisée\u00A0».',
    'Vérifiez que les notifications sont activées\u00A0: Paramètres → Applications → SunMoment → Notifications.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Paramètres → Batterie → Limites d’utilisation en arrière-plan → retirez SunMoment des «\u00A0Applications en veille\u00A0» et des «\u00A0Applications en veille prolongée\u00A0».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Paramètres → Applications → SunMoment → Économiseur de batterie → «\u00A0Aucune restriction\u00A0».',
    'Activez le «\u00A0Démarrage automatique\u00A0» pour SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Paramètres → Batterie → Paramètres avancés → désactivez l’optimisation pour SunMoment.',
    'Activez le «\u00A0Démarrage automatique\u00A0» pour SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Toujours pas de notification\u00A0? Ouvrez alors l’app vous-même\u00A0: vous y voyez toujours le plan le plus récent.';
  @override
  String get grpPlaats => 'Lieu';
  @override
  String get grpDak => "Panneaux et batterie";
  @override
  String get grpApparaten => 'Appareils';
  @override
  String get grpHulp => 'Aide et infos';
  @override
  String get gekochtKort => 'Acheté';
  @override
  String get gratisHierKort => 'Gratuit sur ce téléphone';
  @override
  String get gratisHier =>
      'Google Play ne peut pas vendre cette app sur votre téléphone. Tout est donc gratuit ici.';
  @override
  String get geenApparatenKort => 'Pas encore d’appareil';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) => ochtend == null && avond == null
      ? 'Désactivées'
      : [if (ochtend != null) 'matin $ochtend', if (avond != null) 'soir $avond'].join(' · ');
  @override
  String get nuLabel => 'maintenant';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'soleil',
        DayVerdict.wisselend => 'soleil et nuages',
        DayVerdict.weinigZon => 'peu de soleil',
      };
  @override
  String get programmaDuurVraag =>
      'Combien de temps dure le programme que vous choisissez d’habitude ? (affiché sur l’écran)';
  @override
  String get programmaDuurEco =>
      'Un programme éco dure souvent 3 à 4\u00A0heures.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Plus de créneau ensoleillé libre ${isToday ? 'aujourd\u2019hui' : 'demain'} pour\u00A0: $names.';
  @override
  String get timerStapVraag =>
      "Par quels paliers se règle le départ différé\u00A0?";
  @override
  String timerStapHint(String uur) =>
      "D’abord par demi-heure, puis par heure\u00A0? Choisissez «\u00A0$uur\u00A0».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Au-delà de $grens, cet appareil se règle par heure. Pour les paliers, choisissez «\u00A0$uur\u00A0».";
  @override
  String timerMerkStapVan(String uren) =>
      "Cet appareil se règle par paliers de $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Le maximum varie selon le modèle.";
  @override
  String get timerLetOpKop =>
      "L’appareil fait autre chose\u00A0?";
  @override
  String get timerLetOpStart =>
      "Le décompte ne commence pas\u00A0? Vérifiez que la porte est bien fermée et que vous avez appuyé sur départ.";
  @override
  String get timerLetOpMeteen =>
      "Il démarre tout de suite\u00A0? La durée choisie est plus courte que le programme. Choisissez une durée plus longue.";
  @override
  String get timerLetOpUit =>
      "Vous l’avez éteint, ou il y a eu une coupure de courant\u00A0? Le réglage est souvent perdu. Refaites-le.";
  @override
  String get timerLetOpSlot =>
      "Les touches ne réagissent pas\u00A0? La sécurité enfants est peut-être active. Souvent, on l’enlève en gardant la touche au cadenas enfoncée quelques secondes.";
  @override
  String get timerLetOpWasmiddel =>
      "Le linge doit attendre longtemps\u00A0? Préférez la poudre à la lessive liquide.";
  @override
  String get accuVeilig =>
      "Ne chargez la batterie d’un vélo, d’une trottinette ou d’un scooter que si vous êtes à la maison et que vous ne dormez pas. Débranchez-la quand elle est pleine.";
  @override
  String get voorbeeldAirco =>
      "Clim mobile";
  @override
  String get voorbeeldBroodbakmachine =>
      "Machine à pain";
  @override
  String get voorbeeldStep =>
      "Trottinette élec.";
  @override
  String get voorbeeldScooter =>
      "Scooter électrique";
  @override
  String get voorbeeldSlowcooker =>
      "Mijoteuse";
  @override
  String get voorbeeldWasDroog =>
      "Lave-linge séchant";
  @override
  String get timerMerkStopUit =>
      "Pour annuler, éteignez la machine.";
  @override
  String get timerMerkStopNul =>
      "Pour annuler, appuyez sur la touche de départ différé jusqu’à ce qu’aucune durée ne s’affiche.";
  @override
  String get timerMerkStopPauze =>
      "Pour annuler, appuyez d’abord sur départ/pause, puis remettez la durée à zéro.";
  @override
  String get timerMerkStopStart =>
      "Pour annuler, maintenez la touche de départ enfoncée quelques secondes.";
  @override
  String get timerMerkStopTimer =>
      "Pour annuler, maintenez la touche de départ différé enfoncée quelques secondes.";
  @override
  String get timerMerkStopProgramma =>
      "Pour annuler, choisissez un autre programme.";
  @override
  String get timerMerkStopMeteen =>
      "Si vous appuyez encore une fois sur la touche de départ différé, le programme démarre aussitôt.";
  @override
  String get timerMerkStroomWeg =>
      "Une coupure de courant, ou la prise débranchée\u00A0? Le réglage est perdu. Refaites-le.";
  @override
  String get timerMerkStroomKlok =>
      "Une coupure de courant\u00A0? Réglez de nouveau l’heure et le départ différé.";
  @override
  String get timerMerkStroomBlijft =>
      "L’horloge continue de tourner pendant une coupure de courant.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Ne mettez ni programmateur horaire ni autre interrupteur entre la prise et cette machine. La notice l’interdit.";
  @override
  String get timerMerkTeKort =>
      "La durée est plus courte que le programme\u00A0? La machine démarre aussitôt.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam : avec des paliers de $stap, le départ différé ne tombe pas au soleil. Vous pouvez lancer l’appareil vous-même à $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Vous choisissez seulement une heure de début. Reprenez celle de l’app.";
  @override
  String get timerMerkVensterUren =>
      "Vous choisissez une heure de début, puis un nombre d’heures. Comptez les heures entre le début et la fin dans l’app.";
  @override
  String get timerMerkStopKnop =>
      "Pour annuler, appuyez encore une fois sur la touche de départ différé.";
  @override
  String get timerMerkSlotOpen =>
      "Si la borne est verrouillée, la charge ne commence pas. Déverrouillez-la d’abord.";
  @override
  String get timerMerkLaadklep =>
      "Branchez le câble et verrouillez la voiture. Appuyez ensuite, en moins d’une minute, sur le bouton dans la trappe de charge. C’est seulement alors que la voiture attend.";
  @override
  String get timerMerkVenster =>
      "Vous choisissez une heure de début et une heure de fin. Reprenez celles de l’app.";
  @override
  String get timerLetOpSchakelklok =>
      "Ne branchez pas un lave-linge, un sèche-linge ou un lave-vaisselle sur un programmateur horaire ou une prise connectée. Beaucoup de fabricants l’interdisent. Utilisez le départ différé de la machine.";
  @override
  String timerMerkFout(String modellen) =>
      "Vous avez la $modellen, fabriquée d’août à novembre 2024\u00A0? Un défaut peut la faire démarrer aussitôt. Le fabricant la répare gratuitement.";
  @override
  String get timerMerkStap10 =>
      "Cette machine avance par pas de dix minutes.";
  @override
  String get timerMerkEenSchema =>
      "Votre borne a aussi un programme horaire\u00A0? N’en activez qu’un, sinon la voiture risque de ne pas charger.";
  @override
  String get apparaatRijstkoker =>
      "Cuiseur à riz";
  @override
  String get apparaatAirco =>
      "Climatiseur";
  @override
  String get timerMerkAlle =>
      "Tout";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0h';
    return h == 0 ? '30\u00A0min' : '$h\u00A0h\u00A030';
  }
  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Encore $days jour d’essai', other: 'Encore $days jours d’essai')
      : 'Votre essai gratuit se termine bientôt';
  @override
  String get ongedaanMaken => 'Annuler';
  @override
  String get apparatenKiezen => 'Choisir les appareils';
  @override
  String get kiesMinstensEen => 'Choisissez au moins un appareil.';
  @override
  String get apparaatWeg => 'Appareil supprimé.';
  @override
  String get naamNodig => 'Saisissez d’abord un nom';
  @override
  String get prijzenWissen => 'Effacer les prix';
  @override
  String get ogBatterijPerDag => 'Batterie jour par jour';
  @override
  String get nachtMagWel => 'La nuit, ça me va';
  @override
  String get faqNietGevonden => 'Aucune question trouvée.';
  @override
  String get faqZoeken => 'Rechercher dans les questions';
  @override
  String get accuInvullen => 'Renseigner la batterie domestique';
  @override
  String get feedbackEerstBericht => 'Écrivez d’abord votre message';
  @override
  String get widgetHandmatig =>
      'Ça ne marche pas\u00A0? Appuyez longuement sur l’écran d’accueil et choisissez Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Pas avant $tijd\u00A0: la notification du soir porte sur demain.';
  @override
  String get huisNietBijgewerkt =>
      'Pas encore mis à jour. Réessayez plus tard.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Pas de connexion Internet. Le foyer sera mis à jour dès que la connexion sera rétablie.';
  @override
  String get aiSyncHalf =>
      'Ce qu’ont fait les autres membres du foyer est arrivé. Ce que ce téléphone a fait partira la prochaine fois.';
  @override
  String get aiWachttijdVoorbij =>
      'Le délai d’attente est passé. Réessayez maintenant.';
  @override
  String get aiNieuweCodeLater =>
      'Les autres téléphones en seront informés dès que la connexion sera rétablie.';
  @override
  String get huisNuBijwerken => 'Mettre à jour';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Sauvegarde automatique';
  @override
  String get backupUitleg =>
      "L’app place elle-même une copie de vos données dans un dossier que vous choisissez, par exemple Documents ou votre carte SD. Cela se fait quand vous ouvrez l’app\u00A0: une fois par semaine, et après un changement au plus une fois par jour. Les 2 copies les plus récentes sont gardées. Avant que vous n’ouvriez un fichier, l’app y place aussi une copie. Elle reste jusqu’à ce que vous la supprimiez vous-même. Pas besoin de compte, et l’app ne nous envoie rien. Le dossier est seulement sur ce téléphone\u00A0? Alors la copie est perdue si le téléphone est perdu ou cassé. Choisissez donc plutôt votre carte SD, ou copiez de temps en temps les fichiers ailleurs.";
  @override
  String backupMap(String map) => 'Dossier\u00A0: $map';
  @override
  String backupLaatste(String datum) => 'Dernière sauvegarde\u00A0: $datum';
  @override
  String get backupNogGeen =>
      'Pas encore de sauvegarde.';
  @override
  String get backupNu =>
      'Sauvegarder maintenant';
  @override
  String get backupAndereMap =>
      'Choisir un autre dossier';
  @override
  String get backupGeenToegang =>
      'L’app n’a plus accès au dossier. Choisissez de nouveau le dossier.';
  @override
  String get backupMislukt =>
      'La dernière sauvegarde n’a pas fonctionné. L’app réessaiera plus tard.';
  @override
  String get backupNietNodig =>
      "Aucune nouvelle sauvegarde n’a été faite. La dernière sauvegarde est toujours dans votre dossier.";
  @override
  String get backupNuNiet =>
      "Aucune sauvegarde n’a été faite pour l’instant. Réessayez plus tard.";
  @override
  String get backupTerugzetten =>
      'Pour restaurer, touchez «\u00A0$verhuisOpenen\u00A0» et choisissez le fichier le plus récent de ce dossier.';
  @override
  String get backupIphone =>
      'Sur votre iPhone ou iPad, vos données sont dans la sauvegarde de l’appareil lui-même (iCloud ou votre ordinateur), si elle est activée.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Finalement, quelqu’un est à la maison aujourd’hui"
      : "Finalement, quelqu’un est à la maison demain";
  @override
  String nogEenWas(String van, String tot) =>
      "Encore une lessive\u00A0? Lancez-la entre $van et $tot, elle tournera aussi en grande partie au soleil.";
  @override
  String nogTeKomen(String kwh) => "Encore à venir\u00A0: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Bien aussi\u00A0: lancer à $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Une meilleure traduction\u00A0? Dites-le-nous';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Un kWh que vous consommez vous-même vaut environ $bedrag de plus qu’un kWh que vous injectez.";
  @override
  String get regelWaardeSchatting =>
      "C’est une estimation prudente. Nous l’avons calculée nous-mêmes avec la source ci-dessous.";
  @override
  String regelTotEnMet(String datum) =>
      "S’applique jusqu’au $datum inclus";
  @override
  String get regelAlleenOnderzoek =>
      "Aucune source officielle trouvée. Cela vient de nos propres recherches.";
  @override
  String get regelSalderenUitleg =>
      "Le courant que vous injectez est déduit du courant que vous prélevez sur le réseau.";
  @override
  String get regelIedereenSaldeert =>
      "Ici, tous les foyers avec des panneaux solaires ont la compensation.";
  @override
  String get regelPiekKwartier =>
      "Une partie de vos frais de réseau dépend du quart d’heure de votre plus forte consommation du mois. Beaucoup de gros appareils en même temps la font monter.";
  @override
  String get regelPiekVermogen =>
      "Vous consommez plus à la fois que votre puissance de référence\u00A0? Alors cette part en plus coûte plus cher par kWh. Pour la plupart des foyers, cela change peu pour l’instant.";
  @override
  String regelStekkerTot(int watts) =>
      "Un kit solaire à brancher peut fournir au plus $watts watts au total.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Seulement pour ceux qui ont encore l’ancien régime\u00A0: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Fin de la compensation";
  @override
  String get regelFeitSalderen =>
      "La compensation n’existe plus. Vous payez la taxe sur l’énergie et la TVA sur tout le courant que vous prélevez sur le réseau. Le courant que vous injectez ne s’en déduit plus.";
  @override
  String get regelFeitMinimumTitel =>
      "Rémunération minimale de l’injection";
  @override
  String get regelFeitMinimum =>
      "Vous avez un seul fournisseur pour la fourniture et l’injection, et un raccordement normal de maison\u00A0? Alors vous recevez pour le courant injecté au moins la moitié du prix convenu pour le courant (hors taxe sur l’énergie et TVA). Cette règle s’applique en 2027, 2028 et 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Frais d’injection";
  @override
  String get regelFeitKosten =>
      "Votre fournisseur facture-t-il des frais d’injection\u00A0? À partir de 2027, ils figurent par kWh sur votre facture. Votre contrat explique comment votre fournisseur les calcule.";
  @override
  String get regelFeitBatterijTitel =>
      "Double taxe sur l’énergie avec une batterie";
  @override
  String get regelFeitBatterij =>
      "Vous avez une batterie domestique\u00A0? À partir de 2027, votre fournisseur peut éviter que vous payiez deux fois la taxe sur l’énergie pour le courant que vous stockez puis réinjectez. Il n’y est pas obligé. Demandez-le à votre fournisseur.";
  @override
  String get regelFeitTijdTitel =>
      'Offre avec des prix selon l’heure';
  @override
  String get regelFeitTijd =>
      "Les grands fournisseurs doivent vous proposer une offre dont le prix change selon l’heure de la journée, si vous avez un compteur intelligent. Demandez-la à votre fournisseur.";
  @override
  String get regelFeitOverschotTitel =>
      "Injection compensée chaque mois";
  @override
  String get regelFeitOverschot =>
      "Avec la compensation simplifiée, l’électricité que vous injectez est compensée chaque mois et ne vaut jamais plus que l’électricité que vous prélevez au réseau ce mois-là. Le surplus est perdu.";
  @override
  String get regelFeitNegatiefTitel =>
      "Pas de rémunération en cas de prix négatifs";
  @override
  String get regelFeitNegatief =>
      "Les panneaux solaires plus récents peuvent ne recevoir aucune rémunération pour l’électricité injectée tant que le prix de marché est négatif. Utilisez votre propre électricité solaire à ces moments-là, par exemple pour le lave-linge.";
  @override
  String get regelFeitExportgrensTitel =>
      "Au plus 60\u00A0% injectés";
  @override
  String get regelFeitExportgrens =>
      "Tant qu’un compteur intelligent n’est pas installé, des panneaux d’avant 2027 avec tarif de rachat peuvent être limités à injecter 60\u00A0% de leur puissance. Le surplus est perdu\u00A0: les midis ensoleillés, utilisez-le vous-même, par exemple pour la voiture, le chauffe-eau ou la batterie.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panneaux à partir de 2027\u00A0: au plus 50\u00A0% injectés";
  @override
  String get regelFeitExportHelft =>
      "Des panneaux mis en service en 2027 ou après peuvent être limités à injecter 50\u00A0% de leur puissance tant qu’un compteur intelligent avec boîtier de commande n’est pas installé. À partir de 20\u00A0kWc, la limite peut rester ensuite. Jusqu’à 2\u00A0kWc, elle ne s’applique pas. Utilisez le reste vous-même les midis ensoleillés.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tarif de réseau selon l’heure";
  @override
  String get regelFeitNettariefTijd =>
      "Avec une pompe à chaleur, une borne de recharge ou une batterie que le gestionnaire de réseau peut piloter (§\u00A014a) et un compteur intelligent, vous pouvez choisir un tarif de réseau qui varie selon l’heure. Votre gestionnaire de réseau fixe les heures chaque année.";
  @override
  String get regelFeitExportVastTitel =>
      "Un peu plus pour l’électricité injectée, pendant neuf ans";
  @override
  String get regelFeitExportVast =>
      "Les clients de PG&E et SCE qui demandent à raccorder de nouveaux panneaux avant fin 2027 reçoivent pendant neuf ans des crédits un peu plus élevés pour l’électricité injectée.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Un problème avec votre fournisseur\u00A0?";
  @override
  String regelFeitHulp(String naam) =>
      "Adressez d’abord une réclamation à l’entreprise. Pas de solution\u00A0? $naam vous aide gratuitement.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "L’aide pour une batterie domestique diminue";
  @override
  String get regelFeitAccusubsidie =>
      "L’aide de l’État pour une batterie domestique baisse par étapes. C’est le jour de l’installation qui compte, pas celui de la commande.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Pas d’impôt sur le courant injecté";
  @override
  String get regelFeitBelastingvrij =>
      "Vous ne payez pas d’impôt sur le revenu sur ce que vous recevez pour le courant injecté depuis chez vous, jusqu’à un plafond par an.";
  @override
  String get regelFeitKortingWegTitel =>
      "Fin du crédit d’impôt pour l’injection";
  @override
  String get regelFeitKortingWeg =>
      "Le courant que vous injectez depuis 2026 ne donne plus droit à un crédit d’impôt. Utiliser vous-même votre courant solaire vaut donc plus qu’avant.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Le prix fixe s’arrête après 10 ans";
  @override
  String get regelFeitTienJaarPrijs =>
      "Vous recevez un prix fixe pour votre courant solaire pendant 10 ans. Ensuite, choisissez un nouvel acheteur ou consommez-en plus vous-même. Sans nouveau contrat, vous ne recevez plus rien.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "L’ancien régime dure 10 ans";
  @override
  String get regelFeitTienJaarOud =>
      "Avez-vous encore l’ancien régime, où le courant injecté est déduit de votre consommation\u00A0? Il s’arrête 10 ans après la mise en service de vos panneaux. Cherchez cette date. Ensuite, mieux vaut utiliser vous-même votre courant solaire.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Une aide pour des panneaux solaires";
  @override
  String get regelFeitSubsidiePanelen =>
      "Vous pouvez recevoir une aide de l’État pour des panneaux solaires sur votre maison. Demandez-la sur le site officiel, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Pas de TVA sur les panneaux et batteries";
  @override
  String get regelFeitGeenBtw =>
      "Vous faites installer des panneaux solaires ou une batterie domestique\u00A0? Vous ne payez pas de TVA pour le moment. Ensuite, elle sera de 5\u00A0%. Sans installation, vous payez la TVA.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Un plus pour l’injection aux heures chargées";
  @override
  String get regelFeitPiekVergoeding =>
      "Les gestionnaires de réseau doivent rémunérer le courant que les foyers injectent aux heures chargées. Demandez à votre fournisseur quelles sont ces heures et ce que vous recevez.";
  @override
  String get regelFeitUurprijsTitel =>
      "Choisir des prix par heure";
  @override
  String get regelFeitUurprijs =>
      "Recevez-vous encore un prix par mois pour le courant injecté\u00A0? Vous pouvez demander des prix par heure à votre fournisseur. Une plus grande part de votre solde peut alors vous être versée. Vous ne pourrez pas revenir au prix mensuel.";
  @override
  String get regelFeitAftrekTitel =>
      "Réduction d’impôt pour des panneaux de 2026";
  @override
  String get regelFeitAftrek =>
      "Avez-vous fait installer et payé des panneaux solaires chez vous en 2026\u00A0? Vous pouvez en déduire une partie de votre impôt sur le revenu. Indiquez-le dans votre déclaration pour 2026 et gardez les factures.";
  @override
  String get regelFeitDelenTitel =>
      "Partager le courant solaire";
  @override
  String get regelFeitDelen =>
      "Vous pouvez partager par le réseau le courant solaire que vous n’utilisez pas avec d’autres adresses, par exemple de la famille ou des voisins. Il faut d’abord le déclarer. Les règles sont dans la source.";
  @override
  String get regelFeitVerlooptTitel =>
      "Votre crédit expire";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Le crédit pour le courant injecté reste valable $maanden mois. Ensuite, il n’est plus déduit de votre facture. Utilisez-le donc à temps.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Utiliser le crédit pour un autre logement";
  @override
  String get regelFeitAnderHuis =>
      "Vous reste-t-il du crédit pour le courant injecté\u00A0? Vous pouvez aussi l’utiliser pour un autre logement à votre nom, chez le même gestionnaire de réseau ou fournisseur. Renseignez-vous.";
  @override
  String get regelFeitPerMaandTitel =>
      "Compensation mois par mois";
  @override
  String get regelFeitPerMaand =>
      "Le courant injecté n’est compensé qu’avec le courant pris sur le réseau le même mois. Pendant les mois ensoleillés, utilisez-en donc le plus possible vous-même.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Déclarez vos panneaux solaires";
  @override
  String get regelFeitAanmelden =>
      "Les panneaux solaires raccordés au réseau doivent être déclarés à Eskom ou à votre commune. Recevez-vous votre courant directement d’Eskom\u00A0? La déclaration est alors gratuite pour le moment, jusqu’à 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "De l’argent pour votre courant\u00A0? Il faut un contrat";
  @override
  String get regelFeitContract =>
      "Vous ne recevez de l’argent pour le courant injecté que si vous avez un contrat avec un acheteur. Sans contrat, votre courant part gratuitement sur le réseau.";
  @override
  String get regelFeitHelftTitel =>
      "Vendre jusqu’à la moitié";
  @override
  String get regelFeitHelft =>
      "Vous pouvez normalement vendre au réseau jusqu’à la moitié du courant de votre toit. En tant que foyer, vous n’avez pas besoin de déclarer une entreprise.";
  @override
  String get regelFeitKortingOverTitel =>
      "Un reste de crédit d’impôt\u00A0?";
  @override
  String get regelFeitKortingOver =>
      "Il n’y a plus de crédit d’impôt fédéral pour les panneaux solaires installés après 2025. Vous reste-t-il une partie d’un crédit précédent\u00A0? Vous pouvez la reporter sur votre prochaine déclaration.";
  @override
  String get regelFeitOudeDatumTitel =>
      "L’ancien régime s’arrête à une date fixe";
  @override
  String get regelFeitOudeDatum =>
      "Avez-vous encore l’ancien régime, où le courant injecté est déduit de votre consommation\u00A0? Il s’arrête pour tout le monde à la date indiquée ici. Ensuite, mieux vaut utiliser vous-même votre courant solaire.";
  @override
  String get regelFeitMeldNaTitel =>
      "De nouveaux panneaux\u00A0? Déclarez-les";
  @override
  String regelFeitMeldNa(String naam) =>
      "Déclarez vos nouveaux panneaux solaires\u00A0: $naam. Faites-le dans les quatre semaines après la mise en service et vous serez dans les temps.";
  @override
  String get regelNetbeheerderDno =>
      "auprès du gestionnaire de réseau de votre région (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Déclarer d’abord, allumer ensuite";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Déclarez les panneaux solaires avant qu’ils produisent du courant\u00A0: $naam. Souvent, l’entreprise d’installation s’en charge. Posez-lui la question.";
  @override
  String get regelFeitNulBtwTitel =>
      "Pas de TVA sur les panneaux solaires à la maison";
  @override
  String get regelFeitNulBtw =>
      "Vous faites installer des panneaux solaires sur votre maison\u00A0? Vous ne payez pas de TVA sur les panneaux ni sur la pose.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Petite installation\u00A0? Pas d’impôt sur le revenu";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Vous vendez le courant des panneaux solaires de votre maison\u00A0? Pour une petite installation, vous ne payez pas d’impôt sur le revenu. La source indique jusqu’à quelle taille.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Le tarif d’achat dure 20 ans";
  @override
  String get regelFeitTwintigJaar =>
      "Le tarif légal pour le courant injecté dure 20 ans. Cherchez quand il s’arrête pour vous. Vous pourrez ainsi choisir autre chose à temps.";
  @override
  String get regelFeitUurMarktTitel =>
      "Le tarif suit le prix du moment";
  @override
  String get regelFeitUurMarkt =>
      "Pas d’autre accord avec votre gestionnaire de réseau\u00A0? Alors le tarif du courant injecté suit le prix de gros à ce moment-là. Il peut être bas aux heures ensoleillées. Les petites installations gardent un tarif minimum.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Panneaux réduits à distance en cas d’urgence";
  @override
  String get regelFeitOpAfstand =>
      "Les nouveaux panneaux solaires doivent pouvoir être réduits ou coupés à distance. Cela n’arrive qu’en cas d’urgence sur le réseau, en dernier recours. Parfois, cela ne vaut qu’à partir d’une certaine taille.";
  @override
  String get regelFeitStopcontactTitel =>
      "Du courant solaire pendant une panne";
  @override
  String get regelFeitStopcontact =>
      "Une panne de courant\u00A0? Beaucoup d’installations solaires ont un mode de secours avec sa propre prise. Cherchez dès maintenant où se trouve cette prise et comment activer ce mode.";
  @override
  String get regelFeitSteunTitel =>
      "Une aide pour des panneaux solaires chez vous";
  @override
  String regelFeitSteun(String naam) =>
      "Il existe une aide pour des panneaux solaires sur votre maison\u00A0: $naam. Vérifiez à la source si vous y avez droit. Faites-le avant de commander.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Affichage simple';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Affiche seulement ce que vous devez faire ensuite, en grands caractères.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Plus de contraste';
  @override
  String get meerContrastUitleg =>
      'Texte plus foncé et bords plus nets, même si votre téléphone ne le demande pas.';
  @override
  String get planAlleTijden =>
      'Tous les horaires à cocher';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Heure de départ, bouton et pourquoi', other: '$n appareils · heures de départ, boutons et pourquoi');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day == 1 ? '1er' : d.day} ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'L’app ne sait pas encore comment vous payez l’électricité. Elle ne donne donc pas encore d’heure. Regardez votre facture\u00A0: si elle montre deux prix différents par kWh, vous avez des heures creuses.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Est-ce juste\u00A0? Sur une batterie, on lit souvent des Ah. $ah\u00A0Ah à $volt\u00A0V font $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Les pompiers de Cornouailles déconseillent de faire tourner un lave-linge ou un sèche-linge la nuit. Plutôt pas la nuit\u00A0?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Voiture\u00A0: rechargez de $from à $to à $amps\u00A0A par phase. Recharger lentement garde bas votre pic le plus haut du mois.';
  @override
  String get ampMinVraag =>
      "Quel est le courant de charge le plus bas de votre voiture\u00A0?";
  @override
  String get autoTraagVerlies =>
      'La charge lente perd un peu plus d’électricité dans le chargeur de la voiture.';
  @override
  String get frTempoNoot =>
      'Tempo\u00A0: l’app ne connaît pas encore la couleur du jour. Elle compte chaque jour comme un jour bleu. Les jours rouges, vos heures pleines coûtent bien plus.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Choisissez d’abord une réponse.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panneaux : $dak, $wp par panneau'
      '${hoek == null ? '' : ', inclinaison $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Les horaires ont changé.'
      '${clockChanged ? ' Le changement d’heure a eu lieu.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Villes trouvées : $n';
  @override
  String plaatsGekozen(String naam) => 'Choisie : $naam';
  @override
  String get verhuisdZelfdePlaats => 'Déménagé dans la même ville ?';
  @override
  String get helpGetallenFout =>
      'L’app ne peut pas lire les chiffres pour l’instant. Réessayez. Ça ne marche toujours pas ? Envoyez-nous simplement un message normal.';
  @override
  String get checkGetallenFout => 'L’app ne peut pas lire les chiffres pour l’instant. Réessayez.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Horaires à l’heure de $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Pour les prix de l’électricité et les heures creuses de chez vous, et pour la météo. Pas d’adresse, pas de GPS\u00A0: une ville proche suffit.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Journées ensoleillées\u00A0: chaque jour entre $van et $tot. On vous préviendra si cela change.';
  @override
  String get nieuweTelefoonBackup =>
      'La sauvegarde automatique est désactivée sur ce téléphone.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen jours avec tout ouvert. Ensuite, le moment le plus ensoleillé du jour reste gratuit\u00A0; pour le reste, vous payez une seule fois si vous le souhaitez.";
  @override
  String get welkomAuto =>
      "Cela marche aussi pour votre voiture électrique.";
  @override
  String get boilerKlokSeizoenDal =>
      "Eau chaude : trop peu de soleil ces semaines-ci. Laissez-la chauffer pendant vos heures creuses.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Eau chaude : trop peu de soleil ces semaines-ci. L’heure ne change rien à votre facture.";
  @override
  String get boilerVoetDal =>
      "Pas assez d’eau chaude en hiver\u00A0? Ajoutez une deuxième plage pendant vos heures creuses. Ne réglez pas le ballon sous 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Pas assez d’eau chaude en hiver\u00A0? Ajoutez une deuxième plage. Ne réglez pas le ballon sous 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Un autre balcon aussi\u00A0?";
  @override
  String get anderBalkonJa =>
      "Oui, autre endroit";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Votre nouveau lieu\u00A0: $name. Votre kit solaire de balcon est-il placé autrement\u00A0? Alors l’app efface l’ombre, la puissance de votre onduleur et la production de l’an dernier. Ce que l’app a appris sur votre kit solaire de balcon disparaît aussi. Votre journal et vos économies restent."
      : "Votre nouveau lieu\u00A0: $name. Un autre toit ou d’autres panneaux\u00A0? Alors l’app efface l’ombre, la puissance de votre onduleur et la production de l’an dernier. Ce que l’app a appris sur vos panneaux disparaît aussi. Votre journal et vos économies restent.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'moins de $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Vous avez une sauvegarde\u00A0? Restaurez-la.';
  @override
  String get onleesbaarBackupKnop => 'Restaurer votre sauvegarde';
  @override
  String allesWissenBackupMap(String map) =>
      'Vos sauvegardes dans le dossier «\u00A0$map\u00A0» restent en place. Vous pouvez les supprimer vous-même.';
  @override
  String get toegankelijkheid => 'Accessibilité';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam a créé un nouveau code. Demandez le nouveau code à $naam et saisissez-le ci-dessous.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Quelqu’un de votre foyer a créé un nouveau code. Demandez le nouveau code et saisissez-le.'
      : '$naam a créé un nouveau code. Demandez le nouveau code à $naam et saisissez-le.';
  @override
  String get huisNieuweCodeTitel => 'Nouveau code de liaison';
  @override
  String get huisCodeInvullen => 'Saisir le code';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Ne plus afficher';
  @override
  String get tegelLabel => 'Quand lancer\u00A0?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Devant la machine';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam\u00A0: démarre vers $aan, finit vers $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Pour la saison, c’est une bonne journée.';
  @override
  String get maandZonMinder =>
      'Il y a eu moins de soleil que d’habitude pour la saison. C’était la météo, pas vous.';
  @override
  String get maandZonMeer =>
      'Il y a eu plus de soleil que d’habitude pour la saison.';
  @override
  String get maandZonGewoon =>
      'Il y a eu à peu près autant de soleil que d’habitude pour la saison.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "L’heure compte peu\u00A0: lancer entre $van et $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat\u00A0: l’heure compte peu, lancer entre $van et $tot";
  @override
  String get heelGoedMoment => "Très bon moment";
  @override
  String get goedMoment => "Bon moment";
  @override
  String get prijsVastZonSchatting =>
      "Les prix de demain sont fixés. Le soleil n’est encore qu’une estimation.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Dernière sauvegarde\u00A0: ${datumEind(datum)} Vérifiée\u00A0: le fichier est lisible.';
  @override
  String get backupNietLeesbaar =>
      'La nouvelle sauvegarde n’a pas pu être relue correctement. Vos sauvegardes précédentes restent en place. L’app réessaiera plus tard.';
  @override
  String verhuisInhoud(int beurten) =>
      'Entrées dans le journal de ce fichier\u00A0: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Tout ce que l’app a vérifié';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Aucune prévision récupérée pour l’instant.'
      : 'Dernières prévisions récupérées\u00A0: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'L’app suppose\u00A0:';
  @override
  String aannameChipHoek(int hoek) =>
      'inclinaison $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt par panneau';
  @override
  String get aannameChipsKlopt =>
      'C’est exact';
  @override
  String get aannameChipsHint =>
      'Touchez pour le modifier dans les Paramètres.';
  @override
  String get snelVragen =>
      'Maintenant, ou plus tard\u00A0?';
  @override
  String get snelVragenUitleg =>
      'Combien de soleil vous avez si vous démarrez à un autre moment.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Vous démarrez à $tijd, comme prévu\u00A0? Alors ${approxPercent(pct)} du courant vient de votre propre soleil.';
  @override
  String snelNu(int pct) =>
      'Vous démarrez maintenant\u00A0? Alors c’est ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Plutôt plus tard\u00A0? Démarrez alors au plus tard à $tijd. C’est presque aussi bien.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Il faut que ce soit dans les $duur\u00A0? Démarrez alors à $tijd. Dans ce cas, ${approxPercent(pct)} vient de votre propre soleil.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nouvelle prévision\u00A0: départ maintenant à $nu (avant $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Éclipse de soleil $venster\u00A0: ici, la lune cache jusqu’à environ ${percent(procent)} du soleil. Vos panneaux produisent alors moins.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Heures spéciales aujourd’hui';
  @override
  String get specialTitel =>
      'Heures spéciales, aujourd’hui seulement';
  @override
  String get specialUitleg =>
      'Votre fournisseur ou gestionnaire de réseau vous a envoyé un message pour aujourd’hui\u00A0? Indiquez les heures ici. Aujourd’hui, l’app planifie en tenant compte de ces heures. Demain, elles sont effacées.';
  @override
  String get specialLieverNiet =>
      'Plutôt ne pas utiliser d’électricité';
  @override
  String get specialJuist =>
      'Profiter de l’électricité (gratuite ou très bon marché)';
  @override
  String get specialVan =>
      'À partir de quelle heure\u00A0?';
  @override
  String get specialTot =>
      'Jusqu’à quelle heure\u00A0?';
  @override
  String get specialFout =>
      'L’heure de fin doit être après l’heure de début.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Vous avez demandé de ne pas utiliser d’électricité aujourd’hui de $from à $to. L’app ne planifie rien à ce moment.'
      : 'Vous avez indiqué que l’électricité est gratuite ou très bon marché aujourd’hui de $from à $to. L’app choisit ces heures si possible.';
  @override
  String get prijsVanafKnop =>
      'Nouveau prix à partir d’une date';
  @override
  String get prijsVanafUitleg =>
      'Par exemple un nouveau contrat au 1er janvier. Ce jour peut aussi être déjà passé. Jusqu’à ce jour, l’app compte avec votre prix actuel, ensuite avec le nouveau. Ce que vous avez économisé les années précédentes garde l’ancien prix. Mais ce que vous avez économisé cette année-là avant ce jour compte alors avec le nouveau prix.';
  @override
  String get prijsVanafDag =>
      'À partir du';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'À partir du $datum\u00A0: $bedragen';
  @override
  String margeRand(int min) =>
      'L’app reste à $min minutes du début et de la fin des heures creuses, si le programme tient encore. L’horloge de votre compteur peut être un peu décalée. Ces $min minutes sont un choix propre à l’app.';
  @override
  String margeRandPastNiet(int min) =>
      'Avec un écart de $min minutes par rapport au début ou à la fin des heures creuses, ce programme ne tient pas. C’est pourquoi il est placé près du bord. Respectez donc exactement cette heure.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Un arbre ou une maison cache-t-il le soleil\u00A0? Choisissez jusqu’à quelle heure ou à partir de quelle heure vos panneaux sont à l’ombre. Pendant ces heures, l’app ne compte que la lumière du ciel, pas le soleil lui-même. L’app retient le jour où vous faites ce choix. Les autres mois, le soleil est ailleurs\u00A0; l’app recalcule alors l’heure elle-même. Un arbre qui perd ses feuilles ne suit pas cette règle.";
  @override
  String get terugleverGrens =>
      "Votre onduleur peut injecter au plus";
  @override
  String get terugleverGrensUitleg =>
      "Vide = pas de limite. Votre gestionnaire de réseau ou votre installateur la connaît. L’app s’en sert seulement pour l’heure de charge de votre batterie.";
  @override
  String accuLaadPas(String tijd) =>
      "Aujourd’hui, ne laissez votre batterie se charger qu’à partir de $tijd environ. Elle aura alors encore de la place quand votre soleil dépassera votre limite. Toutes les apps de batterie ne permettent pas de régler une heure de début.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Demain, ne laissez votre batterie se charger qu’à partir de $tijd environ. Elle aura alors encore de la place quand votre soleil dépassera votre limite. Toutes les apps de batterie ne permettent pas de régler une heure de début.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Si le soleil vient comme prévu, vous gardez ainsi environ $kwh\u00A0kWh de soleil, sinon perdus au-delà de votre limite d’injection de $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment n’a pas encore le droit d’utiliser l’appareil photo. Autorisez l’appareil photo dans les réglages de votre téléphone. Ou collez ou tapez le code.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "En Allemagne et au Luxembourg, vous payez aussi des frais de réseau par kWh (Netzentgelt). Ils figurent sur votre facture. Ajoutez-les à «\u00A0$allInBelasting\u00A0».";
  @override
  String get allInEnerginet =>
      "L’app n’ajoute pas le tarif réseau et le tarif système d’Energinet. Ils figurent à part sur votre facture. Ajoutez-les à «\u00A0$allInBelasting\u00A0».";
  @override
  String get contractNorgespris =>
      "Vous avez Norgespris\u00A0? Choisissez alors «\u00A0$contractEen\u00A0». Avec Norgespris, le prix de l’électricité est le même à chaque heure.";
  @override
  String get tariefPrijzenGelijk =>
      "Vos prix sont identiques. L’heure ne change alors rien à votre facture. Choisissez plutôt «\u00A0$contractEen\u00A0».";
  @override
  String get blokGelijk =>
      'Le début et la fin sont identiques. Choisissez une autre heure de fin.';
  @override
  String get alNetUrenAlEr =>
      "Ces heures sont déjà dans la liste.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Arrondi au quart d’heure\u00A0: $uren.";
  @override
  String get blokHalf =>
      'Choisissez une heure de début et une heure de fin. Sinon, ce créneau ne compte pas.';
  @override
  String get prijsAndereOok =>
      'Indiquez aussi l’autre prix.';
  @override
  String contractLiepKop(String datum) =>
      "Votre contrat courait jusqu’au $datum. Vos heures creuses et votre prix sont-ils toujours justes\u00A0?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Avec les prix horaires que l’app connaît maintenant, vous paieriez environ $verschil de moins par kWh qu’avec ce prix fixe. Un ou deux jours en disent peu sur une année entière.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Avec les prix horaires que l’app connaît maintenant, ce prix fixe serait inférieur d’environ $verschil par kWh. Un ou deux jours en disent peu sur une année entière.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Vous le réglez plus tard\u00A0? L’app vous montrera alors le bon réglage.';
  @override
  String get gisterenAlGezet => 'Départ différé déjà réglé hier soir\u00A0? Laissez-le tel quel.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Vous le réglez plus tard\u00A0? Choisissez le réglage qui le fait finir vers $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name\u00A0: faites-le démarrer demain vers $tijd.';
  @override
  String get prijsVanafKosten =>
      'Vos frais d’injection changent aussi\u00A0? Modifiez-les vous-même ce jour-là.';

  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'L’heure change peu votre facture';

  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Votre pompe à chaleur utilise elle-même le soleil. Il en reste trop peu pour vos appareils.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "aucune";
  @override
  String stroomkaartGoedkoop(String tijden) => "Bon marché\u00A0: $tijden";
  @override
  String get stroomkaartTikHint => "Touchez une heure pour en voir plus.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Reste gratuit : les heures creuses du jour et, dès que les prix sont connus, celles de demain.";

  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag, un cycle d’appareil peut recevoir ${approxKwh(kwhDag)} de soleil, ${isToday ? 'aujourd’hui' : 'demain'} ${approxKwh(kwhNu)}. L’app ne conseille d’attendre que si un jour plus tard donne au moins $grens\u00A0kWh de plus.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag, un cycle d’appareil peut recevoir ${approxKwh(kwhDag)} de soleil, ${isToday ? 'aujourd’hui' : 'demain'} ${approxKwh(kwhNu)}. ${isToday ? 'Aujourd’hui' : 'Demain'}, il n’y a pas de bon moment ensoleillé pour vos appareils\u00A0; ce jour-là, probablement si.";

  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Mêmes panneaux\u00A0? Alors l’app efface l’ombre et ce qu’elle a appris sur vos panneaux. Vos panneaux${batterij ? ' et votre batterie' : ''} restent.";
  @override
  String get verhuisKoppelVraag =>
      "Vos appareils connectés viennent-ils avec vous\u00A0?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Connectés\u00A0: $namen.\n\nSi vous les emportez, gardez les connexions. Ils restent sur place\u00A0? L’app arrête alors de les lire et efface leurs clés et mots de passe de ce téléphone. Vous n’en emportez qu’une partie\u00A0? Gardez-les pour l’instant et déconnectez les autres sous «\u00A0$plek\u00A0».";
  @override
  String get verhuisKoppelHoud => "Garder les connexions";
  @override
  String get verhuisKoppelWeg => "Effacer les connexions";
  @override
  String verhuisOokGewist(String namen) => 'Également effacé\u00A0: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Avec «\u00A0$ja\u00A0», également effacé\u00A0: $namen.';

  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Choisissez un nombre entre $van et $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Vos propres prix de l’électricité et vos réponses sur votre contrat sont aussi effacés.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Ce départ différé ne va pas plus loin que la durée du programme. L’app vous donne alors une heure pour allumer l’appareil vous-même.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Vous avez reconfiguré l’app\u00A0? Choisissez alors «\u00A0$bestand\u00A0». Il contient vos données d’avant.";
  @override
  String get backupTelefoonKwijt =>
      "Le dossier est sur ce téléphone\u00A0? Alors la copie disparaît si votre téléphone est perdu ou cassé. Mettez donc aussi le fichier ailleurs de temps en temps.";

  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "L’app place d’abord une copie de vos données actuelles dans votre dossier de sauvegarde. Son nom contient «\u00A0voor-overzetten\u00A0».";
  @override
  String get verhuisKopieMislukt =>
      "La copie n’a pas réussi. Rien n’a changé. Vous voulez quand même transférer les données\u00A0? Désactivez d’abord la sauvegarde automatique.";
  @override
  String get backupVoorOverzetten =>
      "Revenir à l’état d’avant le transfert d’un fichier\u00A0? Choisissez le fichier dont le nom contient «\u00A0voor-overzetten\u00A0».";
  @override
  String get backupGemaakt => "Sauvegarde effectuée.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Vous avez un compteur numérique et votre kit fournit moins de $watts watts\u00A0? Vous n’avez alors pas besoin de le déclarer. Dans tous les autres cas, déclarez-le auprès de votre gestionnaire de réseau.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Nous n’avons pas trouvé de limite officielle ici. L’app part de kits de $watts watts au plus.";
  @override
  String get regelStekkerMelden =>
      "Déclarez votre kit à votre gestionnaire de réseau.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Sous $watts watts et avec un compteur numérique, vous n’avez pas à déclarer votre kit. À partir de $watts watts, ou avec un ancien compteur, déclarez-le à votre gestionnaire de réseau.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Vérifiez aussi que votre tarif des heures creuses est vraiment plus bas. Chez beaucoup de fournisseurs, il coûte autant.";

  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tarif réseau au-dessus de votre puissance de référence";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Vous avez déménagé. Votre gestionnaire de réseau a peut-être changé.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Il s’agit de la recharge de votre voiture, pas du raccordement de votre logement. Vous ne savez pas\u00A0? Choisissez 1 phase.${noordAmerika ? ' Aux États-Unis et au Canada, une borne domestique, en 120 ou 240 V, est toujours sur 1 phase.' : ''}";
  @override
  String get ampUitleg =>
      "Vous le trouvez dans l’app ou sur la plaque signalétique de votre borne. Si votre voiture charge elle-même avec moins de courant, choisissez ce qu’elle accepte.";
  @override
  String autoGemeten(String kw) =>
      "Mesuré par votre borne de recharge\u00A0: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Reprendre";
  @override
  String get autoZelfUitleg =>
      "L’app ne donne alors pas d’heures de recharge pour votre voiture.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Réglez alors le courant de charge sur $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "L’app compte d’abord avec 1 phase et $amps\u00A0A de courant de charge. Vous avez 3 phases ou un autre courant\u00A0? Modifiez-le alors dans $where."
      : "L’app compte d’abord avec 1 phase et $amps\u00A0A de courant de charge. Vous chargez avec un autre courant\u00A0? Modifiez-le dans $where.";

  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Frigo\u00A0: kWh par an (sur l’étiquette énergie)';

  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Est-ce juste\u00A0? Sur une batterie, on lit souvent des Ah. $ah\u00A0Ah font ${withKwh(kwh12)} à 12\u00A0V, ${withKwh(kwh24)} à 24\u00A0V ou ${withKwh(kwh48)} à 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Vous êtes en route\u00A0? Choisissez alors dans $instellingen → $grpPlaatsPanelen → $grpPlaats l’endroit où vous êtes. Vérifiez aussi que l’orientation de vos panneaux est toujours juste.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} par jour";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consommation fixe par jour, sans les gros appareils\u00A0: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Votre batterie descend sous ${percent(pct)} de la partie utilisable\u00A0? Alors l’app dit que la journée est juste. C’est votre réserve, au cas où la météo se trompe.";
  @override
  String get aannameOgStart =>
      "L’app ne sait pas à quel point votre batterie est pleine\u00A0? Elle compte alors comme si la partie utilisable était à moitié pleine.";
  @override
  String aannameOgWeg(String kwh) =>
      "Vous partez\u00A0? L’app compte alors ${withKwh(kwh)} par jour. Si vous ne saisissez rien, c’est un quart de votre consommation fixe.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Le prix en heures creuses est plus élevé qu’en heures pleines. Est-ce exact\u00A0?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Un conseil compte dès que vous touchez «\u00A0$doeIk\u00A0».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Vous n’avez pas de panneaux solaires et l’app ne peut pas afficher vos prix horaires. Tant que c’est le cas, tout reste gratuit dans l’app.";
  @override
  String get gratisVoorJouProefAl =>
      "Vous n’avez pas de panneaux solaires et vous payez le même prix toute la journée. Il n’y a donc rien de payant : tout reste gratuit dans l’app. Si vous ajoutez des panneaux, des heures creuses ou des prix horaires, aucun nouvel essai gratuit ne commence. Votre essai précédent reste valable.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Ce fichier est trop volumineux. Un fichier SunMoment est bien plus petit. Choisissez le fichier créé par votre ancien téléphone.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Lieux\u00A0: GeoNames (CC BY 4.0). Courbes de consommation des appareils\u00A0: REFIT, University of Strathclyde (CC BY 4.0). Année solaire par lieu\u00A0: PVGIS, © Union européenne. L’app a modifié ces données.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Vide = pas de limite. Votre gestionnaire de réseau ou votre installateur la connaît. L’app place alors de préférence les gros appareils dans les heures où votre soleil dépasse cette limite.";
  @override
  String get eigenGrens =>
      "Puissance maximale de votre raccordement";
  @override
  String get eigenGrensUitleg =>
      "Vide = pas de limite. Par exemple votre disjoncteur principal ou la puissance de votre contrat. L’app vous prévient si votre plan dépasse cette limite en tout. Seule la voiture reçoit alors un autre horaire ou un courant de charge plus faible, le reste ne bouge pas. En kW\u00A0: 3 × 25\u00A0A font environ 17 kW, 1 × 40\u00A0A environ 9 kW, 9\u00A0kVA environ 9 kW.";
  @override
  String get eigenGrensIt =>
      "En Italie, la plupart des logements ont 3\u00A0kW\u00A0; le compteur tolère au moins 10\u00A0% de plus, soit environ 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "L’un après l’autre, pas en même temps\u00A0: cela aide à rester sous votre limite de $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Vers $tijd, votre plan tire environ $kw en tout. C’est plus que votre limite de $grens. Lancez un appareil plus tard.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "En même temps\u00A0: $lijst. L’app ajoute une estimation de ce que consomme le reste du logement.";
  @override
  String get eigenGrensDeAuto => "la voiture";
  @override
  String get eigenGrensDeBoiler => "le chauffe-eau";
  @override
  String eigenGrensAuto(String pad) =>
      "La voiture charge à ce moment-là\u00A0? Choisissez un courant de charge plus faible ($pad) ou chargez plus tard.";
  @override
  String get klaarVoor =>
      "Prêt avant";
  @override
  String get klaarVoorUitleg =>
      "Doit-il être fini à temps\u00A0? L’app choisit alors le meilleur moment qui se termine avant.";
  @override
  String get klaarVoorGeen =>
      "Pas d’heure fixe";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam, pour finir avant $tijd\u00A0: environ $kwh de soleil en moins qu’au meilleur moment.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam, pour finir avant $tijd\u00A0: cela ne tient pas sur votre soleil aujourd’hui.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Demain, le soleil ne remplira pas votre batterie. Vous voulez la charger cette nuit pendant les heures creuses ($van–$tot)\u00A0? Environ $lo à $hi\u00A0kWh suffisent alors. Simple estimation\u00A0: l’app n’est pas connectée à votre batterie, ne connaît pas le vrai niveau et ne pilote rien.";
  @override
  String get accuNetDynamisch =>
      "Avec des prix qui changent chaque heure, l’app ne conseille pas de charger votre batterie sur le réseau cette nuit\u00A0: il lui faut des heures creuses fixes.";
  @override
  String get accuNetNiet =>
      "Demain, le soleil remplit votre batterie. Inutile alors de la charger sur le réseau cette nuit. Simple estimation\u00A0: l’app n’est pas connectée à votre batterie, ne connaît pas le vrai niveau et ne pilote rien.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Demain, le soleil ne remplira pas votre batterie. Vous voulez la charger cette nuit pendant les heures creuses ($van–$tot)\u00A0? Environ $lo à $hi\u00A0kWh suffisent alors. Estimation à partir du niveau actuel de votre batterie connectée. L’app ne pilote rien.";
  @override
  String get accuNetNietGemeten =>
      "Demain, le soleil remplit votre batterie. Inutile alors de la charger sur le réseau cette nuit. Estimation à partir du niveau actuel de votre batterie connectée. L’app ne pilote rien.";
  @override
  String get accuZonderPanelen =>
      "Sans panneaux, votre batterie se charge uniquement sur le réseau.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Cela fait environ $lo à $hi\u00A0% de votre batterie.";
  @override
  String get accuNetPiek =>
      "Chargez lentement, réparti sur ces heures, pas à pleine puissance\u00A0: ainsi la charge ne crée pas de nouveau pic mensuel.";
  @override
  String get accuNetGrens =>
      "Chargez lentement, réparti sur ces heures, pas à pleine puissance\u00A0: votre logement, avec la voiture et les autres appareils, reste ainsi plus facilement sous votre propre limite.";
  @override
  String get vergelijkMetPanelen =>
      "Avec des panneaux, ce calcul ne porte que sur l’électricité que vous prenez au réseau.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Ici, la compensation se fait par plage horaire\u00A0: le courant solaire injecté le jour compte en général moins si vous consommez le soir. L’utiliser vous-même le jour est donc rentable.";
  @override
  String get regelPiekPerDag =>
      "Une partie de vos frais de réseau dépend du quart d’heure de votre plus forte consommation de chaque jour. Ces pointes journalières s’additionnent sur toute la facture. Beaucoup de gros appareils en même temps les font monter.";
  @override
  String get regelPiekAfschakelen =>
      "Vous avez une puissance souscrite. Si vous utilisez plus à la fois, le compteur coupe le courant et vous devez le remettre. Beaucoup de gros appareils à la fois peuvent le faire disjoncter.";
  @override
  String get piekNotitieAfschakelen =>
      "L’un après l’autre, pas en même temps : vous restez sous votre puissance souscrite et le compteur ne coupe pas le courant.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contrat jusqu’au";
  @override
  String get contractTotUitleg =>
      "Vous indiquez la date de fin\u00A0? Environ six semaines avant, une seule carte, calme, vous invite à revoir votre contrat.";
  @override
  String get nietIngevuld =>
      "Non renseigné";
  @override
  String contractEindeKop(String datum) =>
      "Votre contrat court jusqu’au $datum. Un bon moment pour vérifier tranquillement\u00A0:";
  @override
  String get contractKijkUren =>
      "s’il y a des heures creuses, et lesquelles";
  @override
  String get contractKijkTerug =>
      "ce que l’injection vous coûte ou vous rapporte";
  @override
  String get contractKijkSoort =>
      "un prix fixe ou un prix à l’heure";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Comparer l’injection";
  @override
  String get terugVergelijkUitleg =>
      "Que vous rapporterait l’injection avec une autre offre ? Saisissez les montants d’une offre que vous avez trouvée vous-même.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Votre rachat actuel : $vergoeding par kWh injecté.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Vos frais d’injection actuels : $kosten par kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Vos frais d’injection par an (montant fixe ou par tranche)";
  @override
  String get terugVergelijkVergoeding =>
      "Rachat de l’offre, par kWh injecté";
  @override
  String get terugVergelijkKosten =>
      "Frais d’injection de l’offre, par kWh (aucun : laisser vide)";
  @override
  String get terugVergelijkVast =>
      "Frais d’injection de l’offre par an, montant fixe ou par tranche (aucun : laisser vide)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Si vous injectez autant que l’an dernier (${withKwh(kwh)}), cette offre vous rapporte ${approx(bedrag)} de plus par an. C’est une estimation.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Si vous injectez autant que l’an dernier (${withKwh(kwh)}), votre propre contrat vous rapporte ${approx(bedrag)} de plus par an. C’est une estimation.";
  @override
  String get terugVergelijkNodig =>
      "Saisissez le rachat de l’offre et vos kWh injectés l’an dernier. L’app pourra alors comparer.";
  @override
  String get terugVergelijkEigenNodig =>
      "Saisissez d’abord votre propre rachat par kWh injecté. L’app pourra alors comparer.";
  @override
  String get terugVergelijkGrens =>
      "Notre calcul : vos kWh de l’an dernier multipliés par le rachat moins les frais d’injection par kWh, moins les frais d’injection par an. Les autres frais et les remises ne sont pas comptés.";
  @override
  String get terugVergelijkUurprijs =>
      "Vous recevez le prix de l’heure pour ce que vous injectez. L’app ne peut donc pas comparer l’injection avec un rachat fixe.";
  @override
  String get slimStekkerKopieer =>
      "Copier les heures pour une prise connectée";
  @override
  String get slimStekkerUitleg =>
      "Du texte simple pour l’app de votre prise ou de votre voiture. Rien n’est connecté ni envoyé.";
  @override
  String slimStekkerAuto(String venster) =>
      "Recharge de la voiture\u00A0: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copié. Collez-le dans l’app de votre prise ou de votre voiture.";
  @override
  String get machineNotitie =>
      "Note pour la machine";
  @override
  String get machineNotitieUitleg =>
      "Une ligne que vous voyez devant la machine, par exemple\u00A0: choisir le programme Eco 40.";
  @override
  String get systeemTitel =>
      "Votre installation";
  @override
  String get systeemUitleg =>
      "Pour plus tard\u00A0: qui l’a posée et jusqu’à quand court la garantie. Tout peut rester vide. Elle fait partie de votre sauvegarde.";
  @override
  String get systeemInstallateur =>
      "Installateur";
  @override
  String get systeemGeplaatst =>
      "Posée le";
  @override
  String get systeemGarantie =>
      "Garantie jusqu’au";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Niveau\u00A0: ${percent(pct)} ($moment). L’app compte à partir de là.";
  @override
  String get boilerOpwarmUren =>
      'Durée de chauffe (eau froide)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Source\u00A0: MétéoSuisse (ICON-CH), CC BY 4.0, modifié";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Groupe électrogène\u00A0: inutile ${isToday ? 'aujourd’hui' : 'demain'}. Le soleil remplit la batterie de toute façon.";
  @override
  String ogWeerVoor(String plaats) =>
      "La météo est celle de $plaats. Vous êtes ailleurs\u00A0? Choisissez le lieu ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Plus de $max\u00A0? Choisissez $max. Dans $pad, ajoutez le reste comme deuxième pan de toit.";
  @override
  String get aannamePanelenGeschat =>
      "Le nombre de panneaux est une estimation\u00A0: vous ne le connaissiez pas encore lors de la configuration.";
  @override
  String get accuStandHuisUitleg =>
      "Regardez dans l’app de votre batterie ou de votre onduleur. Saisissez le pourcentage indiqué.";
  @override
  String get allInZonderNettarief =>
      "Le tarif de réseau de votre gestionnaire s’y ajoute. L’app en tient compte.";
  @override
  String frAchtUren(String duur) =>
      "En France, les heures creuses font 8 heures par jour. Vous en avez saisi $duur. Il manque peut-être une plage, par exemple l’après-midi.";
  @override
  String totaalBeurten(int runs) =>
      '$runs× au soleil';
  @override
  String get hetHelePlan =>
      "Le plan entier";
  @override
  String get gebruiktAanname =>
      "C’est un cycle courant\u00A0: l’app suppose cette consommation.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam\u00A0: pour l’app, un programme dure $duur.";
  @override
  String get timerAndersKop =>
      "Ça ne correspond pas tout à fait\u00A0?";
  @override
  String timerAndersUitleg(String geen) =>
      "Votre machine ne propose qu’une heure de départ, comme départ à 10:00\u00A0? Choisissez alors «\u00A0$geen\u00A0» et réglez cette heure vous-même. L’app ne planifie alors que les jours où quelqu’un est à la maison. Votre départ différé ne descend pas aussi bas que l’app l’indique\u00A0? Lancez alors la machine au moment même.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Votre batterie à brancher ne se remplit pas\u00A0: votre soleil y met ${approxKwh(kwh)}. Ce que vous lancez en journée vient directement de vos panneaux.";
  @override
  String kaartSluitenVan(String titel) =>
      "Fermer\u00A0: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Compté comme $bedrag par kWh.";
  @override
  String get ogGeneratorOok =>
      "Vous rechargez sur une borne de quai ou en roulant\u00A0? Saisissez ici ces heures et ces kW.";
  @override
  String get ecoDuurtLanger =>
      "Il dure toutefois plus longtemps.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam, pour finir avant $tijd\u00A0: c’est plus cher qu’au moment le moins cher.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam, pour finir avant $tijd\u00A0: cela ne tient pas. Sans cette heure de fin, il y aurait un moment.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Pas mis à jour\u00A0: le logement de cette liaison a été supprimé, l’app ne partage donc plus rien. Pour partager de nouveau, touchez «\u00A0$huisOntkoppelen\u00A0». Demandez ensuite le code à l’autre personne du foyer et touchez «\u00A0$huisHebCode\u00A0».';
  @override
  String get uitnodigingUitleg =>
      'Envoyez ce code au nouveau téléphone ou faites-lui scanner le code QR. Ce téléphone affiche alors un nombre ; touchez ici le même nombre. C’est seulement alors qu’il est relié.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Valable jusqu’à $tijd, pour un téléphone.';
  @override
  String get uitnodigingGeldig =>
      'Le code fonctionne une fois, pendant 10 minutes.';
  @override
  String get uitnodigingMaken =>
      'Création de l’invitation…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Pas de connexion au serveur de liaison. Réessayez.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam veut se relier. Quel nombre s’affiche sur ce téléphone ?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Un téléphone veut se relier. Quel nombre s’affiche sur ce téléphone ?';
  @override
  String get uitnodigingWeigerKnop =>
      'Inconnu, refuser';
  @override
  String get uitnodigingGeweigerd =>
      'Refusé. Rien n’a été partagé.';
  @override
  String get uitnodigingKlaar =>
      'Relié. Vous partagez maintenant les données du foyer.';
  @override
  String get uitnodigingMislukt =>
      'La liaison a échoué. Rien n’a été partagé ; créez un nouveau code.';
  @override
  String get uitnodigingFoutGetal =>
      'Ce nombre était faux. Rien n’a été partagé ; créez un nouveau code.';
  @override
  String get uitnodigingTeVeel =>
      'Deux téléphones ont utilisé ce code. Par sécurité, il a été arrêté ; rien n’a été partagé.';
  @override
  String get uitnodigingVerlopen =>
      'Ce code a expiré. Rien n’a été partagé.';
  @override
  String get uitnodigingNieuw =>
      'Créer un nouveau code';
  @override
  String get uitnodigingGetalTitel =>
      'Touchez ce nombre sur le téléphone déjà relié';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Touchez le nombre $getal sur le téléphone déjà relié.';
  @override
  String get uitnodigingWachten =>
      'En attente de l’autre téléphone…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'En attente de $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Ce code ne fonctionne plus. Demandez-en un nouveau.';
  @override
  String get hOntkoppeld =>
      'Dissocié. Ce téléphone ne partage plus rien.';
  @override
  String get hOntkoppeldLater =>
      'Dissocié. Le serveur sera mis à jour dès que la connexion sera rétablie.';
  @override
  String get hTeVaakGeprobeerd =>
      'Trop de tentatives de liaison depuis ce réseau au cours de la dernière heure. Réessayez dans une heure.';
  @override
  String hTeVaakOver(int m) =>
      'Trop de tentatives de liaison depuis ce réseau au cours de la dernière heure. Réessayez dans ${_plural(m, one: '1 minute', other: '$m minutes')}.';
  @override
  String get hScanGeenCode =>
      'Ce code QR n’est pas un code de liaison. Dirigez l’appareil photo vers le code QR de l’autre téléphone.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Toujours illisible. Restaurez votre sauvegarde ou reconfigurez l’app.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Emporter aussi les clés des appareils (chiffrées)";
  @override
  String get backupSleutelsUitleg =>
      "Vous n’aurez alors pas à reconnecter vos appareils sur un nouveau téléphone. Les clés vont chiffrées dans votre fichier, avec une phrase secrète que personne d’autre ne connaît.";
  @override
  String get backupSleutelsKies =>
      "Choisissez une phrase secrète";
  @override
  String get backupSleutelsWaarschuwing =>
      "Utilisez au moins 10 caractères. Sans cette phrase secrète, vous ne pourrez pas restaurer les clés. Nous ne pourrons pas vous aider. Notez-la dans un endroit sûr.";
  @override
  String get backupSleutelsVeld =>
      "Phrase secrète";
  @override
  String get backupSleutelsNogEens =>
      "Phrase secrète encore une fois";
  @override
  String get backupSleutelsTeKort =>
      "Utilisez au moins 10 caractères.";
  @override
  String get backupSleutelsNietGelijk =>
      "Les deux phrases secrètes ne sont pas identiques.";
  @override
  String get backupSleutelsAan =>
      "Activer";
  @override
  String get backupSleutelsTerugVraag =>
      "Restaurer les clés des appareils\u00A0?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Ce fichier contient vos clés d’appareils, chiffrées. Saisissez votre phrase secrète pour les restaurer. Vous passez cette étape\u00A0? Alors vous reconnectez vos appareils.";
  @override
  String get backupSleutelsFout =>
      "Cette phrase secrète n’est pas correcte. Réessayez.";
  @override
  String get backupSleutelsOverslaan =>
      "Passer";
  @override
  String get backupSleutelsKlaar =>
      "Vos clés d’appareils sont restaurées.";
  @override
  String get backupSleutelsMislukt =>
      "La restauration n’a pas marché. Reconnectez vos appareils.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Reconnectez-vous à ces appareils\u00A0: $namen.";
  @override
  String get huisCodeLabel =>
      'Code de liaison. Utilisez Copier ou Partager.';
  @override
  String get backupSleutelsNietMee =>
      "Vos clés d’appareils n’ont pas pu aller dans le fichier cette fois. Réessayez plus tard.";
  @override
  String get backupMetSleutels =>
      "Avec vos clés d’appareils, chiffrées.";
  @override
  String get backupZonderSleutels =>
      "Sans clés d’appareils. Faites une nouvelle sauvegarde.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Utilisez plus de caractères différents.";
  @override
  String get backupSleutelsToon =>
      "Afficher la phrase secrète";
  @override
  String get backupSleutelsVerberg =>
      "Masquer la phrase secrète";
  @override
  String get backupSleutelsOokHier =>
      "Les emporter aussi sur ce téléphone";
  @override
  String backupSleutelsDatum(String datum) =>
      "Ce fichier date du ${datumEind(datum)} Utilisez la phrase secrète que vous aviez alors.";
  @override
  String get backupSleutelsInloggen =>
      "Certaines connexions peuvent quand même vous demander de vous reconnecter.";
  @override
  String get backupSleutelsUitMelding =>
      "Les nouvelles sauvegardes ne contiennent plus de clés d’appareils. Les fichiers plus anciens les contiennent encore, chiffrées.";
  @override
  String get backupSleutelsVoorstel =>
      "Les champs ci-dessous contiennent déjà une phrase secrète solide pour vous : cinq mots anglais choisis au hasard. Notez-la ou gardez-la dans votre gestionnaire de mots de passe. Vous pouvez aussi saisir la vôtre.";
  @override
  String get backupSleutelsAndere =>
      "Autre phrase secrète";
  @override
  String get backupSleutelsGekopieerd =>
      "Phrase secrète copiée. Gardez-la en lieu sûr.";
  @override
  String get backupSleutelsTeZwak =>
      "Cette phrase secrète est trop facile à deviner. Rallongez-la avec des mots sans rapport entre eux, ou utilisez celle qui est proposée.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "La liste des règles retirées a expiré le $datum. L’app l’utilise encore, mais n’a pas pu en obtenir une plus récente.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Se reconnecter";
  @override
  String get verhuisSleutelsInBestand =>
      "Ce fichier contient vos clés d’appareils, chiffrées. Gardez votre phrase secrète à portée de main.";
  @override
  String get nieuweTelefoonSleutels =>
      "Restaurer les clés d’appareils";
  @override
  String get huisMetingenDelenAan =>
      "Partager mes mesures avec mon foyer";
  @override
  String get uitnodigingGastMislukt =>
      "Ce téléphone n’a pas pu enregistrer la liaison. Demandez un nouveau code.";
  @override
  String get uitnodigingWachtOvername =>
      "En attente de la reprise par l’autre téléphone…";
  @override
  String get uitnodigingNietOvergenomen =>
      "L’autre téléphone ne l’a pas repris. Créez un nouveau code.";
  @override
  String get uitnodigingGeenGetal =>
      "Vous ne voyez pas de nombre sur le nouveau téléphone\u00A0? Touchez alors «\u00A0$uitnodigingWeigerKnop\u00A0».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Pas de connexion. Nous continuons d’essayer.";
  @override
  String get huisUitlegPrijs =>
      "Reliez les téléphones de votre foyer. Vous voyez alors ce qu’une autre personne a déjà lancé. Tout est chiffré\u00A0; nous ne pouvons pas le lire.";
  @override
  String get huisAlleenZonPrijs =>
      "Votre foyer voit ce que vous avez lancé aujourd’hui ou hier et à quelle heure, et aussi «\u00A0$alGedaan\u00A0». Ce que vous économisez compte seulement sur votre propre téléphone. «\u00A0$vandaagNiet\u00A0» reste à vous.";
  @override
  String get uitnodigingNieuweApp =>
      "Pas encore SunMoment sur votre téléphone\u00A0? Installez l’app, touchez «\u00A0$alElders\u00A0» sur le premier écran et collez le code.";
  @override
  String get uitnodigingEerstApp =>
      "L’autre téléphone n’a pas encore SunMoment\u00A0? Installez-y d’abord l’app. Le code ne fonctionne que 10 minutes.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Environ $totaal\u00A0kWc au total ($wp par panneau)";
  @override
  String get iOntkoppelenMislukt =>
      "La déconnexion n’a pas fonctionné. Réessayez.";
  @override
  String get iOostEnWest =>
      "Est et ouest";
  @override
  String iRichtingGeschat(String richting) =>
      "En attendant, l’app compte avec le côté le plus ensoleillé\u00A0: $richting.";
  @override
  String get iKwpWeetIk =>
      "Je connais ma puissance totale (kWc)";
  @override
  String get iKwpVeld =>
      "Puissance totale";
  @override
  String get iKwpUitleg =>
      "Figure sur votre devis ou dans l’app de votre onduleur. L’app en déduit le nombre de panneaux.";
  @override
  String get iKwpEenheid => 'kWc';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat\u00A0: s’il le faut, de préférence à $tijd";
  @override
  String get lVoorDeZon =>
      "Avant le soleil, pour que le sèche-linge ait le soleil.";
  @override
  String get bwZonEnPrijs =>
      "Choisi selon le soleil et le prix de l’électricité.";
  @override
  String get sJaarBedragFout =>
      "Indiquez un montant par an, avec une virgule ou un point.";
  @override
  String get sGetalGroterDanNul =>
      "Indiquez un nombre supérieur à 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Sans soleil, votre maison consomme $avondKw\u00A0kW le soir (votre propre chiffre) et $nachtKw\u00A0kW la nuit (choisi par l’app).${warmtepompKw == null ? '' : " Votre pompe à chaleur s’y ajoute aussi après le soleil : environ $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Vous avez indiqué vous-même que ${percent(pct)} de ce qui entre ressort. L’app calcule avec ce chiffre.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batterie $nu à la dernière mesure ($tijd), minimum $laag, maximum $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Mesuré pendant que l’app était ouverte, ici ou sur le téléphone d’une personne de votre foyer.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Lancé à $aan · fini vers $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Lancé à $aan · terminé';
  @override
  String get akAllesKlaar =>
      'Tout est terminé.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment est une app indépendante de Gala Apps. Les fabricants cités n’ont ni conçu, ni testé, ni approuvé l’app et n’apportent aucune aide à son sujet. Les noms de marque appartiennent à leurs propriétaires et ne figurent ici que pour indiquer quel appareil vous pouvez lire.";
  @override
  String get koppelAlleenEigen =>
      "Ne connectez qu’un appareil qui vous appartient ou que vous avez le droit de gérer. S’il appartient à votre propriétaire ou à quelqu’un d’autre, demandez d’abord. Ne contournez jamais un mot de passe ou une autre protection.";
  @override
  String get koppelGevorderden =>
      "Pour les utilisateurs avancés";
  @override
  String get koppelGevorderdenUitleg =>
      "Ces appareils se lisent via Modbus ou une autre interface sans mot de passe. C’est vous ou votre installateur qui l’activez. Lisez d’abord l’avertissement.";
  @override
  String get koppelOpenWaarschuwing =>
      "Lisez ceci avant d’activer cette interface. Elle n’a pas de mot de passe. Tant qu’elle est activée, n’importe quel appareil de votre réseau domestique, y compris celui d’un invité ou un appareil infecté, peut lire votre appareil et parfois aussi le commander. N’ouvrez dans votre box aucun port vers cet appareil. Désactivez l’interface quand vous n’utilisez plus la connexion\u00A0: déconnecter dans SunMoment ne le fait pas. Un doute\u00A0? Laissez-la désactivée\u00A0; l’app fonctionne aussi sans connexion.";
  @override
  String get koppelOpenUit =>
      "Désactivez l’interface sur votre appareil quand vous ne l’utilisez plus.";
  @override
  String get koppelNieuwLabel =>
      "La connexion est nouvelle et encore peu testée. Le test montre tout de suite si elle fonctionne chez vous.";
  @override
  String get koppelNieuwUitleg =>
      "Cette connexion a été faite d’après la documentation du fabricant, mais n’a pas encore été confirmée par un rapport de test sur un vrai appareil\u00A0; le test ci-dessous montre tout de suite si elle fonctionne chez vous.";
  @override
  String get koppelGarantieAlgemeen =>
      "L’app lit seulement des mesures et n’envoie aucun réglage à votre appareil. La garantie relève du fabricant\u00A0; en cas de doute, consultez vos conditions de garantie.";
  @override
  String get koppelGarantieMaker =>
      "L’app lit seulement\u00A0; en cas de doute, consultez vos conditions de garantie.";
  @override
  String get koppelGarantieBosch =>
      "L’app crée une seule fois une clé d’accès sur votre passerelle et n’envoie aucun autre réglage. Déconnecter ne retire pas cette clé de la passerelle. En cas de doute, consultez vos conditions de garantie.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL écrit que tout usage abusif met fin à la garantie.";
  @override
  String get koppelGarantieAnker =>
      "Anker écrit qu’un mauvais usage peut affecter la garantie ou endommager l’appareil.";
  @override
  String get koppelGarantieVictron =>
      "Victron fournit Modbus TCP tel quel, gratuitement et sans garantie.";
  @override
  String get koppelGarantieFritz =>
      "AVM n’offre aucune garantie sur cette interface et peut la modifier sans préavis.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong écrit que vous utilisez cette interface à vos risques et que SunStrong n’en assume aucune responsabilité.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber écrit ne garantir ni la stabilité, ni l’aide, ni la compatibilité pour des intégrations comme celle-ci.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU écrit que vous utilisez cette interface à vos risques et qu’elle peut changer.";
  @override
  String get vKoppelDruk =>
      "L’appareil répond, mais ne donne aucune donnée pour l’instant. Il est peut-être en train de démarrer. Réessayez dans une minute.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Le serveur de $merk demande à l’app d’attendre. Réessayez dans un quart d’heure.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Le serveur de $merk renvoie une erreur en ce moment. Vous n’y pouvez rien. Réessayez plus tard.";
  @override
  String get vKoppelKaartOnbekend =>
      "L’appareil donne une réponse que l’app ne connaît pas. Touchez ici pour le tester à nouveau.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Ce n’est pas l’unité principale de votre système EcoFlow. Saisissez l’adresse IP de l’unité principale.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Votre FRITZ!Box répond, mais ne voit pas de FRITZ!Smart Energy 250 pour l’instant. Est-il allumé et enregistré auprès de votre FRITZ!Box\u00A0?";
  @override
  String get vKoppelGeenVerseMeting =>
      "L’appareil répond, mais n’a pas de mesure récente. Vérifiez dans l’app de l’appareil s’il mesure encore.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Jours comptés\u00A0: $n sur $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Vos panneaux produisent environ ${percent(pct)} de ce que prévoit l’app. C’est étonnamment élevé. Le nombre de panneaux et la puissance par panneau sont-ils corrects\u00A0?";
  @override
  String get vWaakhondGrens =>
      "Vous avez indiqué une limite d’injection. Les jours de soleil, cette limite peut brider vos panneaux. Une production plus faible est alors normale.";
  @override
  String get vCsvLeeg =>
      "Votre journal ne contient encore aucun cycle. Il n’y a donc rien à partager.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Mois par mois';
  @override
  String get perMaandTelefoon =>
      'Ce sont les cycles de ce téléphone.';
  @override
  String perMaandEerder(String sinds) =>
      'L’app ne connaît plus le mois des cycles plus anciens. Ils comptent dans «\u00A0$sinds\u00A0».';
  @override
  String eersteBeurt(String maand) =>
      'Premier cycle\u00A0: $maand';
  @override
  String get balkonOvernemen =>
      'J’ai ce kit';
  @override
  String get balkonOvernemenUitleg =>
      'L’app planifie alors vos appareils sur le soleil de ce kit.';
  @override
  String klokVerzetOp(String datum) =>
      'Le $datum, on change d’heure. Regardez de nouveau ici ce jour-là\u00A0: l’horaire peut être différent.';
  @override
  String meldTijdTip(String tijd) =>
      'Vous lancez le plus souvent vos appareils vers $tijd. La notification peut arriver juste avant.';
  @override
  String meldTijdZet(String tijd) =>
      'Régler la notification sur $tijd';
  @override
  String get nachtMeten =>
      'Le calculer avec votre compteur';
  @override
  String get nachtMetenUitleg =>
      'Relevez votre compteur au coucher et au lever, avec les chiffres après la virgule. Pendant ces heures, ne lancez ni lave-linge ni lave-vaisselle et ne chargez pas de voiture. Il y a deux index\u00A0? Additionnez-les.';
  @override
  String get nachtStandAvond =>
      'Index au coucher';
  @override
  String get nachtStandOchtend =>
      'Index au lever';
  @override
  String get nachtUren =>
      'Heures entre les deux';
  @override
  String nachtUitkomst(String watt) =>
      'Votre maison consomme alors environ $watt.';
  @override
  String get nachtKanNiet =>
      'Cela ne peut pas être juste. Vérifiez les index et les heures.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "C’est pourquoi l’appareil démarre vers $echt et non au meilleur moment, vers $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Si vous faites le réglage à $tijd, l’appareil démarre bien au meilleur moment.";
  @override
  String aiMorgenAan(String tijd) =>
      'À allumer demain à $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Aucun moment aujourd’hui pour\u00A0: $namen.' : 'Aucun moment demain pour\u00A0: $namen.'} Vous ne souhaitez rien planifier entre $van et $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name\u00A0: aujourd’hui sur votre batterie, à partir de $tijd" : "$name\u00A0: demain sur votre batterie, à partir de $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "$kw\u00A0kW en trop en ce moment, assez pour\u00A0: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Les prix horaires affichés ici sont une prévision (dernière mise à jour\u00A0: $tijd). Il n’y en a pas de plus récente pour le moment, les prix peuvent donc être différents.";
  @override
  String backupLogBestand(String bestand) =>
      "Il vous manque des entrées plus anciennes\u00A0? Choisissez alors «\u00A0$bestand\u00A0». Ce fichier date d’avant l’endommagement du journal.";
  @override
  String get logBeschadigd =>
      "Une partie de votre journal était endommagée et illisible. Des entrées plus anciennes peuvent donc manquer ici. À partir de maintenant, l’app continue de compter normalement.";
  @override
  String get opbrengstTitelDag =>
      "Saisir la production de vos panneaux";
  @override
  String get opbrengstVraagDag =>
      "Combien de kWh l’app de votre onduleur indique-t-elle pour ce jour\u00A0?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "L’app prévoyait $verwacht ce jour-là. C’est une grande différence. Le chiffre et le jour sont-ils justes\u00A0? Alors touchez encore une fois «\u00A0$knop\u00A0».";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "L’app prévoit maintenant ${percent(pct)} de moins. Cela vient de vos réponses à «\u00A0$vraag\u00A0»."
      : "L’app prévoit maintenant ${percent(pct)} de plus. Cela vient de vos réponses à «\u00A0$vraag\u00A0».";
  @override
  String get tipLijnLijst =>
      "Par une journée chaude et ensoleillée, étendez le linge dehors au lieu d’utiliser le sèche-linge.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Pendant les heures mesurées, l’app prévoyait $kwh de soleil.";
  @override
  String csvBereik(int dagen) =>
      "Le fichier contient vos cycles des $dagen derniers jours.";
  @override
  String bespaardBekend(String bedrag) =>
      "Économisé pour les cycles dont le prix est connu\u00A0: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Heures fixes sans courant';
  @override
  String get stroomuitvalHint =>
      'Le courant est-il coupé selon un horaire\u00A0? Indiquez les heures.';
  @override
  String get stroomuitvalUitleg =>
      'Le courant est-il coupé chez vous selon un horaire\u00A0? Indiquez ces heures ici. L’app ne planifie alors rien pendant ces heures, ni dans le quart d’heure avant et après. L’horaire change\u00A0? Modifiez-le ici, car l’app ne le récupère pas elle-même.';
  @override
  String get stroomuitvalDagen =>
      'Quels jours\u00A0?';
  @override
  String get stroomuitvalNacht =>
      'La coupure dépasse minuit\u00A0? Choisissez alors le jour où elle commence.';
  @override
  String get stroomuitvalGeenDag =>
      'Choisissez au moins un jour.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen\u00A0: le courant est coupé avant le départ. Le réglage du départ différé peut alors s’effacer. Réglez-le plutôt après $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Le courant est coupé pendant les heures ensoleillées, selon votre horaire ($uren). L’app ne planifie donc rien à ce moment-là.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Aucun moment aujourd’hui pour\u00A0: $namen. L’app ne planifie rien pendant vos heures sans courant ($uren).'
          : 'Aucun moment demain pour\u00A0: $namen. L’app ne planifie rien pendant vos heures sans courant ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Pas de courant selon votre horaire\u00A0: $uren.';
}

/// French ordinal: 1er, 2e, 3e…
String _ordinal(int n) => n == 1 ? '1er' : '${n}e';
