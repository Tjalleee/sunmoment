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

/// Greek plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.el, n, one: one, other: other);

/// Ελληνικά. Informal "εσύ", as most Greek consumer apps. The Greek question
/// mark is ";" and quotes are «». Appliance timers use the words of Greek
/// washing machine displays: "Τέλος σε … ώρες", "Έναρξη σε … ώρες", "Ώρα
/// λήξης".
class StringsEl extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Ήλιος υπάρχει μόνο τις ώρες που η εφαρμογή δεν προγραμματίζει τίποτα ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Μάλλον δεν θα έχει σαφώς περισσότερο ήλιο ${isToday ? 'τις επόμενες μέρες' : 'από μεθαύριο και μετά'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Θερμοσίφωνας: άφησέ τον να ζεσταίνει στις φθηνές σου ώρες ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Θερμοσίφωνας: άφησέ τον να ζεσταίνει στις φθηνότερες ώρες ($window).";
  @override
  String get boilerZonderPanelen =>
      "Θερμοσίφωνας: άφησέ τον να ζεσταίνει στις φθηνότερες ώρες.";
  @override
  String get boilerVoetZonderPanelen =>
      "Μη ρυθμίζεις τον θερμοσίφωνα κάτω από 60 °C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Η έναρξη μετακινήθηκε: η ειδοποίηση για τις $tijd ακυρώθηκε.";
  @override
  String get pHerinneringMislukt =>
      "Δεν ήταν δυνατό να οριστεί η υπενθύμιση. Δοκίμασε ξανά.";
  @override
  String get pHeroAllesGeregeld =>
      "Όλα τακτοποιήθηκαν για σήμερα.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Θύμισέ μου αύριο στις $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Θα λάβεις ειδοποίηση αύριο στις $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: ακόμη νωρίς για τον χρονοδιακόπτη — ρύθμισέ τον αύριο από τις $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Αυτή η ώρα λήξης έχει ήδη περάσει σήμερα. Διάλεξε μια πιο αργή ώρα.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Με το $scheme το ρεύμα που στέλνεις στο δίκτυο αξίζει περίπου όσο αυτό που χρησιμοποιείς εσύ. Η ώρα μετράει τότε κυρίως για τον ήλιο, όχι για τα χρήματα. Οι ώρες του ήλιου μένουν.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Με το $scheme παίρνεις για το ρεύμα που στέλνεις στο δίκτυο σταθερή τιμή, υψηλότερη από την τιμή του ρεύματος του δικτύου. Η ιδιοκατανάλωση δεν σου εξοικονομεί τότε χρήματα, μέχρι να λήξει το πρόγραμμα.";
  @override
  String get terugleverenLevertNiets =>
      "Εδώ δεν παίρνεις τίποτα για το ρεύμα που στέλνεις στο δίκτυο. Κάθε kWh που χρησιμοποιείς εσύ εξοικονομεί ολόκληρη την τιμή.";
  @override
  String get terugleverenMinder =>
      "Εδώ παίρνεις για το ρεύμα που στέλνεις στο δίκτυο λιγότερα από όσο κοστίζει το ρεύμα του δικτύου. Η ιδιοκατανάλωση λοιπόν συμφέρει.";
  @override
  String get terugkoopEigen =>
      "Εδώ η αποζημίωση για το ρεύμα που δίνεις στο δίκτυο ορίζεται στο δικό σου συμβόλαιο με τον προμηθευτή. Συμπλήρωσέ την στις τιμές σου ($instellingen → $stroomEnPrijs) και η εφαρμογή δείχνει πόσο αξίζει να χρησιμοποιείς το δικό σου ρεύμα.";
  @override
  String get regelPiekNetbedrijf =>
      "Ένα μέρος του τέλους δικτύου σου εξαρτάται από το πόσο ρεύμα χρησιμοποιείς ταυτόχρονα. Ο διαχειριστής του δικτύου σου αποφασίζει πώς μετριέται. Πολλές μεγάλες συσκευές μαζί συνήθως το ανεβάζουν.";
  @override
  String get regelPiekBlokken =>
      "Ένα μέρος του τέλους δικτύου σου εξαρτάται από τη συμφωνημένη ισχύ ανά χρονική ζώνη. Είναι ο μέσος όρος των πέντε υψηλότερων τετάρτων της ώρας σου ανά ζώνη, από τον Οκτώβριο ως τον Σεπτέμβριο. Αν την ξεπεράσεις, πληρώνεις επιπλέον για την υπέρβαση. Πολλές μεγάλες συσκευές μαζί το ανεβάζουν. Μπορείς να ζητήσεις από τον διαχειριστή δικτύου να αλλάξει τη συμφωνημένη ισχύ.";
  @override
  String get piekNotitieAlgemeen =>
      "Το ένα μετά το άλλο, όχι μαζί: έτσι η μεγαλύτερη κατανάλωσή σου μένει χαμηλή, και μαζί ένα μέρος του τέλους δικτύου.";
  const StringsEl();

  static const _months = [
    'Ιανουάριος', 'Φεβρουάριος', 'Μάρτιος', 'Απρίλιος', 'Μάιος', 'Ιούνιος',
    'Ιούλιος', 'Αύγουστος', 'Σεπτέμβριος', 'Οκτώβριος', 'Νοέμβριος',
    'Δεκέμβριος',
  ];

  /// Months after a day number: "9 Νοεμβρίου".
  static const _monthsGen = [
    'Ιανουαρίου', 'Φεβρουαρίου', 'Μαρτίου', 'Απριλίου', 'Μαΐου', 'Ιουνίου',
    'Ιουλίου', 'Αυγούστου', 'Σεπτεμβρίου', 'Οκτωβρίου', 'Νοεμβρίου',
    'Δεκεμβρίου',
  ];

  static const _monthsShort = [
    'Ιαν', 'Φεβ', 'Μαρ', 'Απρ', 'Μαΐ', 'Ιουν', 'Ιουλ', 'Αυγ', 'Σεπ', 'Οκτ',
    'Νοε', 'Δεκ',
  ];

  /// The weekday with its article: "την Πέμπτη", "το Σάββατο".
  String _weekdagMetLidwoord(int weekday) =>
      '${const ['τη', 'την', 'την', 'την', 'την', 'το', 'την'][weekday - 1]} ${weekdagLang(weekday)}';

  /// "από την 1η", "από τις 17": the first of the month is an ordinal.
  String _vanafDag(int day) => switch (day) {
        1 => 'την 1η',
        _ => 'τις $day',
      };

  /// P063-1: an article before a written date ("15 Νοε 2026"): "τις 15 …",
  /// but "την 1η …" on the first of the month.
  String _lidwoordDatum(String datum) =>
      datum.startsWith('1 ') ? 'την 1η${datum.substring(1)}' : 'τις $datum';

  String _dagen(int n) => _plural(n, one: '$n ημέρα', other: '$n ημέρες');

  @override
  String get zonnig => 'Ηλιόλουστη μέρα';
  @override
  String get wisselend => 'Ήλιος με σύννεφα';
  @override
  String get weinigZon => 'Λίγος ήλιος';

  @override
  String get vandaag => 'Σήμερα';
  @override
  String get morgen => 'Αύριο';
  @override
  String get besteMoment => 'Ήλιος στα πάνελ σου';

  @override
  String get deelKnop => 'Μοιράσου το με το νοικοκυριό';
  @override
  String get deelOnderwerp => 'Ηλιακό πλάνο από το SunMoment';
  @override
  String get deelVoet => 'Εκτίμηση με βάση την πρόγνωση του καιρού, μέσω SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Σήμερα' : 'Αύριο'} ${sunny ? 'λιακάδα' : 'ήλιος με σύννεφα'}, '
      'καλύτερη ώρα $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: άναψέ το τώρα, τέλος γύρω στις $klaar.'
      : '$naam: έναρξη $start, τέλος γύρω στις $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Σήμερα' : 'Αύριο'} δεν υπάρχει καλή ώρα για μεγάλες συσκευές.';
  @override
  String get geenVerwachting =>
      'Δεν υπάρχει ακόμη πρόγνωση για αυτή τη μέρα. Δες ξανά αργότερα.';
  @override
  String get bewaarDeWas => 'Αν δεν μπορεί να περιμένει: κυρίως ρεύμα από το δίκτυο. Προτίμησε το πρόγραμμα eco: καταναλώνει λιγότερο ρεύμα.';

  @override
  String weekdagKort(int weekday) =>
      const ['Δευ', 'Τρί', 'Τετ', 'Πέμ', 'Παρ', 'Σάβ', 'Κυρ'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'Δευτέρα',
        'Τρίτη',
        'Τετάρτη',
        'Πέμπτη',
        'Παρασκευή',
        'Σάββατο',
        'Κυριακή',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Επόμενες μέρες';
  @override
  String get besteLabel => 'καλύτερη';
  @override
  String get weekOnzeker => 'Όσο πιο μακριά, τόσο πιο αβέβαιο.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Άφησε την μπουγάδα για ${isTomorrow ? 'αύριο' : _weekdagMetLidwoord(weekday)}: '
      'τότε έχει περισσότερο ήλιο, γύρω στις $venster '
      '(${onzeker ? 'ακόμη αβέβαιο' : 'εκτίμηση'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Μάλλον δεν θα έχει σαφώς περισσότερο ήλιο '
      '${isToday ? 'τις επόμενες μέρες' : 'από μεθαύριο και μετά'}. Αν η μπουγάδα '
      'δεν μπορεί να περιμένει, ${isToday ? 'σήμερα' : 'αύριο'} γύρω στις $venster '
      'είναι η καλύτερη ευκαιρία (εν μέρει με δικό σου ήλιο).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Άφησε την μπουγάδα για ${_weekdagMetLidwoord(weekday)}${onzeker ? ' (ακόμη αβέβαιο)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Καλύτερη ευκαιρία: $venster';
  @override
  String get kanaalWeek => 'Καλύτερη μέρα για πλύσιμο (χειμώνας)';
  @override
  String get kanaalWeekUitleg =>
      'Κυριακή βράδυ: η καλύτερη μέρα της εβδομάδας για πλύσιμο, τους σκοτεινούς μήνες του χρόνου';
  @override
  String weekTitel(int weekday) =>
      'Καλύτερη μέρα για πλύσιμο: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Πιο πολύς ήλιος: $venster. Ακόμη αβέβαιο· δες την εφαρμογή εκείνο το πρωί.';
  @override
  String get weerdata =>
      'Δεδομένα καιρού: Deutscher Wetterdienst (DWD), παγκόσμιο μοντέλο ICON, άδεια CC BY 4.0, που το SunMoment μετατρέπει σε δικά του αρχεία καιρού (Bunny.net). Στο Android μερικές φορές ως εφεδρεία μέσω Bright Sky. Για ορισμένους τόπους επίσης DMI (HARMONIE DINI) και ECMWF (IFS open data), άδεια CC BY 4.0, και στις Ηνωμένες Πολιτείες NOAA (HRRR). Μετατροπή σε ηλιακό ρεύμα από το SunMoment. Τυπικό ηλιακό έτος ανά τόπο: PVGIS, © Ευρωπαϊκή Ένωση.';
  @override
  String get opnieuw => 'Δοκίμασε ξανά';
  @override
  String get brandveilig =>
      'Για λόγους ασφαλείας, καλύτερα να μη λειτουργούν συσκευές όσο κοιμάσαι ή λείπεις από το σπίτι. Χρησιμοποίησε τον χρονοδιακόπτη μόνο αν είναι ασφαλές για τη συσκευή σου. Φρόντισε να έχεις ανιχνευτή καπνού που λειτουργεί.';
  @override
  String get teZonnig => 'Πολύ αισιόδοξη';
  @override
  String get klopte => 'Περίπου σωστή';
  @override
  String get teSomber => 'Πολύ απαισιόδοξη';
  @override
  String get bedanktKalibratie => 'Ευχαριστούμε. Η πρόγνωση θα προσαρμοστεί.';
  @override
  String get batterijNotitie =>
      'Με μπαταρία σπιτιού η ώρα μετράει λιγότερο: η μπαταρία ήδη αποθηκεύει το πλεόνασμα.';
  @override
  String get stekkerbatterijNotitie =>
      'Με μπαταρία πρίζας η σωστή ώρα εξακολουθεί να μετράει: όταν ζεσταίνουν νερό, το πλυντήριο ρούχων και το πλυντήριο πιάτων τραβούν πολύ περισσότερο απ’ όσο δίνει η μπαταρία.';
  @override
  String get capaciteitNotitie =>
      'Η μία μετά την άλλη, όχι όλες μαζί: έτσι μένει χαμηλή η αιχμή σου στη χρέωση ισχύος (Φλάνδρα).';
  @override
  String get piekNotitie =>
      'Το ένα μετά το άλλο, όχι μαζί: έτσι η υψηλότερη αιχμή του μήνα μένει χαμηλή.';
  @override
  String verouderdeData(String tijd) =>
      'Χωρίς σύνδεση — τελευταία πρόγνωση: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Δεν υπάρχει ακόμη νέα πρόγνωση — τελευταία πρόγνωση: $tijd.';
  @override
  String get taalEnWeergave => 'Γλώσσα και εμφάνιση';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Κάθε κατεύθυνση μπορεί να έχει το πολύ $max πάνελ. Αφαίρεσε πρώτα πάνελ από τα τμήματα της στέγης.';
  @override
  String get taalMeertalig => 'Γλώσσα / Language';
  @override
  String get waarPanelen => 'Πού είναι τα πάνελ σου;';
  @override
  String get panelenOpDak => 'Στη στέγη';
  @override
  String get panelenDakStekker => 'Στέγη + πάνελ πρίζας';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof στη στέγη + $plug πρίζας, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Στέγη';
  @override
  String get stekkerDeel => 'Πάνελ πρίζας';
  @override
  String deel(int n) => 'Τμήμα $n';
  @override
  String get geenAutoBoiler => 'Χωρίς αυτοκίνητο ή θερμοσίφωνα';
  @override
  String get omvormerVraag => 'Ισχύς του μετατροπέα σου';
  @override
  String get omvormerUitleg => 'Πόσα watt επιτρέπεται να δίνει το σετ σου; '
      'Θα το βρεις πάνω στον μετατροπέα ή στις οδηγίες.';
  @override
  String get grpApp => 'Εφαρμογή';
  @override
  String panelenAantal(int n) => '$n πάνελ';
  @override
  String get timerBereikHint => 'Δες πόσο ψηλά φτάνει ο αριθμός, π.χ. 24 ώρ.';
  @override
  String get checkGeplandUit =>
      'Δεν έχει προγραμματιστεί πρωινή ειδοποίηση: είναι κλειστή. Άνοιξέ τη στις '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Δεν έχει προγραμματιστεί πρωινή ειδοποίηση: το τηλέφωνό σου είναι σε άλλη '
      'ζώνη ώρας από τα πάνελ σου.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Τελευταία αυτόματη ενημέρωση: $tijd. Είναι πολύ παλιά: '
      'το Android περιορίζει την εφαρμογή.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: χρονοδιακόπτης ρυθμίστηκε';
  @override
  String get alleenStekker => 'Μόνο πάνελ πρίζας';
  @override
  String get stekkerStand => 'Πώς είναι τοποθετημένα;';
  @override
  String get dakRechtop => 'Όρθια (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Αργότερα: $naam στις $tijd';
  @override
  String get heroAllesAan => 'Όλα ξεκίνησαν. Τα υπόλοιπα γίνονται μόνα τους.';
  @override
  String get statusStraks => 'Αργότερα';
  @override
  String get statusVoorbij => 'Πέρασε';
  @override
  String boilerKlok(String from, String to) =>
      'Θερμοσίφωνας: ρύθμισε τον χρονοδιακόπτη στις $from⁠–⁠$to. Αυτή η ώρα ισχύει για τις επόμενες εβδομάδες.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Θερμοσίφωνας: ρύθμισε τώρα τον χρονοδιακόπτη στις $from⁠–⁠$to.'
      '${clockChanged ? ' Η ώρα άλλαξε κατά μία ώρα.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Έγινε';
  @override
  String get boilerKlokSeizoen =>
      'Θερμοσίφωνας: πολύ λίγος ήλιος αυτές τις εβδομάδες. Άφησέ τον να ζεσταίνει τη νύχτα.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Αρκετός ήλιος σήμερα.' : 'Αρκετός ήλιος αύριο.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Λίγος ήλιος για τον θερμοσίφωνα ${today ? 'σήμερα' : 'αύριο'}: τα υπόλοιπα από το δίκτυο.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Μένει ελάχιστος ήλιος για τον θερμοσίφωνα ${today ? 'σήμερα' : 'αύριο'}: παίρνει ρεύμα από το δίκτυο.';
  @override
  String stapVan(int n, int total) => 'Βήμα $n από $total';
  @override
  String besparingKop(String amount) => 'Περίπου $amount τον χρόνο';
  @override
  String get besparingModelKort =>
      'Από το 2027, αν το πλυντήριο ρούχων, το πλυντήριο πιάτων και το '
      'στεγνωτήριο δουλεύουν με δικό σου ηλιακό ρεύμα (μέσο νοικοκυριό).';
  @override
  String get besparingModelExtra =>
      'Με ηλεκτρικό θερμοσίφωνα ή ηλεκτρικό αυτοκίνητο μπορεί να είναι '
      '40⁠–⁠370 € τον χρόνο.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Το πλυντήριο ρούχων, το πλυντήριο πιάτων και το στεγνωτήριο μπορούν μαζί '
      'να μεταφέρουν περίπου $kwh kWh τον χρόνο στις ηλιόλουστες ώρες. '
      'Μια kWh που χρησιμοποιείς εσύ αξίζει περίπου $gap περισσότερο από μια '
      'που στέλνεις στο δίκτυο.';
  @override
  String get besparingAlgemeenExtra =>
      'Με ηλεκτρικό θερμοσίφωνα ή ηλεκτρικό αυτοκίνητο μπορεί να είναι πολύ περισσότερα.';
  @override
  String get wattPerPaneelKort => 'Watt ανά πάνελ (στην προσφορά σου, π.χ. 430)';
  @override
  String get codeGekopieerd => 'Ο κωδικός αντιγράφηκε.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Το widget ανήκει στην πλήρη έκδοση.";
  @override
  String get beurtenVolledig =>
      "Η καταμέτρηση ανήκει στην πλήρη έκδοση.";
  @override
  String get autoBoilerVolledig =>
      "Αυτοκίνητο και θερμοσίφωνας ανήκουν στην πλήρη έκδοση.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Τέλος της δοκιμής: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Μετά σταματούν οι ειδοποιήσεις.";
  @override
  String get meldingenVolledig => 'Οι ειδοποιήσεις είναι μέρος της πλήρους έκδοσης.';
  @override
  String panelenNaar(bool north) => north
      ? 'Τα πάνελ κοιτούν τώρα βόρεια, όπως συνηθίζεται σε αυτόν τον τόπο.'
      : 'Τα πάνελ κοιτούν τώρα νότια, όπως συνηθίζεται σε αυτόν τον τόπο.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Η βραδινή ειδοποίηση είναι τώρα ανοιχτή ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'χθες στις $tijd';

  @override
  String get wasmachine => 'Πλυντήριο ρούχων';
  @override
  String get vaatwasser => 'Πλυντήριο πιάτων';
  @override
  String get wasdroger => 'Στεγνωτήριο';

  @override
  String eindtijd(String tijd) => 'Ρύθμισε την ώρα λήξης στις $tijd';
  @override
  String startOm(String tijd) => 'Έναρξη στις $tijd';
  @override
  String get momentVoorbij =>
      'Πολύ αργά για έναν ολόκληρο κύκλο με ήλιο.';
  @override
  String get zetNuAan => "Βάλ’ το μπρος τώρα";
  @override
  String get geenApparaten =>
      'Διάλεξε στις $instellingen → $grpApparaten ποιες συσκευές θα προγραμματίζονται.';
  @override
  String get drogerNaThuiskomst =>
      'Το στεγνωτήριο το προγραμματίζουμε μόνο όταν κάποιος είναι σπίτι, και σύμφωνα με τις ρυθμίσεις σου δεν είναι κανείς σπίτι τις πιο ηλιόλουστες ώρες.';
  @override
  String get alleenAlsThuis =>
      'Αυτές τις συσκευές τις προγραμματίζουμε μόνο όταν κάποιος είναι σπίτι, και σύμφωνα με τις ρυθμίσεις σου δεν είναι κανείς σπίτι τις πιο ηλιόλουστες ώρες.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Είναι ακόμη νωρίς για τον χρονοδιακόπτη σου. Ρύθμισέ τον αύριο, από τις $tijd.'
      : 'Είναι ακόμη νωρίς για τον χρονοδιακόπτη σου. Ρύθμισέ τον από τις $tijd.';
  @override
  String get timerMorgenochtend =>
      'Είναι ακόμη νωρίς για τον χρονοδιακόπτη σου. Ρύθμισέ τον αύριο το πρωί.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0ώρα', other: '$h\u00A0ώρες');
    if (h == 0) return 'μισή ώρα';
    return '$h,5\u00A0ώρες';
  }

  @override
  String urenKort(int h) => '$h ώρ.';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Η καλύτερη στιγμή για τις συσκευές σου';
  @override
  String get welkomUitleg =>
      "Το πρωί η εφαρμογή σού λέει σε πόσες ώρες να ρυθμίσεις τον χρονοδιακόπτη. Αν έχεις ηλιακά πάνελ, τις ηλιόλουστες μέρες η συσκευή δουλεύει τότε με τον δικό σου ήλιο: ρεύμα από τα δικά σου πάνελ. Αν έχεις φθηνές ώρες, η εφαρμογή σού τις δείχνει.";
  @override
  String get welkomAutoBoiler => "Το ίδιο ισχύει και για το ηλεκτρικό σου αυτοκίνητο και τον θερμοσίφωνα.";
  @override
  String get besparingModel =>
      'Από το 2027, ένα μέσο νοικοκυριό με ηλιακά πάνελ εξοικονομεί κατά '
      'εκτίμηση 10⁠–⁠70 € τον χρόνο, αν το πλυντήριο ρούχων, το '
      'πλυντήριο πιάτων και το στεγνωτήριο δουλεύουν με δικό του ηλιακό ρεύμα. '
      'Με ηλεκτρικό θερμοσίφωνα ή ηλεκτρικό αυτοκίνητο μπορεί να είναι '
      '40⁠–⁠370 € τον χρόνο.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Το πλυντήριο ρούχων, το πλυντήριο πιάτων και το στεγνωτήριο μπορούν μαζί '
      'να μεταφέρουν περίπου 50⁠–⁠220 kWh τον χρόνο στις '
      'ηλιόλουστες ώρες. Μια kWh που χρησιμοποιείς εσύ αξίζει περίπου $gap '
      'περισσότερο από μια που στέλνεις στο δίκτυο. Αυτό κάνει περίπου '
      '$perYear τον χρόνο. Με ηλεκτρικό θερμοσίφωνα ή ηλεκτρικό αυτοκίνητο '
      'μπορεί να είναι πολύ περισσότερα.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '$amount £',
    Currency.dkk => 'DKK $amount',
  };
  @override
  String get besparingZonderBedrag =>
      'Το πλυντήριο ρούχων, το πλυντήριο πιάτων και το στεγνωτήριο μπορούν μαζί '
      'να μεταφέρουν περίπου 50⁠–⁠220 kWh τον χρόνο στις '
      'ηλιόλουστες ώρες. Το πόσο εξοικονομείς εξαρτάται από τη διαφορά ανάμεσα '
      'στην τιμή του ρεύματος και σε όσα παίρνεις για το ρεύμα που στέλνεις στο '
      'δίκτυο.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Με το $scheme, το ρεύμα που στέλνεις στο δίκτυο συμψηφίζεται με όσο '
      'παίρνεις από αυτό. Η λειτουργία με ήλιο εξοικονομεί τότε λίγα στον '
      'λογαριασμό σου, μέχρι να λήξει το πρόγραμμα.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Είσαι ακόμη στο παλιό πρόγραμμα ($scheme);';
  @override
  String get oudeRegelingUitleg => "Δεν δέχεται πια νέα συστήματα. Ενεργοποίησέ το αν το σύστημά σου είναι ακόμα σε αυτό: τότε η εφαρμογή το υπολογίζει.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Ενεργό: η εφαρμογή δεν δίνει πια συμβουλές για χρήματα, γιατί με αυτό το καθεστώς η ώρα αλλάζει λίγο τον λογαριασμό. Οι ώρες ήλιου μένουν.';
  @override
  String get land => 'Χώρα';
  @override
  String get plaats => 'Τόπος';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Ολλανδία',
    Country.be => 'Βέλγιο',
    Country.de => 'Γερμανία',
    Country.at => 'Αυστρία',
    Country.ch => 'Ελβετία',
    Country.li => 'Λιχτενστάιν',
    Country.lu => 'Λουξεμβούργο',
    Country.gb => 'Ηνωμένο Βασίλειο',
    Country.fr => 'Γαλλία',
    Country.dk => 'Δανία',
    Country.world => 'Άλλη χώρα',
  };

  @override
  String get stap1Titel => 'Πού είναι τα πάνελ σου;';
  @override
  String get stap1Uitleg => "Για τον καιρό και τις τιμές ρεύματος της περιοχής σου. Χωρίς διεύθυνση, χωρίς GPS: αρκεί ένας τόπος κοντά σου.";
  @override
  String get weerdataKort =>
      'Καιρός: DWD (CC BY 4.0), μετατροπή σε ηλιακό ρεύμα από το SunMoment.';
  @override
  String get opbrengstLink =>
      'Είναι σωστή η εκτίμηση; Γράψε τη χθεσινή παραγωγή';
  @override
  String get ritmeVraag => 'Πόσο συχνά θέλεις ειδοποίηση;';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Περίπου 2× την εβδομάδα',
        NudgeRhythm.some => 'Περίπου 3× την εβδομάδα',
        NudgeRhythm.every => 'Κάθε ηλιόλουστη μέρα',
      };
  @override
  String get ritmeUitleg =>
      'Η εφαρμογή διαλέγει τις πιο ηλιόλουστες από τις επόμενες μέρες. Μία ειδοποίηση καλύπτει όλες τις συσκευές σου.';
  @override
  String get meldingSub => 'Τις πιο ηλιόλουστες μέρες.';
  @override
  String startRond(String tijd) => 'Ξεκινά γύρω στις $tijd';
  @override
  String get thuiskomVraag => 'Πότε γυρίζει συνήθως κάποιος σπίτι;';
  @override
  String get thuiskomWisselt => 'Αλλάζει';
  @override
  String get thuiskomAnderUur => 'Άλλη ώρα…';
  @override
  String get thuiskomUitleg =>
      'Έτσι η μπουγάδα είναι έτοιμη όταν γυρίζεις, ακόμη με ήλιο. Το στεγνωτήριο δουλεύει μόνο όταν είναι κάποιος σπίτι.';
  @override
  String proefNog(int days) => _plural(days, one: 'Δωρεάν δοκιμή: απομένει $days ημέρα', other: 'Δωρεάν δοκιμή: απομένουν $days ημέρες');
  @override
  String proefEindigtOm(String tijd) =>
      "Δωρεάν δοκιμή: λήγει σήμερα στις $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Δωρεάν δοκιμή: λήγει αύριο στις $tijd";
  @override
  String get proefVoorbijTitel => 'Η δωρεάν δοκιμή σου τελείωσε';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Αγορά' : 'Αγορά για $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Το αγόρασες ήδη; Επανάφερε την αγορά σου.";
  @override
  String get gekocht => 'Η αγορά ολοκληρώθηκε. Ευχαριστούμε για τη στήριξή σου.';
  @override
  String get koopMislukt => 'Η αγορά δεν ολοκληρώθηκε. Δοκίμασε ξανά αργότερα.';
  @override
  String get koopWacht =>
      'Η πληρωμή σου βρίσκεται ακόμη σε επεξεργασία. Μπορεί να πάρει λίγο χρόνο.';
  @override
  String get winkelWeg =>
      'Το Play Store δεν είναι διαθέσιμο αυτή τη στιγμή. Άνοιξε το Play Store, δες αν έχεις συνδεθεί και δοκίμασε ξανά.';
  @override
  String get geenAankoop =>
      "Δεν βρέθηκε αγορά σε αυτόν τον λογαριασμό Google. Αγόρασες με άλλον λογαριασμό; Επίλεξε εκείνον τον λογαριασμό στο Play Store και πάτησε ξανά.";
  @override
  String get huisTitel => 'Νοικοκυριό';
  @override
  String get huisUitleg =>
      'Σύνδεσε τα τηλέφωνα του σπιτιού σου. Τότε η κάρτα της εβδομάδας μετράει τους κύκλους όλων με δικό σας ήλιο, και βλέπεις τι έχει ήδη ξεκινήσει κάποιος άλλος. Όλα είναι κρυπτογραφημένα· εμείς δεν μπορούμε να τα διαβάσουμε.';
  @override
  String get huisStart => 'Δείξε τον κωδικό μου';
  @override
  String get huisCodeUitleg =>
      'Στείλε αυτόν τον κωδικό στο άλλο τηλέφωνο και γράψ’ τον εκεί στις Ρυθμίσεις, μετά Εφαρμογή, μετά Νοικοκυριό, μετά Έχω κωδικό. Μην τον δώσεις σε κανέναν άλλο: όποιος έχει τον κωδικό βλέπει την περιοχή και τις ρυθμίσεις σου και μπορεί να αλλάξει ό,τι μοιράζεστε.';
  @override
  String get huisCodeDelen => 'Κοινοποίηση κωδικού';
  @override
  String get huisHebCode => 'Έχω κωδικό';
  @override
  String get huisCodeVeld => 'Κωδικός από το νοικοκυριό σου';
  @override
  String get huisCodeFout =>
      'Αυτός ο κωδικός δεν είναι σωστός. Πάτησε «$huisScan» και στρέψε την κάμερα στον κωδικό QR στο άλλο τηλέφωνο, ή αντίγραψε ολόκληρο τον κωδικό και πάτησε «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'Αυτός είναι ο κωδικός αυτού του τηλεφώνου. Γράψε τον κωδικό από το άλλο τηλέφωνο.';
  @override
  String get huisKoppelenMislukt =>
      'Η σύνδεση δεν πέτυχε. Έλεγξε τη σύνδεση στο διαδίκτυο και δοκίμασε ξανά.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Δεν υπάρχει κωδικός νοικοκυριού στο πρόχειρο. Αντίγραψε ολόκληρο τον κωδικό και επικόλλησε ξανά.';
  @override
  String get huisBezigBijwerken =>
      'Ενημέρωση…';
  @override
  String get huisPlakken => 'Επικόλληση';
  @override
  String get huisKoppelen => 'Σύνδεση';
  @override
  String get huisWelGekoppeld => 'Συνδέθηκε.';
  @override
  String get huisOntkoppelen => 'Αποσύνδεση';
  @override
  String get huisOntkoppelenVraag =>
      'Αποσύνδεση; Τα άλλα τηλέφωνα δεν θα βλέπουν πια τους κύκλους σου. Όσα έχουν ήδη έρθει μένουν.';
  @override
  String get huisNietGekoppeld => 'Δεν έχει συνδεθεί';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: κωδικός σύνδεσης';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Δεν συνδέθηκε ακόμη. Στείλε τον κωδικό στο άλλο τηλέφωνο.'
      : 'Συνδεδεμένο με $others ${_plural(others, one: 'άλλο τηλέφωνο', other: 'άλλα τηλέφωνα')}';
  @override
  String huisLaatst(String when) => 'Τελευταία ενημέρωση: $when';
  @override
  String huisBericht(String code) =>
      'Σύνδεσε το SunMoment σου με το δικό μου: Ρυθμίσεις, μετά Εφαρμογή, μετά Νοικοκυριό, μετά Έχω κωδικό. Μην δώσεις αυτόν τον κωδικό σε κανέναν άλλο.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Μαζί: $runs× με δικό σας ήλιο αυτή την εβδομάδα';
  @override
  String get widgetProefVoorbij => 'Η δοκιμή τελείωσε · άνοιξε το SunMoment';
  @override
  String get volledigTitel => 'SunMoment πλήρης έκδοση';
  @override
  String get eenmalig => 'Πληρώνεις μία φορά, χωρίς συνδρομή.';
  @override
  String get geenPlaatsGevonden =>
      'Δεν βρέθηκε τόπος. Δοκίμασε μια μεγαλύτερη πόλη κοντά σου.';
  @override
  String get schattingBewolking =>
      'Η πηγή καιρού μας δεν έχει μετρήσεις ηλιοφάνειας εδώ. Υπολογίζουμε τον ήλιο από τη συννεφιά, οπότε είναι λιγότερο ακριβές.';
  @override
  String get aantalPanelen => 'Αριθμός πάνελ';
  @override
  List<String> get compass => const [
    'Β',
    'ΒΑ',
    'Α',
    'ΝΑ',
    'Ν',
    'ΝΔ',
    'Δ',
    'ΒΔ',
  ];
  @override
  List<String> get compassLong => const [
    'Βόρεια',
    'Βορειοανατολικά',
    'Ανατολικά',
    'Νοτιοανατολικά',
    'Νότια',
    'Νοτιοδυτικά',
    'Δυτικά',
    'Βορειοδυτικά',
  ];
  @override
  String get richting => 'Προς τα πού κοιτούν τα πάνελ;';
  @override
  String get tweedeKant => 'Προς τα πού κοιτάει η δεύτερη πλευρά;';
  @override
  String get meerDakvlakken => 'Πάνελ σε περισσότερες κατευθύνσεις';
  @override
  String get meerDakvlakkenUitleg =>
      'Για παράδειγμα ανατολικά και δυτικά, ή μια επίπεδη και μια κεκλιμένη στέγη.';
  @override
  String dakvlak(int n) => 'Τμήμα στέγης $n';
  @override
  String get dakvlakToevoegen => 'Προσθήκη τμήματος';
  @override
  String get dakvlakWeghalen => 'Αφαίρεση τμήματος';
  @override
  String get weergave => 'Εμφάνιση';
  @override
  String get themaSysteem => 'Όπως το τηλέφωνό σου';
  @override
  String get themaLicht => 'Φωτεινό';
  @override
  String get themaDonker => 'Σκούρο';
  @override
  String get verdelingVraag => 'Πόσα πάνελ έχει κάθε πλευρά;';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 πάνελ · $kant2: $n2 πάνελ';
  @override
  String get soortDak => 'Είδος στέγης';
  @override
  String get dakSchuin => 'Με κλίση (${approx('35°')})';
  @override
  String get dakPlat => 'Επίπεδη (${approx('12°')})';
  @override
  String get dakSteil => 'Με μεγάλη κλίση (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Αν το συμπληρώσεις, η εφαρμογή υπολογίζει πιο ακριβώς για τα πάνελ σου. Πόσες kWh έβγαλαν πέρυσι; Το βρίσκεις στην εφαρμογή του μετατροπέα σου.';
  @override
  String get jaarOpbrengstKort => 'Περσινή παραγωγή (προαιρετικό)';
  @override
  String get jaarOpbrengstFout => 'Γράψε ακέραιο αριθμό, για παράδειγμα 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Ασυνήθιστος αριθμός για αυτά τα πάνελ. Έλεγξε τα μηδενικά.';
  @override
  String get batterijVraag => 'Έχεις μπαταρία για το ηλιακό σου ρεύμα;';
  @override
  String get batterijNee => 'Όχι';
  @override
  String get batterijThuis => 'Μπαταρία σπιτιού';
  @override
  String get batterijStekker => 'Μπαταρία πρίζας';
  @override
  String get batterijStekkerUitleg => 'Έχεις και τα δύο; Διάλεξε και τα δύο.';
  @override
  String get stap3Titel => 'Ποιες συσκευές να δουλεύουν με ηλιακό ρεύμα;';
  @override
  String get timerVraag => 'Τι χρονοδιακόπτη έχει το πλυντήριο ρούχων σου;';
  @override
  String get timerVraagVaatwasser => 'Τι χρονοδιακόπτη έχει το πλυντήριο πιάτων σου;';
  @override
  String get zelfdeTimerVaatwasser =>
      'Το πλυντήριο πιάτων έχει τον ίδιο χρονοδιακόπτη με το πλυντήριο ρούχων';
  @override
  String get timerVraagDroger => 'Τι χρονοδιακόπτη έχει το στεγνωτήριό σου;';
  @override
  String get zelfdeTimerDroger =>
      'Το στεγνωτήριο έχει τον ίδιο χρονοδιακόπτη με το πλυντήριο ρούχων';
  @override
  String get eigenApparaatToevoegen => 'Πρόσθεσε δική σου συσκευή';
  @override
  String get eigenApparaatAanpassen => 'Δική σου συσκευή';
  @override
  String get eigenVoorbeelden => 'Γρήγορη επιλογή:';
  @override
  String get eigenNaam => 'Όνομα';
  @override
  String get eigenNaamHint => 'Π.χ. αρτοπαρασκευαστής';
  @override
  String get eigenVermogen => 'Πόσα watt; Δες την ετικέτα της συσκευής.';
  @override
  String get eigenDuur => 'Πόση ώρα δουλεύει;';
  @override
  String get eigenPiekDuur => 'Πόσο διαρκεί το πιο ενεργοβόρο μέρος;';
  @override
  String get eigenPiekVraag => 'Πότε καταναλώνει το περισσότερο ρεύμα;';
  @override
  String get eigenPiekGelijk => 'Περίπου το ίδιο όλη την ώρα';
  @override
  String get eigenPiekBegin => 'Κυρίως στην αρχή (ζέσταμα)';
  @override
  String get eigenTimerVraag => 'Τι χρονοδιακόπτη έχει;';
  @override
  String get eigenWegVraag => 'Μπορεί να δουλεύει όταν δεν είναι κανείς σπίτι;';
  @override
  String get eigenNietVoor =>
      'Όχι για θερμάστρα, εστία, φριτέζα ή σίδερο: αυτά δεν πρέπει να είναι αναμμένα χωρίς κάποιον εκεί.';
  @override
  String get weghalen => 'Αφαίρεση';
  @override
  String get wijzigingenBewaren => 'Να κρατηθούν οι αλλαγές;';
  @override
  String get weggooien => 'Απόρριψη';
  @override
  String get voorbeeldEbike => 'Μπαταρία e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Αφυγραντήρας';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0ώρα', other: '$h\u00A0ώρες');
    final ms = _plural(m, one: '$m\u00A0λεπτό', other: '$m\u00A0λεπτά');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs και $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m λεπ.';
    return m == 0 ? '$h ώρ.' : '$h ώρ. $m λεπ.';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Τέλος σε … ώρες';
  @override
  String get timerStartOver => 'Έναρξη σε … ώρες';
  @override
  String get timerEindtijd => clockTexts('Ώρα λήξης (π.χ. τέλος στις 14:00)');
  @override
  String get timerGeen => 'Χωρίς χρονοδιακόπτη';
  @override
  String get timerBereik => 'Μέχρι πόσες ώρες μπροστά ρυθμίζεται ο χρονοδιακόπτης σου;';
  @override
  String get thuisVraag =>
      'Είναι συνήθως κάποιος σπίτι τη μέρα για να ανάβει τις συσκευές;';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ναι: η εφαρμογή διαλέγει την πιο ηλιόλουστη ώρα της μέρας για κάθε '
          'συσκευή. Την ανάβεις εσύ ή με τον χρονοδιακόπτη. Και το '
          'στεγνωτήριο μπορεί να δουλέψει τη μέρα.'
      : 'Όχι: το πλυντήριο ρούχων και το πλυντήριο πιάτων παίρνουν ρύθμιση '
          'χρονοδιακόπτη, ώστε να δουλεύουν με ήλιο όσο λείπεις. Το '
          'στεγνωτήριο περιμένει μέχρι να είσαι σπίτι: είναι πιο ασφαλές να '
          'είσαι εκεί όσο δουλεύει. Με τη βραδινή ειδοποίηση ξέρεις από το '
          'προηγούμενο βράδυ πώς να ρυθμίσεις τον χρονοδιακόπτη.';
  @override
  String get infoStekkerTitel => 'Τι είναι τα πάνελ πρίζας;';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Τα πάνελ πρίζας (φωτοβολταϊκά μπαλκονιού) είναι λίγα πάνελ που τα '
      'συνδέεις εσύ σε μια πρίζα. ${general ? 'Πόσα watt επιτρέπονται διαφέρει από χώρα σε χώρα.' : 'Μαζί επιτρέπεται να δίνουν το πολύ $watts watt.'}\n\n'
      'Στο «$omvormerVraag» διάλεξε πόσα watt επιτρέπεται να δίνει το σετ σου. '
      'Έχεις και πάνελ στη στέγη; Τότε αυτό ισχύει μόνο για τα πάνελ πρίζας, '
      'όχι για τη στέγη σου.';
  @override
  String get infoBatterijTitel => 'Μπαταρία σπιτιού ή μπαταρία πρίζας;';
  @override
  String get infoBatterij =>
      'Μπαταρία σπιτιού: μια μεγάλη μπαταρία (συχνά 5 έως 15 kWh) που '
      'συνδέει ένας τεχνικός. Αποθηκεύει μεγάλο μέρος του ηλιακού σου ρεύματος '
      'τη μέρα.\n\n'
      'Μπαταρία πρίζας: μια μικρότερη μπαταρία (συχνά 1 έως 3\u00A0kWh) που τη '
      'συνδέεις εσύ σε μια πρίζα. Συνήθως δίνει το πολύ 800 watt. Πόσα watt επιτρέπονται διαφέρει από χώρα σε χώρα.\n\n'
      'Μπορείς να έχεις και τα δύο. Τότε διάλεξε και τα δύο.\n\n'
      'Τι σημαίνει αυτό για την εφαρμογή; Με μπαταρία σπιτιού η ώρα μετράει '
      'λιγότερο: η μπαταρία ήδη αποθηκεύει το πλεόνασμα. Μόνο με μπαταρία '
      'πρίζας η σωστή ώρα εξακολουθεί να μετράει: ένα πλυντήριο ρούχων τραβάει περίπου '
      '2.000 watt όταν ζεσταίνει νερό, πολύ περισσότερο απ’ όσο δίνει η μπαταρία.\n\n'
      'Διακοπή ρεύματος; Μια μπαταρία τροφοδοτεί το σπίτι μόνο αν εγκαταστάθηκε με σύνδεση εφεδρείας. Ρώτα τον εγκαταστάτη σου.';
  @override
  String get infoThuisTitel => 'Γιατί αυτή η ερώτηση;';
  @override
  String get infoThuis =>
      'Η απάντησή σου αλλάζει το πλάνο έτσι:\n\n'
      '• Ναι: η εφαρμογή διαλέγει την πιο ηλιόλουστη ώρα για κάθε συσκευή. '
      'Την ανάβεις εσύ ή με τον χρονοδιακόπτη.\n\n'
      '• Όχι: το πλυντήριο ρούχων και το πλυντήριο πιάτων παίρνουν ρύθμιση '
      'χρονοδιακόπτη, ώστε να δουλεύουν με ήλιο όσο λείπεις. Το στεγνωτήριο '
      'το προγραμματίζει η εφαρμογή μόνο για όταν είσαι σπίτι: είναι πιο '
      'ασφαλές να είσαι εκεί. Με τη βραδινή ειδοποίηση ξέρεις από το '
      'προηγούμενο βράδυ πώς να ρυθμίσεις τον χρονοδιακόπτη.\n\n'
      '• Τη μέρα, το ψυγείο, το router και οι άλλες συσκευές χρησιμοποιούν κι αυτά ηλιακό ρεύμα. '
      'Έτσι μένει λιγότερο για το πλυντήριο ρούχων. '
      'Όταν είναι κάποιος σπίτι, αυτή η κατανάλωση είναι μεγαλύτερη: η εφαρμογή υπολογίζει περίπου 400\u00A0watt, αλλιώς 250\u00A0watt. '
      'Γι’ αυτό η εφαρμογή σχεδιάζει τότε λίγο πιο προσεκτικά.';
  @override
  String get auto2Vraag => "Φορτίζεις στο σπίτι και δεύτερο ηλεκτρικό αυτοκίνητο;";
  @override
  String get auto2ThuisVraag => "Πότε είναι το δεύτερο αυτοκίνητο στο σπίτι τη μέρα;";
  @override
  String get auto2Uitleg =>
      "Το δεύτερο αυτοκίνητο παίρνει τον ήλιο που περισσεύει όσο φορτίζει το πρώτο. Οι φθηνές ώρες και η ειδοποίηση μένουν για το πρώτο αυτοκίνητο.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Δεύτερο αυτοκίνητο: ρύθμισε το ρεύμα φόρτισης στα $amps\u00A0A, από τις $from έως τις $to. Περίπου $kwh\u00A0kWh από τη στέγη σου.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Δεύτερο αυτοκίνητο: είναι τελικά στο σπίτι; Τότε από τις $from έως τις $to, στα $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Δεύτερο αυτοκίνητο: σήμερα μένει πολύ λίγος ήλιος μετά το πρώτο αυτοκίνητο."
      : "Δεύτερο αυτοκίνητο: αύριο θα μείνει πολύ λίγος ήλιος μετά το πρώτο αυτοκίνητο.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Αυτοκίνητο: ρύθμισε τον φορτιστή ή την εφαρμογή του αυτοκινήτου στα $amps A (ρεύμα φόρτισης), από τις $from έως τις $to. Περίπου $kwh kWh από τη στέγη σου.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Αυτοκίνητο και θερμοσίφωνας'
          : (car ? 'Ηλεκτρικό αυτοκίνητο' : 'Θερμοσίφωνας');
  @override
  String get autoNiet =>
      'Αυτοκίνητο: δεν μένει αρκετός ήλιος σήμερα. Φόρτισε όποτε σε βολεύει.';
  @override
  String get autoVoorbij =>
      'Αυτοκίνητο: ο σημερινός ήλιος τελείωσε. Φόρτισε όποτε σε βολεύει.';
  @override
  String get boilerVoet =>
      "Λίγο ζεστό νερό τον χειμώνα; Πρόσθεσε ένα δεύτερο διάστημα τη νύχτα. Μη ρυθμίζεις τον θερμοσίφωνα κάτω από 60 °C.";
  @override
  String get autoVraag => 'Φορτίζεις ηλεκτρικό αυτοκίνητο στο σπίτι;';
  @override
  String get autoGeen => 'Όχι';
  @override
  String get auto1Fase => "Ναι, μονοφασικά (1\u00A0φάση)";
  @override
  String get auto3Fasen => "Ναι, τριφασικά (3\u00A0φάσεις)";
  @override
  String get ampVraag =>
      "Με πόσα αμπέρ ανά φάση φορτίζει το αυτοκίνητό σου; Διάλεξε το μικρότερο ανάμεσα σε αυτοκίνητο και φορτιστή.";
  @override
  String get boilerVraag =>
      'Έχεις θερμοσίφωνα με χρονοδιακόπτη ή αντλία θερμότητας με δοχείο ζεστού νερού;';
  @override
  String get boilerGeen =>
      "Όχι, ή δεν ξέρω";
  @override
  String get boilerElektrisch => 'Ηλεκτρικός θερμοσίφωνας';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Ηλιακός θερμοσίφωνας με ηλεκτρική αντίσταση';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Αντλία θερμότητας (ζεστό νερό) με δικό της χρονοπρόγραμμα";
  @override
  String get ja => 'Ναι';
  @override
  String get nee => 'Όχι';
  @override
  String get meldingKnop => 'Ειδοποίησέ με τις ηλιόλουστες μέρες';
  @override
  String get zonderMelding => 'Δείξε το πλάνο μου';
  @override
  String get verder => 'Επόμενο';
  @override
  String get terug => 'Πίσω';
  @override
  String get klaar => 'Τέλος';

  @override
  String get instellingen => 'Ρυθμίσεις';
  @override
  String get meldingen => 'Ειδοποιήσεις';
  @override
  String get ochtendmelding => 'Πρωινή ειδοποίηση';
  @override
  String get tijdOchtendmelding => 'Ώρα πρωινής ειδοποίησης';
  @override
  String get tijdAvondmelding => 'Ώρα βραδινής ειδοποίησης';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Διάλεξε ώρα από τις 16:00 και μετά. Η ειδοποίηση χάνεται τα μεσάνυχτα· μετά το πλάνο είναι στην εφαρμογή.');
  @override
  String get avondmelding => 'Βραδινή ειδοποίηση: πλάνο για αύριο';
  @override
  String get privacyBronnen => 'Απόρρητο και πηγές';
  @override
  String get privacyTekst =>
      'Δεν χρειάζεσαι λογαριασμό, και η εφαρμογή δεν μας στέλνει τίποτα που μπορούμε να διαβάσουμε. Μόνο ένα μήνυμα σχολίων που στέλνεις εσύ φτάνει σε εμάς.\n\nΓια τον καιρό, το ίδιο το τηλέφωνό σου ζητά πρόγνωση (δεδομένα από μετεωρολογικές υπηρεσίες, όπως η γερμανική DWD). Η πρόγνωση είναι για το δικό σου σημείο, και η εφαρμογή τη συνδυάζει με τα δικά σου φωτοβολταϊκά, τη στέγη και τις συσκευές σου. Σε κάθε χώρα, η εφαρμογή τη ζητά πρώτα από τα δικά μας αρχεία καιρού στο Bunny.net (ευρωπαϊκή εταιρεία). Για να μείνει ιδιωτική η τοποθεσία σου, το τηλέφωνό σου κατεβάζει από εκεί τον καιρό μιας μεγάλης περιοχής. Από αυτόν, το ίδιο το τηλέφωνο επιλέγει την πρόγνωση για το δικό σου σημείο, ένα τετράγωνο περίπου 10 km. Έτσι κανείς δεν μαθαίνει πού μένεις, και η πρόγνωση παραμένει τοπική. Αν τα αρχεία καιρού μας αποτύχουν, ένα τηλέφωνο Android τη ζητά από το Bright Sky. Η εφαρμογή στέλνει τότε την τοποθεσία σου, στρογγυλεμένη σε μια περιοχή περίπου 10 km. Όπως σε κάθε αίτημα στο διαδίκτυο, η υπηρεσία καιρού που ρωτά η εφαρμογή βλέπει τη διεύθυνση IP σου.\n\nΣε iPhone ή iPad, η εφαρμογή ζητά τον καιρό μόνο από τα δικά μας αρχεία καιρού στο Bunny.net, σε κάθε χώρα.\n\nΧωρίς σύνδεση, όλες οι ρυθμίσεις σου μένουν στο τηλέφωνό σου. Αν συνδέσεις το νοικοκυριό σου, οι δικοί σου κύκλοι περνούν κρυπτογραφημένοι από το μικρό μας script στο Bunny.net· δεν μπορούμε να τους διαβάσουμε. Αν συνδέσεις το νοικοκυριό σου, πηγαίνουν κρυπτογραφημένες και οι ρυθμίσεις του σπιτιού σου (όπως ο τόπος, η στέγη, οι συσκευές και το συμβόλαιό σου), ώστε ένα μέλος του νοικοκυριού να μπορεί να τις πάρει με ένα κουμπί. Δεν μπορούμε να τις διαβάσουμε. Επίσης περνά ποια συσκευή σημείωσες σήμερα ως Έγινε ήδη. Αυτό δεν μετρά ποτέ ως εξοικονόμηση.\n\nΜε δυναμικό τιμολόγιο το τηλέφωνό σου κατεβάζει επίσης από το Bunny.net το αρχείο τιμών της ζώνης τιμών σου. Στην Αυστραλία (εκτός από τη Δυτική Αυστραλία και τη Βόρεια Επικράτεια) είναι το αρχείο της περιοχής σου στην αγορά NEM. Στη Δανία, αν επιλέξεις τον διαχειριστή δικτύου σου, κατεβάζει και το αρχείο τιμολογίων του. Η τοποθεσία σου δεν αποστέλλεται. Σε κάθε αίτημα, και στο Android, η υπηρεσία βλέπει τη διεύθυνση IP σου, όπως σε κάθε ιστότοπο.';
  @override
  String get privacyTekstKoppelen =>
      "Αν συνδέσεις μετρητή, μετατροπέα ή μπαταρία, το τηλέφωνό σου τα διαβάζει μόνο όσο η εφαρμογή είναι ανοιχτή: συνήθως απευθείας στο δικό σου wifi, σε λίγες μάρκες μέσω της υπηρεσίας του κατασκευαστή, με ένα κλειδί που φτιάχνεις εκεί εσύ. Αυτό το κλειδί πηγαίνει μόνο σε αυτόν τον κατασκευαστή, όχι σε εμάς. Αν συνδέσεις και το νοικοκυριό σου, η διεύθυνση της συσκευής (χωρίς κλειδί) και οι μετρήσεις της ταξιδεύουν κρυπτογραφημένες.";
  @override
  String get privacyVerklaring => 'Πλήρης πολιτική απορρήτου';
  @override
  String get ossLicenties => 'Άδειες ανοιχτού κώδικα';
  @override
  String get weerdataLicentie => 'Άδεια δεδομένων καιρού (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Οι ειδοποιήσεις είναι κλειστές για το SunMoment. Άνοιξέ τες στις ρυθμίσεις της εφαρμογής.';

  @override
  String klaarRond(String tijd) => 'τέλος γύρω στις $tijd, όταν γυρίσεις σπίτι';

  @override
  String get gedaan => 'Ξεκίνησε';
  @override
  String get widgetMeerApparaten => 'Περισσότερες συσκευές';
  @override
  String mijlpaal(int n) =>
      'Ορόσημο: η $nη φορά σου με δικό σου ήλιο.';
  @override
  String zonweek(int n) => n == 0
      ? 'Καμία φορά ακόμη με δικό σου ήλιο αυτή την εβδομάδα'
      : '$n× με δικό σου ήλιο αυτή την εβδομάδα';
  @override
  String get huisVol =>
      'Αυτό το νοικοκυριό είναι γεμάτο: χωράει 8 τηλέφωνα. Τα παλιά τηλέφωνα που δεν αποσυνδέθηκαν μετράνε ακόμα 90 ημέρες. Δεν θέλεις να περιμένεις; Πάτησε «$huisNieuweCode» και στείλε τον νέο κωδικό στους άλλους.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Δεν μπορείς να πληρώσεις τώρα; Χρησιμοποίησέ το δωρεάν.";
  @override
  String get gratisVragenTitel =>
      "Χρήση του SunMoment δωρεάν";
  @override
  String get gratisVragenUitleg =>
      "Όλοι αξίζουν να αξιοποιούν έξυπνα τον δικό τους ήλιο ή τις φθηνές ώρες, ακόμη κι όταν τα οικονομικά είναι προσωρινά δύσκολα. Κάθε kWh από το δικό σου ηλιακό ρεύμα που χρησιμοποιείς εσύ δεν χρειάζεται να την πάρεις από το δίκτυο. Γι’ αυτό μπορείς να χρησιμοποιείς το SunMoment και δωρεάν. Παίρνεις τα πάντα σε αυτό το τηλέφωνο, χωρίς ερωτήσεις.";
  @override
  String get gratisVragenUitleg2 =>
      "Αν αργότερα τα πράγματα πάνε καλύτερα, μπορείς πάντα να το αγοράσεις ή να αφήσεις φιλοδώρημα ($instellingen → $volledigTitel). Έτσι βοηθάς κι άλλους που δεν μπορούν να πληρώσουν.";
  @override
  String get gratisVragenJa =>
      "Δωρεάν χρήση";
  @override
  String get gratisGekozen =>
      "Χρησιμοποιείς το SunMoment δωρεάν. Χαιρόμαστε που είσαι μαζί μας.";
  @override
  String get gratisGekozenKort =>
      "Χρησιμοποιείς το SunMoment δωρεάν.";
  @override
  String get tochKopen =>
      "Αγορά παρ’ όλα αυτά";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Μπορείς να αγοράσεις το SunMoment τώρα;";
  @override
  String get gratisVraagTekst =>
      "Χρησιμοποιείς το SunMoment δωρεάν εδώ και λίγο καιρό. Μπορείς να πληρώσεις τώρα; Με μία αγορά βοηθάς την εφαρμογή να συνεχίσει, και όσους δεν μπορούν να πληρώσουν. Μπορείς επίσης να συνεχίσεις δωρεάν· τότε δεν αλλάζει τίποτα.";
  @override
  String get gratisDoorgaan =>
      "Συνέχεια δωρεάν";
  @override
  String get nietMeerVragen =>
      "Να μην ξαναρωτηθώ";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Καιρός: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Καιρός: KNMI και Γερμανική Μετεωρολογική Υπηρεσία (DWD)";
  @override
  String get knmiBron => "Πηγή: KNMI, CC BY 4.0, με τροποποιήσεις";
  @override
  String bronBewerkt(String bron) =>
      "Πηγή: $bron, με τροποποιήσεις";
  @override
  String weerKortVan(String namen) => 'Καιρός: $namen';
  @override
  String get dmiBron => "Πηγή: DMI, CC BY 4.0, με τροποποιήσεις";
  @override
  String get ecmwfBron =>
      'Αυτή η υπηρεσία βασίζεται σε δεδομένα και προϊόντα του European Centre for Medium-Range Weather Forecasts (ECMWF). Πηγή: www.ecmwf.int, άδεια CC BY 4.0, με τροποποιήσεις από το SunMoment. Το ECMWF δεν ευθύνεται για λάθη ή κενά στα δεδομένα, για τη διαθεσιμότητά τους ή για ζημιές από τη χρήση τους.';
  @override
  String get noaaBron => "Πηγή: NOAA (HRRR), με τροποποιήσεις";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Διάλεξε τη μάρκα σου";
  @override
  String get koppelMerkNietInProef =>
      "Αυτή η μάρκα δεν είναι μέρος αυτής της δοκιμής. Η εφαρμογή δεν τη διαβάζει. Αποσύνδεσέ την εδώ.";
  @override
  String get koppelMerkTijdelijkUit =>
      "Το SunMoment απενεργοποίησε προσωρινά αυτή τη μάρκα από απόσταση. Η εφαρμογή δεν διαβάζει τώρα αυτή τη συσκευή. Μόλις η μάρκα ενεργοποιηθεί ξανά, η ανάγνωση συνεχίζεται μόνη της· δεν χρειάζεται να κάνεις τίποτα.";
  @override
  String get koppelNieuwereVersie =>
      "Αυτές οι συνδέσεις προέρχονται από νεότερη έκδοση της εφαρμογής. Ενημέρωσε την εφαρμογή για να τις αλλάξεις.";
  @override
  String get koppelModbusWaarschuwing =>
      "Διάβασε αυτό πριν ενεργοποιήσεις το Modbus. Το Modbus δεν έχει κωδικό. Όταν είναι ενεργό, κάθε συσκευή στο οικιακό σου δίκτυο, ακόμα και ενός επισκέπτη ή μια μολυσμένη συσκευή, μπορεί να διαβάσει τον μετατροπέα σου και σε πολλά μοντέλα να αλλάξει και ρυθμίσεις. Επίλεξε «μόνο ανάγνωση», αν η συσκευή σου το έχει. Μην ανοίξεις στο router θύρα προς αυτή τη συσκευή. Αν ένας φορτιστής ή ένα σύστημα διαχείρισης ενέργειας χρησιμοποιεί ήδη Modbus, ρώτα πρώτα τον εγκαταστάτη σου. Απενεργοποίησε ξανά το Modbus όταν δεν χρησιμοποιείς πια τη σύνδεση: η αποσύνδεση στο SunMoment δεν το κάνει. Έχεις αμφιβολίες; Άφησέ το ανενεργό· η εφαρμογή λειτουργεί και χωρίς σύνδεση.";
  @override
  String get koppelModbusZelfAan =>
      "Θα το ενεργοποιήσω εγώ";
  @override
  String get koppelModbusUit =>
      "Απενεργοποίησε ξανά το Modbus στη συσκευή σου όταν δεν το χρησιμοποιείς πια.";
  @override
  String get koppelTesterMededeling =>
      "Χρησιμοποιείς μια δοκιμαστική έκδοση. Αυτή η μάρκα δεν έχει δοκιμαστεί ακόμα σε πραγματική συσκευή. Η εφαρμογή μόνο διαβάζει μετρήσεις και δεν στέλνει ρυθμίσεις. Αν χρειαστεί να ενεργοποιήσεις κάτι στη συσκευή σου, διάβασε πρώτα την προειδοποίηση σε εκείνο το βήμα και απενεργοποίησέ το ξανά μετά τη δοκιμή, αν δεν θέλεις να το κρατήσεις. Μην απενεργοποιήσεις ποτέ κωδικό για αυτή τη δοκιμή. Αν κάτι πάει στραβά ή έχεις αμφιβολίες: σταμάτα και στείλε μας email. Η συμμετοχή είναι δωρεάν και εθελοντική· μπορείς να σταματήσεις οποιαδήποτε στιγμή.";
  @override
  String get koppelVerslagUitleg =>
      "Με το «Αποστολή αναφοράς δοκιμής» στέλνεις στην Gala Apps: μάρκα, μοντέλο, firmware, θύρα και στρογγυλεμένες μετρήσεις. Χωρίς διεύθυνση IP και χωρίς σειριακό αριθμό. Βλέπουμε επίσης το όνομα και τη διεύθυνση email ή τον αριθμό από τον οποίο τη στέλνεις. Τη χρησιμοποιούμε για να βελτιώσουμε τη σύνδεση και για να καταγράψουμε ότι μια μάρκα λειτουργεί σε πραγματική συσκευή. Το μήνυμά σου το διαγράφουμε το αργότερο μετά από 12 μήνες· την αναφορά την κρατάμε χωρίς το όνομα και τη διεύθυνσή σου. Η αποστολή είναι εθελοντική· με την αποστολή δίνεις τη συγκατάθεσή σου. Ανάκληση ή διαγραφή: στείλε μας email.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Πώς το λέει η μάρκα σου;";
  @override
  String get timerMerkIntro =>
      "Από εγχειρίδια που διαβάσαμε. Πάτα τη μάρκα σου.";
  @override
  String timerMerkNaam(String naam) =>
      "Στο εγχειρίδιο λέγεται «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "Διάλεξε στην εφαρμογή: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "Αυτή η συσκευή ρυθμίζεται σε βήματα της μισής ώρας.";
  @override
  String get timerMerkStapUur =>
      "Αυτή η συσκευή ρυθμίζεται σε βήματα της μίας ώρας.";
  @override
  String timerMerkMax(String uren) =>
      "Μπορείς να τη ρυθμίσεις έως $uren μπροστά.";
  @override
  String timerMerkMin(String uren) =>
      "Ο συντομότερος χρόνος είναι $uren.";
  @override
  String get timerMerkBron =>
      "Αυτό προέρχεται από το εγχειρίδιο ή τη σελίδα βοήθειας της μάρκας. Άλλο μοντέλο μπορεί να λειτουργεί διαφορετικά. Τότε δες το εγχειρίδιο της συσκευής σου.";
  @override
  String get timerHulpMerkNiet =>
      "Η μάρκα σου δεν είναι εδώ; Κάθε μάρκα το λέει αλλιώς. Δες το εγχειρίδιο της συσκευής σου.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Μόνο όταν είναι κάποιος στο σπίτι";
  @override
  String get thuisAlleenUit =>
      "Μπορεί να λειτουργεί με χρονοδιακόπτη όταν λείπεις.";
  @override
  String get thuisAlleenAan =>
      "Τότε το προγραμματίζουμε μόνο όταν είναι κάποιος στο σπίτι. Μια μέρα που λείπεις, περιμένει μέχρι να γυρίσεις.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: άναψέ το λίγο πριν φύγεις. Ήλιος: ${approxPercent(pct)} (μετά την επιστροφή ${approxPercent(later)}). Μόνο αν είναι ασφαλές για αυτή τη συσκευή.";
  @override
  String zodraThuis(String name) =>
      "$name: άναψέ το μόλις γυρίσεις σπίτι. Κάθε ώρα αργότερα έχει λιγότερο ήλιο.";
  @override
  String get avondMaaktNietUit =>
      "Όταν γυρνάς σπίτι, ο ήλιος έχει σχεδόν χαθεί. Τότε δεν έχει σημασία τι ώρα θα ανάψεις κάτι.";
  @override
  String get eerderWegHint =>
      "Φεύγεις νωρίτερα; Βάλε την ειδοποίηση να έρχεται νωρίτερα.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: σήμερα δεν είναι κανείς στο σπίτι τη μέρα."
      : "$names: αύριο δεν θα είναι κανείς στο σπίτι τη μέρα.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Αύριο θα είναι κάποιος στο σπίτι και προβλέπεται ήλιος."
      : "${const ['Τη Δευτέρα', 'Την Τρίτη', 'Την Τετάρτη', 'Την Πέμπτη', 'Την Παρασκευή', 'Το Σάββατο', 'Την Κυριακή'][weekday - 1]} θα είναι κάποιος στο σπίτι και προβλέπεται ήλιος.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Στο «$tegel» γράφει ότι ${const ['τις Δευτέρες', 'τις Τρίτες', 'τις Τετάρτες', 'τις Πέμπτες', 'τις Παρασκευές', 'τα Σάββατα', 'τις Κυριακές'][weekday - 1]} είναι κάποιος στο σπίτι τη μέρα.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Είσαι σπίτι το Σαββατοκύριακο; Όρισέ το στο «$tegel». Τότε προγραμματίζουμε και το στεγνωτήριο αυτές τις μέρες."
      : "Είσαι σπίτι το Σαββατοκύριακο; Όρισέ το στο «$tegel». Τότε αυτές τις μέρες προγραμματίζουμε και ό,τι περιμένει να είναι κάποιος στο σπίτι.";
  @override
  String get weekendInstellen => "Ρύθμιση Σαββατοκύριακου";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Η μπαταρία πρίζας σου γεμίζει γύρω στις $tijd. Ό,τι ανάψεις μετά δουλεύει με ήλιο που αλλιώς θα πήγαινε στο δίκτυο.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Επιλογή της εφαρμογής: η μπαταρία πρίζας σου ${kw == null ? '' : 'φορτίζει και αποδίδει έως $kw kW και '}δίνει ρεύμα στο σπίτι όταν χρειάζεται. Δίνει πάντα την ίδια ισχύ; Τότε η ώρα αμέσως μόλις γεμίσει μετράει ακόμη περισσότερο.";
  @override
  String get accuStekkerGrootteVraag =>
      "Πόσο μεγάλη είναι η μπαταρία πρίζας σου;";
  @override
  String get accuStekkerZonderGrootte =>
      "Χωρίς το μέγεθος, η εφαρμογή δεν μπορεί να πει πότε γεμίζει. Το μέγεθος θα το βρεις στην εφαρμογή ή στο εγχειρίδιο της μπαταρίας.";
  @override
  String get accuStekkerHint =>
      "Συμπλήρωσε το μέγεθος και η εφαρμογή θα σου λέει πότε γεμίζει.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Υπολογισμένο χωρίς την μπαταρία πρίζας σου. Γι’ αυτό δεν υπάρχει ποσό εδώ. Συμπλήρωσε το μέγεθός της στο $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Με την μπαταρία πρίζας, ως εξοικονόμηση μετράει όσο λιγότερο παίρνει το σπίτι σου από το δίκτυο σε σχέση με τον ίδιο κύκλο σε μια συνηθισμένη ώρα (έναρξη μεταξύ $van και $tot). Η εφαρμογή το υπολογίζει ανά μισή ώρα, μαζί με την μπαταρία σου.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Τις ηλιόλουστες μέρες ο ήλιος σου και οι φθηνές ώρες συνήθως δείχνουν την ίδια ώρα: γύρω στο μεσημέρι. Έτσι αυτό το πλάνο σε βοηθά και με δυναμικό τιμολόγιο.";
  @override
  String voorproefGeld(String money) =>
      "Με το δικό σου τιμολόγιο αυτό αξίζει ${approx(money)} τον χρόνο.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Με το δικό σου τιμολόγιο αυτό αξίζει ${approx(money)} τον χρόνο από το $year.";
  @override
  String get voorproefZonderKosten =>
      "Πληρώνεις χρέωση έγχυσης; Συμπλήρωσέ την και η εφαρμογή θα τη λάβει υπόψη.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Σε 4 από τις 5 μέρες τα πάνελ σου έδωσαν το πολύ ${percent(pct)} περισσότερο ή λιγότερο από το αναμενόμενο. Αυτό φαίνεται από ${_dagen(dagen)} που συμπλήρωσες.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Φορτίζεις ηλεκτρικό αυτοκίνητο στο σπίτι ή έχεις θερμοσίφωνα; Καταναλώνουν πολύ ρεύμα. Τότε η εφαρμογή σού λέει και τις φθηνότερες ώρες γι’ αυτά.'
      : boiler
      ? 'Φορτίζεις ηλεκτρικό αυτοκίνητο στο σπίτι ή έχεις θερμοσίφωνα; Καταναλώνουν πολύ ρεύμα. Τότε η εφαρμογή τα προγραμματίζει κι αυτά με τον ήλιο σου.'
      : 'Φορτίζεις ηλεκτρικό αυτοκίνητο στο σπίτι; Τότε η εφαρμογή σού λέει και πότε η φόρτιση είναι φθηνότερη.';
  @override
  String get grootTijdschakelaar =>
      'Ρυθμίζεις την ώρα μία φορά. Αυτή η ώρα ισχύει για τις επόμενες εβδομάδες.';
  @override
  String kanAltijdBij(String group) =>
      'Το αλλάζεις όποτε θέλεις στο $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Αυτοκίνητο: μπορείς να φορτίσεις από τις $from έως τις $to, στα $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Φόρτωση της μέρας σου…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Τράβηξε την οθόνη προς τα κάτω για να ξαναδοκιμάσεις.";
  @override
  String get verouderdOnlineVervolg =>
      "Δεν χρειάζεται να κάνεις τίποτα: η νέα πρόγνωση θα έρθει μόνη της. Μέχρι τότε το πλάνο είναι λιγότερο ακριβές.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Οι ρυθμίσεις σου δεν διαβάζονται";
  @override
  String get instellingenOnleesbaarTekst =>
      "Η εφαρμογή δεν μπορεί τώρα να διαβάσει τις ρυθμίσεις σου. Δοκίμασε ξανά. Δεν γίνεται; Τότε ρύθμισε την εφαρμογή από την αρχή. Μπορείς επίσης να μας στείλεις μια αναφορά.";
  @override
  String get opnieuwInstellen =>
      "Ρύθμιση από την αρχή";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Η Κορσική δεν περιλαμβάνεται ακόμα. Εκεί ισχύουν άλλοι κανόνες για το ρεύμα που δίνεις στο δίκτυο από ό,τι στην ηπειρωτική Γαλλία.';
  @override
  String get tariefBandUitleg =>
      'Η εφαρμογή υπολογίζει την εξοικονόμησή σου με την τιμή σου για τις φθηνές ώρες παραπάνω, όχι με αυτή την τιμή.';
  @override
  String get tariefBandLeeg =>
      'Συμπλήρωσε παραπάνω την τιμή σου για τις φθηνές και τις ακριβές ώρες.';
  @override
  String get tariefUurUitleg =>
      'Τι πληρώνεις κατά μέσο όρο ανά kWh, με φόρους και ΦΠΑ. Δηλαδή όχι μόνο ό,τι προστίθεται στην τιμή του χρηματιστηρίου.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Έως και το $jaar είχες ακόμη ενεργειακό συμψηφισμό. Ό,τι έκανες τότε μετράει μόνο για τη χρέωση έγχυσης."
      : "Έως και το $jaar είχες ακόμη ενεργειακό συμψηφισμό. Ό,τι έκανες τότε δεν μετράει σε χρήμα.";
  @override
  String get koopPuntAuto => "Φόρτιση του αυτοκινήτου στις φθηνές ώρες";
  @override
  String get koopPuntKlein => "Πότε το ηλιακό σου ρεύμα φτάνει για φόρτιση και μικρές συσκευές";
  @override
  String get proefNietGestartKort => "Η δωρεάν δοκιμή δεν έχει ξεκινήσει";
  @override
  String get proefWachtGoedkeuring =>
      "Η δωρεάν δοκιμή περιμένει ακόμη έγκριση. Είναι λογαριασμός παιδιού; Τότε ένας γονιός πρέπει πρώτα να την εγκρίνει στη δική του συσκευή. Δεν πληρώνεις τίποτα γι’ αυτήν.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Η τιμή του χρηματιστηρίου είναι κάτω από το μηδέν ${isToday ? "σήμερα" : "αύριο"} από τις $van έως τις $tot. Παρ’ όλα αυτά, μια άλλη ώρα είναι φθηνότερη, γιατί σε αυτές τις ώρες τα τέλη δικτύου είναι υψηλότερα.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Η τιμή του χρηματιστηρίου είναι τώρα κάτω από το μηδέν, έως τις $tot. Παρ’ όλα αυτά, μια άλλη ώρα είναι φθηνότερη, γιατί σε αυτές τις ώρες τα τέλη δικτύου είναι υψηλότερα.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Στη Γερμανία η τιμή του χρηματιστηρίου είναι κάτω από το μηδέν ${isToday ? "σήμερα" : "αύριο"} $uren.";
  @override
  String get deMeestalNl => "Στην Ολλανδία συνήθως ισχύει το ίδιο τότε.";
  @override
  String get deMeestalBe => "Στο Βέλγιο συνήθως ισχύει το ίδιο τότε.";
  @override
  String get deAdviesDynamisch =>
      "Με το δυναμικό σου τιμολόγιο, καλύτερα να μη δίνεις ρεύμα στο δίκτυο τότε. Αν χρειάζεται, κλείσε τον μετατροπέα από την εφαρμογή του. Βάλε τις μεγάλες συσκευές σε αυτές τις ώρες.";
  @override
  String get deAdviesVast =>
      "Με σταθερή τιμή ή συμψηφισμό δεν χρειάζεται να κάνεις τίποτα. Απλώς χρησιμοποίησε το δικό σου ηλιακό ρεύμα.";
  @override
  String deGoedkoopst(String uren) =>
      "Με βάση τη γερμανική τιμή, οι τρεις φθηνότερες ώρες είναι $uren. Συνήθως είναι οι φθηνότερες και για σένα.";
  @override
  String get deBron =>
      "Με βάση τη γερμανική τιμή χρηματιστηρίου, όχι τη δική σου τιμή. Πηγή: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Πηγή: γερμανική τιμή χρηματιστηρίου, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Στην Αυστρία η τιμή του χρηματιστηρίου μπορεί τότε να πέσει κι αυτή κάτω από το μηδέν.";
  @override
  String get deKanOokCh =>
      "Στην Ελβετία η τιμή του χρηματιστηρίου μπορεί τότε να πέσει κι αυτή κάτω από το μηδέν.";
  @override
  String get deKanOokCz =>
      "Στην Τσεχία η τιμή του χρηματιστηρίου μπορεί τότε να πέσει κι αυτή κάτω από το μηδέν.";
  @override
  String get de51Nieuw =>
      "Τα νεότερα συστήματα μπορεί να μην πληρώνονται για το ρεύμα που δίνουν στο δίκτυο αυτές τις ώρες. Χρησιμοποίησε ή αποθήκευσε τότε το δικό σου ηλιακό ρεύμα.";
  @override
  String get de51Mogelijk =>
      "Λειτουργεί το σύστημά σου από τις 25 Φεβρουαρίου 2025 ή αργότερα; Τότε μπορεί να μην πληρωθείς για το ρεύμα που δίνεις στο δίκτυο αυτές τις ώρες. Χρησιμοποίησε ή αποθήκευσε τότε το δικό σου ηλιακό ρεύμα.";
  @override
  String get deNieuwVraag =>
      "Σύστημα σε λειτουργία από τις 25 Φεβρουαρίου 2025 ή αργότερα";
  @override
  String get deNieuwUitleg =>
      "Τότε μπορεί να μην πληρωθείς για το ρεύμα που δίνεις στο δίκτυο τις ώρες με τιμή χρηματιστηρίου κάτω από το μηδέν.";
  @override
  String de60Voorstel(String watt) =>
      "Πρόταση: 60% της ισχύος, $watt. Τα νέα συστήματα χωρίς έξυπνο μετρητή συχνά δεν επιτρέπεται να δίνουν περισσότερο. Άλλαξέ το αν σε σένα ισχύει κάτι άλλο.";
  @override
  String get deVanaf2027Vraag =>
      "Σύστημα σε λειτουργία από την 1η Ιανουαρίου 2027 ή αργότερα";
  @override
  String get deVanaf2027Uitleg =>
      "Τότε συχνά επιτρέπεται να δίνεις στο δίκτυο έως το 50% της ισχύος αντί για το 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Πρόταση: 50% της ισχύος, $watt. Τα συστήματα από το 2027 και μετά συχνά δεν επιτρέπεται να δίνουν περισσότερο μέχρι να μπει έξυπνος μετρητής με μονάδα ελέγχου. Άλλαξέ το αν σε σένα ισχύει κάτι άλλο.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Πρόταση: 50% της ισχύος, $watt. Τα συστήματα από 20\u00A0kWp και πάνω, από το 2027 και μετά, συχνά δεν επιτρέπεται να δίνουν περισσότερο, ακόμη και με έξυπνο μετρητή. Άλλαξέ το αν σε σένα ισχύει κάτι άλλο.";
  @override
  String get netUrenTitel =>
      "Φθηνές ώρες δικτύου (§ 14a, ενότητα 3)";
  @override
  String get netUrenUitleg =>
      "Έχεις από τον διαχειριστή δικτύου σου χρονικά μεταβλητό τέλος δικτύου για την αντλία θερμότητας, τον φορτιστή ή την μπαταρία του σπιτιού; Διάλεξε τον διαχειριστή δικτύου σου. Αν δεν είναι στη λίστα, συμπλήρωσε τις φθηνές ώρες από τον τιμοκατάλογό του.";
  @override
  String get netUrenOpRekening =>
      'Στον λογαριασμό ρεύματος ψάξε τη λέξη «Netzbetreiber». Μπορεί να είναι άλλη εταιρεία από τον προμηθευτή σου.';
  @override
  String get netUrenZoek =>
      'Αναζήτηση με όνομα ή τόπο';
  @override
  String get netUrenOmgeving =>
      'Στην περιοχή σου';
  @override
  String get netUrenAlle =>
      'Όλοι οι διαχειριστές δικτύου';
  @override
  String netUrenVanafDag(String datum) =>
      "Από ${_lidwoordDatum(datum)} το τέλος δικτύου εξαρτάται από την ώρα. Τότε η εφαρμογή προγραμματίζει στις φθηνότερες ώρες.";
  @override
  String get netUrenZelf =>
      'Η εφαρμογή δεν έχει τις ώρες αυτής της εταιρείας. Συμπλήρωσέ τες από τον τιμοκατάλογό της.';
  @override
  String get netUrenToevoegen =>
      "Προσθήκη ωρών";
  @override
  String get netUrenGeen =>
      "Δεν έχει συμπληρωθεί";
  @override
  String get deAdviesEigenApp =>
      "Δες στη δική σου εφαρμογή τιμών· αν η τιμή εκεί είναι αρνητική, καλύτερα να μη δίνεις ρεύμα στο δίκτυο.";
  @override
  String get gbMeterOpGmt => 'Ο μετρητής μου μένει σε ώρα GMT όλο τον χρόνο';
  @override
  String get gbWintertijdUren =>
      "Μερικοί μετρητές μένουν όλο τον χρόνο σε χειμερινή ώρα (GMT). Τότε το καλοκαίρι οι φθηνές ώρες σου αρχίζουν μία ώρα αργότερα στο ρολόι. Δες τον λογαριασμό σου ή ρώτα τον προμηθευτή σου.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Η μπαταρία σου φορτίζει πιο αργά απ’ όσο δίνει ο ήλιος. Ήδη από τις $tijd περίπου, ένα μέρος του ήλιου σου πηγαίνει στο δίκτυο: καλή στιγμή για τις συσκευές σου.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Ζεστό νερό: πολύ λίγος ήλιος αυτές τις εβδομάδες. Άφησε την αντλία θερμότητας να ακολουθεί το δικό της πρόγραμμα.";
  @override
  String get warmtepompBoilerVoet =>
      "Έχει η αντλία θερμότητάς σου πρόγραμμα που πού και πού ζεσταίνει το νερό περισσότερο (κατά της λεγιονέλας, ενός βακτηρίου); Άφησέ το ενεργό.";
  @override
  String get boilerBalkonDal =>
      "Θερμοσίφωνας: το πάνελ του μπαλκονιού σου είναι πολύ μικρό για τον θερμοσίφωνα. Άφησέ τον να ζεσταίνει στις φθηνές σου ώρες.";
  @override
  String get boilerBalkonEenPrijs =>
      "Θερμοσίφωνας: το πάνελ του μπαλκονιού σου είναι πολύ μικρό για τον θερμοσίφωνα. Η ώρα δεν αλλάζει τον λογαριασμό σου.";
  @override
  String get boilerBalkonNacht =>
      "Θερμοσίφωνας: το πάνελ του μπαλκονιού σου είναι πολύ μικρό για τον θερμοσίφωνα. Άφησέ τον να ζεσταίνει τη νύχτα.";
  @override
  String get uurEenheid => 'ώρ.';
  @override
  String get ogMeldingSchatting =>
      "Αυτό είναι εκτίμηση: η εφαρμογή δεν ξέρει πόσο γεμάτη είναι η μπαταρία σου. Δες πόσο γεμάτη είναι και γράψ’ το στην εφαρμογή ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Περισσεύει σήμερα: ${approxKwh(kwh)} για μεγάλες συσκευές.'
      : 'Περισσεύει αύριο: ${approxKwh(kwh)} για μεγάλες συσκευές.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Αν δεν μπορεί να περιμένει: πρόσεχε την μπαταρία.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Αύριο η ώρα δεν έχει σημασία';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Η μπαταρία σου δεν θα πάρει σχεδόν καθόλου ήλιο αύριο.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Γράφει το συμβόλαιό σου «δυναμικό», ή η εφαρμογή του προμηθευτή σου δείχνει τιμή ανά ώρα ή ανά τέταρτο; Τότε διάλεξε «$contractUur».";
  @override
  String get contractUurWel =>
      "Η εφαρμογή φέρνει κάθε μέρα τις ωριαίες τιμές για την περιοχή σου και σου λέει πότε οι συσκευές σου λειτουργούν φθηνότερα.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Το ρολόι του τηλεφώνου σου δεν είναι σωστό. Βάλε την ώρα σε αυτόματη στις ρυθμίσεις του τηλεφώνου, και οι ώρες στην εφαρμογή θα είναι σωστές.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Η βραδινή ειδοποίηση δεν ήρθε ${_plural(n, one: 'μία φορά', other: '$n φορές')} τις τελευταίες μέρες. Συχνά το τηλέφωνο σταματά την εφαρμογή για να εξοικονομήσει μπαταρία.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Λειτουργεί όταν οι ειδοποιήσεις είναι ανοιχτές ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (δεν άλλαξε ακόμα η ώρα στη συσκευή; Τότε $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Εξήγηση: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Αυτός ο αριθμός αφορά τον προηγούμενο τόπο σου και εδώ δεν μετράει. Όταν μάθεις πόσο παρήγαγαν εδώ τα πάνελ σου σε ένα χρόνο, συμπλήρωσέ το.";
  @override
  String get wegVervangVraag =>
      "Έχεις ήδη προγραμματίσει αυτό το ταξίδι. Θέλεις να το αντικαταστήσεις με το νέο;";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Η εφαρμογή δεν μπόρεσε να φτιάξει το πλάνο σου αυτή τη στιγμή. Δεν φταίει η σύνδεσή σου στο διαδίκτυο. Δοκίμασε ξανά.";
  @override
  String get autoNietMorgen =>
      "Αυτοκίνητο: αύριο δεν θα έχει αρκετό ήλιο για φόρτιση. Φόρτισε όποτε σε βολεύει.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Η μπαταρία σου: αύριο το βράδυ ${approxKwh(kwh)}${ochtend ? ', αρκεί ως το πρωί' : tot == null ? '' : ', αρκεί περίπου ως τις $tot'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: αύριο το βράδυ από την μπαταρία σου, από τις $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Αύριο ισχύει όλη μέρα η χαμηλή σου χρέωση. Η ώρα δεν έχει σημασία.';
  @override
  String get frSeizoenUren =>
      'Στη Γαλλία οι φθηνές σου ώρες μπορεί να διαφέρουν καλοκαίρι και χειμώνα. Έλεγξέ τες στον λογαριασμό σου όταν αλλάζει η εποχή (1 Απριλίου και 1 Νοεμβρίου).';
  @override
  String get landVraagPerioden =>
      'Δείχνει ο λογαριασμός σου διαφορετική τιμή ανά kWh για P1, P2 και P3;';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'σήμερα $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Τιμολόγιο ημέρας και νύχτας";
  @override
  String get tariefTijdvakken => "Τιμολόγιο με ζώνες χρέωσης";
  @override
  String get tariefNachtLaag => "Πολύ φθηνό νυχτερινό τιμολόγιο";
  @override
  String get tariefMiddag => "Φθηνές μεσημεριανές ώρες";
  @override
  String get tariefNetUren => "Τέλος δικτύου ανά ώρα";
  @override
  String get salderenNaam => "ενεργειακός συμψηφισμός";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Εξαργύρωση κωδικού';
  @override
  String get huisTeGroot =>
      'Υπάρχουν πάρα πολλά για κοινοποίηση. Τα άλλα μέλη του νοικοκυριού δεν βλέπουν προς το παρόν τους νέους κύκλους από αυτό το τηλέφωνο. Δοκίμασε ξανά αργότερα.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Στις $tijd έδωσες τη στάθμη: περίπου $kwh\u00A0kWh. Από τότε η εφαρμογή υπολογίζει με αυτήν.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Στις $tijd η συνδεδεμένη μπαταρία σου έδειχνε περίπου $kwh\u00A0kWh. Από τότε η εφαρμογή υπολογίζει με αυτό.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Η καλύτερη στιγμή για τις συσκευές σου: με τον δικό σου ήλιο ή στις φθηνές ώρες."
          : zon
              ? "Η καλύτερη στιγμή για τις συσκευές σου: με τον δικό σου ήλιο."
              : "Η καλύτερη στιγμή για τις συσκευές σου: στις φθηνές ώρες.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag ένα πλύσιμο μπορεί να πάρει ${approxKwh(kwhDag)} δικού σου ήλιου, ${isToday ? 'σήμερα' : 'αύριο'} ${approxKwh(kwhNu)}. ${isToday ? 'Σήμερα' : 'Αύριο'} δεν υπάρχει καλή ηλιόλουστη στιγμή για τις συσκευές σου· εκείνη τη μέρα μάλλον υπάρχει.";
  @override
  String get regelNaVensterZon =>
      "Δεν χωράει πια στο πιο ηλιόλουστο κομμάτι της μέρας. Μετά, ο ήλιος καλύπτει ακόμη μεγάλο μέρος του κύκλου· πόσο, φαίνεται παραπάνω.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Πότε να το ξεκινήσω;";
  @override
  String get inAgendaBestand =>
      "Κοινοποίηση ως αρχείο ημερολογίου";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Αυτή η σύγκριση βγαίνει λίγο υπέρ του δικού σου συμβολαίου: η εφαρμογή έβαλε αυτούς τους κύκλους ακριβώς στις φθηνές του ώρες.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Οι ώρες ακολουθούν την ώρα του σπιτιού σου.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Οι όροι ή η πολιτική απορρήτου άλλαξαν. Βρίσκονται εδώ: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Μοιράσου τις φθηνές ώρες σου (π.χ. για εκτύπωση)";
  @override
  String get koelkastTitel =>
      "Φθηνές ώρες για τις επόμενες 7 ημέρες";
  @override
  String get koelkastVoet =>
      "Οι σταθερές ώρες του συμβολαίου ρεύματός σου. Μέσω SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Λείπουν οι τιμές ανά ώρα για σήμερα. Έλεγξε τη σύνδεσή σου στο διαδίκτυο και δοκίμασε ξανά.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Διάλεξε πρώτα τη χώρα σου.";
  @override
  String get adStekkerTelt =>
      "Μετράνε και τα πάνελ πρίζας.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Για τον καιρό της περιοχής σου. Χωρίς διεύθυνση, χωρίς GPS: αρκεί ένας τόπος κοντά σου.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Βάζεις μια συσκευή μπρος; Πάτα «$timer» ή «$aan». Τότε μετράει εδώ.';
  @override
  String get dagenWeerLanger =>
      'Οι μέρες ήδη μεγαλώνουν ξανά.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Αυτός ο αριθμός αφορά τα προηγούμενα πάνελ σου και τώρα δεν μετράει. Όταν μάθεις πόσο παράγουν σε ένα χρόνο τα τωρινά πάνελ, συμπλήρωσέ το.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Και οι προηγούμενοι κύκλοι μετρούν με τις σημερινές σου τιμές. Αν αλλάξουν οι τιμές σου, αλλάζει και αυτό το ποσό.";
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
      'Άφησε τις συσκευές για ${isTomorrow ? 'αύριο' : _weekdagMetLidwoord(weekday)}: '
      'τότε έχει περισσότερο ήλιο, γύρω στις $venster '
      '(${onzeker ? 'ακόμη αβέβαιο' : 'εκτίμηση'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Μάλλον δεν θα έχει σαφώς περισσότερο ήλιο '
      '${isToday ? 'τις επόμενες μέρες' : 'από μεθαύριο και μετά'}. Αν αυτό '
      'δεν μπορεί να περιμένει, ${isToday ? 'σήμερα' : 'αύριο'} γύρω στις $venster '
      'είναι η καλύτερη ευκαιρία (εν μέρει με δικό σου ήλιο).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Περίμενε μέχρι ${_weekdagMetLidwoord(weekday)}${onzeker ? ' (ακόμη αβέβαιο)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Καλύτερη μέρα για τις συσκευές σου: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Η αποθήκευση δεν έγινε. Μήπως το τηλέφωνό σου είναι γεμάτο; Ελευθέρωσε λίγο χώρο και δοκίμασε ξανά.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'από τις $van έως τις $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Ευχαριστούμε. Η πρόγνωση μένει ως έχει.";
  @override
  String get terugbetaaldBewaard => "Οι ρυθμίσεις και το ημερολόγιό σου μένουν.";
  @override
  String allesWissenBewaar(String knop) =>
      "Αυτό δεν αναιρείται. Θέλεις να κρατήσεις τα δεδομένα σου; Πάτησε πρώτα «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "Διαγράφονται και τα άλλα σπίτια σου: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Το τηλέφωνο φεύγει και από το νοικοκυριό σου. Οι υπόλοιποι κρατούν τα δικά τους δεδομένα.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Θέλεις να συνεχίσεις να λαμβάνεις ειδοποιήσεις; Πάτησε εδώ ή άνοιξε την εφαρμογή. Αλλιώς οι ειδοποιήσεις σταματούν μόνες τους.";
  @override
  String get laatsteVoorStilLente =>
      "Μετά θα λάβεις το πολύ άλλη μία, όταν ο ήλιος επιστρέψει την άνοιξη.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Οι μπαταρίες σου είναι γεμάτες κατά ${percent(a)} και ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Κύκλοι σε εξέλιξη";
  @override
  String get kanaalLopendUitleg =>
      "Πότε τελειώνει μια συσκευή, όσο λειτουργεί";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: τέλος γύρω στις $tijd";
  @override
  String get snelWanneerKort =>
      "Πότε;";
  @override
  String get snelWanneerLang =>
      "Πλυντήριο: πότε;";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Ρυθμίσεις → Μπαταρία → Εκκίνηση εφαρμογών → SunMoment → κλείσε την «Αυτόματη διαχείριση» και άνοιξε όλους τους διακόπτες.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Ρυθμίσεις → Εφαρμογές → SunMoment → Χρήση μπαταρίας εφαρμογής → διάλεξε «Απεριόριστη».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Ρυθμίσεις → Μπαταρία → Ρυθμίσεις εξοικονόμησης ενέργειας → Διαχείριση μπαταρίας εφαρμογών → SunMoment → άνοιξε το «Να επιτρέπεται η δραστηριότητα στο παρασκήνιο».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Πάτησε παρατεταμένα το εικονίδιο του SunMoment → Πληροφορίες εφαρμογής → Μπαταρία → Βελτιστοποίηση μπαταρίας → διάλεξε «Χωρίς βελτιστοποίηση».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Τι μπορείς να κάνεις";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Σύγκρινε την τιμή σου με μια προσφορά με φθηνές ώρες, με τους δικούς σου αριθμούς.";
  @override
  String get eenPrijsTipsUitleg =>
      "Πώς να καταναλώνεις λιγότερο ρεύμα, με την πηγή.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Μόνο μια δοκιμή: οι ρυθμίσεις σου μένουν ίδιες.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Η εφαρμογή δεν μπορεί να διαβάσει αυτό το αρχείο. Διάλεξε ένα αρχείο που έφτιαξε το SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Κυριακή: η καλύτερη μέρα της εβδομάδας για πλύσιμο";
  @override
  String get weekKeuzeUitleg =>
      "Μία ειδοποίηση την Κυριακή το βράδυ, μόνο όταν μια μέρα είναι σαφώς πιο ηλιόλουστη.";
  @override
  String get kanaalOverzicht =>
      "Συνόψεις";
  @override
  String get kanaalOverzichtUitleg =>
      "Την Κυριακή το βράδυ η καλύτερη μέρα της εβδομάδας για πλύσιμο και την 1η του μήνα ο μήνας σου με δικό σου ήλιο";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Χθες: αναμενόταν $verwacht, στην πράξη $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Χθες η εφαρμογή περίμενε $verwacht. Δεν ξέρει πόσο έδωσαν πραγματικά τα πάνελ σου.";
  @override
  String get recordSindsBegin =>
      "Σύμφωνα με την πρόγνωση, η πιο ηλιόλουστη μέρα από τότε που χρησιμοποιείς την εφαρμογή.";
  @override
  String recordSinds(String datum) =>
      "Σύμφωνα με την πρόγνωση, η πιο ηλιόλουστη μέρα από ${_lidwoordDatum(datumEind(datum))}";
  @override
  String get prijsMeldingSchakelaar =>
      "Ειδοποίηση όταν η τιμή είναι χαμηλή";
  @override
  String get prijsMeldingUitleg =>
      "Το πολύ μία ειδοποίηση τη μέρα, μόνο όσο είναι μέρα.";
  @override
  String get prijsMeldingNegatief =>
      "Τιμή χρηματιστηρίου κάτω από 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Η τιμή σου κάτω από $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Συμπλήρωσε τη δική σου τιμή ανά kWh για να διαλέξεις και δικό σου όριο.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Τιμή χρηματιστηρίου κάτω από 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Τι πληρώνεις τότε εξαρτάται από το συμβόλαιό σου.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Χαμηλή τιμή: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Η τιμή σου είναι τότε κάτω από $grens ανά kWh, με τους δικούς σου φόρους και την προμήθεια.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Το τηλέφωνό σου δεν μπόρεσε να αποθηκεύσει τώρα το κλειδί του μετρητή σου. Δοκίμασε ξανά σε λίγο.";
  @override
  String get nietBewaard =>
      "Το τηλέφωνό σου δεν μπόρεσε να το αποθηκεύσει τώρα. Δοκίμασε ξανά σε λίγο.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Η μπαταρία σου δεν παίρνει σχεδόν καθόλου ήλιο σήμερα.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Έγινε: τα πάνελ δίνουν τώρα $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Έλεγχος: ισχύουν ακόμα οι κανόνες της εφαρμογής; (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Έλεγχος: ποιες μάρκες για σύνδεση είναι προσωρινά απενεργοποιημένες; (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Κανόνες εκεί που μένεις";
  @override
  String get regelsUitleg =>
      "Αυτοί οι κανόνες ισχύουν για την περιοχή σου. Σε κάθε κανόνα βλέπεις την πηγή και πότε τον ελέγξαμε.";
  @override
  String get regelsGeen =>
      "Η εφαρμογή δεν έχει δικούς της κανόνες για την περιοχή σου. Υπολογίζει με όσα συμπληρώνεις εσύ.";
  @override
  String get regelsVerouderd =>
      "Μερικοί κανόνες για την περιοχή σου δεν έχουν ελεγχθεί εδώ και καιρό. Θα επιστρέψουν μετά από μια ενημέρωση της εφαρμογής.";
  @override
  String get regelBesparing =>
      "Τι εξοικονομεί μια kWh από τον δικό σου ήλιο";
  @override
  String get regelRegeling =>
      "Καθεστώς έγχυσης στο δίκτυο";
  @override
  String get regelOudeRegeling =>
      "Παλιό καθεστώς έγχυσης στο δίκτυο";
  @override
  String get regelPiek =>
      "Χρέωση δικτύου στη μεγαλύτερη κατανάλωσή σου";
  @override
  String get regelSpitsuren =>
      "Ώρες αιχμής στο δίκτυο";
  @override
  String get regelStekker =>
      "Πάνελ πρίζας";
  @override
  String get regelFeestdagen =>
      "Αργίες με χαμηλή χρέωση";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Η λίστα για φέτος δεν έχει βγει ακόμα. Μέχρι τότε η εφαρμογή μετράει μια αργία ως κανονική εργάσιμη ημέρα.";
  @override
  String regelTarief(String naam) =>
      "Τιμολόγιο $naam";
  @override
  String regelNagekeken(String datum) =>
      "Ελέγχθηκε σ${_lidwoordDatum(datum)}";
  @override
  String get regelStatusGeldt =>
      'Ισχύει τώρα';
  @override
  String get regelStatusBesloten =>
      'Αποφασίστηκε, δεν ισχύει ακόμη';
  @override
  String regelVanaf(String datum) =>
      "Ισχύει από ${_lidwoordDatum(datum)}";
  @override
  String get regelKloptNiet =>
      "Δεν είναι σωστό;";
  @override
  String regelFeedback(String id) =>
      "Ο κανόνας $id δεν είναι σωστός.\nΤι είναι διαφορετικό;\nΞέρεις την επίσημη πηγή; Βάλε τον σύνδεσμο εδώ:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Μετρήθηκε από τον μετρητή σου, στις προτεινόμενες ώρες: $kwh από τον δικό σου ήλιο.";
  @override
  String get gemetenAlleenOpen =>
      "Μετρήθηκε μόνο όσο ήταν ανοιχτή η οθόνη Σήμερα. Η εκτίμηση πιο πάνω μετρά όλες τις ώρες.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Μια εβδομάδα με λίγο ήλιο. Όταν έρθει μια ηλιόλουστη μέρα, θα τη δεις εδώ.";
  @override
  String stekkerMinderDan(int watts) =>
      "Εδώ το σετ σου πρέπει να δίνει συνολικά λιγότερο από $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Το τηλέφωνό σου δεν μπόρεσε να διαβάσει τώρα το κλειδί του μετρητή σου. Δοκίμασε ξανά σε λίγο: η σύνδεση μένει όπως είναι.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Εδώ τα πάνελ δεν επιτρέπεται να συνδεθούν σε πρίζα με φις. Μόνο αδειούχος ηλεκτρολόγος μπορεί να τα συνδέσει μόνιμα.";
  @override
  String get stekkerRegelsOnbekend =>
      "Δεν γνωρίζουμε τους κανόνες για τα φωτοβολταϊκά μπαλκονιού στη χώρα σου. Πόσα watt επιτρέπονται και αν μπορείς να τα συνδέσεις εσύ στην πρίζα διαφέρει από χώρα σε χώρα. Έλεγξε τους τοπικούς κανόνες πριν τα συνδέσεις.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Έχει κωδικό το Shelly σου; Τότε η εφαρμογή δεν μπορεί να το διαβάσει προς το παρόν. Άφησε τον κωδικό ενεργό.";
  @override
  String get koppelStapHuawei =>
      "Ζήτησε από τον εγκαταστάτη να ενεργοποιήσει το Modbus TCP στο dongle ή στον μετατροπέα Huawei. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapSungrow =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει το Modbus TCP στο Sungrow WiNet-S σου, ή χρησιμοποίησε τη θύρα LAN του μετατροπέα. Γράψε εδώ τη διεύθυνση IP.";
  @override
  String get koppelStapOpenDtu =>
      "Άφησε ενεργή την ανάγνωση χωρίς κωδικό στις ρυθμίσεις ασφαλείας του OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Ενεργοποίησε την τοπική λειτουργία στην εφαρμογή AP EasyPower. Η εφαρμογή διαβάζει μέσω της θύρας 8050.";
  @override
  String get koppelStapMarstek =>
      "Ενεργοποίησε το Open API στην εφαρμογή Marstek. Αν δεν γίνεται, ρώτησε την υποστήριξη της Marstek. Γράψε εδώ τη διεύθυνση IP της μπαταρίας.";
  @override
  String get koppelStapHomey =>
      "Ενεργοποίησε το τοπικό API στις ρυθμίσεις του Energy Dongle στην εφαρμογή Homey. Εκεί φαίνεται και η διεύθυνση IP. Η εφαρμογή διαβάζει μόνο μετρητή χωρίς κρυπτογράφηση, όπως στην Ολλανδία και το Βέλγιο.";
  @override
  String get koppelStapSparky =>
      "Το τοπικό API είναι ενεργό από το firmware 95 (Flint: 105). Μπορείς να το ελέγξεις στην εφαρμογή Chargee: Profile → My House → Local API. Η εφαρμογή διαβάζει μόνο μετρητή χωρίς κρυπτογράφηση, όπως στην Ολλανδία και το Βέλγιο.";
  @override
  String get koppelStapSmartGateways =>
      "Σύνδεσε την πύλη στο wifi σου όπως λέει το εγχειρίδιο της Smart Gateways. Γράψε εδώ τη διεύθυνση IP της πύλης· τη βρίσκεις στο router σου. Η εφαρμογή διαβάζει τη θύρα 82.";
  @override
  String get koppelStapEcoTracker =>
      "Γράψε εδώ τη διεύθυνση IP του EcoTracker σου· τη βρίσκεις στο router σου. Δεν συνδέεται; Δες στην εφαρμογή everHome αν το Lokaler HTTP-Server είναι ενεργό.";
  @override
  String get aqKoppelStapAdres =>
      "Γράψε εδώ τη διεύθυνση IP αυτής της συσκευής· τη βρίσκεις στο router σου. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get aqKoppelStapGoEController =>
      "Στην εφαρμογή go-e, ενεργοποίησε το τοπικό HTTP API v2 του Controller σου. Γράψε εδώ τη διεύθυνση IP του Controller. Η εφαρμογή διαβάζει μόνο το δίκτυο και τα πάνελ.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Γράψε τη διεύθυνση IP του SmartEVSE σου. Η εφαρμογή διαβάζει τον μετρητή που στο μενού λέγεται EV METER· αν είναι στο Disabled, δεν υπάρχει ισχύς για ανάγνωση.";
  @override
  String aqKoppelMenu(String pad) =>
      "Στο μενού του κατασκευαστή: $pad. Σε άλλη γλώσσα το όνομα μπορεί να διαφέρει.";
  @override
  String get koppelStapEvcc =>
      "Γράψε εδώ τη διεύθυνση IP της συσκευής όπου τρέχει το evcc· τη βρίσκεις στο router σου. Η εφαρμογή διαβάζει από το evcc την μπαταρία του σπιτιού σου, τα πάνελ σου και τι φορτίζει τώρα ο φορτιστής σου, θύρα 7070. Δεν ελέγχει τίποτα. Αν το evcc έχει μετρητή δικτύου, η εφαρμογή διαβάζει και ό,τι μετράει αυτός.";
  @override
  String get koppelStapIammeter =>
      "Σύνδεσε το IAMMETER σου στο wifi σου. Γράψε εδώ τη διεύθυνση IP του· τη βρίσκεις στο router σου. Η εφαρμογή διαβάζει μόνο την ισχύ, χωρίς το cloud της IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "Στο IoTaWatt, δώσε στη σειρά της σύνδεσής σου με το δίκτυο το όνομα Grid και σε αυτή των πάνελ σου το όνομα Solar. Ενεργοποίησε το «Allow negative values» για το Grid, ώστε η εφαρμογή να βλέπει πότε δίνεις ρεύμα στο δίκτυο. Έχει κωδικό το IoTaWatt σου; Τότε η εφαρμογή δεν μπορεί να το διαβάσει προς το παρόν. Κράτα τον κωδικό.";
  @override
  String get koppelStapEchonet =>
      "Γράψε εδώ τη διεύθυνση IP του ελεγκτή HEMS, της μπαταρίας του σπιτιού σου ή του μετατροπέα σου· τη βρίσκεις στο router σου. Η εφαρμογή ρωτά μέσω ECHONET Lite τι κάνουν τώρα τα πάνελ σου, η μπαταρία του σπιτιού σου και ο μετρητής σου. Δεν ελέγχει τίποτα.";
  @override
  String get koppelStapAmsReader =>
      "Δώσε στο AMS reader σου σταθερή διεύθυνση στο router σου και γράψε εδώ αυτή τη διεύθυνση IP. Η εφαρμογή διαβάζει την ισχύ απευθείας από τη συσκευή, χωρίς cloud. Ο κωδικός στη συσκευή μπορεί να μείνει ενεργός.";
  @override
  String get koppelShellyKanalen =>
      "Άθροισμα όλων των καναλιών";
  @override
  String get koppelShellyKanalenHulp =>
      "Το Shelly σου έχει περισσότερα κανάλια. Μετρούν μαζί όλο το σπίτι; Ενεργοποίησέ το. Μετράει κάποιο κανάλι μόνο τα πάνελ ή μία συσκευή; Άφησέ το κλειστό.";
  @override
  String get koppelTekenOm =>
      "Αντιστροφή συν και πλην";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Μια αγορά ανήκει στον λογαριασμό Apple σου. Ένα μέλος του νοικοκυριού με δικό του λογαριασμό κάνει τη δική του αγορά.";
  @override
  String get koopAccountGoogle =>
      "Μια αγορά ανήκει στον λογαριασμό Google σου. Ένα μέλος του νοικοκυριού με δικό του λογαριασμό κάνει τη δική του αγορά.";
  @override
  String get geldTerugIos =>
      "Δεν σου άρεσε; Μπορείς να ζητήσεις επιστροφή χρημάτων από την Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Η δοκιμή δεν έχει ξεκινήσει · άνοιξε το SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Σύνδεσε τον μετρητή ή τον μετατροπέα σου (beta)';
  @override
  String get koppelProefUitleg =>
      'Νέο: η εφαρμογή μόνο διαβάζει, στο δικό σου wifi. Μια αναφορά δοκιμής μάς βοηθά.';
  @override
  String get koppelStuurVerslag =>
      'Αποστολή αναφοράς δοκιμής';
  @override
  String get koppelVerslagVraag =>
      'Λειτουργεί. Θέλεις να μας βοηθήσεις; Στείλε τη σύντομη αναφορά δοκιμής. Δεν περιέχει διεύθυνση ούτε σειριακό αριθμό.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (εκτίμηση)';
  @override
  String get heleDagUren => 'όλη μέρα';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Το ρεύμα σου είναι φθηνότερο σε σταθερές ώρες. Χωρίς την εφαρμογή, μια συσκευή συχνά λειτουργεί σε αυτές τις φθηνές ώρες. Γι’ αυτό δεν υπάρχει ποσό εδώ. Βάλε στις $instellingen → $stroomEnPrijs τις τιμές ανά kWh για τις ώρες σου· τότε η εφαρμογή υπολογίζει το ποσό.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Πάνελ κάτω από χιόνι";
  @override
  String get sneeuwUitleg =>
      "Σήμερα η εφαρμογή δεν υπολογίζει σε ήλιο. Η εφαρμογή αφήνει έξω αυτή τη μέρα όταν μαθαίνει πόσο δίνουν τα πάνελ σου.";
  @override
  String get sneeuwGezet =>
      "Πάνελ κάτω από χιόνι: σήμερα η εφαρμογή δεν υπολογίζει στον ήλιο.";
  @override
  String get buurDelen => "Πες το σε έναν γείτονα με πάνελ";
  @override
  String get buurTekst =>
      "Το SunMoment σου λέει πότε να βάζεις πλυντήριο ρούχων και πιάτων με το δικό σου ηλιακό ρεύμα.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Τώρα περισσεύουν $kw\u00A0kW.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Την προηγούμενη εβδομάδα: ${_plural(n, one: 'μία φορά', other: '$n φορές')} με τον δικό σου ήλιο.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Μετρητής";
  @override
  String get koppelGroepOmvormer =>
      "Μετατροπέας";
  @override
  String get koppelGroepBatterij =>
      "Μπαταρία";
  @override
  String get koppelBatterijViaOmvormer =>
      "Η μπαταρία σου είναι συνδεδεμένη στον μετατροπέα (π.χ. BYD); Τότε σύνδεσε τον μετατροπέα. Δείχνει και την μπαταρία.";
  @override
  String get koppelIpNakijken =>
      "Έλεγξε επίσης ότι η διεύθυνση IP είναι σωστή. Θα τη βρεις στο router ή στην εφαρμογή της συσκευής.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Δεν απαντά, ενώ η άλλη σου συσκευή απαντά. Είναι αναμμένη ή της έδωσε το router άλλη διεύθυνση IP;";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Προσοχή: σύμφωνα με το ρολόι της ίδιας της συσκευής, αυτή η μέτρηση είναι από τις $tijd. Παίρνει ακόμη δεδομένα η συσκευή και πάει σωστά το ρολόι της;";
  @override
  String get koppelPoortDicht =>
      "Η συσκευή είναι εκεί, αλλά δεν αφήνει την εφαρμογή να μπει. Η σύνδεση μάλλον είναι ακόμη απενεργοποιημένη.";
  @override
  String get koppelNacht =>
      "Τώρα είναι σκοτάδι. Κάποιοι μετατροπείς τότε κοιμούνται και δεν απαντούν. Δοκίμασε ξανά μέσα στη μέρα.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Για μετρητή P1 με το νέο API (v2). Πάτησε Δοκιμή. Μετά πάτησε το κουμπί του μετρητή P1 όταν το ζητήσει η εφαρμογή.";
  @override
  String get koppelDrukKnop =>
      "Πάτησε τώρα για λίγο το κουμπί του μετρητή P1. Η εφαρμογή περιμένει.";
  @override
  String get koppelKnopTeLaat =>
      "Δεν πατήθηκε το κουμπί. Πάτησε ξανά «Δοκιμή».";
  @override
  String get koppelCertFout =>
      "Αυτή η συσκευή δεν μπορεί να αποδείξει ότι είναι γνήσιος μετρητής HomeWizard. Η εφαρμογή δεν μιλά μαζί της.";
  @override
  String get koppelSleutelWeg =>
      "Η εφαρμογή δεν μπορεί πια να διαβάζει τον μετρητή σου. Πάτησε Δοκιμή και πάτησε ξανά το κουμπί.";
  @override
  String get koppelStapKostal =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει το Modbus/SunSpec (TCP) στον μετατροπέα KOSTAL σου. Γράψε εδώ τη διεύθυνση IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Περισσότερα για την αγορά";
  @override
  String get liveMinderZon =>
      "Τα πάνελ σου δίνουν τώρα λιγότερο από ό,τι αναμενόταν.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Ο μετατροπέας σου αναφέρει βλάβη. Δες στη δική του εφαρμογή ή κάλεσε τον εγκαταστάτη σου.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Τι θα έκανε μια μπαταρία σπιτιού;";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Με μπαταρία $size\u00A0kWh: περίπου ${oneOrRange(low, high)}\u00A0kWh την ημέρα από την μπαταρία για το σπίτι σου, τις επόμενες $n ημέρες.";
  @override
  String get batterijCheckGeen =>
      "Τις επόμενες ημέρες περισσεύει πολύ λίγος ήλιος για να φορτίσει μια μπαταρία.";
  @override
  String get batterijCheckUitleg =>
      "Εκτίμηση από την πρόγνωση του καιρού και την κατανάλωση με την οποία υπολογίζει η εφαρμογή (90% αξιοποιήσιμη, 89% απόδοση). Δεν είναι συμβουλή αγοράς και δεν λέει τίποτα για την απόσβεση.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Από τα χιλιόμετρα";
  @override
  String get autoKmVeld =>
      "Χιλιόμετρα ανάμεσα σε δύο φορτίσεις";
  @override
  String get autoVerbruikVeld =>
      "Κατανάλωση του αυτοκινήτου σου (kWh ανά 100\u00A0km, φαίνεται στην οθόνη του)";
  @override
  String get autoTweeAutos =>
      "Δύο αυτοκίνητα σε έναν φορτιστή; Πρόσθεσε όσα φορτίζουν μαζί.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Έτσι μοιάζει μια μέρα (παράδειγμα)";
  @override
  String get voorbeeldLabel =>
      "Παράδειγμα, όχι το σπίτι σου";
  @override
  String voorbeeldDag(String from, String to) =>
      "Μια ηλιόλουστη μέρα. Η καλύτερη ώρα για τις συσκευές σου είναι από $from έως $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: άναψέ το στις $at";
  @override
  String get voorbeeldUitleg =>
      "Έτσι μοιάζει το Σήμερα. Μετά τη ρύθμιση η εφαρμογή υπολογίζει με τον τόπο, τα πάνελ και τις συσκευές σου. Ποσά βλέπεις μόνο με τα δικά σου στοιχεία.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Έξυπνη πρίζα (Shelly)";
  @override
  String get stekkerUitleg =>
      "Άναψε μια συσκευή με πρίζα Shelly στο δικό σου wifi. Μόνο όταν πατάς το κουμπί, ποτέ μόνη της. Όχι για το στεγνωτήριο. Άφησε μια συσκευή να λειτουργεί μόνο όταν είναι ασφαλές. Λειτουργεί μόνο με συσκευή που μετά από διακοπή ρεύματος συνεχίζει μόνη της το πρόγραμμα που έχεις ήδη επιλέξει. Δοκίμασέ το πρώτα.";
  @override
  String stekkerAdres(String name) =>
      "Διεύθυνση της πρίζας για $name";
  @override
  String get stekkerKnop =>
      "Άναμμα από πρίζα";
  @override
  String get stekkerFout =>
      "Η πρίζα δεν απάντησε. Άναψε εσύ τη συσκευή.";
  @override
  String get stekkerWachtwoord =>
      "Κωδικός της πρίζας (μόνο αν έχεις ορίσει)";
  @override
  String get stekkerFoutWachtwoord =>
      "Η πρίζα ζητά κωδικό, ή ο κωδικός είναι λάθος. Άναψε εσύ τη συσκευή.";
  @override
  String get stekkerFoutGeweigerd =>
      "Η πρίζα αρνείται να ανάψει: προστατεύτηκε μόνη της (πολύ μεγάλη ισχύς, υπερθέρμανση ή σφάλμα τάσης). Η συσκευή δεν είναι αναμμένη.";
  @override
  String stekkerTimer(int minutes) =>
      "Η πρίζα είναι αναμμένη, αλλά ένας χρονοδιακόπτης στην πρίζα θα τη σβήσει μόνος του σε $minutes λεπτά. Αν το πρόγραμμά σου διαρκεί περισσότερο, απενεργοποίησε αυτόν τον χρονοδιακόπτη στην εφαρμογή Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Αυτή η πρίζα επικοινωνεί μόνο με ασφάλεια (HTTPS, όπως οι νέες Shelly). Η εφαρμογή δεν μπορεί ακόμη να το κάνει σε iPhone και iPad. Άναψε εσύ τη συσκευή.";
  @override
  String get stekkerFoutAnder =>
      "Σε αυτή τη διεύθυνση απαντά άλλη συσκευή από πριν. Δεν άναψε τίποτα. Αν είναι η νέα σου πρίζα, γράψε ξανά τη διεύθυνση.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Άλλος μετατροπέας SunSpec";
  @override
  String get koppelStapSma =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει το Modbus στον μετατροπέα SMA σου. Μετά η εφαρμογή διαβάζει χωρίς κωδικό. Γράψε εδώ τη διεύθυνση IP.";
  @override
  String get koppelStapSolarEdge =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει το Modbus TCP στον μετατροπέα SolarEdge σου· λειτουργεί μόνο με καλώδιο δικτύου. Μόνο μία συσκευή μπορεί να συνδεθεί κάθε φορά. Η εφαρμογή δοκιμάζει μόνη της τις θύρες 1502 και 502.";
  @override
  String get koppelStapSunSpec =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει το Modbus TCP (SunSpec). Πες του ότι η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapVictron =>
      "Στην οθόνη του Victron GX: Settings → Integrations → Modbus TCP Server → ενεργό. Επίλεξε μόνο ανάγνωση, αν μπορείς.";
  @override
  String get koppelStapZendure =>
      "Στην εφαρμογή Zendure πρόσθεσε HEMS και μετά κλείσ’ το ξανά. Έτσι ενεργοποιείται το τοπικό API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Έγινε: η μπαταρία σου είναι τώρα ${percent(pct)} γεμάτη.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Η μπαταρία σου θα γεμίσει γύρω στις $tijd· άναψε τις συσκευές μετά.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Σύνδεσε τον μετρητή ή τον μετατροπέα";
  @override
  String get koppelIntro =>
      "Έχεις έξυπνο μετρητή ή μετατροπέα στο wifi; Τότε η εφαρμογή δείχνει τι παράγεις πραγματικά τώρα. Μόνο ανάγνωση, μόνο στο σπίτι.";
  @override
  String get koppelZoeken =>
      "Αναζήτηση μετρητών που εμφανίζονται στο wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Ψάξε ξανά";
  @override
  String get koppelNietsGevonden =>
      "Κανένας μετρητής δεν εμφανίστηκε στο wifi. Οι περισσότερες μάρκες δεν το κάνουν: διάλεξε τη μάρκα σου παρακάτω.";
  @override
  String get koppelKiesMerk =>
      "Ή διάλεξε τη μάρκα σου";
  @override
  String get koppelIpAdres =>
      "Διεύθυνση IP";
  @override
  String get koppelIpHulp =>
      "Θα τη βρεις στην εφαρμογή του router ή στη μικρή οθόνη της συσκευής. Μοιάζει με 192.168.1.23.";
  @override
  String get koppelTest =>
      "Δοκιμή";
  @override
  String get koppelBewaar =>
      "Αποθήκευση";
  @override
  String get koppelOntkoppel =>
      "Αποσύνδεση";
  @override
  String koppelLaatstGezien(String tijd) =>
      "τελευταία φορά $tijd";
  @override
  String get koppelNogNietGezien =>
      "δεν έχει φανεί ακόμα";
  @override
  String koppelGeluktTerug(String kw) =>
      "Έγινε: ο μετρητής λέει ότι δίνεις τώρα $kw\u00A0kW στο δίκτυο.";
  @override
  String get koppelStapHomeAssistant =>
      "Στο Home Assistant, φτιάξε ένα token πρόσβασης μακράς διάρκειας στο προφίλ σου → Ασφάλεια και επικόλλησέ το παρακάτω. Γράψε τη διεύθυνση IP του Home Assistant σου (θύρα 8123). Η εφαρμογή διαβάζει το δίκτυο, τα πάνελ και την μπαταρία όπως τα ξέρει ο πίνακας Ενέργειας. Καλύτερα φτιάξε γι’ αυτό ξεχωριστό χρήστη χωρίς δικαιώματα διαχειριστή.";
  @override
  String get koppelStapYouless =>
      "Γράψε τη διεύθυνση IP του YouLess σου· τη βρίσκεις στο router σου. Η εφαρμογή διαβάζει την ισχύ από το ίδιο το YouLess, χωρίς cloud. Έχει κωδικό; Τότε η εφαρμογή δεν μπορεί να το διαβάσει, γιατί δεν κάνει σύνδεση με κωδικό. Άφησε τον κωδικό ενεργό.";
  @override
  String get koppelStapEsphome =>
      "Γράψε τη διεύθυνση IP του SlimmeLezer σου ή άλλου αναγνώστη P1 με ESPHome. Ο web server του ESPHome πρέπει να είναι ενεργός· στο SlimmeLezer είναι ενεργός από προεπιλογή. Η εφαρμογή διαβάζει μόνο την ισχύ.";
  @override
  String get koppelStapPowerfox =>
      "Γράψε τη διεύθυνση IP του poweropti σου και, παρακάτω, το ID συσκευής από την ετικέτα. Η τοπική σύνδεση λειτουργεί μόνο με την επί πληρωμή υπηρεσία powerfox PRO και firmware v2.02.07 ή νεότερο.";
  @override
  String get koppelStapWattwaechter =>
      "Γράψε τη διεύθυνση IP του WattWächter σου. Ενεργοποίησες την ασφάλεια API; Τότε επικόλλησε παρακάτω το token ανάγνωσης από Einstellungen → API-Sicherheit. Αν δεν δείχνει ισχύ, ξεκλείδωσε πρώτα το PIN του μετρητή σου.";
  @override
  String get koppelStapSmaMeter =>
      "Γράψε τη διεύθυνση IP του SMA Energy Meter ή του Sunny Home Manager σου. Ο μετρητής στέλνει μόνος του τις μετρήσεις του στο δίκτυό σου· το router πρέπει να αφήνει το multicast να περνά.";
  @override
  String get koppelStapFritz =>
      "Γράψε τη διεύθυνση IP του FRITZ!Box σου (συνήθως 192.168.178.1) και έναν χρήστη του FRITZ!Box με το δικαίωμα Smart Home· καλύτερα φτιάξε γι’ αυτό ξεχωριστό χρήστη. Η εφαρμογή διαβάζει μόνο ό,τι μετρά το FRITZ!Smart Energy 250 σου.";
  @override
  String get koppelStapTasmota =>
      "Γράψε τη διεύθυνση IP της συσκευής Tasmota σου. Για έξυπνη πρίζα, άφησε κενό το πεδίο Τιμή. Για αναγνώστη IR στον μετρητή, γράψε το όνομα από το script σου, για παράδειγμα SML.Power_curr. Αν έχει κωδικό web, συμπλήρωσέ τον.";
  @override
  String get koppelStapGoodwe =>
      "Ενεργοποίησε το Modbus TCP στην εφαρμογή SEMS+· ο μετατροπέας πρέπει να είναι συνδεδεμένος στο ίντερνετ. Αν δεν γίνεται, ζήτησέ το από τον εγκαταστάτη. Γράψε εδώ τη διεύθυνση IP του μετατροπέα σου. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapAnker =>
      "Στην εφαρμογή Anker, ενεργοποίησε το Modbus TCP στις ρυθμίσεις για τρίτους (Three-Party Control). Γράψε εδώ τη διεύθυνση IP του Solarbank ή του Smart Meter σου. Λειτουργεί με Solarbank Max, XE και 4 E5000 Pro, όχι με Solarbank 1, 2 ή 3.";
  @override
  String get koppelStapPeblar =>
      "Στην ιστοσελίδα του Peblar σου, φτιάξε ένα token για το τοπικό API στις προχωρημένες ρυθμίσεις και επικόλλησέ το παρακάτω. Γράψε εδώ τη διεύθυνση IP του φορτιστή. Firmware 1.6 ή νεότερο.";
  @override
  String get koppelStapGoE =>
      "Στην εφαρμογή go-e, ενεργοποίησε το τοπικό HTTP API v2. Γράψε εδώ τη διεύθυνση IP του φορτιστή σου. Η εφαρμογή διαβάζει μόνο αν φορτίζει το αυτοκίνητο και πόσο γρήγορα.";
  @override
  String get koppelStapNrgkick =>
      "Στην εφαρμογή NRGkick, ενεργοποίησε το τοπικό API. Γράψε εδώ τη διεύθυνση IP. Αν όρισες όνομα χρήστη και κωδικό για το API, συμπλήρωσέ τα.";
  @override
  String get koppelStapKebaP30 =>
      "Ζήτα από τον εγκαταστάτη να ενεργοποιήσει τη διεπαφή UDP με τον διακόπτη DIP DSW1.3 μέσα στον φορτιστή. Γράψε εδώ τη διεύθυνση IP. Μη χρησιμοποιείς ταυτόχρονα Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "Στην εφαρμογή KEBA eMobility, ενεργοποίησε το Modbus TCP. Γράψε εδώ τη διεύθυνση IP του φορτιστή σου. Μη χρησιμοποιείς ταυτόχρονα τη διεπαφή UDP.";
  @override
  String get koppelStapCfos =>
      "Γράψε τη διεύθυνση IP του cFos Power Brain σου. Αν η ιστοσελίδα έχει κωδικό, συμπλήρωσε χρήστη και κωδικό.";
  @override
  String get koppelStapWarp =>
      "Γράψε τη διεύθυνση IP του φορτιστή WARP σου. Η εφαρμογή διαβάζει τον ενσωματωμένο μετρητή του· ένας WARP χωρίς μετρητή δεν δίνει ισχύ.";
  @override
  String get koppelStapSessy =>
      "Γράψε τη διεύθυνση IP του Sessy σου και το όνομα χρήστη και τον κωδικό που είναι τυπωμένα στο dongle. Η εφαρμογή διαβάζει τη φόρτιση και την ισχύ της μπαταρίας.";
  @override
  String get koppelStapSessyP1 =>
      "Γράψε τη διεύθυνση IP του dongle Sessy P1 και το όνομα χρήστη και τον κωδικό που είναι τυπωμένα στο dongle. Η εφαρμογή διαβάζει τι παίρνεις από το δίκτυο και τι δίνεις σε αυτό.";
  @override
  String get koppelStapFenecon =>
      "Γράψε τη διεύθυνση IP του FEMS σου. Η διεπαφή ανάγνωσης περιλαμβάνεται στο FEMS. Άλλαξες τον κωδικό επισκέπτη; Τότε συμπλήρωσε παρακάτω τον νέο.";
  @override
  String get koppelStapIndevolt =>
      "Στην εφαρμογή Indevolt, ενεργοποίησε την τοπική διεπαφή (HTTP). Γράψε εδώ τη διεύθυνση IP της μπαταρίας σου.";
  @override
  String get koppelStapEcoflow =>
      "Ενεργοποίησε το Modbus TCP για το EcoFlow STREAM σου, όπως το περιγράφει η EcoFlow. Γράψε εδώ τη διεύθυνση IP της κύριας μονάδας του συστήματός σου. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapBluetti =>
      "Ενεργοποίησε το Modbus TCP στην ιστοσελίδα του BLUETTI σου. Γράψε εδώ τη διεύθυνση IP. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapBluettiMeter =>
      "Ενεργοποίησε το Modbus TCP στην ιστοσελίδα του BLUETTI S Meter σου. Γράψε εδώ τη διεύθυνση IP. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapHomevolt =>
      "Ζήτα από την υποστήριξη της Tibber να ενεργοποιήσει την τοπική διεπαφή του Homevolt σου. Μετά γράψε εδώ τη διεύθυνση IP και τον κωδικό της ιστοσελίδας του Homevolt σου.";
  @override
  String get koppelWaaromInstallateur =>
      "Γιατί μέσω του εγκαταστάτη;";
  @override
  String get koppelWaaromZo =>
      "Γιατί χρειάζεται;";
  @override
  String get koppelWaaromSma =>
      "Στην SMA το Modbus είναι απενεργοποιημένο από το εργοστάσιο. Ενεργοποιείται μόνο με σύνδεση εγκαταστάτη, στο ίδιο μενού με τις ρυθμίσεις δικτύου, που η SMA προστατεύει επιπλέον με τον κωδικό Grid Guard. Γι’ αυτό το κάνει ο εγκαταστάτης σου. Μετά η εφαρμογή διαβάζει χωρίς κωδικό.";
  @override
  String get koppelWaaromKostal =>
      "Το Modbus/SunSpec βρίσκεται στις προχωρημένες ρυθμίσεις του KOSTAL σου. Δεν είναι ανοιχτές στον ιδιοκτήτη: η σύνδεση ως εγκαταστάτης θέλει τον κωδικό σέρβις του εγκαταστάτη. Μετά η εφαρμογή διαβάζει χωρίς κωδικό.";
  @override
  String get koppelWaaromSolarEdge =>
      "Το Modbus TCP είναι απενεργοποιημένο από το εργοστάσιο. Ενεργοποιείται στο SolarEdge Go, την εφαρμογή για εγκαταστάτες, στο μενού θέσης σε λειτουργία του μετατροπέα. Γι’ αυτό το ζητάς από τον εγκαταστάτη σου.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Καλό να ξέρεις: ένας μετατροπέας SolarEdge δέχεται μόνο μία σύνδεση Modbus τη φορά, και μόνο με καλώδιο δικτύου. Αν μια μπαταρία στο σπίτι, ένας διαχειριστής ενέργειας, το evcc ή άλλη εφαρμογή τη χρησιμοποιεί ήδη, μόνο ένα από τα δύο μπορεί να συνδεθεί: η εφαρμογή ή εκείνο το σύστημα. Η εφαρμογή τότε λέει ότι δεν φτάνει τον μετατροπέα. Σε αυτή την περίπτωση σύνδεσε καλύτερα εκείνο το σύστημα (η εφαρμογή διαβάζει και το evcc και το Home Assistant) ή έναν ξεχωριστό μετρητή, π.χ. P1 ή Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Η θύρα 502 για Modbus TCP είναι απενεργοποιημένη από το εργοστάσιο στο WiNet-S, και η Sungrow συνιστά να ενεργοποιείς μόνο ό,τι χρειάζεται. Η Sungrow δεν λέει αν ο ιδιοκτήτης μπορεί να το κάνει μόνος του· ο εγκαταστάτης σου μπορεί.";
  @override
  String get koppelWaaromGoodwe =>
      "Το Modbus TCP ενεργοποιείται στην εφαρμογή SEMS+. Η GoodWe δεν λέει αν γίνεται με κανονικό λογαριασμό ιδιοκτήτη. Αν δεν τα καταφέρεις, μπορεί ο εγκαταστάτης σου. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelWaaromKebaP30 =>
      "Ο διακόπτης DIP είναι μέσα στον φορτιστή. Για να φτάσεις σε αυτόν πρέπει να ανοίξει το περίβλημα, και πίσω του υπάρχει τάση δικτύου. Είναι δουλειά για ηλεκτρολόγο: μην ανοίξεις εσύ τον φορτιστή.";
  @override
  String get koppelWaaromHomevolt =>
      "Η τοπική διεπαφή του Homevolt είναι απενεργοποιημένη από το εργοστάσιο. Μόνο η υποστήριξη της Tibber μπορεί να την ενεργοποιήσει· πρώτα ελέγχει αν γίνεται για την μπαταρία σου. Μετά ορίζεις εσύ κωδικό για την ιστοσελίδα του Homevolt σου.";
  @override
  String get koppelWaaromPowerfox =>
      "Η powerfox ανοίγει την τοπική διεπαφή του poweropti μόνο με την επί πληρωμή υπηρεσία PRO. Χωρίς PRO η εφαρμογή δεν μπορεί να διαβάσει το poweropti σου, ούτε με το σωστό ID συσκευής.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Η εφαρμογή μόνο διαβάζει. Με token από ξεχωριστό χρήστη χωρίς δικαιώματα διαχειριστή, η εφαρμογή δεν παίρνει περισσότερη πρόσβαση απ’ όση χρειάζεται. Αν θέλεις να σταματήσεις, σβήσε αυτό το token ή αυτόν τον χρήστη στο Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Λέει στην εφαρμογή τι δίνεις τώρα στο δίκτυο ή τι παίρνεις από αυτό.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Λέει στην εφαρμογή τι παράγουν τώρα τα πάνελ σου.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Λέει στην εφαρμογή πόσο γεμάτη είναι η μπαταρία σου.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Λέει στην εφαρμογή αν το αυτοκίνητό σου φορτίζει τώρα.";
  @override
  String get koppelZoekMerk =>
      "Ψάξε τη μάρκα σου";
  @override
  String get koppelZoekGeen =>
      "Δεν βρέθηκε μάρκα.";
  @override
  String get koppelZoekViaHub =>
      "Δεν είναι η μάρκα σου στη λίστα; Αν χρησιμοποιείς evcc ή Home Assistant, σύνδεσε καλύτερα αυτό: διαβάζουν πολλές άλλες μάρκες.";
  @override
  String get koppelGHomeWizardVraag =>
      "Έχεις μετρητή HomeWizard ή Energy Socket;";
  @override
  String get koppelGHomeWizardUitleg =>
      "Η εφαρμογή δεν μπορεί να διαβάσει απευθείας συσκευές HomeWizard. Διαβάζεις ήδη το HomeWizard σου στο δικό σου Home Assistant ή evcc; Τότε σύνδεσε αυτό: η εφαρμογή διαβάζει εκεί τον μετρητή σου.";
  @override
  String get koppelGHomeWizardAndere =>
      "Ή σύνδεσε άλλον αναγνώστη P1 που γνωρίζει η εφαρμογή:";
  @override
  String get koppelKlaarToken =>
      "Έχε έτοιμα: τη διεύθυνση IP και ένα token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Έχε έτοιμα: τη διεύθυνση IP και τον κωδικό.";
  @override
  String get koppelKlaarLogin =>
      "Έχε έτοιμα: τη διεύθυνση IP, το όνομα χρήστη και τον κωδικό.";
  @override
  String get koppelKlaarApparaatId =>
      "Έχε έτοιμα: τη διεύθυνση IP και το ID συσκευής από την ετικέτα.";
  @override
  String get koppelVraagModbusAan =>
      "Ρώτα τον εγκαταστάτη σου αν το Modbus TCP είναι ενεργό.";
  @override
  String get koppelSolarEdgeBezet =>
      "Χρησιμοποιεί ήδη άλλο σύστημα τη σύνδεση Modbus; Το SolarEdge σου δέχεται μόνο μία τη φορά, και μόνο με καλώδιο δικτύου.";
  @override
  String get koppelStapKostalKsem =>
      "Στην ιστοσελίδα του KOSTAL Smart Energy Meter σου, ενεργοποίησε το «TCP Slave» για το Modbus και αποθήκευσε τις ρυθμίσεις. Αν δεν τα καταφέρεις, ρώτα τον εγκαταστάτη σου. Γράψε εδώ τη διεύθυνση IP του KSEM σου. Η εφαρμογή μόνο διαβάζει. Άφησε την κρυπτογράφηση (TLS) του Modbus απενεργοποιημένη· η εφαρμογή διαβάζει στη θύρα 502.";
  @override
  String get koppelStapNeurio =>
      "Γράψε τη διεύθυνση IP του αισθητήρα Neurio ή του Generac PWRview σου· τη βρίσκεις στο router σου. Η εφαρμογή διαβάζει τον αισθητήρα στο δικό σου δίκτυο, χωρίς λογαριασμό.";
  @override
  String get koppelStapSolakon =>
      "Το Solakon ONE σου πρέπει να είναι στο δίκτυό σου, με ενεργό το Modbus TCP. Γράψε εδώ τη διεύθυνση IP του· τη βρίσκεις στο router σου. Η εφαρμογή βλέπει το ηλεκτρικό δίκτυο μόνο αν είναι συνδεδεμένος μετρητής της Solakon. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapSunEnergyXt =>
      "Στην εφαρμογή SunEnergyXT, ενεργοποίησε την τοπική λειτουργία της μπαταρίας σου. Γράψε εδώ τη διεύθυνση IP της μπαταρίας σου· τη βρίσκεις στην εφαρμογή SunEnergyXT. Η εφαρμογή μόνο ακούει και δεν στέλνει τίποτα στην μπαταρία. Μια δοκιμή μπορεί να κρατήσει έως 11 δευτερόλεπτα. Όσο η τοπική λειτουργία είναι ενεργή, η εφαρμογή SunEnergyXT δεν μπορεί να ελέγξει την μπαταρία και οι αλλαγές στρατηγικής μέσω cloud είναι μπλοκαρισμένες. Απενεργοποίησε ξανά την τοπική λειτουργία για να το αναιρέσεις.";
  @override
  String get koppelLoginFout =>
      "Η συσκευή δεν δέχεται τον κωδικό ή το token. Έλεγξέ τον, γράψε τον ξανά και πάτησε Δοκιμή.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Το FRITZ!Box σου μπλοκάρει τις συνδέσεις για λίγο μετά από λάθος κωδικό. Περίμενε λίγα λεπτά, έλεγξε τον κωδικό και πάτησε Δοκιμή.";
  @override
  String get koppelFritzStrooilicht =>
      "Το FRITZ!Smart Energy 250 βλέπει διάχυτο φως. Έλεγξε ότι κάθεται ίσια και σταθερά στην οπτική θύρα του μετρητή.";
  @override
  String get koppelFritzGeenWaarden =>
      "Το FRITZ!Smart Energy 250 δεν παίρνει τώρα τιμές από τον μετρητή σου. Είναι στην οπτική θύρα του μετρητή; Δοκίμασε ξανά σε ένα λεπτό.";
  @override
  String get koppelSolakonMeter =>
      "Συνδεδεμένος μετρητής Solakon ή αμπεροτσιμπίδα";
  @override
  String get koppelStekkerVraag =>
      "Τι είναι συνδεδεμένο σε αυτή την πρίζα; Η εφαρμογή χρησιμοποιεί μια πρίζα μόνο για πάνελ μπαλκονιού, ποτέ ως τη σύνδεσή σου με το δίκτυο.";
  @override
  String get koppelStekkerBalkon =>
      "Πάνελ μπαλκονιού";
  @override
  String get koppelStekkerAnders =>
      "Κάτι άλλο";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Καλό να ξέρεις: όσο η τοπική λειτουργία είναι ενεργή, δεν μπορείς πια να ελέγχεις την μπαταρία με την εφαρμογή SunEnergyXT. Αν απενεργοποιήσεις ξανά την τοπική λειτουργία, μπορείς πάλι, αλλά τότε αυτή η εφαρμογή δεν μπορεί πια να διαβάσει την μπαταρία.";
  @override
  String get koppelStapMennekes =>
      "Ζήτα από τον εγκαταστάτη σου να ενεργοποιήσει στον φορτιστή σου τον διακομιστή Modbus TCP για συστήματα διαχείρισης ενέργειας. Γράψε εδώ τη διεύθυνση IP του φορτιστή σου. Λειτουργεί με AMTRON 4You 500 και 4Business 700. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelWaaromMennekes =>
      "Σύμφωνα με τον σύντομο οδηγό της MENNEKES, μόνο ένας εξειδικευμένος ηλεκτρολόγος επιτρέπεται να ενεργοποιήσει τον διακομιστή Modbus TCP στον φορτιστή. Γι’ αυτό το ζητάς από τον εγκαταστάτη σου.";
  @override
  String get koppelStapSolarAssistant =>
      "Το τοπικό API του SolarAssistant χρειάζεται τοπικό κωδικό: όρισέ τον στο «Configuration → Configure local access». Γράψε εδώ τη διεύθυνση IP του SolarAssistant σου και επικόλλησε παρακάτω ένα token από το SolarAssistant σου. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelStapSunStrong =>
      "Γράψε εδώ τη διεύθυνση IP του PVS5 ή PVS6 σου· τη βρίσκεις στο router σου. Γράψε παρακάτω τον σειριακό αριθμό του PVS σου· υπάρχει στην εφαρμογή SunStrong Connect ή στην ετικέτα. Χρειάζεται firmware 2025.06 ή νεότερο σε PVS6, 2025.11 ή νεότερο σε PVS5. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelWaaromSunStrong =>
      "Η SunStrong φτιάχνει τον κωδικό του τοπικού API του PVS σου από τον σειριακό αριθμό. Η εφαρμογή τον υπολογίζει μόνη της από τον σειριακό αριθμό και δεν τον δείχνει ποτέ. Μόνο αυτός ο κωδικός μένει σε αυτό το τηλέφωνο, στον ασφαλή χώρο αποθήκευσης· ο σειριακός αριθμός όχι.";
  @override
  String get koppelStapBosch =>
      "Λειτουργεί με το K 40 RF (MX400) των Bosch, Buderus και IVT, firmware 15.00.01 ή νεότερο. Γράψε εδώ τη διεύθυνση IP της πύλης· τη βρίσκεις στο router σου. Γράψε παρακάτω τα Login και Pass από την ετικέτα της πύλης. Πάτησε ταυτόχρονα για 1 δευτερόλεπτο τα κουμπιά WLAN και Wireless της πύλης (τα λαμπάκια αναβοσβήνουν μπλε) και πάτησε «Δοκιμή» μέσα σε 5 λεπτά. Η εφαρμογή μόνο διαβάζει.";
  @override
  String get koppelWaaromBosch =>
      "Η Bosch ζητά μία φορά τα Login και Pass από την ετικέτα και ένα πάτημα στα κουμπιά: έτσι δείχνεις ότι έχεις πρόσβαση στην πύλη. Η εφαρμογή χρησιμοποιεί τον κωδικό της ετικέτας μία φορά για να πάρει ένα token και δεν τον αποθηκεύει. Μόνο το token μένει σε αυτό το τηλέφωνο, στον ασφαλή χώρο αποθήκευσης.";
  @override
  String get koppelKlaarSerienummer =>
      "Έχε έτοιμα: τη διεύθυνση IP και τον σειριακό αριθμό του PVS σου.";
  @override
  String get koppelKlaarLabel =>
      "Έχε έτοιμα: τη διεύθυνση IP και τα Login και Pass από την ετικέτα της πύλης. Θα πατήσεις επίσης δύο κουμπιά της πύλης.";
  @override
  String get koppelSerienummer =>
      "Σειριακός αριθμός";
  @override
  String get koppelLabelLogin =>
      "Login (ετικέτα)";
  @override
  String get koppelLabelPass =>
      "Pass (ετικέτα)";
  @override
  String get koppelDrukKnoppen =>
      "Πάτησε τώρα ταυτόχρονα για 1 δευτερόλεπτο τα κουμπιά WLAN και Wireless της πύλης σου. Η εφαρμογή περιμένει.";
  @override
  String get koppelKnoppenTeLaat =>
      "Δεν πατήθηκαν τα κουμπιά. Πάτησε ξανά «Δοκιμή».";
  @override
  String get koppelCertAnders =>
      "Αυτή η συσκευή δείχνει διαφορετικό πιστοποιητικό από την πρώτη φορά. Γι’ αυτό η εφαρμογή δεν συνδέεται μαζί της. Άλλαξες τη συσκευή; Αποσύνδεσέ την και σύνδεσέ την ξανά.";
  @override
  String get koppelGroepWarmtepomp =>
      "Αντλία θερμότητας";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Λέει στην εφαρμογή πόσο καταναλώνει τώρα η αντλία θερμότητας και πόσο ζεστός είναι ο θερμοσίφωνας.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Έγινε: η αντλία θερμότητας καταναλώνει τώρα $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Έγινε: το νερό στον θερμοσίφωνά σου είναι τώρα $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Μέσω διαδικτύου, με το δικό σου κλειδί";
  @override
  String get koppelGroepCloudUitleg =>
      "Για μάρκες που η εφαρμογή δεν μπορεί να διαβάσει στο wifi σου, ή όταν αυτό δεν πετυχαίνει. Το κλειδί το φτιάχνεις εσύ στον λογαριασμό σου στη μάρκα.";
  @override
  String get koppelWerktViaInternet =>
      "Λειτουργεί μέσω διαδικτύου: η εφαρμογή διαβάζει τον διακομιστή της μάρκας, όχι τη συσκευή στο wifi σου.";
  @override
  String get koppelStapFoxEss =>
      "Συνδέσου στο Fox ESS Cloud. Στο προσωπικό σου κέντρο, στη διαχείριση API, δημιούργησε ένα κλειδί API. Διάλεξε παρακάτω τον διακομιστή όπου συνδέεσαι και επικόλλησε το κλειδί. Η εφαρμογή μόνο διαβάζει, το πολύ μία φορά το λεπτό.";
  @override
  String get koppelStapSenec =>
      "Συνδέσου στο developer.senec.com με τον λογαριασμό σου SENEC. Κάνε εκεί συνδρομή σε ένα προϊόν· έτσι παίρνεις ένα κλειδί συνδρομής. Επικόλλησέ το παρακάτω. Η εφαρμογή μόνο διαβάζει, το πολύ μία φορά το λεπτό.";
  @override
  String get koppelStapVictronVrm =>
      "Δεν πετυχαίνει η σύνδεση με το GX σου στο wifi, ή δεν είσαι σπίτι; Τότε φτιάξε ένα access token στο VRM και επικόλλησέ το παρακάτω. Η εφαρμογή μόνο διαβάζει, το πολύ μία φορά το λεπτό.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Τα δεδομένα πηγαίνουν από τον διακομιστή της $merk κατευθείαν σε αυτό το τηλέφωνο, με το δικό σου κλειδί. Δεν υπάρχει κανένας δικός μας διακομιστής ενδιάμεσα. Το κλειδί μένει μόνο σε αυτό το τηλέφωνο, στον ασφαλή χώρο αποθήκευσής του. Θέλεις να σταματήσεις; Αποσύνδεσε εδώ ή σβήσε το κλειδί στον λογαριασμό σου στη $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Έχε έτοιμο: ένα κλειδί που φτιάχνεις εσύ στον λογαριασμό σου στη $merk.";
  @override
  String get koppelCloudSleutel =>
      "Το δικό σου κλειδί";
  @override
  String get koppelKiesInstallatie =>
      "Έχεις περισσότερες από μία εγκαταστάσεις στο VRM. Διάλεξε παρακάτω ποια θα διαβάζει η εφαρμογή· δοκιμάζεται αμέσως.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Το κλειδί δεν λειτουργεί (πια). Φτιάξε ένα καινούργιο στον λογαριασμό σου στη $merk, επικόλλησέ το εδώ και πάτησε Δοκιμή.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "Το $oud αντικαθίσταται από το $nieuw. Η εφαρμογή διαβάζει μία συσκευή από κάθε είδος.";
  @override
  String get koppelAdresKloptNiet =>
      "Αυτή η διεύθυνση δεν είναι σωστή. Μοιάζει με 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Το κλειδί σου λειτουργεί, αλλά στον λογαριασμό σου στη $merk δεν υπάρχει σύστημα. Φτιάξε το κλειδί στον λογαριασμό στον οποίο ανήκει η εγκατάστασή σου.";
  @override
  String get koppelFoxServerNakijken =>
      "Διάλεξες παραπάνω τον διακομιστή στον οποίο συνδέεσαι;";
  @override
  String get koppelViaInternetKort =>
      "μέσω διαδικτύου";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Το κλειδί σβήστηκε από αυτό το τηλέφωνο. Διάγραψέ το και στον λογαριασμό σου στη $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Αποσύνδεση;";
  @override
  String get koppelOntkoppelUitleg =>
      "Η εφαρμογή σταματά να διαβάζει και σβήνει το κλειδί ή τον κωδικό από αυτό το τηλέφωνο. Μπορείς να συνδέσεις ξανά αργότερα.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Η εφαρμογή σταματά να διαβάζει. Μπορείς να συνδέσεις ξανά αργότερα.";
  @override
  String get koppelToonSleutel =>
      "Εμφάνιση κειμένου";
  @override
  String get koppelVerbergSleutel =>
      "Απόκρυψη κειμένου";
  @override
  String get koppelOpslaanVraag =>
      "Η δοκιμή πέτυχε. Θέλεις να αποθηκεύσεις αυτή τη συσκευή πριν γυρίσεις πίσω;";
  @override
  String koppelGekoppeld(String label) =>
      "Συνδέθηκε: $label. Η εφαρμογή δείχνει τώρα τις πραγματικές σου μετρήσεις.";
  @override
  String get koppelTestBezig =>
      "Δοκιμή σε εξέλιξη…";
  @override
  String get koppelNietOpIphone =>
      "Αυτή η μάρκα δεν λειτουργεί ακόμη σε iPhone. Η εφαρμογή δεν τη διαβάζει εδώ.";
  @override
  String get koppelIntroCloud =>
      "Σύνδεσε τον μετρητή, τον μετατροπέα, την μπαταρία, τον φορτιστή αυτοκινήτου ή την αντλία θερμότητας. Τότε η εφαρμογή δείχνει τι παράγεις και τι καταναλώνεις πραγματικά τώρα. Η εφαρμογή μόνο διαβάζει: τις περισσότερες μάρκες στο δικό σου wifi, λίγες μέσω διαδικτύου με το δικό σου κλειδί.";
  @override
  String get koppelProefUitlegCloud =>
      "Νέο: η εφαρμογή μόνο διαβάζει, στο δικό σου wifi ή μέσω διαδικτύου με το δικό σου κλειδί. Μια αναφορά δοκιμής μάς βοηθά.";
  @override
  String get koppelSerienummerKort =>
      "Γράψε ολόκληρο τον σειριακό αριθμό του PVS σου, όπως στην ετικέτα.";
  @override
  String get koppelGekoppeldKort =>
      "συνδεδεμένο";
  @override
  String koppelGeluktWatt(String w) =>
      "Έγινε: ο μετρητής δείχνει τώρα $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Μάρκες που βρέθηκαν: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Ο διακομιστής της μάρκας δεν απαντά τώρα. Έχεις διαδίκτυο; Δοκίμασε ξανά σε λίγα λεπτά.";
  @override
  String get onlineApparaatCloud =>
      "Η συνδεδεμένη συσκευή σου, μέσω του διακομιστή της μάρκας";
  @override
  String get onlineStuurtSleutel =>
      "Στάλθηκε: το δικό σου κλειδί για εκείνη τη μάρκα. Επιστροφή: οι μετρήσεις της συσκευής σου.";
  @override
  String get eigenPrijsTitel =>
      "Η δική σου τιμή ρεύματος";
  @override
  String get eigenPrijsNiet =>
      "Με τον δικό σου λογαριασμό Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Έχεις δυναμικό συμβόλαιο με την Tibber; Τότε συνδέσου με τον δικό σου λογαριασμό Tibber. Η εφαρμογή σχεδιάζει τότε με τη δική σου τιμή ανά τέταρτο, με όλα μέσα. Είναι έκδοση beta, μόνο σε δοκιμαστικές εκδόσεις.";
  @override
  String get eigenPrijsWaarom =>
      "Γιατί;";
  @override
  String get eigenPrijsWaaromTekst =>
      "Οι τιμές πηγαίνουν από την Tibber κατευθείαν σε αυτό το τηλέφωνο. Δεν υπάρχει κανένας δικός μας διακομιστής ενδιάμεσα. Τα στοιχεία σύνδεσής σου μένουν κρυπτογραφημένα σε αυτό το τηλέφωνο. Θέλεις να σταματήσεις; Πάτησε εδώ Αποσύνδεση: η εφαρμογή διαγράφει τότε τα στοιχεία σύνδεσης και τις τιμές σου. Αν ενεργοποιήσεις το κρυπτογραφημένο αντίγραφο ασφαλείας των κλειδιών σύνδεσης, τα στοιχεία σύνδεσής σου μπαίνουν στο αντίγραφο, κρυπτογραφημένα με τη φράση πρόσβασής σου. Την άδειά σου την ανακαλείς πλήρως στον λογαριασμό σου στην Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Σύνδεση στην Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Μετά τη σύνδεση καταλήγεις σε μια σελίδα του SunMoment. Αντίγραψε τη διεύθυνση αυτής της σελίδας και επικόλλησε την εδώ.";
  @override
  String get eigenPrijsPlakVeld =>
      "Διεύθυνση μετά τη σύνδεση";
  @override
  String get eigenPrijsKoppel =>
      "Σύνδεση";
  @override
  String get eigenPrijsGekoppeld =>
      "Συνδέθηκε. Η εφαρμογή σχεδιάζει με τη δική σου τιμή.";
  @override
  String get eigenPrijsBron =>
      "Πηγή: Tibber (το δικό σου συμβόλαιο)";
  @override
  String get eigenPrijsOntkoppel =>
      "Αποσύνδεση";
  @override
  String get eigenPrijsOpnieuw =>
      "Συνδέσου ξανά στην Tibber για να συνεχίσεις να χρησιμοποιείς τη δική σου τιμή.";
  @override
  String get eigenPrijsFout =>
      "Η σύνδεση δεν πέτυχε. Συνδέσου ξανά και επικόλλησε τη νέα διεύθυνση.";
  @override
  String get eigenPrijsKiesHuis =>
      "Ποιο σπίτι;";
  @override
  String get eigenPrijsGeenHuis =>
      "Δεν υπάρχει κανένα σπίτι στον λογαριασμό σου Tibber.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Η δική σου τιμή είναι κάτω από το μηδέν ${isToday ? "σήμερα" : "αύριο"} από τις $van έως τις $tot: τότε πληρώνεσαι για το ρεύμα που χρησιμοποιείς. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τότε.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Η δική σου τιμή είναι τώρα κάτω από το μηδέν, έως τις $tot: πληρώνεσαι για το ρεύμα που χρησιμοποιείς. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τώρα.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Οι τιμές σου είναι γνωστές έως $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Οι σημερινές τιμές σου είναι γνωστές. Οι αυριανές έρχονται συνήθως μέσα στο απόγευμα.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Οι τιμές σου για σήμερα και αύριο είναι γνωστές.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Δεν έχουν έρθει ακόμα τιμές από την Tibber. Η εφαρμογή θα ξαναδοκιμάσει αργότερα.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Η τιμή σου στην Tibber είναι σε $munt. Η εφαρμογή δεν υποστηρίζει ακόμα αυτό το νόμισμα, οπότε σχεδιάζει χωρίς τη δική σου τιμή.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Η τιμή σου στην Tibber είναι σε $munt, αλλά η εφαρμογή υπολογίζει εδώ σε $hier. Γι’ αυτό σχεδιάζει χωρίς τη δική σου τιμή.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Αυτή δεν είναι η διεύθυνση μετά τη σύνδεση. Αντίγραψε τη διεύθυνση της σελίδας του SunMoment και επικόλλησε την εδώ.";
  @override
  String get eigenPrijsGeweigerd =>
      "Δεν έδωσες άδεια στην Tibber. Δεν συνδέθηκε τίποτα.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Η Tibber δεν είναι διαθέσιμη τώρα. Δοκίμασε ξανά σε λίγο με την ίδια διεύθυνση.";
  @override
  String get eigenPrijsPlakken =>
      "Επικόλληση";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Αποσύνδεση;";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Η εφαρμογή διαγράφει τα στοιχεία σύνδεσής σου στην Tibber και τις τιμές σου σε αυτό το τηλέφωνο. Μετά σχεδιάζει ξανά χωρίς τη δική σου τιμή.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Με τις τιμές από $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Πηγή: $bron (στο σπίτι σου)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Σχεδιασμός με τις τιμές από $bron";
  @override
  String get thuisPrijsVoor =>
      "Η εφαρμογή σχεδιάζει τότε με αυτές τις τιμές, όχι με τις τιμές ανά ώρα που παίρνει μόνη της.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Η εφαρμογή διαβάζει τις τιμές ρεύματος στο δικό σου wifi, απευθείας από $bron. Μένουν σε αυτό το τηλέφωνο. Η εφαρμογή παίρνει την τιμή όπως τη δίνει το $bron. Δεν περιλαμβάνει φόρους και προσαύξηση; Τότε λείπουν και από τα ποσά στην εφαρμογή.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Η εφαρμογή ζητά τις τιμές από $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "Το $bron δεν δίνει τιμές. Ρύθμισε πρώτα εκεί την τιμή του ρεύματός σου.";
  @override
  String thuisPrijsVast(String bron) =>
      "Στο $bron η τιμή είναι ίδια όλη τη μέρα. Για την τιμή δεν έχει λοιπόν σημασία πότε ανάβεις κάτι.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "Το $bron ζητά κωδικό. Έτσι η εφαρμογή δεν μπορεί να διαβάσει τις τιμές.";
  @override
  String thuisPrijsBereik(String bron) =>
      "Το $bron δεν είναι διαθέσιμο τώρα. Η εφαρμογή μπορεί να διαβάσει τις τιμές μόνο στο σπίτι, στο δικό σου wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Η εφαρμογή δεν μπορεί να διαβάσει την απάντηση από $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "Το $bron δίνει τις τιμές σε $munt. Με αυτό το νόμισμα η εφαρμογή δεν μπορεί να σχεδιάσει.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "Το $bron δίνει τις τιμές σε $munt, αλλά η εφαρμογή υπολογίζει εδώ σε $hier. Δες αν το νόμισμα στο $bron είναι σωστό.";
  @override
  String get thuisPrijsDagNiet =>
      "Οι τιμές αυτής της μέρας δεν είναι ακόμα σε αυτό το τηλέφωνο.";
  @override
  String get thuisPrijsOpen =>
      "Άνοιξε την εφαρμογή στο σπίτι, στο δικό σου wifi. Τότε τις παίρνει.";
  @override
  String get onlineEigenPrijs =>
      "Η δική σου τιμή ρεύματος, στην Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Στάλθηκαν: τα δικά σου στοιχεία σύνδεσης στην Tibber. Επιστράφηκαν: οι δικές σου τιμές.";
  @override
  String get onlineViaInternet =>
      "Μια συσκευή που σύνδεσες μέσω διαδικτύου, με το δικό σου κλειδί, εμφανίζεται σε αυτή τη λίστα.";
  @override
  String get koppelGroepLaadpaal =>
      "Φορτιστής";
  @override
  String koppelGeluktLaden(String kw) =>
      "Έγινε: ο φορτιστής σου φορτίζει τώρα με $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Μένει μόνο σε αυτό το τηλέφωνο, στον ασφαλή χώρο αποθήκευσής του.";
  @override
  String get koppelApparaatId =>
      "ID συσκευής";
  @override
  String get koppelWachtwoord =>
      "Κωδικός";
  @override
  String get koppelWachtwoordAlsAan =>
      "Κωδικός (μόνο αν είναι ενεργός)";
  @override
  String get koppelGebruiker =>
      "Όνομα χρήστη";
  @override
  String get koppelMeetwaarde =>
      "Τιμή";
  @override
  String get koppelMeetwaardeHulp =>
      "Κενό για έξυπνη πρίζα. Για αναγνώστη μετρητή, για παράδειγμα SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Συμπλήρωσε πρώτα το κλειδί ή τον κωδικό.";
  @override
  String koppelGeluktAf(String kw) =>
      "Έγινε: ο μετρητής λέει ότι παίρνεις τώρα $kw\u00A0kW από το δίκτυο.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Έγινε: ο μετατροπέας λέει ότι τα πάνελ δίνουν τώρα $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Έγινε: η συσκευή απαντά.";
  @override
  String get koppelStapHomeWizard =>
      "Άνοιξε το τοπικό API του μετρητή P1 στην εφαρμογή HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Έχεις Fronius GEN24; Άνοιξε την ιστοσελίδα του μετατροπέα, πήγαινε στο Επικοινωνία → Solar API και ενεργοποίησέ το. Αν δεν γίνεται, ρώτα τον εγκαταστάτη.";
  @override
  String get koppelApiUit =>
      "Το τοπικό API είναι ακόμα κλειστό.";
  @override
  String get koppelNietBereikbaar =>
      "Δεν απαντά. Είσαι σπίτι, στο wifi σου;";
  @override
  String get koppelToestemming =>
      "Μπορεί η εφαρμογή να χρησιμοποιεί το οικιακό σου δίκτυο; Άνοιξε το Τοπικό δίκτυο στις Ρυθμίσεις → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Η συσκευή δίνει απάντηση που η εφαρμογή δεν γνωρίζει. Είναι σωστή η μάρκα που διάλεξες; Τότε στείλε μας την αναφορά δοκιμής παρακάτω.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Αυτή η συσκευή ζητά κωδικό. Η εφαρμογή δεν συνδέεται με κωδικό, οπότε δεν μπορεί να τη διαβάσει προς το παρόν.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Αυτή η συσκευή ζητά κωδικό ή token. Συμπλήρωσέ τον παρακάτω και πάτησε ξανά Δοκιμή.';
  @override
  String get amKoppelBezet =>
      'Η συσκευή απαντά, αλλά άλλες εφαρμογές τη διαβάζουν αυτή τη στιγμή. Δοκίμασε ξανά σε ένα λεπτό.';
  @override
  String get amKoppelMeterPin =>
      'Το WattWächter σου δεν παίρνει ακόμη τιμή ισχύος από τον μετρητή σου. Είναι στην οπτική θύρα του μετρητή; Αν δεν δίνει ακόμη τίποτα, ξεκλείδωσε πρώτα το PIN του μετρητή σου.';
  @override
  String get amKoppelEsphomeNamen =>
      'Ο αναγνώστης ESPHome σου δεν έχει αισθητήρες με τα ονόματα «Power Consumed» και «Power Produced». Η εφαρμογή διαβάζει μόνο αυτά τα ονόματα, όπως τα έχει το SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Δεν δουλεύει με το όνομα; Τότε γράψε τη διεύθυνση IP· θα τη βρεις στο router σου.';
  @override
  String get amKoppelShellyGeenEm =>
      'Αυτό το Shelly δεν έχει μετρητή ενέργειας που διαβάζει η εφαρμογή. Η εφαρμογή διαβάζει Shelly EM, 3EM, Pro 3EM, Pro EM ή EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Η συσκευή απαντά, αλλά τώρα δεν παίρνει δεδομένα από τον μετρητή σου. Είναι σωστά στη θύρα του μετρητή; Δοκίμασε ξανά σε ένα λεπτό.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Το Home Assistant απαντά, αλλά ο πίνακας Ενέργειας δεν ξέρει ακόμη δίκτυο, πάνελ ή μπαταρία. Ρύθμισέ τα εκεί και πάτησε ξανά Δοκιμή.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Η εφαρμογή δεν βρίσκει αυτή την τιμή στη συσκευή Tasmota σου. Η συσκευή δίνει: $paden. Γράψε μία από αυτές στο πεδίο Τιμή.';
  @override
  String get koppelGeenThuisAdres =>
      "Αυτή δεν είναι διεύθυνση του δικού σου wifi. Η εφαρμογή δεν στέλνει τίποτα εκεί.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Οικιακές συσκευές μέσω Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Για Bosch, Siemens, Neff, Gaggenau και Constructa. Η εφαρμογή βλέπει πότε τελειώνει το πλυντήριο, το στεγνωτήριο ή το πλυντήριο πιάτων σου.";
  @override
  String get hcWaarom =>
      "Συνδέεσαι στη σελίδα της Home Connect, στον browser σου. Η εφαρμογή δεν βλέπει ποτέ τον κωδικό σου. Το κλειδί μένει σε αυτό το τηλέφωνο. Μόνο αν ενεργοποιήσεις το κρυπτογραφημένο αντίγραφο ασφαλείας των κλειδιών των συσκευών, μπαίνει στο αντίγραφο, κρυπτογραφημένο με τη φράση πρόσβασής σου. Η εφαρμογή ξεκινά κάτι μόνο όταν πατάς εσύ.";
  @override
  String get hcKoppel =>
      "Σύνδεση Home Connect";
  @override
  String get hcCodeUitleg =>
      "Συνδέσου στη σελίδα της Home Connect. Ζητά κωδικό; Τότε γράψε αυτόν τον κωδικό:";
  @override
  String get hcOpenPagina =>
      "Άνοιγμα σελίδας";
  @override
  String get hcKopieerCode =>
      "Αντιγραφή κωδικού";
  @override
  String get hcWachten =>
      "Αναμονή για τη σύνδεσή σου…";
  @override
  String get hcVerlopen =>
      "Ο κωδικός έληξε. Δοκίμασε ξανά.";
  @override
  String get hcGeweigerd =>
      "Δεν έδωσες άδεια. Δεν συνδέθηκε τίποτα.";
  @override
  String get hcGekoppeld =>
      "Συνδέθηκε με το Home Connect.";
  @override
  String get hcGeenMachines =>
      "Το Home Connect δεν δείχνει πλυντήριο, στεγνωτήριο ή πλυντήριο πιάτων.";
  @override
  String get hcKiesMachine =>
      "Ποια συσκευή είναι αυτή;";
  @override
  String get hcNietGekozen =>
      "Δεν επιλέχθηκε ακόμα. Πάτησε για επιλογή.";
  @override
  String get hcOntkoppelVraag =>
      "Το κλειδί του Home Connect φεύγει από αυτό το τηλέφωνο. Οι συσκευές σου δεν καταλαβαίνουν τίποτα. Η άδεια που έδωσες παραμένει στο Home Connect μέχρι να την ανακαλέσεις εκεί.";
  @override
  String hcKlaarOm(String tijd) =>
      "Τελειώνει στις $tijd (κατά τη συσκευή σου)";
  @override
  String hcStartOm(String tijd) =>
      "Ξεκινά στις $tijd (κατά τη συσκευή σου)";
  @override
  String hcNaAdvies(String duur) =>
      "Αυτό είναι $duur αργότερα απ’ ό,τι προτείνουμε.";
  @override
  String hcVoorAdvies(String duur) =>
      "Αυτό είναι $duur νωρίτερα απ’ ό,τι προτείνουμε.";
  @override
  String get hcZoalsAdvies =>
      "Ακριβώς όπως προτείνουμε.";
  @override
  String get hcGeenEindtijd =>
      "Η συσκευή σου δεν έχει ακόμα ώρα λήξης.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Ρύθμιση ώρας λήξης στις $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Ρύθμιση ώρας έναρξης στις $tijd";
  @override
  String get hcBevestigTitel =>
      "Ρύθμιση συσκευής;";
  @override
  String hcBevestigEind(String tijd) =>
      "Η συσκευή σου ξεκινά αργότερα το επιλεγμένο πρόγραμμα και τελειώνει στις $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Το πλυντήριο πιάτων σου ξεκινά το επιλεγμένο πρόγραμμα στις $tijd.";
  @override
  String get hcInstellen =>
      "Ρύθμιση";
  @override
  String get hcNietVerbonden =>
      "Η συσκευή σου δεν είναι τώρα συνδεδεμένη με το Home Connect.";
  @override
  String get hcBedieningUit =>
      "Άνοιξε στη συσκευή τον τηλεχειρισμό.";
  @override
  String get hcStartUit =>
      "Άνοιξε στη συσκευή την απομακρυσμένη έναρξη. Μένει ανοιχτή περίπου 24\u00A0ώρες.";
  @override
  String get hcLokaalBezig =>
      "Κάποιος χρησιμοποιεί τώρα τα κουμπιά της συσκευής. Δοκίμασε ξανά σε λίγο.";
  @override
  String get hcNietKlaar =>
      "Η συσκευή σου δεν είναι έτοιμη να ξεκινήσει. Άναψέ την και κλείσε την πόρτα.";
  @override
  String get hcGeenProgramma =>
      "Πρώτα διάλεξε ένα πρόγραμμα στη συσκευή.";
  @override
  String get hcGelukt =>
      "Έγινε. Η συσκευή σου ρυθμίστηκε.";
  @override
  String hcFout(String tekst) =>
      "Το Home Connect αναφέρει: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Το Home Connect δεν είναι διαθέσιμο τώρα. Δοκίμασε ξανά αργότερα.";
  @override
  String get hcOpnieuwKoppelen =>
      "Η σύνδεση δεν λειτουργεί πια. Σύνδεσε ξανά το Home Connect.";
  @override
  String get hcVernieuw =>
      "Ξανά ανάγνωση";
  @override
  String get hcStaatWacht =>
      "Η συσκευή σου περιμένει τώρα την ώρα έναρξης.";
  @override
  String get hcStaatDraait =>
      "Η συσκευή σου λειτουργεί τώρα.";
  @override
  String get hcGeenStarttijd =>
      "Η συσκευή σου δεν δείχνει ακόμα ώρα έναρξης. Έλεγξε στη συσκευή αν έχει οριστεί η ώρα.";
  @override
  String get hcNietInAccount =>
      "Αυτή η συσκευή δεν υπάρχει πια στον λογαριασμό σου Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Στο Home Connect: $machines. Πρόσθεσε τα πρώτα στις συσκευές σου στην εφαρμογή.";
  @override
  String get hcOpslagSlot =>
      "Ο ασφαλής χώρος αποθήκευσης του τηλεφώνου σου δεν διαβάζεται τώρα. Ξεκλείδωσε το τηλέφωνο και δοκίμασε ξανά.";
  @override
  String get hcOntkoppelTitel =>
      "Αποσύνδεση;";
  @override
  String get onlineHomeConnect =>
      "Home Connect: το πλυντήριο, το στεγνωτήριο ή το πλυντήριο πιάτων σου (μόνο δοκιμαστική έκδοση)";
  @override
  String get onlineStuurtHomeConnect =>
      "Στάλθηκε: το κλειδί σου του Home Connect, και η ώρα όταν τη ρυθμίζεις.";
  @override
  String liveOver(String kw) =>
      "Τώρα περισσεύουν $kw\u00A0kW: καλή στιγμή να ανοίξεις κάτι.";
  @override
  String liveVanNet(String kw) =>
      "Τώρα παίρνεις $kw\u00A0kW από το δίκτυο.";
  @override
  String livePanelen(String kw) =>
      "Τα πάνελ σου δίνουν τώρα $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Το αυτοκίνητό σου φορτίζει τώρα με $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Τα αυτοκίνητά σου φορτίζουν τώρα μαζί με $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Αυτή η φόρτιση έρχεται τώρα από το δίκτυο, σε ακριβή ώρα.";
  @override
  String get liveWachtAlsHetKan =>
      "Τα πάνελ σου δίνουν τώρα πολύ λιγότερο από ό,τι αναμενόταν. Περίμενε, αν μπορείς.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Μετρημένο τώρα: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Η μπαταρία σου είναι ${percent(pct)} γεμάτη.";
  @override
  String get liveBatterijVol =>
      "Η μπαταρία γέμισε: ό,τι ανοίξεις τώρα έρχεται από τον ήλιο.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Γραφήματα";
  @override
  String get grafiekStroom =>
      "Ρεύμα";
  @override
  String get grafiekGisteren =>
      "Χθες";
  @override
  String get grafiekZon =>
      "Ήλιος, μετρημένος";
  @override
  String get grafiekZonVerwacht =>
      "Ήλιος, αναμενόμενος";
  @override
  String get grafiekVanNet =>
      "Από το δίκτυο";
  @override
  String get grafiekNaarNet =>
      "Προς το δίκτυο";
  @override
  String get grafiekHuis =>
      "Σπίτι";
  @override
  String get grafiekHuisUitleg =>
      "Η κατανάλωση του σπιτιού υπολογίζεται: δίκτυο συν ήλιος συν μπαταρία.";
  @override
  String get grafiekBesteUren =>
      "Καλύτερες ώρες";
  @override
  String get grafiekPrijzen =>
      "Τιμές ρεύματος";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Πιο ψηλά σημαίνει πιο ακριβά. Ποσά βλέπεις όταν συμπληρώσεις τη δική σου τιμή ανά kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Κάτω από τη γραμμή η τιμή είναι κάτω από το μηδέν.";
  @override
  String get grafiekBatterij =>
      "Μπαταρία";
  @override
  String get grafiekApparaten =>
      "Συσκευές";
  @override
  String get grafiekAuto =>
      "Φόρτιση αυτοκινήτου";
  @override
  String get grafiekWarmtepomp =>
      "Αντλία θερμότητας";
  @override
  String get grafiekPerDag =>
      "Ανά ημέρα";
  @override
  String get grafiek7Dagen =>
      "7 ημέρες";
  @override
  String get grafiek30Dagen =>
      "30 ημέρες";
  @override
  String get grafiekAlleenOpen =>
      "Μετρήθηκε όσο η εφαρμογή ήταν ανοιχτή.";
  @override
  String get grafiekGeenMeting =>
      "Τα γραφήματα μετρήσεων εμφανίζονται μόλις συνδέσεις μετρητή, μετατροπέα ή μπαταρία.";
  @override
  String get grafiekNogNiets =>
      "Δεν υπάρχει ακόμη κάτι να δείξουμε.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Ήλιος: μέγιστο $kw στις $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Από το δίκτυο $vanNet, προς το δίκτυο $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Μπαταρία τώρα $nu, χαμηλότερη $laag, υψηλότερη $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: μέγιστο $kw, σήμερα $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Ήλιος $zon, από το δίκτυο $vanNet, προς το δίκτυο $naarNet.";
  @override
  String get grafiekNu =>
      "Τώρα";
  @override
  String get grafiekGoedkoopsteUur =>
      "Φθηνότερη ώρα";
  @override
  String get grafiekDeelsGemeten =>
      "Μετρημένο εν μέρει";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct ιδιοκατανάλωση";
  @override
  String get grafiekGemiddeldPerDag =>
      "Μέσος όρος ανά ημέρα";
  @override
  String get grafiekGemiddeld =>
      "Μέσος όρος";
  @override
  String get grafiekSamenVandaag =>
      "Σύνολο σήμερα";
  @override
  String get grafiekTotNu =>
      "Μέχρι τώρα";
  @override
  String get grafiekNietGemeten =>
      "Δεν μετρήθηκε";
  @override
  String get grafiekToonTabel =>
      "Προβολή ως πίνακας";
  @override
  String get grafiekVerbergTabel =>
      "Απόκρυψη πίνακα";
  @override
  String get grafiekKTijd =>
      "Ώρα";
  @override
  String get grafiekKDag =>
      "Ημέρα";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Μέτρηση από $bron στις $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Όσο έχεις ενεργειακό συμψηφισμό, η ώρα δεν εξοικονομεί χρήματα."
        : "Όσο έχεις ενεργειακό συμψηφισμό, η δική σου χρήση αξίζει μόνο τη χρέωση έγχυσης: ${approx(kosten)} ανά kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Από το $vanaf, η δική σου χρήση αξίζει ${approx(later)} ανά kWh περισσότερο από την έγχυση στο δίκτυο.";
  }
  @override
  String opDag(int weekday) => const ['τη Δευτέρα', 'την Τρίτη', 'την Τετάρτη', 'την Πέμπτη', 'την Παρασκευή', 'το Σάββατο', 'την Κυριακή'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Το τηλέφωνό σου μπλοκάρει τις ειδοποιήσεις του SunMoment.";
  @override
  String get betalingNogVerwerkt => "Η πληρωμή σου βρίσκεται ακόμη σε επεξεργασία. Μπορεί να πάρει λίγο χρόνο.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Δεν χρειάζεται να πληρώσεις ξανά. Αργότερα, πάτησε «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "Έλεγξε ξανά";
  @override
  String get winkelBezig => "Γίνεται επεξεργασία, μια στιγμή…";
  @override
  String get terugbetaaldTekst => "Η πλήρης έκδοση είναι απενεργοποιημένη: το κατάστημα δεν δείχνει πια την αγορά σου. Αυτό συμβαίνει μετά από επιστροφή χρημάτων ή όταν στο κατάστημα είναι συνδεδεμένος άλλος λογαριασμός.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Σήμερα η ώρα δεν έχει πια σημασία.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Φθηνά αύριο: $venster.";
  @override
  String get geenWeerbericht => "Χωρίς πρόγνωση";
  @override
  String get geenWeerberichtTekst => "Μόλις λειτουργήσει ξανά, θα δεις τη στιγμή σου.";
  @override
  String get meldTochThuistijd => "Ειδοποίησε πάντως, με την ώρα του σπιτιού";
  @override
  String meldingenTijdThuis(String plaats) => "Οι ειδοποιήσεις έρχονται με την ώρα του τόπου $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Από αύριο η μπαταρία θα είναι στο όριο. Καλύτερα βάλε πλυντήριο σήμερα." : "Από αύριο η μπαταρία θα είναι στο όριο.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Από αύριο: $woord μέχρι και ${const ['τη Δευτέρα', 'την Τρίτη', 'την Τετάρτη', 'την Πέμπτη', 'την Παρασκευή', 'το Σάββατο', 'την Κυριακή'][weekday - 1]}.";
  @override
  String get zonKomtNietOp => "Ο ήλιος δεν ανατέλλει εδώ αυτές τις μέρες.";
  @override
  String get gebruikGoedkopeUren => "Χρησιμοποίησε τις φθηνές ώρες.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Περίμενε μέχρι αύριο." : "Περίμενε μέχρι ${const ['τη Δευτέρα', 'την Τρίτη', 'την Τετάρτη', 'την Πέμπτη', 'την Παρασκευή', 'το Σάββατο', 'την Κυριακή'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Πρέπει να γίνει σήμερα; $venster." : "Πρέπει να γίνει αύριο; $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen ημέρες δωρεάν, μετά εφάπαξ πληρωμή, αν θέλεις.";
  @override
  String get kiesEerstPlaats => "Διάλεξε πρώτα τον τόπο σου.";
  @override
  String get kiesPlaatsUitLijst => "Πάτησε τον τόπο σου στη λίστα.";
  @override
  String get zonVoorbijVandaag => "Ο σημερινός ήλιος τελείωσε.";
  @override
  String get zonnigsteUrenVoorbij => "Οι πιο ηλιόλουστες ώρες της ημέρας πέρασαν.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Ακόμα $days ημέρα δωρεάν', other: 'Ακόμα $days ημέρες δωρεάν');
  @override
  String get weerKort => "Καιρός: Γερμανική Μετεωρολογική Υπηρεσία (DWD)";
  @override
  String get prijsRedenMinstDuur => "Η φθηνότερη ώρα που ταιριάζει.";
  @override
  String get jaMeldHetMe => "Ναι, ειδοποίησέ με";
  @override
  String get eenPrijsAnders =>
      "Άλλο συμβόλαιο; Άλλαξέ το εδώ.";
  @override
  String get alElders => "Έχεις ήδη το SunMoment κάπου αλλού;";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Λιγότερο ακριβά";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Έχεις αυτό το τιμολόγιο: $naam; Φθηνά: $uren.";
  @override
  String get landVraagDureUren =>
      "Το ρεύμα σού κοστίζει περισσότερο σε σταθερές ώρες;";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Αύριο λιγότερος ήλιος.";
  @override
  String get rekenhulpTitel => "Πόσο αξίζει το δικό σου ρεύμα;";
  @override
  String get rekenhulpUitleg => "Γράψε πόσο κοστίζει μια kWh από το δίκτυο και τι παίρνεις για μια kWh που δίνεις στο δίκτυο. Τότε βλέπεις πόσο αξίζει μια kWh από τη δική σου στέγη.";
  @override
  String get zelfGebruikGeenWinst => "Με το τιμολόγιό σου, η αυτοκατανάλωση δεν εξοικονομεί χρήματα. Η ώρα δεν έχει σημασία.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Εδώ το ηλιακό σου ρεύμα αποδίδει περισσότερο όταν το δίνεις στο δίκτυο. Γι’ αυτό η εφαρμογή βάζει τις συσκευές σου στις φθηνότερες ώρες, όχι στις ώρες με ήλιο.";
  @override
  String get boilerOpPrijs =>
      "Θερμοσίφωνας: άφησέ τον να ζεσταίνει στις φθηνότερες ώρες, όχι στις ώρες με ήλιο. Το ηλιακό σου ρεύμα αποδίδει περισσότερο όταν το δίνεις στο δίκτυο.";
  @override
  String get zonGelijkPrijsTelt =>
      "Εδώ το ηλιακό σου ρεύμα αποδίδει τουλάχιστον το ίδιο όταν το δίνεις στο δίκτυο. Γι’ αυτό η εφαρμογή βάζει τις συσκευές σου στις φθηνότερες ώρες, όχι στις ώρες με ήλιο.";
  @override
  String get boilerOpPrijsGelijk =>
      "Θερμοσίφωνας: άφησέ τον να ζεσταίνει στις φθηνότερες ώρες, όχι στις ώρες με ήλιο. Το ηλιακό σου ρεύμα αποδίδει τουλάχιστον το ίδιο όταν το δίνεις στο δίκτυο.";
  @override
  String get zonAllesVerkocht =>
      "Όλο το ηλιακό σου ρεύμα πουλιέται. Ό,τι χρησιμοποιείς στο σπίτι έρχεται από το δίκτυο. Η ώρα δεν έχει σημασία για τον λογαριασμό σου.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Εδώ το ρεύμα που δίνεις στο δίκτυο αποδίδει περισσότερο απ’ όσο κοστίζει το ρεύμα του δικτύου. Καλύτερα να βάζεις τις συσκευές σου όταν ο ήλιος δεν πέφτει στα πάνελ σου, για παράδειγμα μετά τη δύση του ήλιου${rond == null ? '' : ' (γύρω στις $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Καλύτερα μετά τη δύση του ήλιου';
  @override
  String autoMorgenZon(String kwh) =>
      "Αύριο η στέγη σου δίνει στο αυτοκίνητο περίπου $kwh\u00A0kWh. Απόψε φόρτισε μόνο όσα χρειάζεσαι αύριο το πρωί.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "ηλεκτρικό ποδήλατο", 'laptop' => "λάπτοπ", 'phone' => "τηλέφωνο ή powerbank", 'tools' => "μπαταρίες εργαλείων", 'mower' => "ρομποτική χλοοκοπτική", _ => id };
  @override
  String get kleineApparatenVraag => "Τι σου αρέσει να φορτίζεις με ηλιακό ρεύμα;";
  @override
  String get kleineApparatenUitleg => "Η οθόνη Σήμερα σού δείχνει τότε πότε τα πάνελ σου δίνουν αρκετό ρεύμα. Η ισχύς κάθε φορτιστή είναι εκτίμηση.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Από $van έως $tot τα πάνελ σου δίνουν αρκετά για: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Σετ μπαλκονιού";
  @override
  String get salderenKlopt => "Σωστά";
  @override
  String get salderenAnders => "Σε μένα είναι αλλιώς";
  @override
  String get salderenToch => "Θέλεις παρ’ όλα αυτά να λειτουργείς με τον δικό σου ήλιο;";
  @override
  String get salderenDagzinAan => "Δείξε την καλύτερη στιγμή";
  @override
  String get huisgenootVraag => "Μένεις με άλλους; Σύνδεσε όσους μένουν μαζί σου: θα βλέπετε όλοι τι λειτουργεί ήδη.";
  @override
  String get autoThuisVraag => "Πότε είναι το αυτοκίνητο στο σπίτι τη μέρα;";
  @override
  String get autoAlleenWeekend => "Μόνο το Σαββατοκύριακο";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Λίγος ήλιος σήμερα. Καλύτερη μέρα: $dag." : "Λίγος ήλιος αύριο. Καλύτερη μέρα: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Υπολογισμένο χωρίς μπαταρία σπιτιού. Έχεις; Πρόσθεσέ τη στο $waar.";
  @override
  String salderenZin(String plaats) =>
      "Στο $plaats συνήθως έχεις ενεργειακό συμψηφισμό: ό,τι δίνεις στο δίκτυο αφαιρείται από ό,τι παίρνεις. Η ώρα τότε αλλάζει λίγο τον λογαριασμό σου.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Πότε θέλεις να το μάθεις;';
  @override
  String get wanneerOchtend => 'Το πρωί';
  @override
  String get wanneerAvond => 'Το προηγούμενο βράδυ';
  @override
  String get wanneerMoment => 'Όταν έρθει η ώρα';
  @override
  String get wanneerAllebei => 'Το πρωί και το προηγούμενο βράδυ';
  @override
  String get wanneerMomentUitleg => 'Η ειδοποίηση έρχεται όταν πρέπει να ανάψει η συσκευή.';
  @override
  String get kanaalDag => 'Ημερήσια ειδοποίηση';
  @override
  String get kanaalDagUitleg => 'Η καλύτερη στιγμή για τις συσκευές σου';
  @override
  String get stilVraag => 'Η εφαρμογή έμεινε για λίγο σιωπηλή, επειδή δεν την άνοιγες. Έλειπες;';
  @override
  String get stilTerug => 'Ναι, γύρισα';
  @override
  String get stilGeen => 'Καλύτερα χωρίς ειδοποιήσεις';
  @override
  String get ietsAnders => 'Κάτι άλλο;';
  @override
  String get balkonsetTelt => 'Μετράει και ένα ηλιακό σετ μπαλκονιού.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Λίγος ήλιος σήμερα. Φθηνά: $venster.' : 'Λίγος ήλιος αύριο. Φθηνά: $venster.';
  @override
  String get proefVoorbijGrijs => 'Η δοκιμή σου τελείωσε. Σήμερα δεν χάνεις τίποτα: έχει λίγο ήλιο.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Ήλιος $window.';
  @override
  String redenWisselend(String window) => 'Ήλιος με σύννεφα: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Θα το ρυθμίσεις αργότερα; Διάλεξε τη ρύθμιση που το ξεκινά γύρω στις $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Βάλ’ το να ξεκινήσει γύρω στις $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Δεν ξέρεις τι χρονοδιακόπτη έχει η συσκευή σου; Τότε η εφαρμογή σού λέει τι ώρα να ξεκινήσει.';
  @override
  String regelTimerAanname(String uren) =>
      'Η εφαρμογή υποθέτει χρονοδιακόπτη έως $uren μπροστά.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Περισσότερα';
  @override
  String get grpPlaatsPanelen => 'Τοποθεσία και πάνελ';
  @override
  String get grpMeldingenThuis => 'Ειδοποιήσεις και σπίτι';
  @override
  String get tipsTitel => 'Συμβουλές';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Εδώ πληρώνεσαι για το ηλιακό σου ρεύμα περισσότερο απ’ όσο κοστίζει το ρεύμα του δικτύου. Τότε το να το χρησιμοποιείς εσύ δεν φέρνει χρήματα. Γι’ αυτό η εφαρμογή δεν δείχνει ποσό.';
  @override
  String get maandBlokken =>
      'Εδώ η τιμή σου εξαρτάται από το πόσο ρεύμα χρησιμοποιείς τον μήνα, όχι από την ώρα.';
  @override
  String get gratisTot24Kwh =>
      'Σε αυτές τις ώρες είναι δωρεάν το πολύ 24\u00A0kWh την ημέρα. Πάνω από αυτό πληρώνεις τη φθηνότερη τιμή των άλλων ωρών. Δες το συμβόλαιό σου.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Έχεις ακόμη ενεργειακό συμψηφισμό έως το $jaar. Μέχρι τότε η ώρα αλλάζει λίγο τον λογαριασμό σου. Μετά: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Έχεις ακόμη ενεργειακό συμψηφισμό έως το $jaar. Στο «$tariefTerugKort» γράψε πόσα πληρώνει ο προμηθευτής σου ανά kWh για το ρεύμα που δίνεις στο δίκτυο. Αυτό μετράει από το $jaar. Δεν ξέρεις; Άφησε το πεδίο κενό.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} κατανάλωση";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Από αυτές, $kwh επιπλέον χάρη στην ώρα";
  @override
  String waaromGebruikt(String kwh) =>
      "Αυτός ο κύκλος καταναλώνει $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Αν το βάλεις τώρα, δουλεύει εξ ολοκλήρου με ήλιο."
      : pct >= 50
          ? "Αν το βάλεις τώρα, δουλεύει κυρίως με ήλιο."
          : "Αν το βάλεις τώρα, δουλεύει εν μέρει με ήλιο.";
  @override
  String get faqTitel =>
      "Συχνές ερωτήσεις";
  @override
  String get faqNietErbij =>
      "Δεν βρίσκεις την ερώτησή σου; Στείλε μας ένα μήνυμα.";
  @override
  String get faqAlleenEngels =>
      "Προς το παρόν οι απαντήσεις είναι στα αγγλικά.";
  @override
  String get aannameThuis =>
      "Η εφαρμογή θεωρεί ότι τη μέρα είναι κάποιος στο σπίτι.";
  @override
  String kloptNietPad(String a, String b) =>
      "Δεν ισχύει; Άλλαξέ το στο $a → $b.";
  @override
  String get perWeekAanname =>
      "Αυτοί είναι συνηθισμένοι αριθμοί· δεν τους έβαλες εσύ. Δεν ισχύει; Πάτησε «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "Με αυτούς τους αριθμούς η εφαρμογή διαλέγει για κάθε συσκευή τις πιο ηλιόλουστες μέρες της εβδομάδας. Το σημερινό πλάνο δεν αλλάζει. Η παύλα (–) σημαίνει: δεν υπάρχει ακόμη αριθμός, άρα ούτε εβδομαδιαία πρόταση για αυτή τη συσκευή.";
  @override
  String get tijdAanpassen =>
      "Αλλαγή ώρας";
  @override
  String get anderMoment =>
      "Ξεκίνησε άλλη ώρα";
  @override
  String get anderMomentUitleg =>
      "Διάλεξε την ώρα. Η εφαρμογή μετράει τον ήλιο εκείνης της στιγμής.";
  @override
  String dagMeesteZon(String venster) =>
      "Ο περισσότερος ήλιος γύρω στις $venster.";
  @override
  String get dagPlanKomt =>
      "Το πλάνο με ώρες έρχεται την προηγούμενη μέρα, στο «$morgen».";
  @override
  String get zonKaartWaarom =>
      "Χωρίς πάνελ ο ήλιος δεν αλλάζει τίποτα στον λογαριασμό σου. Η εφαρμογή δεν ξέρει αν θα βρέξει.";
  @override
  String get plaatsGeenPostcode =>
      "Δεν γίνεται αναζήτηση με ταχυδρομικό κώδικα. Γράψε το όνομα της πόλης σου ή μιας μεγαλύτερης κοντινής.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: σε επίπεδη στέγη, με κλίση πάνω σε βάση. $dakPlatLiggend: τα πάνελ είναι πραγματικά ξαπλωτά.";
  @override
  String widgetStart(String tijd) =>
      "έναρξη $tijd";
  @override
  String get eenHuisgenoot =>
      "κάποιος από το σπίτι";
  @override
  String get terugOpDieTelefoon =>
      "Αναιρείται μόνο σε εκείνο το τηλέφωνο.";
  @override
  String get zelfInvullen =>
      "Όχι, θα τα συμπληρώσω εγώ";
  @override
  String get proefAppleVraagt =>
      "Στη συνέχεια η Apple θα σου ζητήσει να επιβεβαιώσεις μια δωρεάν αγορά. Δεν πληρώνεις τίποτα.";
  @override
  String proefStartIosLater(int dagen) =>
      "Σε iPhone και iPad ξεκινάς εσύ τη δοκιμή, με το κουμπί «${proefStartKnop(dagen)}» στο $instellingen → $volledigTitel. Δεν χρεώνεσαι ποτέ τίποτα αυτόματα.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Γράψε μας από $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Δες την πλήρη έκδοση";
  @override
  String get typJePlaats =>
      "Γράψε τον τόπο σου";
  @override
  String get geenGpsRegel =>
      "Η εφαρμογή δεν ζητά την τοποθεσία σου. Απλώς γράψε την πόλη σου.";
  @override
  String get huisgenootStart =>
      "Χρησιμοποιεί ήδη κάποιος στο νοικοκυριό το SunMoment; Σάρωσε ή επικόλλησε τον κωδικό";
  @override
  String get huisgenootStartGeen =>
      "Συνδέθηκες. Οι ρυθμίσεις του νοικοκυριού σου δεν έχουν έρθει ακόμη. Απάντησε εδώ στις ερωτήσεις.";
  @override
  String get huisgenootStartOffline =>
      "Δεν υπάρχει σύνδεση στο διαδίκτυο. Δοκίμασε ξανά αργότερα ή απάντησε εσύ στις ερωτήσεις.";
  @override
  String herinnerMeOm(String tijd) =>
      "Θύμισέ μου στις $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Θα λάβεις ειδοποίηση στις $tijd.";
  @override
  String get gewoneDagLabel =>
      "Δεν υπάρχει πρόγνωση καιρού: αυτή είναι μια συνηθισμένη μέρα αυτής της εποχής.";
  @override
  String get verwachtingTeOud =>
      "Η τελευταία σου πρόγνωση είναι παλαιότερη από τρεις ημέρες και δεν χρησιμοποιείται πια.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Χρονοδιακόπτης σε $uren · τέλος γύρω στις $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Χρονοδιακόπτης σε $uren · ξεκινά γύρω στις $tijd";
  @override
  String get andersMenu =>
      "Άλλη ώρα";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Σήμερα καμία ειδοποίηση: είναι φυσιολογικό. Μια μέρα με αρκετό ήλιο η εφαρμογή θα σου γράψει ξανά."
          : "Σήμερα καμία ειδοποίηση: είναι φυσιολογικό. Η εφαρμογή θα σου γράψει ξανά την πρώτη μέρα με αρκετό ήλιο. Πρόβλεψη: $dag.";
  @override
  String get exportWeetJe =>
      "Ξέρεις πόσο ρεύμα έδωσες στο δίκτυο πέρσι; Τότε η εφαρμογή υπολογίζει πιο ακριβώς.";
  @override
  String get invullen =>
      "Συμπλήρωσε";
  @override
  String get welkomKlein =>
      "Χωρίς λογαριασμό · λίγες σύντομες ερωτήσεις";
  @override
  String get instellingenBewaard =>
      "Οι ρυθμίσεις σου έχουν αποθηκευτεί.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Γύρω σε αυτή την ώρα πέφτει πολύς ήλιος στα πάνελ σου. Τότε αυτός ο κύκλος δουλεύει ${bijnaAlles ? 'σχεδόν εξ ολοκλήρου' : 'σε μεγάλο μέρος'} με δικό σου ρεύμα.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Μου λείπει (βάλε ένα x στις αγκύλες):\n[ ] ωριαίες τιμές στη χώρα μου\n[ ] φόρτιση της μπαταρίας σπιτιού από το δίκτυο\n[ ] κάτι άλλο:\n";
  @override
  String get huisNogEenTelefoon =>
      "Σύνδεση άλλου τηλεφώνου";
  @override
  String get huisWatGedeeld =>
      "Τι μοιράζεται;";
  @override
  String get huisTelefoonNaam =>
      "Πώς λέγεται αυτό το τηλέφωνο;";
  @override
  String get huisTelefoonNaamUitleg =>
      "Μόνο το νοικοκυριό σου βλέπει αυτό το όνομα. Για παράδειγμα: Άννα.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Συνδεδεμένο με: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Τι μένει να γίνει σε αυτό το τηλέφωνο";
  @override
  String get nieuweTelefoonUitleg =>
      "Μερικά πράγματα δεν μεταφέρονται με το αρχείο. Τακτοποίησέ τα εδώ.";
  @override
  String get nieuweTelefoonHuis =>
      "Είχες συνδέσει το νοικοκυριό σου; Αποσύνδεσε πρώτα το παλιό σου τηλέφωνο, αν γίνεται ακόμη. Μετά σύνδεσε ξανά αυτό το τηλέφωνο.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Σύνδεση αυτού του τηλεφώνου";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Από ${_vanafDag(eind.day)} ${_monthsGen[eind.month - 1]} παίρνεις λιγότερα για το ρεύμα που δίνεις στο δίκτυο. Τότε σε βοηθά περισσότερο αυτή η εφαρμογή.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Σήμερα' : 'Αύριο'} $venster το ρεύμα είναι πολύ πιο ακριβό από το συνηθισμένο.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Σήμερα' : 'Αύριο'} η ώρα κάνει μικρή διαφορά.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Από τις $van έως τις $tot σου κοστίζει χρήματα να δίνεις ρεύμα στο δίκτυο. Χρησιμοποίησε τότε όσο περισσότερο μπορείς εσύ.";
  @override
  String get uurWilIk =>
      "Πες μας ότι το θέλεις";
  @override
  String get contractCheckAuto =>
      "Το αυτοκίνητο δεν υπολογίζεται. Σε εσένα μάλλον κάνει τη μεγαλύτερη διαφορά.";
  @override
  String get contractCheckGroot =>
      "Η μπαταρία του σπιτιού και η αντλία θερμότητας δεν μετράνε. Το αποτέλεσμα αφορά μόνο το πλυντήριο ρούχων, το πλυντήριο πιάτων και το στεγνωτήριο.";
  @override
  String get tariefStaatOp =>
      "Υπάρχει στον ετήσιο εκκαθαριστικό λογαριασμό σου.";
  @override
  String tariefResultaat(String gap) =>
      "Η δική σου χρήση αξίζει τώρα ${approx(gap)} ανά kWh περισσότερο από την έγχυση στο δίκτυο.";
  @override
  String get exportPerUur =>
      "Για το ρεύμα που δίνω στο δίκτυο παίρνω άλλη τιμή κάθε ώρα";
  @override
  String get exportPerUurUitleg =>
      "Η εφαρμογή υπολογίζει τότε ανά ώρα με την τιμή του χρηματιστηρίου ενέργειας. Δεν γνωρίζει χρεώσεις ή προσαυξήσεις του προμηθευτή σου: το ποσό είναι εκτίμηση. Παίρνεις σταθερή τιμή για το ρεύμα που δίνεις στο δίκτυο; Τότε άφησέ το κλειστό.";
  @override
  String get uurTerugGeenBedrag =>
      "Για το ρεύμα που δίνεις στο δίκτυο παίρνεις άλλη τιμή κάθε ώρα. Η εφαρμογή μπορεί να υπολογίσει το ποσό μόνο για σήμερα, με τις σημερινές τιμές και τη δική σου τιμή ανά kWh. Γι’ αυτό εδώ βλέπεις kWh και όχι ποσό.";
  @override
  String somUurTerug(String gap) =>
      "Για το ρεύμα που δίνεις στο δίκτυο παίρνεις άλλη τιμή κάθε ώρα. Η εφαρμογή συγκρίνει με μια συνηθισμένη ώρα της ημέρας: η δική σου τιμή κατά μέσο όρο στη μέρα μείον την τιμή του χρηματιστηρίου στις ηλιόλουστες ώρες, ανάλογα με τον ήλιο που υπάρχει τότε. Σήμερα είναι $gap ανά kWh. Η εφαρμογή δεν γνωρίζει τις χρεώσεις του προμηθευτή σου για την έγχυση.";
  @override
  String get tariefKostenHoe =>
      "Πώς πληρώνεις τις χρεώσεις έγχυσης;";
  @override
  String get tariefKostenPerKwh =>
      "Ανά kWh";
  @override
  String get tariefKostenVast =>
      "Σταθερό ποσό ανά μήνα ή κλιμάκιο";
  @override
  String get tariefKostenVastUitleg =>
      "Ένα σταθερό ποσό δεν το υπολογίζει η εφαρμογή ανά κύκλο: μία πλύση με ήλιο δεν το αλλάζει. Αν δίνεις λιγότερο ρεύμα, μπορεί όμως να πέσεις σε χαμηλότερο κλιμάκιο.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Το υπόλοιπο (${approxKwh(kwh)}) έρχεται από το δίκτυο." : "Το υπόλοιπο (${approxKwh(kwh)}): από τις $from έως τις $to.";
  @override
  String get autoOp1FaseMeer =>
      "Σε 1 φάση έρχεται περισσότερο ρεύμα από τη στέγη σου.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Αυτοκίνητο: ${today ? 'σήμερα' : 'αύριο'} περισσεύει λίγος ήλιος. Πρέπει να φορτίσεις ούτως ή άλλως; Ο περισσότερος ήλιος είναι από τις $from έως τις $to.";
  @override
  String get ampMinUitleg =>
      "Δεν μπορείς να χαμηλώσεις το ρεύμα φόρτισης; Τότε διάλεξε το ίδιο με παραπάνω.";
  @override
  String get autoDeelsNet =>
      "Ένα μέρος έρχεται από το δίκτυο.";
  @override
  String get autoZelf =>
      "Ναι, ο φορτιστής μου το ρυθμίζει μόνος του";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Ζεστό νερό: ρύθμισε το πρόγραμμα ζεστού νερού της αντλίας θερμότητας στις $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Επιλογή της εφαρμογής: σε ημέρα με πρόγνωση μετρά η θερμοκρασία. Από 18\u00A0°C η εφαρμογή δεν υπολογίζει τίποτα, με παγετό όλη την ισχύ και ενδιάμεσα ένα μέρος.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Είναι τελικά το αυτοκίνητο στο σπίτι; Τότε από τις $from έως τις $to, στα $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Η μπαταρία σου: απόψε ${approxKwh(kwh)}${ochtend ? ', αρκεί ως το πρωί' : tot == null ? '' : ', αρκεί περίπου ως τις $tot'}";
  @override
  String accuVolRond(String tijd) =>
      "Η μπαταρία σου γεμίζει γύρω στις $tijd. Μετά ο ήλιος σου πηγαίνει στο δίκτυο: αυτή είναι η καλύτερη στιγμή για τις συσκευές σου.";
  @override
  String get accuVangtAlles =>
      "Η μπαταρία σου δεν γεμίζει και απορροφά τα πάντα. Τότε η ώρα μετράει λίγο.";
  @override
  String accuNietVol(String kwh) =>
      "Η μπαταρία σου δεν γεμίζει: ο ήλιος σου βάζει μέσα ${approxKwh(kwh)}. Ό,τι βάζεις τη μέρα έρχεται κατευθείαν από τη στέγη σου.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Το αυτοκίνητο και ο θερμοσίφωνας παίρνουν πρώτα ${approxKwh(kwh)} ήλιο. Αυτό δεν μπαίνει στην μπαταρία σου."
          : car
              ? "Το αυτοκίνητο παίρνει πρώτα ${approxKwh(kwh)} ήλιο. Αυτό δεν μπαίνει στην μπαταρία σου."
              : "Ο θερμοσίφωνας παίρνει πρώτα ${approxKwh(kwh)} ήλιο. Αυτό δεν μπαίνει στην μπαταρία σου.";
  @override
  String get omvormerGrens =>
      "Ο μετατροπέας σου δίνει το πολύ";
  @override
  String get omvormerGrensUitleg =>
      "Κενό = χωρίς όριο. Η ισχύς γράφεται στον μετατροπέα ή στην εφαρμογή του.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Αυτό είναι πολύ περισσότερο από όλα τα πάνελ σου μαζί ($panels). Είναι σωστός ο αριθμός; Ένα τυπογραφικό λάθος μετράει σε κάθε πρόβλεψη.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Αυτό είναι πολύ λιγότερο από όλα τα πάνελ σου μαζί ($panels). Είναι σωστός ο αριθμός; Η εφαρμογή δεν θα υπολογίζει ποτέ περισσότερο σε μια ηλιόλουστη μέρα.";
  @override
  String get basisVerbruik =>
      "Το σπίτι σου καταναλώνει πάντα περίπου";
  @override
  String leegIsAanname(String v) =>
      "Κενό = $v (επιλογή της εφαρμογής).";
  @override
  String get avondVerbruik =>
      "Το σπίτι σου καταναλώνει το βράδυ περίπου";
  @override
  String get boilerVermogen =>
      "Ισχύς του θερμοσίφωνά σου";
  @override
  String get ogWegVerbruik =>
      "Όταν λείπω, ανά ημέρα";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Μεταξύ $van και $tot το σετ σου δίνει ${approx(watt)} περισσότερα απ’ όσα καταναλώνει το σπίτι. Καλή στιγμή για: φόρτιση ή μια συσκευή έως $watt.";
  @override
  String get balkonAllesZelf =>
      "Ό,τι δίνει σήμερα το σετ σου, το χρησιμοποιεί ήδη το σπίτι σου (ψυγείο, router). Δεν χρειάζεται να προγραμματίσεις τίποτα.";
  @override
  String get aannamesTitel =>
      "Με τι υπολογίζει η εφαρμογή;";
  @override
  String get aannameEigen =>
      "Επιλογή της εφαρμογής";
  @override
  String get aannameZelf =>
      "Συμπληρωμένο";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Το σπίτι σου χωρίς συσκευές: $thuis όταν είναι κάποιος στο σπίτι, $weg όταν δεν είναι κανείς και τη νύχτα.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Μετατροπέας: δεν έχει συμπληρωθεί όριο. Η εφαρμογή υπολογίζει με την ισχύ των πάνελ σου." : "Μετατροπέας: το πολύ $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Από το ρεύμα των πάνελ σου, το ${percent(pct)} χάνεται σε καλώδια, μετατροπέα και βρωμιά στα πάνελ. Είναι η τυπική τιμή του PVGIS (Ευρωπαϊκή Επιτροπή).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Θερμοσίφωνας: $kw kW, $duur την ημέρα.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Σετ μπαλκονιού: δεν έχει συμπληρωθεί ισχύς. Η εφαρμογή υπολογίζει με $watt. Αυτό είναι το όριο για τα σετ μπαλκονιού, όχι η ισχύς του δικού σου σετ."
          : "Σετ μπαλκονιού: το πολύ $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Εδώ το σετ σου επιτρέπεται να δίνει συνολικά το πολύ $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Πόσα watt επιτρέπονται και αν μπορείς να το συνδέσεις εσύ διαφέρει από χώρα σε χώρα.";
  @override
  String get stekkerRegelsKnop =>
      "Δες τους κανόνες εκεί που μένεις";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Σετ μπαλκονιού: δεν έχει συμπληρωθεί ισχύς. Η εφαρμογή υπολογίζει με $watt${usual ? ', το συνηθισμένο μέγεθος' : ''}. Πόσα watt επιτρέπονται διαφέρει από χώρα σε χώρα.";
  @override
  String get aannameBron =>
      "Αριθμός με πηγή";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Στο σπίτι τη μέρα: ${overdag == null ? 'διαφέρει ανά μέρα' : overdag ? 'ναι' : 'όχι'}.${terug == null ? '' : " Πάλι στο σπίτι γύρω στις $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Η εφαρμογή μετρά ένα πλύσιμο στο πλυντήριο πιάτων ως περίπου $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Η εφαρμογή μετρά ένα στέγνωμα στο στεγνωτήριο ως περίπου $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Ο σύνδεσμος δεν άνοιξε. Η διεύθυνση είναι τώρα στο πρόχειρό σου.";
  @override
  String get controleTitel =>
      "Πώς το ελέγχεις εσύ";
  @override
  String get controleOpbrengst =>
      "Παραγωγή ημέρας: σύγκρινε με την εφαρμογή του μετατροπέα σου.";
  @override
  String get controleNet =>
      "Λιγότερη έγχυση στο δίκτυο: δες την ένδειξη του μετρητή σου.";
  @override
  String get controleBesparing =>
      "Εξοικονόμηση: είναι εκτίμηση. Δεν μπορεί να μετρηθεί.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Ό,τι αλλάζεις εδώ αποθηκεύεται αμέσως.';
  @override
  String get planVerandertVraag =>
      'Το πλάνο σου θα αλλάξει. Συνέχεια;';
  @override
  String get doorgaanKnop =>
      'Συνέχεια';
  @override
  String gewijzigd(String wat) =>
      'Άλλαξε: $wat';
  @override
  String get ongedaanGemaakt =>
      'Αναιρέθηκε.';
  @override
  String get paneelMinder =>
      'Ένα πάνελ λιγότερο';
  @override
  String get paneelMeer =>
      'Ένα πάνελ ακόμη';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: μία φορά λιγότερο την εβδομάδα';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: μία φορά περισσότερο την εβδομάδα';
  @override
  String get anderDakVraag =>
      'Και άλλη στέγη;';
  @override
  String get anderDakJa =>
      'Ναι, άλλη στέγη';
  @override
  String get zelfdePanelen =>
      'Όχι, τα ίδια πάνελ';
  @override
  String get vorigeInstellingenTerug =>
      'Επαναφορά προηγούμενων ρυθμίσεων';
  @override
  String get vorigeInstellingenUitleg =>
      'Παίρνεις πίσω τις ρυθμίσεις που είχες πριν από την αντιγραφή. Γίνεται για 24 ώρες.';
  @override
  String get terugzetten =>
      'Επαναφορά';
  @override
  String get allesWissen =>
      'Διαγραφή όλων και νέα αρχή';
  @override
  String get nietAllesGewist =>
      'Δεν ήταν δυνατό να διαγραφούν όλα. Δοκίμασε ξανά.';
  @override
  String get allesWissenUitleg =>
      'Οι ρυθμίσεις και η εξοικονόμησή σου σε αυτό το τηλέφωνο θα σβηστούν. Η αγορά σου μένει.';
  @override
  String get wissenKnop =>
      'Διαγραφή';
  @override
  String get nlVoorlichting =>
      'ολλανδική ενημέρωση καταναλωτών';
  @override
  String get woordenlijstTitel =>
      'Γλωσσάρι';
  @override
  String get paarDagenWeg =>
      'Λείπω λίγες μέρες…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Συμψηφισμός (net metering)',
            'Το ρεύμα που δίνεις στο δίκτυο συμψηφίζεται με το ρεύμα που παίρνεις.'),
        ('Χρέωση έγχυσης',
            'Ό,τι χρεώνει ο προμηθευτής σου για το ρεύμα που δίνεις στο δίκτυο.'),
        ('Wp και kWp',
            'Βατ αιχμής: όσο δίνει ένα πάνελ σε τυποποιημένη δοκιμή με δυνατό ήλιο (1.000\u00A0W/m², 25\u00A0°C). Έξω είναι συνήθως λίγο λιγότερο, ενώ μια κρύα και καθαρή μέρα μερικές φορές περισσότερο. 1 kWp είναι 1.000 Wp.'),
        ('Μετατροπέας (inverter)',
            'Η συσκευή που κάνει το ρεύμα των πάνελ κατάλληλο για το σπίτι.'),
        ('Χρέωση ισχύος',
            'Πληρώνεις και για την πιο υψηλή κατανάλωσή σου σε μία στιγμή, όχι μόνο για το σύνολο.'),
        ('Δυναμικό τιμολόγιο',
            'Η τιμή του ρεύματός σου αλλάζει κάθε ώρα ή κάθε τέταρτο, μαζί με την τιμή της αγοράς.'),
        ('Αποζημίωση',
            'Όσα παίρνεις για κάθε kWh που στέλνεις στο δίκτυο.'),
        ('Κύκλος',
            'Μία φορά που δουλεύει μια συσκευή, για παράδειγμα μία πλύση.'),
        ('Ο δικός σου ήλιος',
            'Ρεύμα από τα δικά σου πάνελ που το χρησιμοποιείς αμέσως στο σπίτι.'),
        ('Τιμή χρηματιστηρίου',
            'Η τιμή του ρεύματος στο χρηματιστήριο ενέργειας, χωρίς φόρους και χωρίς τις χρεώσεις του προμηθευτή σου.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Ο ήλιος επέστρεψε';
  @override
  String get meldingenUit => 'Οι ειδοποιήσεις είναι κλειστές';
  @override
  String get hulpTandwiel =>
      'Εδώ «Ρυθμίσεις» σημαίνει τις ρυθμίσεις του τηλεφώνου σου (το γρανάζι), όχι τις ρυθμίσεις του SunMoment.';
  @override
  String get hulpLaatZien =>
      'Δεν τα καταφέρνεις; Δείξε αυτή την οθόνη σε κάποιον που μπορεί να σε βοηθήσει.';
  @override
  String get hulpAndereTelefoons => 'Άλλα τηλέφωνα';
  @override
  String get testNietGezien => 'Δεν την είδες;';
  @override
  String get watTeldeMee => 'Τι μετρήθηκε';
  @override
  String get weggehaald => 'Αφαιρέθηκε';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} από ${balkon ? 'το ηλιακό σετ μπαλκονιού σου' : 'τη στέγη σου'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} επιπλέον από ${balkon ? 'το ηλιακό σετ μπαλκονιού σου' : 'τη δική σου στέγη'} χάρη σε αυτή την ώρα";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Αυτός ο κύκλος παίρνει ${approxKwh(kwh)} από ${balkon ? 'το ηλιακό σετ μπαλκονιού σου' : 'τη στέγη σου'}: ${approxPercent(pct)} όσων καταναλώνει.";
  @override
  String waaromTijdstip(String kwh) =>
      "Η διαφορά, ${approxKwh(kwh)}, είναι επιπλέον χάρη στην ώρα. Μετράει ως εξοικονόμηση.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Αυτοί οι κύκλοι χρησιμοποιούν ${approxKwh(kwh)} από τις ${withKwh(over)} που περισσεύουν.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Αναμένεται ${isToday ? 'σήμερα' : 'αύριο'}: ${approxKwh(kwh)} από το ηλιακό σετ μπαλκονιού σου";
  @override
  String get batterijNietOplost =>
      "Τι δεν λύνει η μπαταρία σου: όταν γεμίσει, το υπόλοιπο πάει στο δίκτυο. Μια γκρίζα μέρα δεν γεμίζει· τότε μετράει ο άμεσος ήλιος. Και ένας βαρύς κύκλος το βράδυ την αδειάζει πριν από τη νύχτα.";
  @override
  String get batterijNetLaden =>
      "Η εφαρμογή δεν υπολογίζει ακόμη τη φόρτιση από το δίκτυο.";
  @override
  String get batterijNetLadenStand =>
      "Φορτίζει τη νύχτα από το δίκτυο; Τότε συμπλήρωσε το πρωί πόσο γεμάτη είναι, στο «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "Στην εφαρμογή της μπαταρίας σου αυτό λέγεται συχνά απόθεμα. Απόθεμα ${percent(10)}; Διάλεξε ${percent(90)}. Το μέγεθος είναι ήδη το ωφέλιμο μέρος; Διάλεξε ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Περισσότερα για την μπαταρία σου";
  @override
  String get onlineThuisnetwerk =>
      "Η εφαρμογή διαβάζει τις συνδεδεμένες συσκευές σου στο δικό σου οικιακό δίκτυο, όσο η εφαρμογή είναι ανοιχτή. Αυτό δεν περνά από το διαδίκτυο. Γι’ αυτό δεν είναι σε αυτή τη λίστα.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "μπαταρία" : "μπαταρία ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "άδεια";
  @override
  String ogTegelLaagst(int pct) =>
      "χαμηλότερο ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "γύρω στις $tijd";
  @override
  String ogRendement(int pct) =>
      "Από ό,τι μπαίνει στην μπαταρία σου, επιστρέφει περίπου το ${percent(pct)}. Ο αριθμός είναι από έναν κατασκευαστή μπαταριών λιθίου (Tesla Powerwall 3, φύλλο δεδομένων 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Από ό,τι μπαίνει στην μπαταρία μολύβδου-οξέος σου, επιστρέφει περίπου το ${percent(pct)}. Ο αριθμός προέρχεται από μελέτη για το Υπουργείο Ενέργειας των ΗΠΑ (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Επιλογή της εφαρμογής: χωρίς ήλιο το σπίτι σου χρησιμοποιεί $avondKw\u00A0kW το βράδυ και $nachtKw\u00A0kW τη νύχτα.${warmtepompKw == null ? '' : " Η αντλία θερμότητας μετράει και μετά τη δύση του ήλιου: περίπου $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Με την μπαταρία σπιτιού, ως εξοικονόμηση μετράει όσο λιγότερο παίρνει το σπίτι σου από το δίκτυο σε σχέση με τον ίδιο κύκλο σε μια συνηθισμένη ώρα (έναρξη μεταξύ $van και $tot). Η εφαρμογή το υπολογίζει ανά μισή ώρα, μαζί με την μπαταρία σου.";
  @override
  String get geldBatterijOnbekend =>
      "Έχεις μπαταρία σπιτιού, αλλά η εφαρμογή δεν ξέρει το μέγεθός της. Γι’ αυτό δεν υπάρχει ποσό εδώ. Βάλε το μέγεθος στις $instellingen → $grpPlaatsPanelen → $grpDak· τότε η εφαρμογή θα υπολογίζει με την μπαταρία σου.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Δεν χρειάζεται";
  @override
  String timerZetVanaf(String tijd) =>
      "Ρύθμισε τον χρονοδιακόπτη από τις $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Τώρα δεν χρειάζεται να κάνεις τίποτα. Στις $tijd θα λάβεις ειδοποίηση.";
  @override
  String get landGewijzigdPrijzen =>
      "Η χώρα άλλαξε. Οι τιμές σου διαγράφηκαν.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Αυτή η μετάφραση δεν έχει ελεγχθεί ακόμη. Είδες λάθος; Πες μας το.';
  @override
  String get nogNietNagekeken => 'δεν έχει ελεγχθεί ακόμη';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Με όλα μαζί, πληρώνεις τότε κατά μέσο όρο $prijs ανά kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Με όλα μαζί, τότε παίρνεις χρήματα: κατά μέσο όρο $prijs ανά kWh.";
  @override
  String get autoNaApparaten =>
      "Ξεκίνα τη φόρτιση όταν τελειώσουν οι άλλες συσκευές σου, όχι ταυτόχρονα.";
  @override
  String get uurprijsGeenBedrag =>
      "Με ωριαίες τιμές, μια kWh αξίζει κάτι διαφορετικό κάθε ώρα. Η εφαρμογή δεν γνωρίζει ακόμη αυτές τις τιμές για την περιοχή σου. Γι’ αυτό βλέπεις kWh και όχι ποσό.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Η δική σου τιμή κατά τον κύκλο, με όλα μαζί: κατά μέσο όρο $prijs ανά kWh. Σε μια συνηθισμένη ώρα ($van–$tot) εκείνη τη μέρα: κατά μέσο όρο $gewoon.";
  @override
  String get tipEigenDroger =>
      "Υπολογισμένο με το δικό σου στεγνωτήριο (δες $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Με πάνελ, η εφαρμογή προγραμματίζει με τον δικό σου ήλιο: τις ηλιόλουστες ώρες το δικό σου ρεύμα είναι το φθηνότερο. Τις συννεφιασμένες μέρες κοίτα στην εφαρμογή του προμηθευτή σου.";
  @override
  String get uurGeenLeverancier =>
      "Για τις φθηνές ώρες κοίτα στην εφαρμογή του προμηθευτή σου.";
  @override
  String get uurKiesZelf =>
      "Διάλεξε εσύ τις φθηνές ώρες";
  @override
  String get salderenGestoptTitel =>
      "Ο ενεργειακός συμψηφισμός έληξε";
  @override
  String get salderenGestoptTekst =>
      "Το ηλιακό ρεύμα που χρησιμοποιείς στο σπίτι αξίζει τώρα περισσότερο από αυτό που δίνεις στο δίκτυο. Βάλε τη νέα αποζημίωση και τη χρέωση έγχυσης, για να είναι σωστό το ποσό.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Ημέρες της δοκιμής σου στις οποίες η εφαρμογή είχε πλάνο για σένα: $dagen. Δεν έχεις σημειώσει ακόμη κανέναν κύκλο. Γι’ αυτό δεν μετρήθηκε εξοικονόμηση.";
  @override
  String get nooitVanzelf =>
      "Δεν χρειάζεται να κάνεις τίποτα. Δεν γίνεται ποτέ αυτόματη χρέωση.";
  @override
  String get koopGratisDal =>
      "Μένουν δωρεάν: οι φθηνές ώρες της ημέρας.";
  @override
  String koopVia(String winkel) =>
      "Πληρώνεις μία φορά, μέσω $winkel. Τίποτα δεν ανανεώνεται.";
  @override
  String get proefWinkelWeg =>
      "Το App Store δεν απαντά αυτή τη στιγμή. Γι’ αυτό η δοκιμή δεν μπορεί να ξεκινήσει ακόμη. Έλεγξε ότι έχεις σύνδεση στο διαδίκτυο και ότι έχεις συνδεθεί στο App Store.";
  @override
  String get herstelNogNiets =>
      "Δεν βρέθηκε ακόμη αγορά. Δοκίμασε ξανά σε ένα λεπτό. Έλεγξε επίσης ότι έχεις συνδεθεί με τον λογαριασμό με τον οποίο αγόρασες.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Ποιες συσκευές, και ποιος χρονοδιακόπτης;";
  @override
  String get toonMijnPlan =>
      "Δείξε το πλάνο μου";
  @override
  String get timerKlaarOverUitleg =>
      "Διαλέγεις σε πόσες ώρες τελειώνει το πρόγραμμα.";
  @override
  String get timerStartOverUitleg =>
      "Διαλέγεις σε πόσες ώρες ξεκινά το πρόγραμμα (καθυστέρηση έναρξης).";
  @override
  String get timerEindtijdUitleg =>
      "Διαλέγεις την ώρα του ρολογιού που τελειώνει το πρόγραμμα.";
  @override
  String get timerGeenUitleg =>
      "Ανάβεις τη συσκευή εσύ. Η εφαρμογή σού λέει τι ώρα.";
  @override
  String get timerHulpKnop =>
      "Πώς το βλέπω στο μηχάνημά μου;";
  @override
  String get timerHulpTitel =>
      "Πώς ρυθμίζω τον χρονοδιακόπτη;";
  @override
  List<String> get timerHulpStappen => [
        "Γέμισε τη συσκευή και διάλεξε το πρόγραμμα.",
        "Πάτα το κουμπί με το μικρό ρολόι, ώσπου ο αριθμός να ταιριάζει με αυτό που λέει η εφαρμογή.",
        "Πάτα έναρξη. Η συσκευή περιμένει και ξεκινά μόνη της. Μετά πάτα «$timerGezet» στην εφαρμογή.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Πώς το αναγνωρίζεις: δεν μπορείς να διαλέξεις χρόνο μικρότερο από τη διάρκεια του προγράμματος. Αν διαλέξεις 3 ώρες, τελειώνει σε 3 ώρες.";
  @override
  String get timerHerkenStartOver =>
      "Πώς το αναγνωρίζεις: μπορείς να διαλέξεις χρόνο μικρότερο από τη διάρκεια του προγράμματος, π.χ. 1 ώρα; Τότε έχεις αυτόν τον χρονοδιακόπτη. Αν διαλέξεις 3 ώρες, ξεκινά σε 3 ώρες.";
  @override
  String get timerHulpMerk =>
      "Κάθε μάρκα το λέει αλλιώς: καθυστέρηση έναρξης, ώρα λήξης, τέλος σε. Δεν το ξέρεις σίγουρα; Δες το εγχειρίδιο της συσκευής σου.";
  @override
  String get zoLaten =>
      "Άφησέ το έτσι";
  @override
  String get geenMeldingen =>
      "Όχι, χωρίς ειδοποιήσεις";
  @override
  String get meldingenLaterAan =>
      "Τις ενεργοποιείς όποτε θέλεις στο $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Θέλεις ειδοποίηση γι’ αυτό το πρωί;";
  @override
  String get plaatsTypHint =>
      "Γράψε τα πρώτα γράμματα";
  @override
  String get plaatsNietGevonden =>
      "Δεν είναι το χωριό σου στη λίστα; Διάλεξε την πιο κοντινή μεγαλύτερη πόλη. Αυτό αρκεί.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: απόψε δεν χρειάζεται τίποτα. Ρύθμισε τον χρονοδιακόπτη αύριο το πρωί.';
  @override
  String get testMeldingKnop => 'Στείλε δοκιμαστική ειδοποίηση';
  @override
  String testMeldingTitel(String titel) => 'Παράδειγμα: $titel';
  @override
  String get testMeldingUitleg =>
      'Αυτή είναι δοκιμή: έτσι είναι η πρωινή σου ειδοποίηση.';
  @override
  String get testMeldingGestuurd =>
      'Η δοκιμαστική ειδοποίηση στάλθηκε. Δεν τη βλέπεις; Δες το «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Η δοκιμαστική ειδοποίηση δεν στάλθηκε.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Σπίτι και εκτός";
  @override
  String get stilleUrenTitel =>
      "Χωρίς προγραμματισμό όταν κοιμάσαι";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Από $from έως $to.";
  @override
  String get thuisKortIemand =>
      "Κάποιος σπίτι τη μέρα";
  @override
  String get thuisKortWeg =>
      "Κανείς σπίτι τη μέρα";
  @override
  String thuisKortVanaf(String tijd) =>
      "Σπίτι από $tijd";
  @override
  String get thuisKortPerDag =>
      "Ανάλογα με τη μέρα";
  @override
  String get stilleUrenAanKort =>
      "όχι όταν κοιμάσαι";
  @override
  String wegKort(String datum) =>
      "λείπεις έως και $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · έγχυση $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · έγχυση $back · χρέωση $cost";
  @override
  String warmtepompKort(String kw) =>
      "Αντλία θερμότητας: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Στη Δανία η εφαρμογή προσθέτει μόνη της το τέλος δικτύου του διαχειριστή σου για κάθε ώρα. Μην το γράψεις εδώ.";
  @override
  String get allInNettariefKies =>
      "Στη Δανία η εφαρμογή προσθέτει το τέλος δικτύου του διαχειριστή σου για κάθε ώρα. Διάλεξε πρώτα τον διαχειριστή δικτύου στο $instellingen → $stroomEnPrijs. Ως τότε δεν βλέπεις ποσά.";
  @override
  String get meldingOplossen =>
      "Διόρθωση";
  @override
  String get batterijVooraf =>
      "Το τηλέφωνό σου περιορίζει τη χρήση μπαταρίας αυτής της εφαρμογής. Μια ειδοποίηση μπορεί τότε να έρθει αργά ή καθόλου. Όρισε τη χρήση μπαταρίας της εφαρμογής σε «Απεριόριστη».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Μπορείς να ξεκινήσεις τη δοκιμή και αργότερα, όταν επιστρέψει ο ήλιος.${zon ? ' Ως τότε η πιο ηλιόλουστη στιγμή της ημέρας μένει δωρεάν.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Στη δοκιμή σου των $dagen ημερών δεν μετρήθηκε ακόμη κανένας κύκλος ούτε συμβουλή: είχε λίγο ήλιο.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Στη δοκιμή σου των $dagen ημερών δεν μετρήθηκε ακόμη κανένας κύκλος ούτε συμβουλή.";
  @override
  String get thuisWisselt =>
      "Αλλάζει κάθε μέρα";
  @override
  String get thuisWisseltDagen =>
      "Πάτησε τις μέρες που κάποιος είναι σπίτι τη μέρα.";
  @override
  String get thuisWisseltMeer =>
      "Δική σου ώρα για κάθε μέρα διαλέγεις στις $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Καλύτερα όχι τη νύχτα;";
  @override
  String get nieuwTijden =>
      "Η εφαρμογή επιλέγει τώρα τις ώρες έναρξης με μεγαλύτερη ακρίβεια. Γι’ αυτό μπορεί να διαφέρουν από αυτές που συνήθισες.";
  @override
  String get nieuwOverdagWeg =>
      "Δεν είναι κανείς σπίτι την ημέρα; Η εφαρμογή λέει τώρα τι είναι καλύτερο να κάνεις πριν φύγεις και τι όταν γυρίσεις.";
  @override
  String get nieuwAutoZon =>
      "Το αυτοκίνητό σου παίρνει τώρα πιο συχνά ώρα φόρτισης με τον δικό σου ήλιο.";
  @override
  String get nieuwLangApparaat =>
      "Μια αντλία πισίνας ή άλλη συσκευή που δουλεύει για ώρες παίρνει τώρα τις πιο ηλιόλουστες ώρες.";
  @override
  String get nieuwTimerStap =>
      "Ο χρονοδιακόπτης σου πηγαίνει με βήματα 2 ή 3 ωρών; Τώρα μπορείς να το δηλώσεις στις συσκευές σου. Έτσι η συμβουλή ταιριάζει στον χρονοδιακόπτη.";
  @override
  String get nieuwKoppelenZon =>
      "Νέο: σύνδεσε τον μετρητή, τον μετατροπέα ή την μπαταρία σπιτιού, συνήθως στο δικό σου wifi. Τότε η εφαρμογή δείχνει τι δίνουν πραγματικά τώρα τα πάνελ σου και τι περισσεύει.";
  @override
  String get nieuwKoppelenAccu =>
      "Νέο: σύνδεσε τον μετατροπέα ή την μπαταρία, συνήθως στο δικό σου wifi. Τότε η εφαρμογή δείχνει πόσο γεμάτη είναι πραγματικά τώρα η μπαταρία σου και τι δίνουν τα πάνελ σου.";
  @override
  String get nieuwKoppelenMeter =>
      "Νέο: σύνδεσε τον έξυπνο μετρητή στο δικό σου wifi. Τότε η εφαρμογή δείχνει τι παίρνει τώρα το σπίτι σου από το δίκτυο. Μόνο ανάγνωση, μόνο στο σπίτι.";
  @override
  String get nieuwGrafieken =>
      "Νέο στο «$meerKnop»: $grafiekTitel. Εκεί βλέπεις τι μέτρησαν οι συνδεδεμένες συσκευές σου, και ανά ημέρα.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Νέο στο «$meerKnop»: $grafiekTitel. Εκεί βλέπεις τις σημερινές τιμές ρεύματος και τις αυριανές, μόλις γίνουν γνωστές.";
  @override
  String get nieuwHuisgenoten =>
      "Το νοικοκυριό συνδέεται τώρα με μια πρόσκληση που ισχύει 10 λεπτά. Ένα τηλέφωνο που είναι ήδη συνδεδεμένο εγκρίνει το νέο. Μετά μοιράζεστε και τις συνδεδεμένες συσκευές και ό,τι μετράνε.";
  @override
  String get nieuwSleutels =>
      "Νέο: τα κλειδιά των συσκευών σου μπορούν να μπουν στο αντίγραφο ασφαλείας, κρυπτογραφημένα με μια φράση πρόσβασης που ξέρεις μόνο εσύ. Έτσι δεν χρειάζεται να συνδέσεις ξανά τις συσκευές σου σε νέο τηλέφωνο.";
  @override
  String get nieuwJapan =>
      "Νέο στην Ιαπωνία: η εφαρμογή ξέρει τώρα τις τιμές ρεύματος της JEPX για την περιοχή σου. Αλλάζει η τιμή σου κάθε ώρα; Τότε διάλεξε «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Πόσο μεγάλη είναι η μπαταρία του σπιτιού σου;";
  @override
  String get accuWeetNiet =>
      "Δεν ξέρω";
  @override
  String get accuZonderGrootte =>
      "Χωρίς το μέγεθος, η εφαρμογή δεν εκτιμά το βράδυ. Το μέγεθος θα το βρεις στην εφαρμογή ή στο εγχειρίδιο της μπαταρίας.";
  @override
  String get accuHint =>
      "Συμπλήρωσε το μέγεθος και η εφαρμογή θα εκτιμήσει το βράδυ.";
  @override
  String get accuBruikbaar =>
      "Ωφέλιμο μέρος";
  @override
  String get accuRendement => "Απόδοση φόρτισης και εκφόρτισης (από το φύλλο δεδομένων)";
  @override
  String get accuVermogen =>
      "Φόρτιση και εκφόρτιση, έως";
  @override
  String accuStandaard(String v) =>
      "Δεν ξέρεις; Άφησέ το έτσι: η εφαρμογή υπολογίζει τότε με $v.";
  @override
  String get accuStandVraag =>
      "Πόσο γεμάτη είναι τώρα;";
  @override
  String accuStand(int pct, String tijd) =>
      "Στάθμη: ${percent(pct)} (στις $tijd). Η εφαρμογή υπολογίζει από εκεί.";
  @override
  String get accuUitlegTitel =>
      "Έτσι εκτιμά η εφαρμογή την μπαταρία σου";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Η εφαρμογή υπολογίζει ανά μισή ώρα.\n\nΗ μπαταρία φορτίζει μόνο με ήλιο που δεν χρησιμοποιούν το σπίτι και οι προγραμματισμένες συσκευές, και όχι πιο γρήγορα απ’ ό,τι όρισες. Χωρίς ήλιο δίνει ρεύμα στο σπίτι: το βράδυ $avondKw\u00A0kW, τη νύχτα $nachtKw\u00A0kW (επιλογή της εφαρμογής). Από ό,τι μπαίνει, επιστρέφει περίπου το ${percent(rt)}. Ο αριθμός είναι ενός κατασκευαστή (Tesla Powerwall 3, φύλλο δεδομένων 2023)· στη δική σου μπαταρία μπορεί να διαφέρει. Αν η εφαρμογή δεν ξέρει πόσο γεμάτη είναι, παίρνει τη χθεσινή εκτίμηση, αλλιώς: άδεια τα μεσάνυχτα. Όλα είναι εκτίμηση.";
  @override
  String accuTot(String tijd) =>
      "Φτάνει μέχρι περίπου τις $tijd.";
  @override
  String get accuTotOchtend =>
      "Φτάνει μέχρι το πρωί.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: απόψε από την μπαταρία σου, από τις $tijd";
  @override
  String accuAuto(String kwh) =>
      "Εκτίμηση: περίπου $kwh\u00A0kWh από την μπαταρία σου. Ό,τι παίρνει το αυτοκίνητο, δεν το παίρνει το σπίτι τη νύχτα.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Τα μεσάνυχτα είχε περίπου $kwh\u00A0kWh: από τη στάθμη που έδωσες.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Τα μεσάνυχτα είχε περίπου $kwh\u00A0kWh: η χθεσινή εκτίμηση.";
  @override
  String get accuWhyStartLeeg =>
      "Δεν ξέρουμε πόσο γεμάτη ήταν: υποθέτουμε ότι ήταν άδεια τα μεσάνυχτα.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Η μπαταρία σου: $kwh\u00A0kWh, ${percent(pct)} ωφέλιμο, φόρτιση και εκφόρτιση έως $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Σήμερα ο ήλιος τη φορτίζει με περίπου $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Μετά τη δύση του ήλιου, το σπίτι σου χρησιμοποιεί περίπου $kwh\u00A0kWh από αυτήν (ψυγείο, φως).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: περίπου $kwh\u00A0kWh από την μπαταρία σου.";
  @override
  String accuOverzicht(String kwh) =>
      "Από την μπαταρία για τις συσκευές σου: περίπου $kwh\u00A0kWh δικού σου ήλιου (εκτίμηση).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Σήμερα μένει εκτός πλάνου και ειδοποιήσεων.';
  @override
  String get alGedaanUitleg =>
      'Δεν μετράει ως εξοικονόμηση.';
  @override
  String get alGedaan =>
      'Έγινε ήδη';
  @override
  String get alGedaanNietGeteld =>
      'Έγινε ήδη. Δεν μετράει ως εξοικονόμηση.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: δεν χωράει σήμερα. Δεν θέλεις να προγραμματίζεται τίποτα από τις $van έως τις $tot.'
          : '$naam: δεν χωράει αύριο. Δεν θέλεις να προγραμματίζεται τίποτα από τις $van έως τις $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: σήμερα δεν είναι κανείς σπίτι να το ανάψει.'
          : '$naam: αύριο δεν θα είναι κανείς σπίτι να το ανάψει.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: σήμερα δεν χωράει στις φθηνές ώρες μέσα στη μέρα. Βάλ’ το μπρος όποτε σε βολεύει."
          : "$naam: αύριο δεν χωράει στις φθηνές ώρες μέσα στη μέρα. Βάλ’ το μπρος όποτε σε βολεύει.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: σήμερα καμία στιγμή εκτός των ακριβών ωρών.'
          : '$naam: αύριο καμία στιγμή εκτός των ακριβών ωρών.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Σε 3 φάσεις περισσεύει σήμερα πολύ λίγος ήλιος: χρειάζονται τουλάχιστον $kw.'
          : 'Σε 3 φάσεις θα περισσέψει αύριο πολύ λίγος ήλιος: χρειάζονται τουλάχιστον $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Σε 1 φάση γίνεται από τις $van έως τις $tot, αν το επιτρέπει ο φορτιστής ή το αυτοκίνητο.';
  @override
  String widgetKlaar(String tijd) =>
      'τέλος $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: τόσο μπορεί να αποδώσει. Τι αποδίδει σε σένα θα το δεις στο «$overzichtTitel» μετά από μερικές εβδομάδες.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Η δοκιμή σου ξεκίνησε';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Η εφαρμογή μπορεί τώρα να σε βοηθήσει πραγματικά. Γι’ αυτό από σήμερα τρέχει η δωρεάν δοκιμή σου των $dagen ημερών. Ήθελες απλώς να τη δοκιμάσεις; Επανάφερε τις ρυθμίσεις σου ($pad) μέσα σε ${_dagen(proberen)} και αυτή η δοκιμή δεν θα μετρήσει. Αυτό μπορείς να το κάνεις μία φορά.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Το «$stilleUrenTitel» είναι ενεργό ($van\u2060–\u2060$tot). Γι’ αυτό αυτή η ειδοποίηση δεν έρχεται: η εφαρμογή δεν προγραμματίζει τότε τίποτα τη νύχτα.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Το «$stilleUrenTitel» είναι ενεργό ($van\u2060–\u2060$tot). Αυτή η ειδοποίηση έρχεται μόνο για μια φθηνή νύχτα εκτός αυτών των ωρών.';
  @override
  String get stilleUrenAuto => 'Δεν ισχύει για το αυτοκίνητο: φορτίζει αθόρυβα.';
  @override
  String get autoBoilerWarmtepompTitel => 'Αυτοκίνητο, θερμοσίφωνας και αντλία θερμότητας';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Σήμερα η αντλία θερμότητάς σου χρησιμοποιεί μόνη της τον ήλιο (${approx('$kw\u00A0kW')}). Μένει πολύ λίγος για τις συσκευές σου.'
          : 'Αύριο η αντλία θερμότητάς σου θα χρησιμοποιεί μόνη της τον ήλιο (${approx('$kw\u00A0kW')}). Μένει πολύ λίγος για τις συσκευές σου.')
      : 'Η αντλία θερμότητάς σου χρησιμοποιεί τη μέρα ${approx('$kw\u00A0kW')} από τον ήλιο. Οι ώρες το λαμβάνουν υπόψη.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Δεν ενημερώθηκε: τώρα χρησιμοποιείται άλλο σπίτι.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Αυτή η σύνδεση ανήκει στο «$naam». Η εφαρμογή μοιράζεται κύκλους και ρυθμίσεις μόνο όσο χρησιμοποιείται αυτό το σπίτι.";
  @override
  String get huisAlleenZon =>
      "Μετράνε μόνο οι κύκλοι με ήλιο. Το «Έγινε ήδη» το βλέπει και το υπόλοιπο νοικοκυριό, μόνο για σήμερα. Το «Όχι σήμερα» μένει δικό σου. Βλέπουν επίσης πότε έβαλες μια συσκευή.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Πάρε τις ρυθμίσεις από το τηλέφωνο $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Πάρε τις ρυθμίσεις από το τηλέφωνο: $name";
  @override
  String get huisgenootVeranderd =>
      "Κάποιος στο νοικοκυριό άλλαξε κάτι. Να το πάρεις;";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Ρυθμισμένο αλλιώς σε αυτό το τηλέφωνο: $wat. Αν το πάρεις, αλλάζει κι αυτό.';
  @override
  String get huisgenootBekijken =>
      "Προβολή";
  @override
  String get pauzeSamenTitel =>
      "Παύση";
  @override
  String get pauzeSamenUitleg =>
      "Για λίγο χωρίς ειδοποιήσεις. Λείπεις; Τότε ούτε πλάνο ούτε widget. Το τελευταίο βράδυ όμως έρχεται η ειδοποίηση για την επόμενη μέρα.";
  @override
  String get pauzeOokPlan =>
      "Ούτε πλάνο ούτε widget (λείπω)";
  @override
  String get huisToevoegenNog =>
      "Προσθήκη ακόμη ενός σπιτιού";
  @override
  String get jeGegevens =>
      "Νέο τηλέφωνο";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Οι κανόνες υπολογισμού είναι δημόσιοι';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Σπίτια";
  @override
  String get huisToevoegen =>
      "Προσθήκη δεύτερου σπιτιού";
  @override
  String get huisToevoegenUitleg =>
      "Για παράδειγμα ένα εξοχικό. Κάθε σπίτι έχει δική του τοποθεσία, πάνελ, συσκευές και ημερολόγιο.";
  @override
  String get huisToevoegenKnop =>
      "Προσθήκη";
  @override
  String get huisNaamDit =>
      "Όνομα αυτού του σπιτιού";
  @override
  String get huisNaamNieuw =>
      "Όνομα του νέου σπιτιού";
  @override
  String get huisNaamThuis =>
      "Σπίτι";
  @override
  String get huisNaamVakantie =>
      "Εξοχικό";
  @override
  String get huisNieuwStart =>
      "Το νέο σπίτι ξεκινά με τις ίδιες ρυθμίσεις, χωρίς ημερολόγιο. Μετά διάλεξε στις ρυθμίσεις ($grpPlaatsPanelen) την τοποθεσία και τα πάνελ του.";
  @override
  String huisWisselMislukt(String name) =>
      "Η αλλαγή δεν πέτυχε. Μένεις στο $name. Δοκίμασε ξανά αργότερα.";
  @override
  String huisWisselVraag(String name) =>
      "Αλλαγή σε $name; Η εφαρμογή ξεκινά ξανά με τις ρυθμίσεις και το ημερολόγιο εκείνου του σπιτιού.";
  @override
  String get huisWisselen =>
      "Αλλαγή";
  @override
  String get huisInGebruik =>
      "Σε χρήση";
  @override
  String get huisHernoemen =>
      "Μετονομασία";
  @override
  String get huisVerwijderen =>
      "Αφαίρεση σπιτιού";
  @override
  String huisVerwijderVraag(String name) =>
      "Αφαίρεση του $name; Οι ρυθμίσεις και το ημερολόγιο εκείνου του σπιτιού θα διαγραφούν. Δεν αναιρείται.";
  @override
  String huisOpties(String naam) =>
      "Επιλογές για $naam";
  @override
  String get huisAppBreed =>
      "Η γλώσσα, οι ειδοποιήσεις και η αγορά σου ισχύουν για όλα τα σπίτια. Το νοικοκυριό ανήκει σε ένα σπίτι. Ένα αρχείο για νέο τηλέφωνο περιέχει όλα τα σπίτια.";
  @override
  String batterijAvond(String kwh) =>
      "Εκτίμηση: μετά τη δύση του ήλιου η μπαταρία σου δίνει περίπου $kwh\u00A0kWh για το βράδυ.";
  @override
  String get batterijWhyTitel =>
      "Πώς εκτιμούμε την μπαταρία σου";
  @override
  String get batterijWhyRendement =>
      "Από τον ήλιο που μπαίνει, βγαίνει ξανά περίπου το 89%: ένα μέρος χάνεται στη φόρτιση και ένα στην εκφόρτιση. Ο αριθμός είναι ενός κατασκευαστή (Tesla Powerwall 3, φύλλο δεδομένων 2023). Η δική σου μπαταρία μπορεί να διαφέρει.";
  @override
  String get batterijWhyOnzeker =>
      "Είναι εκτίμηση: ο ήλιος, η πραγματική σου κατανάλωση και η στάθμη της μπαταρίας μπορεί να διαφέρουν.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Αντλία πισίνας";
  @override
  String get ogGeneratorKnop =>
      "Γεννήτρια";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Θα αφήσω τη γεννήτρια να δουλέψει $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Πόση ώρα;";
  @override
  String get ogGeneratorKw =>
      "Πόσα kW πάνε στην μπαταρία;";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Μετράει εκείνη τη μέρα ως +$kwh\u00A0kWh, τη στιγμή που η μπαταρία είναι πιο άδεια. Είναι δικά σου νούμερα.";
  @override
  String ogGenerator(String kwh) =>
      "Γεννήτρια: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "Σε %";
  @override
  String get ogInVolt =>
      "Σε βολτ";
  @override
  String get ogVoltUitleg =>
      "Μέτρα την τάση όταν η μπαταρία δεν έχει φορτίσει ούτε δώσει ρεύμα για 6 ώρες. Για παράδειγμα νωρίς το πρωί, πριν πέσει ήλιος στα πάνελ, με όσο το δυνατόν περισσότερα κλειστά. Υπό φορτίο η μπαταρία φαίνεται πιο άδεια απ’ ό,τι είναι. Ο πίνακας είναι της Trojan, για ανοιχτές μπαταρίες μολύβδου-οξέος στους 25\u00A0°C. Για AGM ή gel είναι εκτίμηση.";
  @override
  String get inAgenda =>
      "Προσθήκη στο ημερολόγιο";
  @override
  String agendaTitel(String apparaat) =>
      "Άναψε: $apparaat";
  @override
  String get agendaMislukt =>
      "Δεν βρέθηκε ημερολόγιο σε αυτό το τηλέφωνο.";
  @override
  String get csvKnop =>
      "Ημερολόγιο χρήσης ως υπολογιστικό φύλλο (CSV)";
  @override
  String get fooiUitleg =>
      "Ένα φιλοδώρημα βοηθά να πληρωθούν οι διακομιστές για τον καιρό, τις τιμές ρεύματος και την κοινή χρήση με όσους μένεις, καθώς και το κόστος της ίδιας της ανάπτυξης, όπως το GitHub. Έτσι το SunMoment μένει χωρίς διαφημίσεις και χωρίς λογαριασμό, και δωρεάν για όποιον δεν μπορεί να πληρώσει. Το φιλοδώρημα είναι εθελοντικό: δεν παίρνεις τίποτα επιπλέον σε αντάλλαγμα.";
  @override
  String fooiKnop(String prijs) =>
      "Φιλοδώρημα $prijs";
  @override
  String get fooiDank =>
      "Σ’ ευχαριστώ πολύ για το φιλοδώρημά σου.";
  @override
  String get fooiMinder =>
      "Ένα φιλοδώρημα λιγότερο";
  @override
  String get fooiMeer =>
      "Ένα φιλοδώρημα ακόμη";
  @override
  String get fooiAantal =>
      "Αριθμός φιλοδωρημάτων";
  @override
  String get fooiAantalInPlay =>
      "Περισσότερα από ένα; Διάλεξε τον αριθμό στην οθόνη πληρωμής του Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Η δική σου τιμή ανά kWh";
  @override
  String get allInUitleg =>
      "Με ωριαίες τιμές πληρώνεις περισσότερα από την τιμή του χρηματιστηρίου. Γράψε τι προστίθεται ανά kWh, όπως γράφει ο λογαριασμός ή το συμβόλαιό σου: φόρους και χρεώσεις, και το περιθώριο του προμηθευτή σου, και τα δύο χωρίς ΦΠΑ. Τότε βλέπεις πόσο κοστίζει κάθε κύκλος, σε λεπτά. Χωρίς αυτούς τους αριθμούς βλέπεις μόνο φθηνό και ακριβό. Άδειασε τα πεδία για να σβήσεις την τιμή σου.";
  @override
  String get allInBelasting =>
      "Φόροι και χρεώσεις ανά kWh (χωρίς ΦΠΑ)";
  @override
  String get allInOpslag =>
      "Περιθώριο προμηθευτή ανά kWh (χωρίς ΦΠΑ)";
  @override
  String get allInBtw =>
      "ΦΠΑ";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Παράδειγμα: με τιμή χρηματιστηρίου $beurs ανά kWh πληρώνεις $prijs ανά kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag με τη δική σου τιμή";
  @override
  String get vergelijkFormule =>
      "Υπολόγισε τον μέσο όρο με τη δική σου τιμή";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Μέσος όρος των $uren ωρών που ξέρει η εφαρμογή· κάθε ώρα μετράει το ίδιο. Ο ετήσιος λογαριασμός σου είναι πιο ακριβής: μετράει πότε χρησιμοποίησες πραγματικά ρεύμα.";
  @override
  String get voorproefTitel =>
      "Έγχυση στο δίκτυο ανά έτος";
  @override
  String get voorproefVeld =>
      "kWh που έδωσες στο δίκτυο πέρσι (από τον ετήσιο λογαριασμό)";
  @override
  String voorproefTekst(String kwh) =>
      "Δίνεις στο δίκτυο ${approxKwh(kwh)} τον χρόνο.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Με $n× την εβδομάδα με δικό σου ήλιο, δίνεις στο δίκτυο ${approxKwh(kwh)} λιγότερες τον χρόνο. Είναι εκτίμηση.";
  @override
  String get voorproefStaffels =>
      "Σε ορισμένους προμηθευτές η χρέωση έγχυσης είναι κλιμακωτή: πάνω από έναν αριθμό kWh πληρώνεις μεγαλύτερο ποσό. Ο δικός σου προμηθευτής μπορεί να σου πει πώς ισχύει για σένα.";
  @override
  String balkonTitel(int watt) =>
      "Τι θα έδιναν $watt W στο μπαλκόνι μου;";
  @override
  String get balkonUitleg =>
      "Μόνο μια δοκιμή: οι ρυθμίσεις σου δεν αλλάζουν. Η εφαρμογή υπολογίζει με κοινά ηλιακά πάνελ των 430\u00A0Wp το καθένα. Διάλεξε παρακάτω πόσο ισχυρό είναι το σετ σου.";
  @override
  String get balkonRechtop =>
      "Όρθια (στο κάγκελο του μπαλκονιού)";
  @override
  String get balkonSchuin =>
      "Με κλίση (στο έδαφος ή σε επίπεδη ταράτσα)";
  @override
  String balkonJaar(String kwh) =>
      "Σε μια κανονική χρονιά ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Σήμερα, με τον τωρινό καιρό: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Τόσα παράγουν τα πάνελ. Εξοικονομείς μόνο σε ό,τι χρησιμοποιεί το σπίτι σου εκείνη τη στιγμή· τα υπόλοιπα πηγαίνουν συχνά στο δίκτυο χωρίς αποζημίωση.";
  @override
  String get balkonNietOpgeslagen =>
      "Είναι εκτίμηση σε kWh. Δεν αποθηκεύτηκε τίποτα. Η εφαρμογή υπολογίζει με μπαλκόνι χωρίς σκιά. Αν πέφτει σκιά, είναι λιγότερα.";
  @override
  String get stroomkaartTitel =>
      "Τιμή ανά ώρα";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Τιμή ανά ώρα. Φθηνά: $goedkoop. Ακριβά: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Με τη δική σου τιμή: από ${approx(laag)} έως ${approx(hoog)} ανά kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Στο σπίτι ανά ημέρα";
  @override
  String get weekroosterUitleg =>
      "Για παράδειγμα, στο σπίτι τη Δευτέρα και στη δουλειά την Τετάρτη. Το στεγνωτήριο και οι συσκευές χωρίς χρονοδιακόπτη περιμένουν τότε μέχρι να είναι κάποιος σπίτι.";
  @override
  String get weekroosterThuis =>
      "Στο σπίτι";
  @override
  String get weekroosterWegWisselt =>
      "Εκτός, η ώρα αλλάζει";
  @override
  String weekroosterWegTot(String tijd) =>
      "Εκτός, σπίτι από τις $tijd";
  @override
  String get weekroosterGelijk =>
      "Ίδια κάθε μέρα";
  @override
  String get huisInstellingenOvernemen =>
      "Πάρε τις ρυθμίσεις από το νοικοκυριό";
  @override
  String get huisInstellingenVraag =>
      "Να πάρεις τις ρυθμίσεις από το νοικοκυριό σου;";
  @override
  String get huisInstellingenUitleg =>
      "Ο τόπος, η στέγη, οι συσκευές, οι χρονοδιακόπτες, το συμβόλαιο και οι τιμές, ο διαχειριστής δικτύου και το αυτοκίνητο γίνονται όπως στο άλλο τηλέφωνο. Οι ειδοποιήσεις, η γλώσσα, το «$grpThuisWeg», η αγορά και η σύνδεση μένουν δικές σου.";
  @override
  String get huisInstellingenKnop =>
      "Πάρ’ τες";
  @override
  String get huisInstellingenKlaar =>
      "Οι ρυθμίσεις μεταφέρθηκαν";
  @override
  String get huisInstellingenFout =>
      "Δεν πέτυχε. Δοκίμασε ξανά αργότερα.";
  @override
  String get huisInstellingenDelen =>
      "Το νοικοκυριό σου παίρνει επίσης τον τόπο, τη στέγη, τις συσκευές, τους χρονοδιακόπτες, το συμβόλαιο, τις τιμές και το αυτοκίνητό σου, κρυπτογραφημένα, για να μπορεί να τα πάρει. Αυτό δεν γίνεται ποτέ μόνο του. Βλέπει επίσης το όνομα αυτού του τηλεφώνου.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Κοινοποίηση των ρυθμίσεών μου στο νοικοκυριό";
  @override
  String wegVanTot(String van, String tot) =>
      "Απουσία από $van έως και $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Λείπεις έως και $tot. Ως τότε χωρίς πλάνο και χωρίς ειδοποιήσεις.${offGrid ? " Η εφαρμογή παρακολουθεί μόνο την μπαταρία." : ""}";
  @override
  String get wegTerug =>
      "Γύρισα";
  @override
  String get wegWidget =>
      "Λείπεις";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Αύριο λείπεις";
  @override
  String get dakPlatLiggend =>
      'Οριζόντια (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Επίπεδη στέγη με ανατολή και δύση; Κάν’ τη δύο μέρη';
  @override
  String get warmtepompVraag =>
      'Αντλία θερμότητας για θέρμανση';
  @override
  String warmtepompKw(String kw) =>
      'Τη μέρα τον χειμώνα ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Εκτίμηση. Τον χειμώνα μια αντλία θερμότητας παίρνει ρεύμα και τη μέρα. Αυτό το ρεύμα πηγαίνει πρώτα στην αντλία, οπότε μένει λιγότερος ήλιος για τις συσκευές σου. Τις πιο ήπιες μέρες η εφαρμογή υπολογίζει λιγότερο, τις ζεστές μέρες τίποτα. Πόσο παίρνει τη μέρα ίσως το δείχνει η εφαρμογή της αντλίας σου. Μη μετράς εδώ το ζεστό νερό. Γι’ αυτό ρωτά η εφαρμογή στον θερμοσίφωνα.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Φθηνότερα απόψε: $venster';
  @override
  String get avondmeldingNacht =>
      'Βραδινή ειδοποίηση: φθηνή νύχτα';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Τι στέλνει η εφαρμογή";
  @override
  String get privacyKopWeer =>
      "Καιρός";
  @override
  String get privacyKopHuisgenoten =>
      "Νοικοκυριό";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Χωρίς λογαριασμό. Η εφαρμογή δεν μας στέλνει τίποτα που μπορούμε να διαβάσουμε.",
        "Μόνο ένα μήνυμα σχολίων που στέλνεις εσύ φτάνει σε εμάς.",
        "Όλες οι ρυθμίσεις σου μένουν στο τηλέφωνό σου, εκτός αν συνδέσεις το νοικοκυριό σου. Με δυναμικό τιμολόγιο το τηλέφωνό σου κατεβάζει επίσης από το Bunny.net το αρχείο τιμών της ζώνης τιμών σου.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Το ίδιο το τηλέφωνό σου ζητά την πρόγνωση (δεδομένα από μετεωρολογικές υπηρεσίες, όπως η γερμανική DWD). Όπως σε κάθε αίτημα στο διαδίκτυο, η πηγή του καιρού βλέπει τη διεύθυνση IP σου.",
        "Η πρόγνωσή σου φτιάχνεται για το δικό σου σημείο. Το τηλέφωνό σου κατεβάζει μια μεγάλη περιοχή από τα αρχεία καιρού μας στο Bunny.net και διαλέγει μόνο του το σημείο σου. Έτσι κανείς δεν μαθαίνει πού μένεις. Όπως σε κάθε αίτημα στο διαδίκτυο, το Bunny.net βλέπει τη διεύθυνση IP σου, αλλά όχι το σημείο σου ούτε τις ρυθμίσεις σου.",
        "Το Bright Sky είναι μόνο εφεδρεία: αν τα δικά μας αρχεία καιρού αποτύχουν, ένα τηλέφωνο Android ζητά τον καιρό από το Bright Sky. Τότε το Bright Sky παίρνει την τοποθεσία σου, στρογγυλεμένη σε μια περιοχή περίπου 10 km. Όχι σε iPhone και iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Μόνο αν συνδέσεις το νοικοκυριό σου.",
        "Τότε η λίστα σου με το ποια συσκευή ξεκίνησες και πότε, και οι ρυθμίσεις του σπιτιού σου (τόπος, στέγη, συσκευές, συμβόλαιο), περνούν κρυπτογραφημένες από το μικρό μας script στο Bunny.net. Επίσης περνά ποια συσκευή σημείωσες σήμερα ως Έγινε ήδη. Αυτό δεν μετρά ποτέ ως εξοικονόμηση.",
        "Δεν μπορούμε να τις διαβάσουμε. Ένα μέλος του νοικοκυριού παίρνει τις ρυθμίσεις σου μόνο με ένα κουμπί, ποτέ από μόνο του.",
      ];
  @override
  String get privacyAllesLezen =>
      "Διάβασέ τα όλα";
  @override
  String get beloftesKop =>
      "Υποσχέσεις που μπορείς να ελέγξεις";
  @override
  String get belofteAccount =>
      "Χωρίς λογαριασμό";
  @override
  String get belofteAccountCheck =>
      "Δεν δημιουργείς λογαριασμό σε εμάς και δεν συνδέεσαι ποτέ σε εμάς.";
  @override
  String get belofteTracking =>
      "Χωρίς παρακολούθηση";
  @override
  String belofteTrackingCheck(String online) =>
      "Στο «$online» βλέπεις τα τελευταία αιτήματα της εφαρμογής και πού πήγαν.";
  @override
  String get belofteData =>
      "Τα δεδομένα σου είναι δικά σου";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: όλα τα δεδομένα σου σε ένα αρχείο.";
  @override
  String get belofteSom =>
      "Κάθε εξοικονόμηση έχει τον υπολογισμό της";
  @override
  String get belofteSomCheck =>
      "Πάτησε το (i) δίπλα σε μια εξοικονόμηση.";
  @override
  String get belofteOnafhankelijk =>
      "Ανεξάρτητη";
  @override
  String get belofteOnafhankelijkCheck =>
      "Καμία συμφωνία με εταιρείες ενέργειας. Χωρίς διαφημίσεις, χωρίς συνδρομή.";
  @override
  String get helpVerbeterenTitel =>
      "Βοήθησε να γίνει καλύτερο το SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Στείλε μερικούς αριθμούς. Πρώτα τους βλέπεις εσύ.";
  @override
  String get helpVerbeterenUitleg =>
      "Το SunMoment δεν έχει λογισμικό παρακολούθησης. Θέλεις να βοηθήσεις; Τότε στείλε αυτούς τους αριθμούς. Τους βλέπεις παρακάτω ακριβώς όπως θα μπουν στο email. Τίποτα δεν φεύγει μόνο του: το email το στέλνεις εσύ, και πριν μπορείς να σβήσεις ό,τι θέλεις.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'περίπου\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Όλα είναι δωρεάν για εσένα";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Δεν έχεις ηλιακά πάνελ και πληρώνεις την ίδια τιμή όλη μέρα. Τότε δεν υπάρχει τίποτα να ξεκλειδωθεί: όλα στην εφαρμογή μένουν δωρεάν. Αν προστεθούν πάνελ, φθηνές ώρες ή ωριαίες τιμές, μπορείς να ξεκινήσεις εδώ, όποτε θέλεις, τη δωρεάν δοκιμή $dagen ημερών."
      : "Δεν έχεις ηλιακά πάνελ και πληρώνεις την ίδια τιμή όλη μέρα. Τότε δεν υπάρχει τίποτα να ξεκλειδωθεί: όλα στην εφαρμογή μένουν δωρεάν. Αν προστεθούν πάνελ, φθηνές ώρες ή ωριαίες τιμές, τότε ξεκινά η δωρεάν δοκιμή $dagen ημερών.";
  @override
  String get koopMens =>
      "Η αγορά σου πληρώνει τις προγνώσεις καιρού και κρατά την εφαρμογή χωρίς διαφημίσεις και χωρίς λογαριασμό SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Πληρώνεις την ίδια τιμή όλη μέρα. Θα σε συνέφερε ένα συμβόλαιο με φθηνές ώρες; Γράψε τις τιμές μιας προσφοράς που βρήκες εσύ.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Η τιμή σου τώρα: $prijs ανά kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Τιμή στις φθηνές ώρες, με όλα μέσα";
  @override
  String get vergelijkDuur =>
      "Τιμή στις ακριβές ώρες, με όλα μέσα";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Γράψε πρώτα τη δική σου τιμή ανά kWh. Τότε η εφαρμογή μπορεί να συγκρίνει.";
  @override
  String get vergelijkEenAltijd =>
      "Με αυτές τις τιμές η δική σου τιμή είναι πάντα χαμηλότερη.";
  @override
  String get vergelijkUrenAltijd =>
      "Με αυτές τις τιμές ένα συμβόλαιο με φθηνές ώρες είναι πάντα φθηνότερο. Ακόμη και η τιμή του στις ακριβές ώρες είναι χαμηλότερη από τη δική σου τιμή.";
  @override
  String vergelijkDrempel(int procent) =>
      "Οι φθηνές ώρες εξοικονομούν χρήματα μόνο αν χρησιμοποιείς πάνω από ${percent(procent)} του ρεύματός σου στις φθηνές ώρες.";
  @override
  String get vergelijkUurUitleg =>
      "Έχεις συμβόλαιο με ωριαίες τιμές. Σύγκρινε τι πλήρωσες κατά μέσο όρο με μία σταθερή τιμή.";
  @override
  String get vergelijkGemiddeld =>
      "Μέση τιμή που πλήρωσες ανά kWh, με όλα μέσα (από τον λογαριασμό σου)";
  @override
  String get vergelijkVast =>
      "Σταθερή τιμή για σύγκριση, με όλα μέσα";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Με ωριαίες τιμές πλήρωσες περίπου $verschil λιγότερα ανά kWh από αυτή τη σταθερή τιμή.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Αυτή η σταθερή τιμή είναι περίπου $verschil ανά kWh χαμηλότερη από ό,τι πλήρωσες με ωριαίες τιμές.";
  @override
  String get vergelijkGelijk =>
      "Με αυτές τις τιμές κοστίζει περίπου το ίδιο.";
  @override
  String get vergelijkZonderPrijzen =>
      "Συμπλήρωσε και τις δύο τιμές παραπάνω και η εφαρμογή θα τις συγκρίνει.";
  @override
  String get vergelijkGrens =>
      "Εδώ μετρά μόνο η τιμή ανά kWh. Πάγια μηνιαία τέλη και εκπτώσεις δεν περιλαμβάνονται· σύγκρινέ τα εσύ. Η εφαρμογή δεν αναφέρει προμηθευτές.";
  @override
  String get prijzenVeranderdTitel =>
      "Άλλαξαν οι τιμές σου;";
  @override
  String get prijzenVeranderdTekst =>
      "Οι τιμές μπορεί να αλλάξουν, για παράδειγμα με τον νέο χρόνο ή με νέο συμβόλαιο. Ρίξε μια ματιά στον τελευταίο σου λογαριασμό. Με τις σωστές τιμές, τα ποσά στην εφαρμογή είναι σωστά.";
  @override
  String get prijzenNakijken =>
      "Έλεγχος τιμών";
  @override
  String get prijzenKloppen =>
      "Ισχύουν ακόμη";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Κανόνες και ποσά για τη χώρα σου ελέγχθηκαν τελευταία φορά σ${_lidwoordDatum(datumEind(datumMetJaar(d)))}";
  @override
  String get stroomEnPrijs =>
      'Ρεύμα και τιμή';
  @override
  String get zonnepanelenGeen =>
      'Ηλιακά πάνελ: κανένα';
  @override
  String get geenAuto =>
      'Χωρίς αυτοκίνητο';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Αυτοκίνητο: $phases φάση, $amps\u00A0A', other: 'Αυτοκίνητο: $phases φάσεις, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 αυτοκίνητα';
  @override
  String get kwhPerBeurtVraag =>
      'Πόσο ρεύμα καταναλώνει ένας κύκλος;';
  @override
  String kwhStandaard(String v) =>
      'Δεν ξέρεις; Άφησέ το στο $v.';
  @override
  String get drogerSoortVraag =>
      'Τι στεγνωτήριο έχεις;';
  @override
  String get drogerCondens =>
      'Στεγνωτήριο συμπύκνωσης ή εξαερισμού';
  @override
  String get drogerWarmtepomp =>
      'Στεγνωτήριο με αντλία θερμότητας';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Ένα στεγνωτήριο με αντλία θερμότητας καταναλώνει πολύ λιγότερο ρεύμα. Υπολογίζουμε περίπου $kwh ανά κύκλο. Είναι εκτίμηση: αν ξέρεις τον ακριβή αριθμό, άλλαξέ τον παρακάτω.';
  @override
  String get stilleUrenUitleg =>
      'Η εφαρμογή δεν προγραμματίζει κανέναν κύκλο αυτές τις ώρες, ακόμη κι αν το ρεύμα είναι τότε φθηνότερο. Χρήσιμο αν έχεις γείτονες.';
  @override
  String get stilleUrenVan =>
      'Από';
  @override
  String get wakkerUrenTitel =>
      'Ποιες ώρες δεν κοιμάσαι;';
  @override
  String get stilleUren2Titel =>
      'Και ώρες ησυχίας το μεσημέρι';
  @override
  String get stilleUrenTot =>
      'Έως';
  @override
  String get resetTitel =>
      'Μία ρύθμιση επανήλθε';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Κατά την εκκίνηση η εφαρμογή δεν μπόρεσε να διαβάσει μία ρύθμιση. Είναι ξανά όπως στην αρχή. Κοίτα στις Ρυθμίσεις αν όλα είναι σωστά.' : 'Κατά την εκκίνηση η εφαρμογή δεν μπόρεσε να διαβάσει μία ρύθμιση στο «$groep». Είναι ξανά όπως στην αρχή. Κοίτα εκεί στις Ρυθμίσεις αν όλα είναι σωστά.';
  // r4-c
  @override
  String get crashKaartTitel => 'Κάτι πήγε στραβά';
  @override
  String get crashKaartTekst =>
      'Θέλεις να στείλεις μια αναφορά; Πρώτα βλέπεις τι περιέχει. Τίποτα δεν στέλνεται από μόνο του.';
  @override
  String get crashKaartKnop => 'Προβολή αναφοράς';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Όχι σήμερα';
  @override
  String get vandaagNietAlle => 'Όλα: όχι σήμερα';
  @override
  String get alGedaanNietOpZon => 'Έγινε ήδη (όχι με ήλιο)';
  @override
  String get alGedaanTeltNiet => 'Έγινε ήδη, όχι με ήλιο. Δεν μετράει ως εξοικονόμηση.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: όχι σήμερα ή έγινε ήδη';
  @override
  String drogerMorgen(String tijd) => 'Αύριο στις $tijd το στεγνωτήριο χωράει στις ώρες με ήλιο.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Τον χειμώνα: την Κυριακή το βράδυ η καλύτερη μέρα της εβδομάδας για πλύσιμο, αν υπάρχει. Και σε μια ηλιόλουστη μέρα μια ειδοποίηση το πρωί.';
  @override
  String get meldingAvondSub =>
      'Το βράδυ πριν από μια ηλιόλουστη μέρα: τι να ετοιμαστεί για αύριο.';
  @override
  String meldingGemist(int n) =>
      'Η πρωινή ειδοποίηση δεν ήρθε ${_plural(n, one: 'μία φορά', other: '$n φορές')} τις τελευταίες μέρες. Συχνά το τηλέφωνο σταματά την εφαρμογή για να εξοικονομήσει μπαταρία.';
  @override
  String get balkUitlegKnop => 'Τι σημαίνουν οι μπάρες;';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Ήλιος και θερμοκρασία';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Σήμερα ο περισσότερος ήλιος είναι από τις $from έως τις $to.'
          : 'Αύριο ο περισσότερος ήλιος είναι από τις $from έως τις $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Σήμερα λίγος ήλιος.' : 'Αύριο λίγος ήλιος.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Έως $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'έως $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Απλώνεις τα ρούχα έξω; Ο ήλιος και η ζέστη βοηθούν. Η εφαρμογή δεν ξέρει αν θα βρέξει.';
  @override
  String somInJaar(int jaar, String som) => 'Το $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Τα δεδομένα σου σε ένα αρχείο';
  @override
  String get verhuisUitleg =>
      'Βάλε τις ρυθμίσεις και το ημερολόγιό σου σε ένα αρχείο. Στείλ’ το στον εαυτό σου, για παράδειγμα με email ή στο cloud σου. Μετά άνοιξέ το εδώ στο νέο σου τηλέφωνο. Το αρχείο είναι επίσης ένα αντίγραφο των δεδομένων σου που μπορείς να διαβάσεις.\n\nΤο αρχείο περιέχει την περιοχή σου, γι’ αυτό μοιράσου το μόνο με τον εαυτό σου. Το κλειδί του νοικοκυριού σου δεν είναι μέσα: σύνδεσε ξανά το νέο τηλέφωνο. Την αγορά σου την παίρνεις πίσω με «$herstelKnop» στις $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Δημιουργία και κοινοποίηση αρχείου';
  @override
  String get verhuisOpenen =>
      'Άνοιγμα αρχείου';
  @override
  String get verhuisVervangVraag =>
      'Μεταφορά δεδομένων;';
  @override
  String get verhuisOverzetten =>
      'Μεταφορά';
  @override
  String get verhuisKlaar =>
      'Έτοιμο: τα δεδομένα σου είναι τώρα σε αυτό το τηλέφωνο.';
  @override
  String get verhuisFoutGeenBestand =>
      'Αυτό δεν είναι αρχείο του SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Αυτό το αρχείο είναι από νεότερη έκδοση του SunMoment. Ενημέρωσε πρώτα την εφαρμογή.';
  @override
  String get verhuisFoutKapot =>
      'Αυτό το αρχείο είναι κατεστραμμένο. Διάλεξε άλλο αρχείο του SunMoment, π.χ. ένα παλαιότερο αντίγραφο ασφαλείας, ή φτιάξε νέο αρχείο.';
  @override
  String get verhuisGeenDeelscherm =>
      'Η κοινοποίηση δεν λειτουργεί σε αυτό το τηλέφωνο.';
  @override
  String get verhuisHuizenOntbreken =>
      "Προσοχή: σε αυτό το αρχείο είναι μόνο το σπίτι σε χρήση.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: τα δεδομένα μου';
  @override
  String get verhuisNotitie =>
      'Οι ρυθμίσεις και το ημερολόγιό σου από το SunMoment. Άνοιξε το SunMoment στο νέο σου τηλέφωνο και πάτησε «$alElders → $verhuisStart» στην πρώτη οθόνη. Ή αργότερα: $instellingen → $grpApp → $jeGegevens. Περιέχει την περιοχή σου: μοιράσου το μόνο με τον εαυτό σου.';
  @override
  String get verhuisStart =>
      'Νέο τηλέφωνο ή αντίγραφο ασφαλείας; Επανάφερε τα δεδομένα σου';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Σκιά στο πάνελ του μπαλκονιού σου;'
      : 'Σκιά στη στέγη σου;';
  @override
  String get schaduwUitleg =>
      'Υπάρχει δέντρο ή σπίτι μπροστά από τον ήλιο; Διάλεξε μέχρι τι ώρα ή από τι ώρα τα πάνελ σου είναι στη σκιά. Εκείνες τις ώρες η εφαρμογή μετρά μόνο το φως του ουρανού, όχι τον ίδιο τον ήλιο. Η σκιά αλλάζει με τις εποχές, άρα είναι εκτίμηση.';
  @override
  String get schaduwTot =>
      'Σκιά έως περίπου';
  @override
  String get schaduwVanaf =>
      'Σκιά από περίπου';
  @override
  String get schaduwGeen =>
      'Καμία';
  @override
  String ampSpoken(int amps) => '$amps αμπέρ';
  @override
  String kwhSpoken(int kwh) => _plural(kwh, one: '$kwh κιλοβατώρα', other: '$kwh κιλοβατώρες');
  @override
  String get autoKlaarVraag =>
      'Τι ώρα πρέπει να είναι γεμάτο το αυτοκίνητο;';
  @override
  String get autoKwhVraag =>
      'Πόσο φορτίζεις συνήθως;';
  @override
  String get autoKwhUitleg =>
      'Περίπου πόσες kWh προσθέτει στην μπαταρία μια συνηθισμένη φόρτιση. Πολλά αυτοκίνητα και φορτιστές το δείχνουν μετά τη φόρτιση. Αν δεν το ξέρεις, η εφαρμογή δείχνει όλο το φθηνό διάστημα.';
  @override
  String get autoKwhWeetNiet =>
      'Δεν ξέρω';
  @override
  String get autoKwhAnders =>
      "Άλλη ποσότητα";
  @override
  String get autoZelfZetten =>
      'Η εφαρμογή δεν ξεκινά μόνη της τη φόρτιση. Βάλε αυτή την ώρα στην εφαρμογή του αυτοκινήτου ή στον φορτιστή σου.';
  @override
  String get autoTijdMaaktNietUit =>
      "Αυτοκίνητο: οι τιμές σχεδόν δεν αλλάζουν από ώρα σε ώρα. Η ώρα (σχεδόν) δεν αλλάζει τον λογαριασμό σου.";
  @override
  String get autoPrijzenNogNiet =>
      "Αυτοκίνητο: οι ωριαίες τιμές μέχρι την ώρα που πρέπει να είναι γεμάτο το αυτοκίνητο δεν έχουν βγει ακόμα. Συνήθως βγαίνουν μέσα στο απόγευμα ή το βράδυ.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Οι ρυθμίσεις και το ημερολόγιο σε αυτό το τηλέφωνο θα αντικατασταθούν από εκείνα του αρχείου.'
      : 'Οι ρυθμίσεις και το ημερολόγιο σε αυτό το τηλέφωνο θα αντικατασταθούν από εκείνα του αρχείου της ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Τα άλλα μέλη του νοικοκυριού θα το καταλάβουν: οι κύκλοι από αυτό το τηλέφωνο θα αντικατασταθούν.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Αντικαθίσταται μόνο το σπίτι $naam. Τα άλλα σπίτια σου μένουν όπως είναι.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Τα άλλα σπίτια του αρχείου δεν προστίθενται: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Τα άλλα σπίτια του αρχείου προστίθενται: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Αυτοκίνητο: φόρτισε από τις $from έως τις $to. Τότε το ρεύμα είναι φθηνότερο.'
          : 'Αυτοκίνητο: φόρτισε από τις $from έως τις $to ($kwh\u00A0kWh). Τότε το ρεύμα είναι φθηνότερο.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Αυτοκίνητο: έως τις $to το ρεύμα είναι εξίσου φθηνό κάθε ώρα. Φόρτισε όποτε σε βολεύει.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Αυτοκίνητο: φόρτισε από τις $from έως τις $to ($kwh\u00A0kWh). Οι φθηνές ώρες από μόνες τους δεν φτάνουν.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Αυτοκίνητο: μέχρι τις $to δεν φτάνει ο χρόνος για $kwh\u00A0kWh. Φόρτισε από τις $from έως τις $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Σε αυτό το διάστημα χωράνε περίπου $fits\u00A0kWh. Θέλεις περισσότερες; Στην ενότητα $waar, βάλε αργότερα την ώρα που πρέπει να είναι γεμάτο το αυτοκίνητο.';
  // top10-c
  @override
  String get feedbackZin =>
      'Αυτή η πρόταση είναι λάθος';
  @override
  String get feedbackZinUitleg =>
      'Υπάρχει στην εφαρμογή μια πρόταση που είναι λάθος ή ακούγεται περίεργα; Αντίγραψέ την παρακάτω και γράψε πώς θα ήταν καλύτερα. Μαζί στέλνονται η γλώσσα σου και τα ονόματα των τελευταίων οθονών· τα βλέπεις παρακάτω.';
  @override
  String get feedbackZinSjabloon =>
      'Η πρόταση στην εφαρμογή:\n\nΚαλύτερα έτσι:\n';
  @override
  String get maandDelenTip =>
      'Κοινοποίηση ως εικόνα';
  @override
  String get deelPlaatjeUitleg =>
      'Αυτή είναι η εικόνα που μοιράζεσαι. Δεν έχει όνομα ούτε τόπο.';
  @override
  String get deelOpPlay =>
      'SunMoment · στο Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · στο App Store';
  @override
  String get weerdataKortZonder =>
      'Καιρός: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Η μπαταρία σου δυσκολεύει από ${_weekdagMetLidwoord(weekday)}.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Η μπαταρία σου δυσκολεύει από ${_weekdagMetLidwoord(weekday)}. Καλύτερη μέρα για πλύσιμο πριν από τότε: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Η kWh κοστίζει τότε $at, σε μια συνηθισμένη ώρα $normal. Δεν είναι φθηνότερα, οπότε η εφαρμογή δεν μετρά εδώ εξοικονόμηση.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Χειμώνας: λίγος ήλιος';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Το ηλιακό σετ μπαλκονιού σου παίρνει λίγο ήλιο περίπου μέχρι ${const ['τον Ιανουάριο', 'τον Φεβρουάριο', 'τον Μάρτιο', 'τον Απρίλιο', 'τον Μάιο', 'τον Ιούνιο', 'τον Ιούλιο', 'τον Αύγουστο', 'τον Σεπτέμβριο', 'τον Οκτώβριο', 'τον Νοέμβριο', 'τον Δεκέμβριο'][maand - 1]}. Σε μια ηλιόλουστη μέρα βλέπεις όμως εδώ την καλύτερη ώρα.'
      : 'Τα πάνελ σου παίρνουν λίγο ήλιο περίπου μέχρι ${const ['τον Ιανουάριο', 'τον Φεβρουάριο', 'τον Μάρτιο', 'τον Απρίλιο', 'τον Μάιο', 'τον Ιούνιο', 'τον Ιούλιο', 'τον Αύγουστο', 'τον Σεπτέμβριο', 'τον Οκτώβριο', 'τον Νοέμβριο', 'τον Δεκέμβριο'][maand - 1]}. Σε μια ηλιόλουστη μέρα βλέπεις όμως εδώ την καλύτερη ώρα.';
  @override
  String netTip(String van, String tot) =>
      "Καλό για το δίκτυο: από $van έως $tot χρησιμοποίησε όσο λιγότερο ρεύμα μπορείς. Φως, τηλεόραση και λάπτοπ δεν είναι πρόβλημα.";
  @override
  String get netTipBron =>
      'Πηγή: ολλανδική κυβέρνηση (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Ανοίγει στο πρόγραμμα περιήγησης';
  @override
  String get nieuwTitel =>
      'Τι νέο υπάρχει';
  @override
  String get nieuwTekst =>
      "Τώρα μπορείς να συνδέσεις τον μετρητή, τον μετατροπέα ή την μπαταρία του σπιτιού σου, συνήθως στο δικό σου wifi. Τότε βλέπεις τι γίνεται πραγματικά τώρα, και σε γραφήματα στο «$meerKnop».";
  @override
  String get onlineTitel =>
      'Τι έκανε η εφαρμογή στο διαδίκτυο;';
  @override
  String get onlineUitleg =>
      'Οι τελευταίες 50 φορές που η εφαρμογή πήρε ή έστειλε κάτι μέσω διαδικτύου. Η λίστα μένει στο τηλέφωνό σου. Γράφει «Απέτυχε»; Είναι φυσιολογικό αν δεν είχες σύνδεση στο διαδίκτυο για λίγο. Η εφαρμογή θα ξαναδοκιμάσει αργότερα. Το Bunny.net και το Bright Sky είναι οι διακομιστές από όπου η εφαρμογή παίρνει τον καιρό και τις τιμές. Δεν είναι σε αυτή τη λίστα: αγορές, φιλοδωρήματα και αξιολογήσεις. Αυτά τα χειρίζεται το ίδιο το τηλέφωνο με το Google Play ή το App Store.';
  @override
  String get onlineLeeg =>
      'Τίποτα ακόμα.';
  @override
  String get onlineWissen =>
      "Διαγραφή λίστας";
  @override
  String get onlineVaakGelezen =>
      "Ό,τι διαβάζει η εφαρμογή στο διαδίκτυο κάθε λεπτό, όπως μια συσκευή μέσω διαδικτύου, φαίνεται εδώ μόνο τις τελευταίες 10 φορές.";
  @override
  String get onlineWeerBestanden =>
      'Καιρός (δικά μας αρχεία καιρού, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Καιρός (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Τιμές ρεύματος (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Τέλος δικτύου (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Στάλθηκε: μια μεγάλη περιοχή γύρω από τον τόπο σου (περίπου στο μέγεθος μιας χώρας). Όχι πού μένεις.';
  @override
  String get onlineStuurtPlaats =>
      'Στάλθηκε: ο τόπος σου, στρογγυλεμένος σε περίπου 10 km, και η ημερομηνία';
  @override
  String get onlineStuurtZone =>
      'Στάλθηκε: η ζώνη τιμών σου και η ημερομηνία';
  @override
  String get onlineStuurtNetbedrijf =>
      'Στάλθηκε: ο διαχειριστής δικτύου σου';
  @override
  String get onlineStuurtNiets =>
      'Στάλθηκε: τίποτα που να σε αφορά';
  @override
  String get onlineStuurtHuis =>
      'Στάλθηκαν: ένας τυχαίος κωδικός για το νοικοκυριό σου και ένας για αυτό το τηλέφωνο (όχι ο αριθμός τηλεφώνου σου), και ένας αριθμός ελέγχου. Τα υπόλοιπα είναι κρυπτογραφημένα.';
  @override
  String get onlineGelukt =>
      'Έγινε';
  @override
  String get onlineNietNieuw =>
      'Έγινε, τίποτα νέο';
  @override
  String get onlineMislukt =>
      'Απέτυχε';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Χρέωση έγχυσης ανά kWh';
  @override
  String get tariefKostenVraag =>
      'Πόσα πληρώνεις για κάθε kWh που στέλνεις στο δίκτυο; Αν δεν πληρώνεις τίποτα, άφησέ το κενό.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Είναι περισσότερο από την τιμή του ρεύματός σου. Μήπως εννοείς $amount;';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Όσο έχεις ενεργειακό συμψηφισμό, κάθε kWh που χρησιμοποιείς εσύ γλιτώνει τη χρέωση έγχυσης: περίπου $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Όσο έχεις ενεργειακό συμψηφισμό, η σωστή ώρα εξοικονομεί λίγα. Πληρώνεις χρέωση έγχυσης; Γράψ’ τη στο «Η τιμή του ρεύματός σου».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Με το τιμολόγιό σου, κάθε kWh που χρησιμοποιείς εσύ εξοικονομεί τώρα $now (χρέωση έγχυσης) και από το $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Με το τιμολόγιό σου: η αγορά ρεύματος κοστίζει $prijs ανά kWh, η έγχυση στο δίκτυο αποδίδει $terug και κοστίζει $kosten. Κάθε kWh που χρησιμοποιείς εσύ εξοικονομεί λοιπόν $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Όσο έχεις ενεργειακό συμψηφισμό, ό,τι στέλνεις συμψηφίζεται με ό,τι παίρνεις. Τη χρέωση έγχυσης όμως την πληρώνεις για ό,τι στέλνεις. Κάθε kWh που χρησιμοποιείς εσύ εξοικονομεί λοιπόν $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Χρέωση έγχυσης: το ποσό που έγραψες εσύ, από τον ετήσιο λογαριασμό ή τον τιμοκατάλογο.';
  @override
  String get waarom =>
      'Γιατί;';
  @override
  String get waaromMoment =>
      'Γιατί αυτή η ώρα;';
  @override
  String waaromVan(String naam) =>
      '$naam: γιατί αυτή η ώρα;';
  @override
  String get zoRekenenWe =>
      'Πώς υπολογίζουμε';
  @override
  String get bronnenKop =>
      'Πηγές';
  @override
  String get weerBronHint => 'Δείχνει την πηγή του καιρού';
  @override
  String get alleBronnen =>
      'Όλες οι πηγές';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Σε μια συνηθισμένη ώρα (έναρξη μεταξύ $van και $tot) είναι κατά μέσο όρο ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Η εφαρμογή συγκρίνει ώρες έναρξης ανά μισάωρο και διαλέγει εκείνη όπου ο ήλιος καλύπτει καλύτερα τους κύκλους.';
  @override
  String get regelNaWas =>
      'Το στεγνωτήριο ξεκινά μόνο όταν τελειώσει το πλυντήριο.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Δεν χωράει πια στο πιο ηλιόλουστο κομμάτι της μέρας. Μετά, ο ήλιος καλύπτει ακόμη ${approxPercent(pct)}· από ${percent(min)} και πάνω η εφαρμογή τον προγραμματίζει έτσι κι αλλιώς.';
  @override
  String get regelNaElkaar =>
      'Δύο συσκευές δεν ζεσταίνουν ποτέ ταυτόχρονα: η επόμενη ξεκινά αφού ζεσταθεί η προηγούμενη.';
  @override
  String regelTimerPast(String uren) =>
      'Ο χρονοδιακόπτης σου φτάνει το πολύ $uren μπροστά· αυτή η ώρα είναι μέσα.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Ο χρονοδιακόπτης σου φτάνει το πολύ $uren μπροστά. Γι’ αυτό τον ρυθμίζεις από τις $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Είπες ότι τη μέρα είναι κάποιος σπίτι.'
      : 'Είπες ότι τη μέρα δεν είναι κανείς σπίτι. Τότε τον κύκλο τον ξεκινά ο χρονοδιακόπτης, και το στεγνωτήριο λειτουργεί μόνο όταν είναι κάποιος σπίτι.';
  @override
  String regelThuiskomst(String tijd) =>
      'Γυρνάς σπίτι γύρω στις $tijd: τότε ο κύκλος μόλις έχει τελειώσει.';
  @override
  String get regelOffGrid =>
      'Εκτός δικτύου: η εφαρμογή προγραμματίζει μόνο ό,τι αντέχουν η μπαταρία και ο μετατροπέας σου.';
  @override
  String waaromSchatting(String tijd) =>
      'Εκτίμηση από την πρόγνωση καιρού των $tijd. Όσο πιο μακριά, τόσο πιο αβέβαιη.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Την καλύτερη ώρα τα πάνελ σου δίνουν μόνο ${approxKwh(kwh)} περισσότερο δικό σου ήλιο από μια συνηθισμένη ώρα. Κάτω από $grens\u00A0kWh η εφαρμογή δεν λέει ώρα.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag ένα πλύσιμο μπορεί να πάρει ${approxKwh(kwhDag)} δικού σου ήλιου, ${isToday ? 'σήμερα' : 'αύριο'} ${approxKwh(kwhNu)}. Η εφαρμογή λέει «άφησε» μόνο όταν μια επόμενη μέρα δίνει τουλάχιστον $grens\u00A0kWh περισσότερο.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Με το τιμολόγιό σου: η αγορά ρεύματος κοστίζει $prijs ανά kWh, η έγχυση στο δίκτυο αποδίδει $terug. Κάθε kWh που χρησιμοποιείς εσύ εξοικονομεί λοιπόν $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Δεν έχεις βάλει δικό σου τιμολόγιο. Η εφαρμογή υπολογίζει με την εκτίμηση για τη χώρα σου: μια kWh που χρησιμοποιείς εσύ εξοικονομεί $bereik. Παίρνουμε τη χαμηλή τιμή: $laag.';
  @override
  String get bronSchatting =>
      'Εκτίμηση για τη χώρα σου: δική μας έρευνα της SunMoment για τιμές ρεύματος και αποζημίωση έγχυσης (Οκτώβριος–Νοέμβριος 2026).';
  @override
  String get somNietGeteld =>
      'Δεν μετράει: η υπόλοιπη κατανάλωσή σου, ούτε τι κάνει μια μπαταρία σπιτιού.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Μετράνε μόνο οι κύκλοι που σημείωσες με «$aan» ή «$timer».';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n κύκλος: συνολικά ${approxKwh(kwh)} επιπλέον δικός σου ήλιος.', other: '$n κύκλοι: συνολικά ${approxKwh(kwh)} επιπλέον δικός σου ήλιος.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Συνηθισμένη ώρα ($van–$tot): κατά μέσο όρο $prijs ανά kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Η συνήθειά σου ($uren): κατά μέσο όρο $prijs ανά kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam την προγραμματισμένη ώρα: κατά μέσο όρο $prijs ανά kWh.';
  @override
  String get somPrijzenEigen =>
      'Τιμές: αυτές που έβαλες εσύ.';
  @override
  String somPrijzenVast(String bron) =>
      'Τιμές: οι σταθερές τιμές αυτών των ωρών ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Σήμερα" : "Αύριο"} από τις $van έως τις $tot η τιμή μπορεί να είναι αρνητική. Είναι εκτίμηση, άρα δεν είναι σίγουρο. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τότε.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Η τιμή μπορεί να είναι αρνητική τώρα, έως τις $tot. Είναι εκτίμηση, άρα δεν είναι σίγουρο. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τώρα.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Από τις $van έως τις $tot η τιμή μπορεί να είναι αρνητική: τότε μπορεί να σου κοστίζει χρήματα να δίνεις ρεύμα στο δίκτυο. Χρησιμοποίησε τότε όσο περισσότερο μπορείς εσύ.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Εκτιμώμενη τιμή κατά τον κύκλο: κατά μέσο όρο $prijs ανά kWh, πιθανώς από $lo έως $hi. Σε μια συνηθισμένη ώρα ($van–$tot) εκείνη τη μέρα: κατά μέσο όρο $gewoon. Εκτίμηση, όχι η τιμή του χρηματιστηρίου.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Τιμή χρηματιστηρίου κατά τον κύκλο: κατά μέσο όρο $prijs ανά kWh. Σε μια συνηθισμένη ώρα ($van–$tot) εκείνη τη μέρα: κατά μέσο όρο $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Με το τέλος δικτύου του διαχειριστή σου, χωρίς φόρους και το περιθώριο του προμηθευτή.'
      : 'Χωρίς φόρους, τέλη δικτύου και το περιθώριο του προμηθευτή.';
  @override
  String regelWakker(String van, String tot) =>
      'Ό,τι ανάβεις εσύ, και το στεγνωτήριο, η εφαρμογή τα προγραμματίζει μόνο μεταξύ $van και $tot.';
  @override
  String get regelGoedkoopst =>
      'Η εφαρμογή διαλέγει τη φθηνότερη ώρα που είναι ακόμη δυνατή.';
  @override
  String get somGoedkoopBeurt =>
      'Σε κάθε κύκλο κοιτάμε τη διαφορά τιμής: την τιμή σύγκρισης μείον την τιμή εκείνη τη στιγμή. Αυτή η διαφορά επί τις kWh του κύκλου είναι η εξοικονόμησή σου. Υπολογίζουμε με τις δικές σου τιμές από τη στιγμή που τον σημείωσες.';
  @override
  String get somTip =>
      'Ανά συμβουλή: οι kWh της πηγής × τη δική σου τιμή.';
  @override
  String somMetUren(String som) =>
      'Με τις φθηνές σου ώρες: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Με μία τιμή: $som';
  @override
  String somOpZon(String som) =>
      'Με δικό σου ήλιο: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Φθηνές ώρες και συμβουλές: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Ήλιος: ${approxKwh(zon)}. Σταθερή κατανάλωση: ${approxKwh(vast)}. Προγραμματισμένοι κύκλοι: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Μπαταρία: ${approxKwh(begin)} στην αρχή της μέρας, ${approxKwh(eind)} στο τέλος.';
  @override
  String ogSomKrap(String reserve) =>
      '«Λίγο ρεύμα» σημαίνει: στο τέλος της μέρας η μπαταρία είναι κάτω από ${approxKwh(reserve)} ή αδειάζει. Τόσο κρατά η ίδια η εφαρμογή ως εφεδρεία.';
  @override
  String get taalLandWijzig => 'Αλλαγή';
  @override
  String get beveiligingMail =>
      'Πρόβλημα ασφάλειας; Στείλε μας email.';
  @override
  String get meldingAanzetten => 'Ενεργοποίηση';
  @override
  String get urenOntbreken =>
      'Διάλεξε ποιες ώρες είναι φθηνότερες. Ως τότε η εφαρμογή υπολογίζει με μία τιμή.';
  @override
  String urenVerlopen(String naam) =>
      'Η εφαρμογή δεν είναι σίγουρη ότι οι ώρες σου ($naam) ισχύουν ακόμη. Ενημέρωσε την εφαρμογή ή συμπλήρωσε εσύ τις φθηνές ώρες. Ως τότε η εφαρμογή υπολογίζει με μία τιμή.';
  @override
  String get urenKiezen =>
      'Διάλεξε τις φθηνές ώρες';
  @override
  String get uurprijzenNogNiet =>
      "Οι τιμές ανά ώρα για αυτή τη μέρα δεν έχουν έρθει ακόμα. Οι τιμές της επόμενης μέρας έρχονται συνήθως μέσα στο απόγευμα ή το βράδυ.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Δεν υπάρχει σύνδεση, έτσι οι τιμές ανά ώρα για αυτή τη μέρα δεν έχουν έρθει.";
  @override
  String dektMetZon(int pct) => 'Ο ήλιος καλύπτει ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} ήλιος';
  @override
  String morgenTijd(String tijd) => 'αύριο $tijd';
  @override
  String startMorgenRond(String tijd) => 'Ξεκινά αύριο γύρω στις $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Ο διαχειριστής δικτύου σου είναι στην Ανατολική Δανία (DK2), ο τόπος σου στη Δυτική (DK1). Η εφαρμογή χρησιμοποιεί τις τιμές του διαχειριστή δικτύου σου.'
      : 'Ο διαχειριστής δικτύου σου είναι στη Δυτική Δανία (DK1), ο τόπος σου στην Ανατολική (DK2). Η εφαρμογή χρησιμοποιεί τις τιμές του διαχειριστή δικτύου σου.';
  @override
  String get teWeinigZonKort =>
      'Τα πάνελ σου δίνουν πολύ λίγο ρεύμα για τις συσκευές σου.';
  @override
  String get huisOnder16 =>
      'Είσαι κάτω των 16; Ρώτησε πρώτα έναν γονέα.';
  @override
  String get huisQrUitleg =>
      'Είστε δίπλα δίπλα; Σάρωσε αυτόν τον κωδικό με το άλλο τηλέφωνο: Έχω κωδικό, μετά Σάρωση κωδικού.';
  @override
  String get huisQrLabel =>
      'Κωδικός ως κωδικός QR. Σάρωσέ τον με το άλλο τηλέφωνο';
  @override
  String get huisScan =>
      'Σάρωση κωδικού';
  @override
  String get huisScanUitleg =>
      'Στρέψε την κάμερα στον κωδικό QR στο άλλο τηλέφωνο.';
  @override
  String get huisGeenCamera =>
      'Η κάμερα δεν λειτουργεί εδώ. Επικόλλησε ή πληκτρολόγησε τον κωδικό.';
  @override
  String get kwhWatIs =>
      'Τι είναι η kWh;';
  @override
  String kwhUitleg(String wasKwh) =>
      'Η kWh είναι μια ποσότητα ρεύματος. Η εφαρμογή μετρά ένα πλύσιμο ως περίπου $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Όσο πιο μακριά η μπάρα, τόσο περισσότερος ήλιος εκείνη τη μέρα.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      "Τα πάνελ σου δίνουν ${isToday ? 'σήμερα' : 'αύριο'} πολύ λίγο ρεύμα για τις συσκευές σου. Βάλ' τες μπρος όποτε σε βολεύει.";
  @override
  String get zonVergelijk =>
      clockTexts('Σε σύγκριση με μια συνηθισμένη ώρα από τις 07:00 έως τις 22:00: ως εξοικονόμηση μετράει μόνο το επιπλέον ρεύμα από τον δικό σου ήλιο.');
  @override
  String get checkMeldingKlaar => 'Η επόμενη ειδοποίηση έχει προγραμματιστεί';
  @override
  String get checkMeldingGeen =>
      'Αυτή τη στιγμή δεν έχει προγραμματιστεί ειδοποίηση. Είναι φυσιολογικό όταν δεν έρχεται καλή ώρα, ή όταν δεν είναι μέρα ειδοποίησης για σένα.';
  @override
  String get checkGeplandGeenPanelen =>
      'Δεν έχει προγραμματιστεί πρωινή ειδοποίηση. Είναι φυσιολογικό όταν σήμερα δεν έρχεται άλλη φθηνή ώρα, ή όταν σήμερα δεν είναι μέρα ειδοποίησης για σένα.';
  @override
  String proefStartKort(int dagen) =>
      'Η δοκιμή ξεκινά όταν πατήσεις το κουμπί και διαρκεί $dagen ημέρες.';
  @override
  String get plaatsVraag =>
      'Πού μένεις;';
  @override
  String get apparatenVraag =>
      'Ποιες συσκευές χρησιμοποιείς;';
  @override
  String get meldingGoedkoop =>
      'Στείλε μου ειδοποίηση για τις φθηνές ώρες';
  @override
  String get ogOpHetNet =>
      'Συνδεδεμένο στο δίκτυο';
  @override
  String get koopGeeftJe =>
      'Με την εφάπαξ αγορά παίρνεις:';
  @override
  String get netbedrijfGeen =>
      'Δεν βρέθηκε διαχειριστής δικτύου με αυτό το όνομα.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Σε σύγκριση με τη συνήθειά σου: τη μέση τιμή $uren εκείνη τη μέρα.';
  @override
  String planScheeltGewoonte(String money) =>
      'Σε σύγκριση με τη συνήθειά σου, αυτό το πλάνο σου γλιτώνει περίπου $money';
  @override
  String get netbedrijfVraag =>
      'Ο διαχειριστής δικτύου σου';
  @override
  String get netbedrijfHint =>
      'Το όνομα είναι στον λογαριασμό σου.';
  @override
  String get netbedrijfZoek =>
      'Αναζήτηση';
  @override
  String get netbedrijfNietGeladen =>
      'Η λίστα δεν φορτώθηκε. Έλεγξε τη σύνδεσή σου στο διαδίκτυο και δοκίμασε ξανά.';
  @override
  String get contractCheckTitel =>
      'Σου ταιριάζει το συμβόλαιό σου;';
  @override
  String get contractCheckKanNiet =>
      'Σου ταιριάζει το συμβόλαιό σου; Για αυτό το συμβόλαιο η εφαρμογή δεν μπορεί ακόμη να το υπολογίσει.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Κύκλοι τον προηγούμενο μήνα: $beurten. Με το συμβόλαιό σου με φθηνές ώρες κόστισαν ${approx(eigen)}, με μία τιμή ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Κύκλοι από $sinds: $beurten. Στις φθηνές σου ώρες κόστισαν ${approx(eigen)}, με μία τιμή ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Κύκλοι τον προηγούμενο μήνα: $beurten από $nodig. Ο έλεγχος συμβολαίου εμφανίζεται από $nodig κύκλους.';
  @override
  String get contractCheckPast =>
      'Για αυτές τις συσκευές, το συμβόλαιό σου ταιριάζει.';
  @override
  String get contractCheckNiet =>
      'Για αυτές τις συσκευές, μία τιμή θα σου ερχόταν φθηνότερα.';
  @override
  String get contractCheckScope =>
      'Μόνο για το πλυντήριο ρούχων, το πλυντήριο πιάτων και το στεγνωτήριο. Το υπόλοιπο ρεύμα σου δεν μετράει.';
  @override
  String get prijsEenVergelijk =>
      'Μία τιμή όλη μέρα (για σύγκριση)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Ειδοποίηση όταν γίνεται φθηνό';
  @override
  String get nuGoedkoopUitleg =>
      'Όταν αρχίζουν οι φθηνές ώρες και δεν έχεις δηλώσει ακόμα ότι η συσκευή σου λειτουργεί.';
  @override
  String get nuGoedkoopTitel =>
      'Φθηνό ρεύμα τώρα';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Καλή στιγμή για: $apparaten. Φθηνό ρεύμα ως τις $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Δοκίμασε το SunMoment δωρεάν για $dagen ημέρες';
  @override
  String proefStartUitleg(int dagen) =>
      'Η δοκιμή ξεκινά όταν πατήσεις το κουμπί και διαρκεί $dagen ημέρες. Μετά μένει δωρεάν μόνο η πιο ηλιόλουστη στιγμή της ημέρας.';
  @override
  String get proefStartDicht =>
      'Μετά τη δοκιμή, τα παρακάτω κλειδώνουν μέχρι να αγοράσεις την πλήρη έκδοση:';
  @override
  String proefStartPrijs(String prijs) =>
      'Η πλήρης έκδοση κοστίζει $prijs εφάπαξ. Χωρίς συνδρομή.';
  @override
  String proefStartKnop(int dagen) =>
      'Ξεκίνα $dagen ημέρες δωρεάν';
  @override
  String proefGestart(int dagen) =>
      'Η δοκιμή σου ξεκίνησε: όλα είναι ανοιχτά για $dagen ημέρες.';
  @override
  String proefUitlegVast(int dagen) =>
      'Η δοκιμή διαρκεί $dagen ημέρες από την ημέρα που την ξεκίνησες.';
  @override
  String get winkelWegIos =>
      'Το App Store δεν είναι διαθέσιμο αυτή τη στιγμή. Άνοιξε το App Store, δες αν έχεις συνδεθεί και δοκίμασε ξανά.';
  @override
  String get geenAankoopIos =>
      'Δεν βρέθηκε αγορά σε αυτόν τον λογαριασμό Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Τελευταία αυτόματη ενημέρωση: $tijd. Άνοιγε πού και πού το SunMoment, για να είναι σωστές οι ειδοποιήσεις.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Η ειδοποίηση των $tijd δεν ήρθε ακόμα.';
  @override
  String get hulpIntroIos =>
      'Έτσι συνεχίζουν να έρχονται οι ειδοποιήσεις σου:';
  @override
  List<String> get hulpStappenIos => const [
        'Άνοιγε πού και πού το SunMoment. Τότε η εφαρμογή ετοιμάζει τις ειδοποιήσεις για τις επόμενες ημέρες.',
        'Έλεγξε ότι οι ειδοποιήσεις είναι ανοιχτές: Ρυθμίσεις → Γνωστοποιήσεις → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Άνοιξε την Ανανέωση εφαρμογών στο παρασκήνιο: Ρυθμίσεις → Γενικά → Ανανέωση εφαρμογών στο παρασκήνιο → SunMoment. Η λειτουργία χαμηλής ισχύος τη σταματά προσωρινά.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Άγγιξε παρατεταμένα ένα κενό σημείο στην οθόνη Αφετηρίας. Μετά πρόσθεσε το widget του SunMoment.';
  @override
  String get vooruitTitel =>
      'Ίσως ήλιος σήμερα';
  @override
  String get vooruitTekst =>
      'Η πρόγνωση καιρού είναι παλιά. Άνοιξε το SunMoment για να δεις το σημερινό πλάνο.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Στη δοκιμαστική σου περίοδο: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten κύκλος', other: '$beurten κύκλοι'),
        if (tips > 0) _plural(tips, one: '$tips συμβουλή', other: '$tips συμβουλές'),
      ].join(' και ')}, ${approxKwh(kwh)} κατανάλωση${geld == null ? '' : '. Αυτό σου εξοικονόμησε περίπου $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Ακόμα $approxPrefix${_plural(beurten, one: '$beurten κύκλος', other: '$beurten κύκλοι')} και θα έχεις κερδίσει πίσω $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Αυτό είναι κατ’ εκτίμηση ήδη περισσότερο από τα $prijs που κοστίζει το SunMoment.';
  @override
  String get terugverdiendTitel =>
      'Το SunMoment έχει αποσβεστεί (εκτίμηση)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Από τότε που ξεκίνησες, σου εξοικονόμησε ${approx(bespaard)}. Το SunMoment κόστισε $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Πώς λειτουργεί: η εφαρμογή διαλέγει τις πιο ηλιόλουστες μέρες, περίπου 2 ή 3 την εβδομάδα, ${timer ? 'και σου λέει σε πόσες ώρες να ρυθμίσεις τον χρονοδιακόπτη' : 'και σου λέει τι ώρα να βάλεις μπρος τη συσκευή σου'}. Γκρίζα μέρα; Τότε σου λέει αν αξίζει να περιμένεις.${knop ? ' Πάτα «${timer ? timerGezet : gedaan}» όταν το κάνεις· δεν χρειάζεται να θυμάσαι τίποτα άλλο.' : ''}'
      : 'Πώς λειτουργεί: κάθε μέρα βλέπεις τι μπορείς να κάνεις σήμερα για να εξοικονομήσεις. Πάτησε το κουμπί όταν το κάνεις: έτσι η εφαρμογή μετράει πόσα εξοικονομείς.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Φθηνό ρεύμα σήμερα' : 'Φθηνό ρεύμα αύριο'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Η ώρα δεν έχει σημασία';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Μπαταρία απόψε ${approxPercent(pct)}' : 'Μπαταρία αύριο το βράδυ ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Με την τιμή ρεύματός σου η ώρα δεν έχει σημασία. Γι’ αυτό η εφαρμογή δεν στέλνει ειδοποιήσεις.';
  @override
  String get ritmeElkeDag => 'Κάθε μέρα';
  @override
  String get panelenOngeveer => 'Περίπου πόσα πάνελ;';
  @override
  String panelenGeschat(String panelen) =>
      'Τότε η εφαρμογή υπολογίζει με $panelen. Το πλάνο είναι εκτίμηση.';
  @override
  String get meerDetails => 'Περισσότερες λεπτομέρειες';
  @override
  String get meesteZon => 'περισσότερος ήλιος';
  @override
  String get panelenVraag =>
      'Έχεις ηλιακά πάνελ;';
  @override
  String get contractVraag =>
      'Πώς πληρώνεις το ρεύμα;';
  @override
  String get contractEen =>
      'Ίδια τιμή όλη μέρα';
  @override
  String get contractVast =>
      'Φθηνότερο σε σταθερές ώρες';
  @override
  String get contractUur =>
      'Άλλη τιμή κάθε ώρα ή τέταρτο';
  @override
  String get contractHint =>
      'Κοίτα τον λογαριασμό σου. Δύο ή περισσότερες διαφορετικές τιμές ανά kWh: φθηνότερο σε σταθερές ώρες. Μία τιμή, ή δύο φορές η ίδια τιμή: ίδια τιμή όλη μέρα.';
  @override
  String get contractDk =>
      clockTexts('Σχεδόν κάθε διαχειριστής δικτύου χρεώνει περισσότερο από τις 17:00 έως τις 21:00. Η εφαρμογή το λαμβάνει υπόψη.');
  @override
  String get contractUurGeen =>
      "Η εφαρμογή δεν μπορεί να δείξει ωριαίες τιμές για την περιοχή σου. Δες τες στην εφαρμογή του προμηθευτή σου.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Προς το παρόν η εφαρμογή δεν δείχνει πια ωριαίες τιμές εδώ: δεν επιτρέπεται πια να χρησιμοποιούμε αυτές τις τιμές. Δες τες στην εφαρμογή του προμηθευτή σου.";
  @override
  String get welkeUren =>
      'Ποιες ώρες είναι φθηνότερες;';
  @override
  String get eigenUren =>
      'Οι δικές μου ώρες';
  @override
  String get goedkoopVan =>
      'Φθηνό από';
  @override
  String get goedkoopTot =>
      'έως';
  @override
  String get weekendGoedkoop =>
      'Φθηνό όλο το Σαββατοκύριακο';
  @override
  String get extraBlok =>
      'Άλλο ένα φθηνό διάστημα';
  @override
  String get weekendEigenUren =>
      'Άλλες φθηνές ώρες το Σαββατοκύριακο';
  @override
  String get seizoenEigenUren =>
      'Άλλες φθηνές ώρες το καλοκαίρι ή τον χειμώνα';
  @override
  String get seizoenUitleg =>
      'Διάλεξε τους μήνες με άλλες ώρες. Τους άλλους μήνες ισχύουν οι ώρες πιο πάνω.';
  @override
  String get seizoenMaanden =>
      'Ποιους μήνες;';
  @override
  String get seizoenGeenMaand =>
      'Διάλεξε τουλάχιστον έναν μήνα. Χωρίς μήνα αυτές οι ώρες δεν ισχύουν ποτέ.';
  @override
  String get seizoenWeekendVoorrang =>
      'Το Σαββατοκύριακο ισχύει ό,τι διάλεξες για το Σαββατοκύριακο, και σε αυτούς τους μήνες.';
  @override
  String get nlVoorstel =>
      'Συνήθως είναι έτσι. Σε κάποιες περιοχές διαφέρει: δες το συμβόλαιό σου.';
  @override
  String get prijzenVraag =>
      'Πόσο κοστίζει μια kWh; Μπορεί να μείνει κενό.';
  @override
  String get bandLaag =>
      'Δωρεάν ή πολύ φθηνό';
  @override
  String get bandDal =>
      'Φθηνές ώρες';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Ένα μέρος του προγράμματος τρέχει στις φθηνές ώρες ($tijd).";
  @override
  String get bandMidden =>
      'Κανονικές ώρες';
  @override
  String get bandPiek =>
      'Ακριβές ώρες';
  @override
  String get prijsPerKwh =>
      'Τιμή ανά kWh';
  @override
  String get geenGoedkoopMoment =>
      'Σήμερα δεν χωράει πια φθηνή στιγμή.';
  @override
  String get heleDagGoedkoop =>
      'Σήμερα ισχύει όλη μέρα η χαμηλή σου χρέωση. Η ώρα δεν έχει σημασία.';
  @override
  String get eenPrijs =>
      'Πληρώνεις την ίδια τιμή όλη μέρα. Τότε η ώρα δεν έχει σημασία.';
  @override
  String get prijsUitnodiging =>
      'Συμπλήρωσε τις τιμές σου και θα δεις πόσα εξοικονομείς.';
  @override
  String get prijzenInvullen =>
      'Συμπλήρωση τιμών';
  @override
  String get goedkoopTitel =>
      'Φθηνές ώρες και συμβουλές';
  @override
  String get goedkoopUitleg =>
      clockTexts('Σε σύγκριση με τη μέση τιμή από τις 07:00 έως τις 22:00 εκείνη τη μέρα.');
  @override
  String get tipKop =>
      'Συμβουλή';
  @override
  String get tipWas30 =>
      'Πλύνε στους 30 °C αντί για 40 °C. Έτσι καις μόνο το ένα τρίτο έως το μισό ρεύμα.';
  @override
  String get tipWasEco =>
      'Διάλεξε το πρόγραμμα eco 40-60. Καταναλώνει κατά μέσο όρο 25% λιγότερο ρεύμα από το βαμβακερό.';
  @override
  String get tipWasVol =>
      'Πλένε πάντα με γεμάτο κάδο.';
  @override
  String get tipVaatEco =>
      'Βάλε το πλυντήριο πιάτων σε eco. Εξοικονομεί πάνω από 25% ρεύμα.';
  @override
  String get tipVaatVol =>
      'Βάλε το πλυντήριο πιάτων μόνο όταν είναι εντελώς γεμάτο. Έτσι λειτουργεί λιγότερο συχνά: πάντα γεμάτο αντί για τρία τέταρτα γεμάτο εξοικονομεί σχεδόν 20% ρεύμα.';
  @override
  String get tipVoorspoelen =>
      'Μην ξεπλένεις πρώτα τα πιάτα με ζεστό νερό.';
  @override
  String get tipLijn =>
      'Σήμερα έχει ήλιο. Άπλωσε τα ρούχα έξω αντί για το στεγνωτήριο.';
  @override
  String get tipWarmtepomp =>
      'Ένα στεγνωτήριο με αντλία θερμότητας καταναλώνει περίπου 70% λιγότερο ρεύμα από ένα κανονικό.';
  @override
  String get doeIk =>
      'Το κάνω';
  @override
  String get nietVoorMij =>
      'Όχι για μένα';
  @override
  String get tipGeteld =>
      'Μετρήθηκε';
  @override
  String contractHintLand(String naam) =>
      'Στον λογαριασμό λέγεται: $naam.';
  @override
  String bron(String b) =>
      'Πηγή: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} στις φθηνές ώρες';
  @override
  String tipScheelt(String x) =>
      'Εξοικονομεί ${approx(x)} κάθε φορά.';
  @override
  String goedkoopWeek(int n) =>
      'Αυτή την εβδομάδα $n× στις φθηνές ώρες';
  @override
  String tipsAantal(int n) =>
      'Συμβουλές που έκανες: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Φθηνό: $uren${weekend ? ', όλο το Σαββατοκύριακο' : ''}${zondag ? ', όλη την Κυριακή' : ''}${feestdagen ? ' και τις αργίες' : ''}';
  @override
  String get huisNieuweCode =>
      'Δημιουργία νέου κωδικού σύνδεσης';
  @override
  String get huisNieuweCodeVraag =>
      'Κάν’ το αν κάποιος έχει τον κωδικό και δεν πρέπει να βλέπει τους κύκλους σου, για παράδειγμα σε ένα παλιό τηλέφωνο. Μετά αυτό το τηλέφωνο χρησιμοποιεί μόνο τον νέο κωδικό. Ζήτα από τους υπόλοιπους στο νοικοκυριό να γράψουν σύντομα τον νέο κωδικό μία φορά: μέχρι τότε, όποιος έχει τον παλιό κωδικό βλέπει ακόμα ό,τι μοιράζονται.';
  @override
  String get huisNieuweCodeKnop =>
      'Δημιουργία νέου κωδικού';
  @override
  String get huisNieuweCodeGemaakt =>
      'Ο νέος κωδικός δημιουργήθηκε. Στείλ’ τον στους υπόλοιπους στο νοικοκυριό.';
  @override
  String get huisVerhuisd =>
      'Κάποιος από το νοικοκυριό σου δημιούργησε νέο κωδικό. Ζήτα τον νέο κωδικό και γράψ’ τον παρακάτω.';
  @override
  String get huisOpnieuwKoppelen =>
      'Μετά την επαναφορά αντιγράφου ασφαλείας, αυτό το τηλέφωνο δεν είναι πια συνδεδεμένο. Σύνδεσέ το ξανά.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Ειδοποίηση προγραμματισμένη για τις $tijd.',
        DayNote.sent => 'Η ειδοποίηση στάλθηκε στις $tijd.',
        DayNote.heldBack => 'Η ειδοποίηση των $tijd δεν ήρθε ακόμα: το Android την καθυστερεί.',
        DayNote.off => 'Χωρίς ειδοποίηση: η πρωινή ειδοποίηση είναι κλειστή.',
        DayNote.quiet => 'Χωρίς ειδοποίηση: οι ειδοποιήσεις είναι σε παύση.',
        DayNote.noForecast => 'Χωρίς ειδοποίηση: δεν υπήρχε ακόμα πρόγνωση.',
        DayNote.trialOver => 'Χωρίς ειδοποίηση: η δοκιμή τελείωσε.',
        DayNote.trialNotStarted => 'Χωρίς ειδοποίηση: η δοκιμή δεν έχει ξεκινήσει ακόμα.',
        DayNote.otherZone => 'Χωρίς ειδοποίηση: το τηλέφωνό σου ήταν σε άλλη ζώνη ώρας.',
        DayNote.noGoodMoment => 'Χωρίς ειδοποίηση: καμία καλή στιγμή με ήλιο.',
        DayNote.rhythm => 'Χωρίς ειδοποίηση: δεν είναι από τις πιο ηλιόλουστες μέρες σου.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Χωρίς ειδοποίηση: ο ίδιος ήλιος με τις προηγούμενες μέρες, που πήρες ήδη ειδοποίηση.',
        DayNote.notRun => 'Χωρίς ειδοποίηση: η εφαρμογή δεν μπόρεσε να προγραμματίσει.',
      };
  @override
  String get meldingPerDag => 'Ανά ημέρα';
  @override
  String get checkAllesGoed => 'Σε αυτό το τηλέφωνο όλα είναι έτοιμα για την ειδοποίηση.';
  @override
  String get fixMeldingen => 'Άνοιγμα ειδοποιήσεων';
  @override
  String get fixBatterij => 'Ρύθμιση μπαταρίας';
  @override
  String fixUitleg(String merk) => 'Βοήθεια για $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} από τον δικό σου ήλιο';
  @override
  String planScheelt(String money) => 'Αυτό το πλάνο σου γλιτώνει περίπου $money';
  @override
  String get overzichtTitel =>
      "Η εξοικονόμησή σου";
  @override
  String get dezeWeek => 'Αυτή την εβδομάδα';
  @override
  String get dezeMaand => 'Αυτόν τον μήνα';
  @override
  String get sindsBegin => 'Από την αρχή';
  @override
  String waardVanaf(String money, int year) =>
      'Όταν λήξει ο ενεργειακός συμψηφισμός ($year), η ίδια ποσότητα δικού σου ήλιου αξίζει ${approx(money)}. Ό,τι κάνεις μέχρι τότε μετράει ακόμη στον συμψηφισμό.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Εκτίμηση: πόσο περίπου καταναλώνει κάθε κύκλος. Χρήματα: το επιπλέον ρεύμα από τον δικό σου ήλιο, επί πόσο περισσότερο αξίζει μια kWh του από μια που δίνεις στο δίκτυο.'
      : 'Εκτίμηση: πόσο περίπου καταναλώνει κάθε κύκλος.';
  @override
  String get overzichtSamen =>
      'Η εβδομάδα και ο μήνας μετρούν όλο το νοικοκυριό. Από την αρχή: μόνο οι δικοί σου κύκλοι.';
  @override
  String get voorwaarden => 'Όροι';
  @override
  String get koopGeldTerug =>
      "Δεν σου άρεσε; Μέσα σε 14 ημέρες από την αγορά μπορείς να ζητήσεις πίσω τα χρήματά σου.";
  @override
  String get ogVraag =>
      "Χωρίς σύνδεση στο δίκτυο ρεύματος (σπίτι, καλύβα, σκάφος, αυτοκινούμενο)";
  @override
  String get ogVraagUitleg =>
      'Για καλύβα, σκάφος, αυτοκινούμενο ή σπίτι μόνο με πάνελ και μπαταρία. Η εφαρμογή μετρά τότε σε kWh και μπαταρία, όχι σε χρήματα.';
  @override
  String get ogTitel =>
      'Αυτόνομο και μπαταρία';
  @override
  String ogKort(String kwh, int pct) =>
      'Μπαταρία $kwh\u00A0kWh, ${percent(pct)} χρήσιμη';
  @override
  String get ogBatterijKwh =>
      'Πόσο μεγάλη είναι η μπαταρία σου;';
  @override
  String get ogBatterijKwhHint =>
      'Βολτ × Ah ÷ 1.000. Για παράδειγμα 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Τύπος μπαταρίας';
  @override
  String get ogLithium =>
      'Λιθίου (LiFePO4)';
  @override
  String get ogLood =>
      'Μολύβδου, AGM ή gel';
  @override
  String ogBruikbaar(int pct) =>
      'Χρησιμοποιείς το πολύ το ${percent(pct)} της μπαταρίας';
  @override
  String get ogBruikbaarUitleg =>
      'Η μπαταρία μολύβδου κρατά πολύ λιγότερο αν την αδειάζεις κάτω από τη μέση. Φθείρεται επίσης αν μένει για πολύ χωρίς να γεμίζει εντελώς. Γέμιζέ την λοιπόν πότε πότε εντελώς.';
  @override
  String get ogVerbruik =>
      'Κατανάλωση ανά ημέρα χωρίς μεγάλες συσκευές';
  @override
  String get ogVerbruikUitleg =>
      'Ψυγείο, φώτα, αντλία, φόρτιση και ο ίδιος ο μετατροπέας σου. Όχι το πλυντήριο: αυτό το σχεδιάζει η εφαρμογή.';
  @override
  String get ogSchatten =>
      'Βοήθησέ με να υπολογίσω';
  @override
  String ogApparaat(int n) =>
      'Συσκευή $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Ώρες την ημέρα';
  @override
  String ogSchatting(String kwh) =>
      'Συνολικά ${approxKwh(kwh)} την ημέρα';
  @override
  String get ogOmvormer =>
      'Πόσα watt μπορεί να δώσει ο μετατροπέας σου;';
  @override
  String get ogOmvormerUitleg =>
      'Γράφεται στην πινακίδα. Άφησέ το κενό αν δεν το ξέρεις.';
  @override
  String get ogWaarschuw =>
      'Ειδοποίησέ με το προηγούμενο βράδυ όταν το ρεύμα θα είναι λίγο';
  @override
  String get ogKaartTitel =>
      'Η μπαταρία σου';
  @override
  String ogNu(int pct) =>
      'Τώρα ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Απόψε ${approxPercent(pct)}' : 'Αύριο το βράδυ ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Περισσεύει σήμερα: ${approxKwh(kwh)} για την μπουγάδα.' : 'Περισσεύει αύριο: ${approxKwh(kwh)} για την μπουγάδα.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Σήμερα φτάνει για τη σταθερή κατανάλωση, λίγα μένουν για μεγάλες συσκευές.' : 'Αύριο φτάνει για τη σταθερή κατανάλωση, λίγα μένουν για μεγάλες συσκευές.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Σήμερα δεν φτάνει: κάνε λίγη οικονομία ή προγραμμάτισε τη γεννήτρια.' : 'Αύριο δεν φτάνει: κάνε λίγη οικονομία ή προγραμμάτισε τη γεννήτρια.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Λίγο ρεύμα από ${_weekdagMetLidwoord(weekday)}. Καλύτερα πλύνε νωρίτερα.';
  @override
  String get ogGeschat =>
      'Εκτίμηση: η εφαρμογή δεν ξέρει πόσο γεμάτη είναι η μπαταρία σου.';
  @override
  String get ogStandKnop =>
      'Πόσο γεμάτη είναι τώρα;';
  @override
  String get ogStandVraag =>
      'Πόσο γεμάτη είναι τώρα η μπαταρία σου;';
  @override
  String get ogStandUitleg =>
      'Δες την οθόνη της μπαταρίας ή τον μετατροπέα.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Δεν χωρά σήμερα στην μπαταρία: $names.' : 'Δεν χωρά αύριο στην μπαταρία: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Πολύ ισχυρό για τον μετατροπέα σου: $names.';
  @override
  String get ogKoudeWas =>
      "Ένα κρύο πλύσιμο δεν ζεσταίνει το νερό και θέλει πολύ λιγότερο ρεύμα.";
  @override
  String get ogMeldingTitel =>
      'Αύριο θα έχεις λίγο ρεύμα';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Η μπαταρία σου μάλλον θα αδειάσει αύριο γύρω στις $tijd. Κάνε λίγη οικονομία ή προγραμμάτισε τη γεννήτρια.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Η μπαταρία σου μάλλον θα αδειάσει αύριο. Κάνε λίγη οικονομία ή προγραμμάτισε τη γεννήτρια.' : 'Η μπαταρία σου πέφτει αύριο στο ${approxPercent(pct)}. Κάνε λίγη οικονομία.';
  @override
  String get prijsKop => 'Δυναμικό τιμολόγιο';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Φθηνότερη ώρα${nacht ? ' (τη νύχτα)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Το ρεύμα είναι ακριβό ${isToday ? 'σήμερα' : 'αύριο'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Η τιμή του χρηματιστηρίου είναι κάτω από το μηδέν ${isToday ? "σήμερα" : "αύριο"} από τις $van έως τις $tot. Τότε το ρεύμα είναι το φθηνότερο της ημέρας. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τότε.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Η τιμή του χρηματιστηρίου είναι τώρα κάτω από το μηδέν, έως τις $tot. Τώρα το ρεύμα είναι το φθηνότερο της ημέρας. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τώρα.";
  @override
  String get prijsBron =>
      'Τιμές χρηματιστηρίου (δυναμικό τιμολόγιο): Energinet (www.energidataservice.dk), CC BY 4.0. Η εφαρμογή τις κατατάσσει ανά ημέρα.';
  @override
  String get schattingLabel =>
      "Εκτίμηση";
  @override
  String get schattingLabelUitleg =>
      "Εκτίμηση, όχι η τιμή του χρηματιστηρίου. Πάτα για εξήγηση.";
  @override
  String get schattingUitlegTitel =>
      "Έτσι κάνουμε αυτή την εκτίμηση";
  @override
  String get schattingKopEigen =>
      "Δικός μας υπολογισμός";
  @override
  String get schattingKopHoe =>
      "Πώς υπολογίζουμε";
  @override
  String get schattingKopGoed =>
      "Πόσο καλή είναι η εκτίμηση;";
  @override
  String get schattingKopBronnen =>
      "Πηγές";
  @override
  String get schattingKopNiet =>
      "Τι δεν χρησιμοποιούμε";
  @override
  String get schattingEigen =>
      "Οι ωριαίες τιμές στην εφαρμογή είναι μια εκτίμηση που κάνει η ίδια η SunMoment. Δεν είναι η πραγματική τιμή του χρηματιστηρίου, και η πραγματική τιμή μπορεί να διαφέρει. Γι’ αυτό, σε μια εκτίμηση δεν βλέπεις ποσό για το πόσο σου κοστίζει μια kWh.";
  @override
  String get schattingMethodeNu =>
      "Το χρηματιστήριο ενέργειας δημοσιεύει κάθε μέρα τις ωριαίες τιμές για αύριο. Η εφαρμογή δεν έχει αυτές τις τιμές για τη χώρα σου, οπότε τις υπολογίζουμε εμείς. Ξεκινάμε από τις τιμές χρηματιστηρίου γειτονικών χωρών, όπως τις δημοσιεύει η Energinet με ανοιχτή άδεια, και τις προσαρμόζουμε με προβλέψεις για άνεμο, ήλιο και κατανάλωση ρεύματος στη Γερμανία και τη Δανία.";
  @override
  String get schattingMethodeVooruit =>
      "Για μέρες που δεν έχουν ακόμη τιμή, υπολογίζουμε από πριν. Κοιτάμε μόνο τις πραγματικές τιμές των τελευταίων ημερών σε εκείνη τη ζώνη, και τη μέρα και την ώρα. Προγνώσεις καιρού δεν χρησιμοποιούμε εδώ. Όσο πιο μακριά, τόσο πιο αβέβαιο.";
  @override
  String schattingFout(String cent) =>
      "Κατά μέσο όρο η εκτίμηση απείχε περίπου $cent λεπτά ανά kWh από την πραγματική τιμή.";
  @override
  String schattingTop3(int n) =>
      "Αν κοιτάξεις τις 3 φθηνότερες ώρες μιας μέρας, η εκτίμηση έπεφτε σωστά κατά μέσο όρο σε $n στις 10.";
  @override
  String schattingBand(int n) =>
      "Μερικές φορές βλέπεις ένα εύρος: «πιθανώς μεταξύ … και …». Σε $n στις 10 περιπτώσεις η πραγματική τιμή ήταν μέσα σε αυτό το εύρος.";
  @override
  String get schattingNietTeMeten =>
      "Για την ίδια τη χώρα σου δεν μπορούμε να το μετρήσουμε, γιατί δεν έχουμε την πραγματική τιμή. Γι’ αυτό μετράμε σε παρόμοιες περιοχές όπου γνωρίζουμε την πραγματική τιμή. Στη χώρα σου η εκτίμηση μπορεί να απέχει περισσότερο.";
  @override
  String get schattingAchterafGemeten =>
      "Το μετράμε συγκρίνοντας αργότερα την εκτίμηση με την πραγματική τιμή.";
  @override
  String schattingGemetenOp(String waar) =>
      "Μετρήθηκε σε: $waar.";
  @override
  String get schattingZekerHoog =>
      "Βεβαιότητα: υψηλή.";
  @override
  String get schattingZekerMiddel =>
      "Βεβαιότητα: μέτρια. Χρησιμοποίησε την εκτίμηση ως κατεύθυνση, όχι ως υπόσχεση.";
  @override
  String get schattingZekerLaag =>
      "Βεβαιότητα: χαμηλή. Χρησιμοποίησε την εκτίμηση μόνο ως χοντρική κατεύθυνση.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Αυτά τα στοιχεία ενημερώθηκαν στις $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Η εκτίμηση είναι δική μας δουλειά, φτιαγμένη από ανοιχτά δεδομένα. Έχουμε επεξεργαστεί αυτά τα δεδομένα. Οι δημιουργοί τους δεν έκαναν ούτε ενέκριναν την εκτίμηση.";
  @override
  String get schattingNiet =>
      "Δεν στέλνεται τίποτα για εσένα: η εφαρμογή κατεβάζει μόνο το αρχείο της ζώνης τιμών σου, που είναι ίδιο για όλους εκεί. Όπως σε κάθε αίτημα, ο διακομιστής βλέπει τη διεύθυνση IP σου (δες τη δήλωση απορρήτου). Δεν χρησιμοποιούμε επί πληρωμή δεδομένα του χρηματιστηρίου ενέργειας, μόνο ανοιχτά δεδομένα με άδεια ή με γραπτή έγκριση.";
  @override
  String get schattingTwijfel =>
      "Έχεις αμφιβολίες; Δες την εφαρμογή του προμηθευτή σου: εκεί είναι η πραγματική σου τιμή.";
  @override
  String get schattingWebsite =>
      "Περισσότερη εξήγηση στον ιστότοπό μας";
  @override
  String get schattingNietBeschikbaar =>
      "Για την περιοχή σου δεν υπάρχει τώρα εκτίμηση της ωριαίας τιμής. Η εφαρμογή τότε δεν χρησιμοποιεί ωριαίες τιμές.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Σε ζώνες που μοιάζουν με τη δική σου, η εκτίμηση απείχε κατά μέσο όρο περίπου $cent λεπτά ανά kWh από την πραγματική τιμή χρηματιστηρίου.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Ποιες ώρες ακριβώς θα είναι οι φθηνότερες είναι δύσκολο να ειπωθεί λίγες μέρες πριν. Από τις 3 φθηνότερες ώρες μιας μέρας, η εκτίμηση έπεφτε σωστά κατά μέσο όρο μόνο σε $n στις 10, περίπου όσο συχνά αν κοιτάξεις απλώς την προηγούμενη εβδομάδα. Η εκτίμηση λέει κυρίως αν μια μέρα θα είναι φθηνή ή ακριβή.";
  @override
  String get schattingAchtervoegsel =>
      " (εκτίμηση)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Στη Νέα Ζηλανδία οι τιμές ανά ώρα έρχονται μόνο την ίδια μέρα, συνήθως μέσα στο πρωί.";
  @override
  String get prijsBronNz =>
      "Ωριαίες τιμές στη Νέα Ζηλανδία: πρόβλεψη της Electricity Authority, CC BY 4.0. Η εφαρμογή τις κατατάσσει ανά ημέρα.";
  @override
  String prijsBronPse(String dag) =>
      "Ωριαίες τιμές στην Πολωνία: RCE της PSE S.A. (raporty.pse.pl), ημερομηνία λήψης $dag. Η εφαρμογή έχει επεξεργαστεί τα δεδομένα και τα κατατάσσει ανά ημέρα.";
  @override
  String get prijsOntarioRpp =>
      "Τα περισσότερα νοικοκυριά στο Οντάριο πληρώνουν σταθερό τιμολόγιο ανά ζώνη ωρών. Διάλεξέ το μόνο αν η τιμή του ρεύματός σου ακολουθεί την αγορά κάθε ώρα.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Αναμένεται φθηνό${nacht ? ' (τη νύχτα)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Η αναμενόμενη τιμή χονδρικής είναι κάτω από το μηδέν ${isToday ? "σήμερα" : "αύριο"} από τις $van έως τις $tot. Τότε το ρεύμα είναι πιθανότατα το φθηνότερο της ημέρας. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τότε.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Η αναμενόμενη τιμή χονδρικής είναι τώρα κάτω από το μηδέν, έως τις $tot. Τώρα το ρεύμα είναι πιθανότατα το φθηνότερο της ημέρας. Ό,τι πρέπει να λειτουργήσει έτσι κι αλλιώς, βάλ’ το τώρα.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Αναμενόμενη τιμή χονδρικής κατά τον κύκλο: κατά μέσο όρο $prijs ανά kWh. Σε μια συνηθισμένη ώρα ($van–$tot) εκείνη τη μέρα: κατά μέσο όρο $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Αναμενόμενη τιμή χονδρικής κάτω από 0: $venster";
  @override
  String get prijsBronIeso =>
      "Ωριαίες τιμές στο Οντάριο: IESO. © Independent Electricity System Operator· δες τους όρους χρήσης στο www.ieso.ca. Η εφαρμογή τις κατατάσσει ανά ημέρα.";
  @override
  String get prijsSchattingBron =>
      'Εκτιμώμενες ωριαίες τιμές: δική μας εκτίμηση, όχι η τιμή του χρηματιστηρίου. Από τιμές χρηματιστηρίου γειτονικών χωρών (Πηγή: Energinet, www.energidataservice.dk) και γερμανικές προβλέψεις (Πηγή: Bundesnetzagentur | SMARD.de), CC BY 4.0, επεξεργασμένα. Η πραγματική τιμή μπορεί να διαφέρει.';
  @override
  String get prijsBronAemo =>
      'Τιμές χρηματιστηρίου (δυναμικό τιμολόγιο) στην Αυστραλία. Πηγή: AEMO. Η εφαρμογή τις κατατάσσει ανά ημέρα.';
  @override
  String tariefBedoelJe(String amount) =>
      'Είναι πολλά για 1 kWh. Μήπως εννοείς $amount;';
  @override
  String get tariefTitel =>
      'Η τιμή του ρεύματός σου';
  @override
  String get tariefPrijsKort =>
      'Τιμή ανά kWh';
  @override
  String get tariefPrijsVraag =>
      'Πόσα πληρώνεις ανά kWh; Με τους φόρους και τον ΦΠΑ. Θα το βρεις στον λογαριασμό σου.';
  @override
  String get tariefTerugKort =>
      'Αποζημίωση ανά kWh που στέλνεις';
  @override
  String get tariefTerugVraag =>
      'Πόσα παίρνεις για κάθε kWh που στέλνεις στο δίκτυο; Αν δεν παίρνεις τίποτα, γράψε 0.';
  @override
  String get tariefSaldeerVraag =>
      'Έχω ενεργειακό συμψηφισμό / ο μετρητής μου γυρίζει ανάποδα';
  @override
  String get tariefSaldeerUitleg =>
      'Το ρεύμα που στέλνεις στο δίκτυο συμψηφίζεται με όσο παίρνεις από αυτό.';
  @override
  String get tariefSaldeerTot =>
      'Μέχρι το τέλος ποιου έτους;';
  @override
  String get tariefWeetNiet =>
      'Δεν ξέρω';
  @override
  String get btwFout =>
      "Γράψε ένα ποσοστό από 0 έως 50, για παράδειγμα 24 ή 6,5.";
  @override
  String get tariefFout =>
      'Γράψε ένα ποσό ανά kWh, με κόμμα ή τελεία.';
  @override
  String tariefSchatting(String gap) =>
      'Εκτίμηση για τη χώρα σου: μια kWh που χρησιμοποιείς εσύ αξίζει περίπου $gap περισσότερο από μια που στέλνεις στο δίκτυο.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Παίρνεις τελικά πληρωμή για ό,τι στέλνεις στο δίκτυο; Τότε γράψε τη δική σου τιμή.';
  @override
  String get tariefUitnodiging =>
      'Γράψε την τιμή του ρεύματος και δες τι αποφέρει.';
  @override
  String get tariefInvullen =>
      'Γράψε την τιμή';
  @override
  String get metJouwTarief =>
      'με το δικό σου τιμολόγιο';
  @override
  String get tariefSaldeert =>
      'Όσο έχεις ενεργειακό συμψηφισμό, η σωστή ώρα εξοικονομεί λίγα στον λογαριασμό σου.';
  @override
  String get tariefGeenVerschil =>
      'Με το δικό σου τιμολόγιο, το ρεύμα που χρησιμοποιείς δεν αξίζει περισσότερο από αυτό που στέλνεις. Η σωστή ώρα αποφέρει τότε λίγα.';
  @override
  String maandBespaard(String money) =>
      'Αυτό σου γλίτωσε ${approx(money)}';
  @override
  String get tariefWissen =>
      'Διαγραφή';
  @override
  String maandNaam(int month) => _months[month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)} με δικό σου ήλιο';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Μαζί: ' : ''}$runs× με ${samen ? 'δικό σας' : 'δικό σου'} ήλιο, '
      'σε ${_dagen(days)}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Περίπου $kwh\u00A0kWh σε καλή ώρα (εκτίμηση)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Μαζί: ' : ''}$runs× με ${samen ? 'δικό σας' : 'δικό σου'} ήλιο '
      'αυτή την εβδομάδα, σε ${_dagen(days)}';
  @override
  String get kaartSluiten => 'Κλείσιμο';
  @override
  String datumKort(DateTime d) => '${d.day} ${_monthsShort[d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 ημέρες';
  @override
  String get pauzeWeek => '1 εβδομάδα';
  @override
  String get pauze2Weken => '2 εβδομάδες';
  @override
  String get pauzeDatum => 'Διάλεξε ημερομηνία…';
  @override
  String pauzeTot(String datum) => 'Σε παύση έως και $datum';
  @override
  String pauzeKort(String datum) => 'σε παύση έως και $datum';
  @override
  String pauzeVandaag(String datum) => 'Ειδοποιήσεις σε παύση έως και $datum';
  @override
  String pauzeCheck(String datum) =>
      'Οι ειδοποιήσεις σου είναι σε παύση έως και ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Άνοιξέ τες ξανά';
  @override
  String get snelMorgenKort => 'Αύριο';
  @override
  String get snelMorgenLang => 'Το πλάνο για αύριο';
  @override
  String get snelDelenKort => 'Μοιράσου';
  @override
  String get snelDelenLang => 'Μοιράσου το πλάνο';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Το ηλιακό σετ μπαλκονιού σου δεν είχε τόσο ήλιο από ${_vanafDag(d.day)} ${_monthsGen[d.month - 1]}.'
      : 'Η στέγη σου δεν είχε τόσο ήλιο από ${_vanafDag(d.day)} ${_monthsGen[d.month - 1]}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Το ηλιακό σετ μπαλκονιού σου δεν είχε τόσο ήλιο εδώ και $maanden ${_plural(maanden, one: 'μήνα', other: 'μήνες')}.'
      : 'Η στέγη σου δεν είχε τόσο ήλιο εδώ και $maanden ${_plural(maanden, one: 'μήνα', other: 'μήνες')}.';
  @override
  String get perWeekKop => 'Ανά εβδομάδα';
  @override
  String get perWeekGeleerd => 'Τόσο συχνά τις άναψες.';
  @override
  String get kloptGisteren => 'Ήταν σωστή η χθεσινή πρόγνωση;';
  @override
  String get weetJePrecies => 'Ξέρεις τον ακριβή αριθμό; Γράψε τις kWh';
  @override
  String get nietPerWeek => 'ποτέ';
  @override
  String zetTimerOp(String uren) => 'Βάλε $uren στον χρονοδιακόπτη';
  @override
  String klaarRondZin(String tijd) => 'Τέλος γύρω στις $tijd.';
  @override
  String startZelfRond(String tijd) => 'Ξεκινά μόνο του γύρω στις $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Ρύθμισε ${_plural(n, one: 'τον χρονοδιακόπτη', other: 'τους χρονοδιακόπτες')} '
      '${vanaf == null ? 'αύριο το πρωί' : 'αύριο, από τις $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Το πλάνο σου για ${isToday ? 'σήμερα' : 'αύριο'}';
  @override
  String get kiesEerstTimer => 'Διάλεξε πρώτα τον χρονοδιακόπτη σου';
  @override
  String voorstelLabel(String namen) => 'πρόταση: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Αποθηκεύτηκε. Ακόμη ${_dagen(n)} και η πρόγνωση προσαρμόζεται στα πάνελ σου.';
  @override
  String get opbrengstLeert =>
      'Αποθηκεύτηκε. Η πρόγνωση προσαρμόζεται στα πάνελ σου.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Η εφαρμογή περιμένει τώρα ${percent(pct)} ${lager ? 'λιγότερα' : 'περισσότερα'}. Το έμαθε από ${_dagen(dagen)} που συμπλήρωσες.';
  // begin il
  @override
  String get ilTitel =>
      'Εκμάθηση από τον μετατροπέα σου';
  @override
  String get ilUitleg =>
      'Το βράδυ η εφαρμογή διαβάζει πόσο ρεύμα έδωσαν τα πάνελ σου εκείνη τη μέρα. Έτσι η πρόγνωση ταιριάζει όλο και καλύτερα στη στέγη σου. Η συσκευή πρέπει να μετρά όλα τα πάνελ σου.';
  @override
  String get ilWacht =>
      'Δεν έχει μετρηθεί ακόμα ολόκληρη μέρα. Άνοιξε την εφαρμογή δύο βράδια στη σειρά, μετά τη δύση και στο σπίτι.';
  @override
  String ilControle(int n) =>
      'Μέρες που μετρήθηκαν: $n από 5. Μετά η εφαρμογή μαθαίνει από αυτές.';
  @override
  String ilAnders(String paneel) =>
      'Η μέτρηση απέχει πολύ από αυτό που περιμένει η εφαρμογή. Γι’ αυτό η εφαρμογή δεν μαθαίνει από αυτήν. Μετρά η συσκευή όλα τα πάνελ σου; Είναι σωστά τα στοιχεία σου στο «$paneel»;';
  @override
  String ilLeert(int n) =>
      'Η εφαρμογή μαθαίνει από τα πάνελ σου. Μέρες που μετρήθηκαν: $n.';
  @override
  String get ilWeg =>
      'Οι μετρημένες μέρες διαγράφηκαν. Όσα συμπλήρωσες εσύ μένουν.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Η εφαρμογή περιμένει τώρα ${percent(pct)} ${lager ? 'λιγότερα' : 'περισσότερα'}. Το έμαθε από τη μετρημένη παραγωγή σου.';
  @override
  String get ilFactorGoed =>
      'Η πρόγνωση ταιριάζει με τη μετρημένη παραγωγή σου.';
  @override
  String ilMarge(int pct) =>
      'Σε 4 από τις 5 μέρες τα πάνελ σου έδωσαν το πολύ ${percent(pct)} περισσότερο ή λιγότερο από το αναμενόμενο.';
  @override
  String ilWaakhond(String titel) =>
      'Είναι ανοιχτό το «$titel»; Τότε μετρά και ό,τι μετράει η ίδια η εφαρμογή. Όσα συμπληρώνεις εσύ έχουν προτεραιότητα.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Η πρόγνωση ταιριάζει με όσα συμπλήρωσες (${_dagen(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Εκμεταλλεύσου ${isToday ? 'τη σημερινή μέρα' : 'την αυριανή μέρα'}: μετά έρχονται μάλλον '
      '${switch (n) { 2 => 'δύο', 3 => 'τρεις', _ => 'μερικές' }} μέρες με πολύ λιγότερο ήλιο.';
  @override
  String get grijsNa => ' Μετά λιγότερος ήλιος.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Ανά εβδομάδα: $lijst.${geleerd ? ' Τόσο συχνά τις άναψες.' : ''}';
  @override
  String get voorstelAanpassen => 'Προσαρμογή';
  @override
  String get hoeVaakPerWeek => 'Πόσο συχνά δουλεύει κάθε συσκευή την εβδομάδα;';
  @override
  String get geenVoorstel => 'Χωρίς πρόταση';
  @override
  String heroTimerNu(String namen) => 'Ρύθμισε τώρα τον χρονοδιακόπτη: $namen';
  @override
  String heroAanNu(String namen) => 'Άναψε τώρα: $namen';
  @override
  String get statusTimerNu => 'Ρύθμισε τώρα τον χρονοδιακόπτη';
  @override
  String get statusAanNu => "Βάλ’ το μπρος τώρα";
  @override
  String get timerGezet => 'Χρονοδιακόπτης ρυθμίστηκε';
  @override
  String timerGezetRond(String tijd) => 'Ρυθμίστηκε · ξεκινά γύρω στις $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) =>
      'Ο χρονοδιακόπτης ρυθμίστηκε: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Αναμένεται ${isToday ? 'σήμερα' : 'αύριο'}: ${approxKwh(kwh)} από τη στέγη σου';
  @override
  String get koopGratis => 'Μένει δωρεάν: η πιο ηλιόλουστη στιγμή της ημέρας.';
  @override
  String get koopOok => 'Με την εφάπαξ αγορά παίρνεις επίσης:';
  @override
  List<String> get koopPunten => const [
        'Το πλάνο σου με ρυθμίσεις χρονοδιακόπτη',
        'Ειδοποιήσεις',
        'Αύριο και τις επόμενες μέρες',
        'Το widget',
        'Αυτοκίνητο και θερμοσίφωνας',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: ξεκίνησε';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Καταγράφηκε.'
          : '$apparaat: ξεκίνησε. Καταγράφηκε.';
  @override
  String aangezetOm(String tijd) => 'Ξεκίνησε στις $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: ξεκίνησε';
  @override
  String get opbrengstFout => 'Γράψε έναν αριθμό, για παράδειγμα 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Χθες η εφαρμογή περίμενε $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Αυτό είναι περισσότερο από όσο δίνουν τα πάνελ σου σε μία μέρα. Γράφει Wh; Τότε διαίρεσε με το 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Οι ώρες είναι τοπικές ώρες για: $plaats. Οι ειδοποιήσεις σταματούν όσο το τηλέφωνό σου είναι σε άλλη ζώνη ώρας.';
  @override
  String zonweekBespaard(String money) =>
      'Εξοικονόμηση από την αρχή: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Από το $year αυτό σου εξοικονομεί περίπου $money';
  @override
  String get waakhond => 'Φύλακας παραγωγής';
  @override
  String get waakhondUnknown =>
      'Δεν υπάρχουν ακόμη αρκετά δεδομένα. Γράφε πού και πού την ημερήσια παραγωγή σου, και η εφαρμογή θα προσέχει αν τα πάνελ σου δίνουν όσα πρέπει.';
  @override
  String waakhondHealthy(int pct) =>
      'Τα πάνελ σου δίνουν περίπου ${percent(pct)} όσων περιμένει η εφαρμογή. Όλα δείχνουν καλά.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Τα πάνελ σου δίνουν περίπου ${percent(pct)} όσων περιμένει η εφαρμογή: λίγο λιγότερο από το κανονικό. Πρόσεξέ το (σκιά, βρωμιά;).';
  @override
  String waakhondCheck(int pct) =>
      'Εδώ και καιρό τα πάνελ σου δίνουν μόνο περίπου ${percent(pct)} όσων περιμένει η εφαρμογή. Έλεγξε το σύστημά σου: δες την εφαρμογή του μετατροπέα και πάρε τηλέφωνο τον τεχνικό σου όσο ισχύει η εγγύηση.';
  @override
  String get voerOpbrengstIn => 'Γράψε τη χθεσινή παραγωγή';
  @override
  String get opbrengstVraag =>
      'Πόσες kWh έδειξε χθες η εφαρμογή του μετατροπέα σου;';
  @override
  String get opbrengstVeld => 'Χθεσινή παραγωγή';
  @override
  String get waakhondUitlegTitel => 'Τι κάνει ο φύλακας;';
  @override
  String get waakhondUitleg =>
      'Κάθε μέρα η εφαρμογή υπολογίζει πόσο ρεύμα πρέπει να βγάλουν τα πάνελ σου.\n\nΠού και πού, γράψε τι δείχνει η εφαρμογή του μετατροπέα σου. Ο φύλακας συγκρίνει τότε αυτούς τους δύο αριθμούς. Μετράνε μόνο μέρες με αρκετό ήλιο.\n\nΜόλις γράψεις τουλάχιστον 5 τέτοιες μέρες, ο φύλακας βάζει τον μέσο όρο των τελευταίων ημερών που έγραψες (το πολύ 20) δίπλα σε όσα αναμένονταν. Το αποτέλεσμα το βλέπεις εδώ, στην οθόνη Σήμερα. Αν είναι σαφώς πολύ χαμηλό, μπορεί κάτι να μην πάει καλά: ένας μετατροπέας που κόβει συνέχεια, ένα χαλασμένο πάνελ, βρωμιά ή νέα σκιά.\n\nΗ εφαρμογή χρησιμοποιεί επίσης όσα γράφεις για να προσαρμόσει την πρόγνωση. Οι πρόσφατες μέρες μετράνε περισσότερο.\n\nΑν δεν γράψεις τίποτα, ο φύλακας δεν κάνει τίποτα.';
  @override
  String get begrepen => 'Κατάλαβα';
  @override
  String get opslaan => 'Αποθήκευση';
  @override
  String get annuleren => 'Ακύρωση';
  @override
  String get opbrengstBedankt => 'Αποθηκεύτηκε. Ο φύλακας το αναλαμβάνει.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Σήμερα' : 'Αύριο';
    final dayLower = isToday ? 'σήμερα' : 'αύριο';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} λιγότερο λόγω ζέστης στο ηλιακό σετ μπαλκονιού σου (εκτίμηση).'
          : '$day ${approxPercent(pct)} λιγότερο λόγω ζέστης στη στέγη σου (εκτίμηση).',
      ExplanationKind.heavyClouds =>
        'Πυκνή συννεφιά $dayLower: τα πάνελ σου δίνουν λίγο.',
      ExplanationKind.mixedClouds =>
        '$day μάλλον αραιή συννεφιά: ο ήλιος έρχεται και φεύγει.',
      ExplanationKind.evenGrey =>
        '$day μάλλον ομοιόμορφα γκρίζος ουρανός (ομίχλη ή λεπτό στρώμα νεφών): τα πάνελ σου αποδίδουν λιγότερο όλη μέρα.',
      ExplanationKind.clearCool =>
        'Καθαρός ουρανός και αρκετή δροσιά — ιδανικές συνθήκες για τα πάνελ σου.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: καθαρός ουρανός, αλλά αυτή την εποχή ο ήλιος είναι πολύ χαμηλά για το ηλιακό σετ μπαλκονιού σου.'
          : '$day: καθαρός ουρανός, αλλά αυτή την εποχή ο ήλιος είναι πολύ χαμηλά για τη στέγη σου.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Σήμερα λιακάδα' : 'Ήλιος με σύννεφα'}: $window';
  @override
  String get tikVoorPlan => ' Πάτα για όλο το πλάνο.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Αύριο λιακάδα' : 'Αύριο ήλιος με σύννεφα'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: βάλε $uren στον χρονοδιακόπτη απόψε. Έτσι τελειώνει αύριο γύρω στις $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: βάλε $uren στον χρονοδιακόπτη απόψε. Έτσι ξεκινά αύριο γύρω στις $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: ρύθμισε απόψε την ώρα λήξης στις $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: άναψέ το αύριο στις $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: ακόμη νωρίς για τον χρονοδιακόπτη — ρύθμισέ τον αύριο το πρωί.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: ακόμη νωρίς για τον χρονοδιακόπτη — ρύθμισέ τον από τις $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Λίγος ήλιος σήμερα' : 'Λίγος ήλιος αύριο';
  @override
  String get widgetOud => 'Άνοιξε το SunMoment για νέο πλάνο';
  @override
  String widgetBijgewerkt(String tijd) => 'ενημέρωση $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'ενημέρωση ${opDag(weekday)} στις $tijd';
  @override
  String get widgetPinTitel => 'Βάλε το SunMoment στην αρχική οθόνη';
  @override
  String get widgetPinUitleg =>
      'Δες το σημερινό πλάνο χωρίς να ανοίξεις την εφαρμογή.';
  @override
  String get widgetPinKnop => 'Προσθήκη widget';
  @override
  String get nietNu => 'Όχι τώρα';

  @override
  String get feedbackTitel => 'Σχόλια και βοήθεια';
  @override
  String get feedbackRij => 'Στείλε μας μήνυμα';
  @override
  String feedbackNaar(String email) => 'Η διεύθυνση email μας: $email';
  @override
  String get feedbackUitleg =>
      'Κάτι δεν πάει καλά, ή έχεις μια ιδέα; Το μήνυμά σου φεύγει από τη δική σου εφαρμογή email ή μηνυμάτων. Γράψε άνετα στα ελληνικά.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Κάτι δεν πάει καλά',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Ιδέα',
    FeedbackKind.melding => 'Δεν έρχεται η ειδοποίηση',
    FeedbackKind.anders => 'Κάτι άλλο',
  };
  @override
  String get feedbackBericht => 'Το μήνυμά σου';
  @override
  String get feedbackTechInfo => 'Επισύναψη τεχνικών πληροφοριών';
  @override
  String get feedbackTechUitleg =>
      'Βοηθά να διορθωθούν προβλήματα. Χωρίς όνομα ή διεύθυνση, αλλά με την τοποθεσία και τις ρυθμίσεις σου: παρακάτω βλέπεις ακριβώς τι επισυνάπτεται. Η εφαρμογή email σου όμως στέλνει τη διεύθυνση email σου.';
  @override
  String get feedbackVersturen => 'Αποστολή';
  @override
  String get feedbackKopieer => 'Αντιγραφή';
  @override
  String get feedbackGekopieerd =>
      'Αντιγράφηκε. Επικόλλησέ το σε ένα email ή μήνυμα.';
  @override
  String get feedbackGeenApp =>
      'Δεν βρέθηκε εφαρμογή για αποστολή. Το κείμενο αντιγράφηκε· επικόλλησέ το σε ένα email ή μήνυμα.';
  @override
  String get feedbackGeenAppVraag =>
      'Δεν βρέθηκε εφαρμογή για αποστολή. Να αντιγραφεί το κείμενο, για να το επικολλήσεις εσύ σε email ή μήνυμα;';
  @override
  String get techInfoKop => 'Τεχνικές πληροφορίες (μπορείς να τις σβήσεις)';
  @override
  String get beoordeel => 'Βαθμολόγησε το SunMoment';
  @override
  String get checkTitel => 'Έλεγχος ειδοποιήσεων';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Οι ειδοποιήσεις είναι ανοιχτές για το SunMoment'
      : 'Οι ειδοποιήσεις είναι κλειστές για το SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Η κατηγορία «$naam» είναι ανοιχτή'
      : 'Η κατηγορία «$naam» είναι κλειστή στο Android';
  @override
  String get checkBatterijOfStop =>
      "Η εξοικονόμηση μπαταρίας μπορεί να μπλοκάρει την ειδοποίηση. Ή μήπως έκανες αναγκαστική διακοπή του SunMoment στις ρυθμίσεις του τηλεφώνου; Τότε οι προγραμματισμένες ειδοποιήσεις χάνονται μέχρι να ανοίξεις ξανά την εφαρμογή.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Μπαταρία: χωρίς περιορισμούς'
      : 'Η εξοικονόμηση μπαταρίας μπορεί να μπλοκάρει την ειδοποίηση';
  @override
  String checkGepland(bool ok) => ok
      ? 'Η επόμενη πρωινή ειδοποίηση έχει προγραμματιστεί'
      : 'Δεν έχει προγραμματιστεί πρωινή ειδοποίηση. Είναι φυσιολογικό με λίγο ήλιο, ή όταν δεν είναι μία από τις πιο ηλιόλουστες μέρες σου.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Η εφαρμογή δεν έχει ενημερωθεί ακόμη αυτόματα. Αυτό γίνεται μέσα σε μία μέρα.'
      : 'Τελευταία αυτόματη ενημέρωση: $tijd';
  @override
  String get openAppInstellingen => 'Άνοιγμα ρυθμίσεων εφαρμογής';

  @override
  String weetjesTitel(Country c) => 'Καλό να ξέρεις';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Άναβε τις συσκευές τη μία μετά την άλλη', 'Τα πλυντήρια ρούχων και πιάτων τραβούν το περισσότερο ρεύμα όταν ζεσταίνουν νερό. Αν τα βάζεις το ένα μετά το άλλο, περισσότερο από αυτό καλύπτεται από το ηλιακό σου ρεύμα.');
  static const _weetje2 = ('Μπαταρία σπιτιού: κάνε πρώτα τον λογαριασμό', 'Μια μπαταρία συχνά χρειάζεται πολλά χρόνια για να αποσβεστεί. Κάνε τον λογαριασμό με τη δική σου κατανάλωση.');
  static const _weetje3 = ('Βάζε το στεγνωτήριο μόνο όταν είναι κάποιος σπίτι', 'Οι ειδικοί ασφαλείας συμβουλεύουν να μη λειτουργεί το στεγνωτήριο όταν δεν είναι κανείς σπίτι. Βάλε ανιχνευτή καπνού στο δωμάτιο όπου βρίσκεται.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Ο ενεργειακός συμψηφισμός λήγει μονομιάς την 1η Ιανουαρίου 2027',
        'Δεν υπάρχει σταδιακή κατάργηση. Από τότε, το ρεύμα που χρησιμοποιείς εσύ αξίζει πολύ περισσότερο από το ρεύμα που επιστρέφεις στο δίκτυο.',
      ),
      (
        'Ένα σταθερό συμβόλαιο συνήθως δεν κρατά τον ενεργειακό συμψηφισμό',
        'Από το 2027 πληρώνεις φόρο ενέργειας και ΦΠΑ για όλο το ρεύμα από το δίκτυο, και με σταθερό συμβόλαιο. Μόνο αν το συμβόλαιό σου υπόσχεται κατά λέξη ενεργειακό συμψηφισμό, ίσως είναι διαφορετικά. Διάβασέ το.',
      ),
      (
        'Από το 2027: η δική σου χρήση αξίζει περίπου 0,22⁠–⁠0,30 € ανά kWh',
        'Η επιστροφή στο δίκτυο δεν αποφέρει καθαρά σχεδόν τίποτα στα περισσότερα σταθερά συμβόλαια: 0 έως 3 λεπτά ανά kWh.',
      ),
      (
        'Μην κλείνεις τα πάνελ σου',
        'Με σταθερό συμβόλαιο δεν συμφέρει. Μόνο με δυναμικό τιμολόγιο, σε αρνητικές τιμές, μπορεί να έχει νόημα.',
      ),
      (
        'Μια μπαταρία σπιτιού συνήθως δεν αποσβένεται (ακόμη)',
        'Συχνά κρατά περίπου 10 χρόνια, αλλά η απόσβεση μπορεί να πάρει 15 χρόνια ή περισσότερο. Δεν υπάρχει επιδότηση.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Το δίκτυο έχει τον μεγαλύτερο φόρτο 16:00–21:00',
        'Η κυβέρνηση ζητά να χρησιμοποιείς λιγότερο ρεύμα αυτές τις ώρες. Φώτα, λάπτοπ, τηλεόραση και μαγείρεμα δεν είναι πρόβλημα.',
      ),
      (
        'Πάνελ στη στέγη: συνήθως χωρίς άδεια',
        'Τα πάνελ πρέπει να έχουν την ίδια κλίση με τη στέγη. Μερικές φορές χρειάζεται όμως άδεια, π.χ. αν δεν το επιτρέπει το τοπικό σχέδιο. Ο δήμος σου ξέρει.',
      ),
      (
        'Δήλωσε τα φωτοβολταϊκά σου',
        'Είναι υποχρεωτικό από τον νόμο και γίνεται στο energieleveren.nl. Ο διαχειριστής του δικτύου χρειάζεται αυτή την πληροφορία.',
      ),
      (
        'Δήλωσε και την μπαταρία του σπιτιού',
        'Η μπαταρία σου είναι συνδεδεμένη στο δίκτυο και έχει ισχύ 0,8\u00A0kW ή περισσότερο; Τότε δήλωσέ την εσύ στο energieleveren.nl.',
      ),
      (
        'Φωτοβολταϊκά στο σπίτι: ΦΠΑ 0%',
        'Ούτε η εγκατάσταση έχει ΦΠΑ. Πάνελ με περισσότερες λειτουργίες, όπως PVT, ηλιακοί συλλέκτες ή πάνελ σε παράθυρα, έχουν όμως ΦΠΑ 21%.',
      ),
      (
        'ΦΠΑ για το ρεύμα που επιστρέφεις: συνήθως τίποτα',
        'Όποιος επιστρέφει ρεύμα στο δίκτυο είναι επίσημα υπόχρεος ΦΠΑ. Χωρίς ΑΦΜ ΦΠΑ και με έως 15.000 watt αιχμής πάνελ, δεν χρειάζεται να κάνεις τίποτα.',
      ),
      (
        'Ο Μάιος είναι ο πιο ηλιόλουστος μήνας',
        'Τον Μάιο ο ήλιος λάμπει στην Ολλανδία κατά μέσο όρο 223 ώρες, περισσότερο από κάθε άλλο μήνα.',
      ),
      (
        'Τον Δεκέμβριο δέκα φορές λιγότερος ήλιος από τον Ιούνιο',
        'Σε όλη τη μέρα, η ηλιακή ακτινοβολία τον Δεκέμβριο είναι μόνο το ένα δέκατο του Ιουνίου. Τον χειμώνα τα πάνελ βγάζουν πολύ λιγότερο ρεύμα.',
      ),
      (
        'Στη δυτική ακτή έχει τον περισσότερο ήλιο',
        'Και στα δυτικά νησιά Βάντεν. Με άνεμο από τη θάλασσα, το κρύο νερό κάνει να σχηματίζονται λιγότερα σωρειτοειδή σύννεφα.',
      ),
      (
        'Το καλοκαίρι ο ήλιος είναι πιο δυνατός γύρω στη μία και μισή',
        'Όχι στις δώδεκα: στην Ολλανδία το καλοκαίρι ο ήλιος είναι ψηλότερα γύρω στη μία και μισή. Τότε είναι πιο δυνατός.',
      ),
      (
        'Το 2025 το ρεύμα είχε αρνητική τιμή για 581 ώρες',
        'Στο χρηματιστήριο ενέργειας, περίπου το 7% του έτους. Αιτία: περισσότερο ηλιακό και αιολικό ρεύμα από όσο χρειαζόταν, σε ηλιόλουστες μέρες με πολύ άνεμο την άνοιξη και το καλοκαίρι.',
      ),
      (
        'Πλυντήριο πιάτων: διάλεξε το πρόγραμμα eco',
        'Κρατά περισσότερο, αλλά καταναλώνει πάνω από 25% λιγότερο ρεύμα από το κανονικό πρόγραμμα. Αν το βάζεις πάντα γεμάτο αντί για τρία τέταρτα, γλιτώνεις σχεδόν άλλο 20%.',
      ),
    ],
    Country.be => const [
      (
        'Η επιστροφή στο δίκτυο αποφέρει λίγα',
        'Παίρνεις μόνο λίγα λεπτά ανά kWh που δίνεις στο δίκτυο. Το ρεύμα από το δίκτυο κοστίζει εύκολα 25 λεπτά ή περισσότερο. Η χρήση του δικού σου ηλιακού ρεύματος εξοικονομεί τα περισσότερα.',
      ),
      (
        'Χρέωση ισχύος: απόφυγε μεγάλες αιχμές',
        'Κάθε μήνα ο διαχειριστής δικτύου μετρά το τέταρτο της ώρας στο οποίο παίρνεις το περισσότερο ρεύμα από το δίκτυο. Πληρώνεις με βάση τον μέσο όρο αυτών των μηνιαίων αιχμών σε 12 μήνες, τουλάχιστον 2,5 kW. Άναβε τις συσκευές τη μία μετά την άλλη, όχι όλες μαζί.',
      ),
      (
        'Φθηνές ώρες δικτύου από τις 11:00 έως τις 17:00',
        'Από το 2026 το τιμολόγιο ημέρας/νύχτας έχει φθηνές ώρες κάθε μέρα από τις 11:00 έως τις 17:00, καθώς και τη νύχτα. Αυτό ταιριάζει με τις ηλιόλουστες ώρες.',
      ),
      (
        'Παλιότερα συστήματα: μετρητής που γυρίζει ανάποδα έως το 2030',
        'Τα συστήματα έως 10\u00A0kW πριν από το 2024 τον κρατούν έως το τέλος του 2030, και με ψηφιακό μετρητή. Για αυτά ο χρονισμός αποφέρει λίγα προς το παρόν. Τα νεότερα ή μεγαλύτερα συστήματα δεν τον έχουν.',
      ),
      (
        'Πάνελ πρίζας: μείνε κάτω από 800 W',
        'Κάτω από 800 W με ψηφιακό μετρητή δεν χρειάζεται δήλωση. Με παλιό μετρητή πρέπει να ενημερώσεις τη Fluvius μέσα σε 30 ημέρες.',
      ),
      (
        'Δες την κατανάλωσή σου στο Mijn Fluvius',
        'Με ψηφιακό μετρητή βλέπεις εκεί, ανά τέταρτο, τι παίρνεις από το δίκτυο και τι δίνεις σε αυτό.',
      ),
      (
        'Βρυξέλλες: νέα τιμολόγια δικτύου το 2028 και το 2030',
        'Από την 1η Ιανουαρίου 2028 μέρος του τέλους δικτύου εξαρτάται από την ισχύ που έχει το σπίτι σου, όχι από το πότε καταναλώνεις. Από την 1η Ιανουαρίου 2030 υπάρχουν τρεις ζώνες: αιχμή 17:00\u2060–\u206022:00, ημέρα 07:00\u2060–\u206017:00, νύχτα 22:00\u2060–\u206007:00.',
      ),
      (
        'Το αποκλειστικό νυχτερινό τιμολόγιο λήγει 1η Ιανουαρίου 2028',
        'Τότε λήγει εντελώς το αποκλειστικό νυχτερινό τιμολόγιο για θερμοσίφωνα ή θερμοσυσσωρευτές, και το σήμα που τους ανάβει. Ως τότε το δίκτυο ανάβει τέτοιον θερμοσίφωνα: δεν χρειάζεται χρονοδιακόπτη.',
      ),
      _weetje2,
      (
        'Βάζε το στεγνωτήριο όταν είσαι σπίτι',
        'Αυτό συμβουλεύει η πυροσβεστική. Φρόντισε να έχεις ανιχνευτή καπνού που λειτουργεί.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Ο πιο ηλιόλουστος μήνας είναι ο Ιούλιος, όχι ο Ιούνιος',
        'Τον Ιούνιο οι μέρες είναι οι μεγαλύτερες, αλλά τον Ιούλιο ο ήλιος λάμπει κατά μέσο όρο περισσότερο. Αυτό μετρά το βελγικό μετεωρολογικό ινστιτούτο (KMI) στο Ικλ.',
      ),
      (
        'Δυναμικό συμβόλαιο: τιμή ανά τέταρτο',
        'Με δυναμικό συμβόλαιο η τιμή του ρεύματος αλλάζει κάθε τέταρτο της ώρας. Οι τιμές της επόμενης μέρας είναι γνωστές μία μέρα πριν. Χρειάζεσαι ψηφιακό μετρητή.',
      ),
      (
        'Θερμοσίφωνας με αντλία θερμότητας: ζεστό νερό από τον ήλιο',
        'Ένας θερμοσίφωνας με αντλία θερμότητας καταναλώνει πολύ λιγότερο ρεύμα από έναν απλό ηλεκτρικό. Άφησέ τον να ζεσταίνει νερό όταν τα πάνελ παράγουν, γύρω στο μεσημέρι.',
      ),
      (
        'Ό,τι δίνεις στο δίκτυο δεν μετρά στην αιχμή σου',
        'Στη χρέωση ισχύος μετρά μόνο το ρεύμα που παίρνεις από το δίκτυο. Αν τα πάνελ σου δίνουν πολύ ρεύμα στο δίκτυο, η αιχμή σου δεν ανεβαίνει.',
      ),
      (
        'Τέλη δικτύου 2027: περίπου 498\u00A0€ τον χρόνο',
        'Το 2027 ένα μέσο νοικοκυριό στη Φλάνδρα πληρώνει περίπου 498\u00A0€ τέλη δικτύου για ρεύμα, με ΦΠΑ. Είναι 35\u00A0€ περισσότερα από το 2026.',
      ),
      (
        'Ψηφιακός μετρητής για όλους έως τον Ιούλιο 2029',
        'Το αργότερο έως την 1η\u00A0Ιουλίου 2029 όλοι οι παλιοί μετρητές στη Φλάνδρα πρέπει να αντικατασταθούν με ψηφιακούς.',
      ),
      (
        'Το Stroomvoorspeller δείχνει ήλιο και αέρα κοντά σου',
        'Αυτός ο ιστότοπος της φλαμανδικής κυβέρνησης εκτιμά κάθε ώρα πόσο ρεύμα έρχεται από ήλιο και αέρα, και ανά δήμο. Έχει και πρόβλεψη για αύριο.',
      ),
      (
        'Tarif Impact: τρεις τιμές τη μέρα',
        'Με ψηφιακό μετρητή μπορείς να ζητήσεις από τον προμηθευτή το tarif Impact. Το δίκτυο κοστίζει τότε λιγότερο 01:00\u2060–\u206007:00 και 11:00\u2060–\u206017:00, και περισσότερο 17:00\u2060–\u206022:00.',
      ),
      (
        'Και το Σαββατοκύριακο έχει ακριβές ώρες',
        'Από το 2026 το Σαββατοκύριακο δεν είναι πια όλο φθηνό με το τιμολόγιο ημέρας/νύχτας. Και Σάββατο και Κυριακή το ρεύμα κοστίζει περισσότερο 07:00\u2060–\u206011:00 και 17:00\u2060–\u206022:00.',
      ),
      (
        'Ψηφιακός μετρητής: δωρεάν, για όλους ως το τέλος του 2029',
        'Η αντικατάσταση ενός παλιού μετρητή με ψηφιακό είναι δωρεάν. Έως τις 31\u00A0Δεκεμβρίου 2029 όλοι οι μετρητές στη Βαλονία θα πρέπει να είναι ψηφιακοί.',
      ),
      (
        'Βρυξέλλες: έξυπνος μετρητής κατόπιν αιτήματος, χωρίς χρέωση',
        'Κάθε νοικοκυριό στις Βρυξέλλες μπορεί να ζητήσει από τη Sibelga να βάλει έξυπνο μετρητή χωρίς επιπλέον κόστος. Πληρώνεις μόνο για νέα σύνδεση ή επιπλέον μετρητή.',
      ),
      (
        'Βρυξέλλες: όλο το Σαββατοκύριακο με χαμηλή τιμή',
        'Με μετρητή ημέρας/νύχτας στις Βρυξέλλες πληρώνεις τη χαμηλή τιμή τη νύχτα, όλο το Σαββατοκύριακο και τις επίσημες αργίες. Η υψηλή τιμή ισχύει μόνο τις εργάσιμες, την ημέρα.',
      ),
    ],
    Country.de => const [
      (
        'Η χρήση του δικού σου ρεύματος συμφέρει περισσότερο',
        'Τα νέα μικρά συστήματα παίρνουν περίπου 7,7 λεπτά για κάθε kWh που στέλνουν στο δίκτυο (2026). Το ρεύμα από το δίκτυο κοστίζει κατά μέσο όρο περίπου 37 λεπτά. Άρα κάθε kWh που χρησιμοποιείς εσύ αξίζει πολύ περισσότερο.',
      ),
      (
        'Νόμος για τις ηλιακές αιχμές: χρησιμοποίησε ρεύμα το μεσημέρι',
        'Από τις 25 Φεβρουαρίου 2025, τα νέα συστήματα χωρίς έξυπνο μετρητή επιτρέπεται να στέλνουν στο δίκτυο το πολύ το 60% της μέγιστης ισχύος τους. Με έξυπνο μετρητή δεν υπάρχει αμοιβή όταν οι τιμές στο χρηματιστήριο είναι αρνητικές.',
      ),
      (
        'Φωτοβολταϊκά μπαλκονιού: το ρεύμα που επιστρέφεις σχεδόν δεν πληρώνεται',
        'Τα συστήματα μπαλκονιού επιτρέπεται να έχουν έως 800 W μετατροπέα και 2.000 W πάνελ. Δήλωσέ τα στο Marktstammdatenregister. Το ρεύμα που πηγαίνει στο δίκτυο σχεδόν ποτέ δεν πληρώνεται.',
      ),
      _weetje1,
      (
        'Μπαταρία σπιτιού: κάνε πρώτα τον λογαριασμό',
        'Μια μπαταρία δεν συμφέρει σε κάθε σπίτι. Εξαρτάται από την τιμή του ρεύματος, την αμοιβή επιστροφής και πόσο ρεύμα χρησιμοποιείς το βράδυ.',
      ),
      (
        'Βάζε το στεγνωτήριο μόνο όταν είναι κάποιος σπίτι',
        'Η Stiftung Warentest συμβουλεύει να μη λειτουργεί το στεγνωτήριο χωρίς επίβλεψη, για παράδειγμα όταν λείπεις. Βάλε ανιχνευτή καπνού στο δωμάτιο όπου βρίσκεται.',
      ),
      (
        'Φορτιστής ή αντλία θερμότητας: πιθανός περιορισμός',
        'Ο διαχειριστής δικτύου μπορεί να μειώνει την ισχύ νέων φορτιστών, αντλιών θερμότητας και μπαταριών, αλλά ποτέ να τα σβήνει. Φθηνότερο τέλος δικτύου ανά ώρα υπάρχει μόνο με μία από αυτές τις συσκευές. Τότε ισχύει για όλο το ρεύμα από τον ίδιο μετρητή.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Χωρίς ΦΠΑ στα φωτοβολταϊκά και στην μπαταρία',
        'Δεν πληρώνεις ΦΠΑ για φωτοβολταϊκά πάνω ή κοντά στο σπίτι σου. Το ίδιο ισχύει για τον μετατροπέα, την τοποθέτηση και μια μπαταρία σπιτιού.',
      ),
      (
        'Ενοίκιο ή διαμέρισμα: μπορείς να ζητήσεις πάνελ μπαλκονιού',
        'Ο ιδιοκτήτης πρέπει κατ’ αρχήν να επιτρέψει πάνελ μπαλκονιού· μια διαφορετική όψη μόνη της δεν αρκεί για άρνηση, έκρινε το Ομοσπονδιακό Ακυρωτικό Δικαστήριο. Σε ιδιόκτητο διαμέρισμα πρέπει να το επιτρέψουν και οι συνιδιοκτήτες, αλλά αποφασίζουν πώς.',
      ),
      (
        'Χωρίς φόρο εισοδήματος για το ηλιακό σου ρεύμα',
        'Ό,τι αποδίδουν πάνελ έως 30 kWp σε μονοκατοικία είναι απαλλαγμένο από φόρο εισοδήματος. Το ίδιο ισχύει για την πληρωμή για ρεύμα που στέλνεις στο δίκτυο.',
      ),
      (
        'Κάθε προμηθευτής πρέπει να προσφέρει δυναμικό τιμολόγιο',
        'Από το 2025 κάθε προμηθευτής ρεύματος πρέπει να προσφέρει δυναμικό τιμολόγιο. Γι’ αυτό χρειάζεσαι έξυπνο μετρητή. Μπορείς να τον ζητήσεις εσύ· ένα εφάπαξ ποσό έως 100 ευρώ θεωρείται εύλογο.',
      ),
      (
        'Η τιμή χρηματιστηρίου αλλάζει κάθε τέταρτο',
        'Από τον Οκτώβριο του 2025 το χρηματιστήριο ρεύματος ορίζει τιμή για κάθε τέταρτο της ώρας. Οι προσφορές για την επόμενη μέρα πρέπει να μπουν έως τις 12:00, οπότε το απόγευμα οι αυριανές τιμές είναι γνωστές.',
      ),
      (
        '573 ώρες με αρνητική τιμή',
        'Το 2025 η τιμή του ρεύματος στο χρηματιστήριο ήταν αρνητική για 573 ώρες, περισσότερες από το 2024 (457 ώρες). Με δυναμικό τιμολόγιο αυτές οι ώρες είναι η φθηνότερη στιγμή για πλύσιμο.',
      ),
      (
        'Πολύ λιγότερος ήλιος τον χειμώνα',
        'Τον Ιούνιο και τον Ιούλιο πέφτουν κατά μέσο όρο πάνω από 160 kWh ηλιακού φωτός τον μήνα σε κάθε τετραγωνικό μέτρο, τον Δεκέμβριο κάτω από 20 kWh. Τον χειμώνα τα πάνελ σου παράγουν λοιπόν πολύ λιγότερο.',
      ),
      (
        'Οι κρύες, ηλιόλουστες μέρες είναι καλές για τα πάνελ',
        'Τα φωτοβολταϊκά λειτουργούν πιο αποδοτικά όταν κάνει κρύο. Μια καθαρή, κρύα μέρα δίνει γι’ αυτό αρκετό ρεύμα.',
      ),
      (
        'Ένα σύντομο πλύσιμο δεν εξοικονομεί ρεύμα',
        'Ένα σύντομο πρόγραμμα εξοικονομεί χρόνο, όχι ενέργεια. Η θερμοκρασία μετράει πολύ περισσότερο από τη διάρκεια. Για κανονικά ρούχα διάλεξε το πρόγραμμα Eco.',
      ),
      (
        'Πλυντήριο πιάτων: μην ξεπλένεις πρώτα',
        'Ένα γεμάτο πλυντήριο πιάτων στο πρόγραμμα Eco καταναλώνει λιγότερο από το πλύσιμο στο χέρι. Μην ξεπλένεις πρώτα τα πιάτα, ειδικά όχι με ζεστό νερό.',
      ),
      (
        '2025: χρονιά ρεκόρ για το ηλιακό ρεύμα',
        'Το 2025 το 16% του ρεύματος που παράχθηκε στη Γερμανία ήρθε από φωτοβολταϊκά: 70,1 δισεκατομμύρια kWh. Είναι το περισσότερο σε ολόκληρο έτος από την αρχή της καταμέτρησης το 2018.',
      ),
      (
        'Μοιράσου το ηλιακό ρεύμα σου',
        'Από 1 Ιουνίου 2026 ο διαχειριστής δικτύου πρέπει να επιτρέπει να μοιράζεσαι ρεύμα από το σύστημά σου με άλλους στην περιοχή του δικτύου του (energy sharing). Το υπόλοιπο ρεύμα το αγοράζουν ακόμα από προμηθευτή.',
      ),
    ],
    Country.at => const [
      (
        'Η ιδιοκατανάλωση συνήθως αξίζει περισσότερο',
        'Πολλοί προμηθευτές πληρώνουν μόνο περίπου 2⁠–⁠6 λεπτά για κάθε kWh που επιστρέφεις (2026). Η OeMAG πληρώνει την τιμή της αγοράς, που ορίζεται ξανά κάθε μήνα. Το ρεύμα από το δίκτυο κοστίζει πολύ περισσότερο.',
      ),
      (
        'Νέα συστήματα: όριο έγχυσης 70% από τον διαχειριστή',
        'Σε νέα ή επεκτεινόμενα συστήματα ο διαχειριστής δικτύου μπορεί να περιορίσει την έγχυση στο 70% της ισχύος των πάνελ. Ένα σπίτι εγχέει έτσι μόνο περίπου 2% λιγότερο τον χρόνο. Τα ηλιόλουστα μεσημέρια χρησιμοποίησε εσύ περισσότερο.',
      ),
      _weetje1,
      (
        'Μπαταρία σπιτιού: κάνε πρώτα τον λογαριασμό',
        'Μια μπαταρία συχνά χρειάζεται πολλά χρόνια για να αποσβεστεί. Ορισμένα ομόσπονδα κρατίδια δίνουν επιδότηση, για παράδειγμα το Burgenland. Κάνε τον λογαριασμό με τη δική σου κατανάλωση.',
      ),
      _weetje3,
      (
        'Καλοκαίρι: φθηνότερο δίκτυο 10:00\u2060–\u206016:00',
        'Από την 1η Απριλίου έως τις 30 Σεπτεμβρίου το τέλος δικτύου ανά kWh είναι 20% χαμηλότερο κάθε μέρα από τις 10:00 έως τις 16:00 (2026). Το ίδιο χρονικό διάστημα ισχύει και το 2027. Χρειάζεσαι έξυπνο μετρητή που μετρά την κατανάλωση ανά τέταρτο.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Μοιράσου ηλιακό ρεύμα χωρίς σύλλογο',
        'Με τον νέο νόμο για την ηλεκτρική ενέργεια (ElWG) μπορείς να μοιράζεσαι ηλιακό ρεύμα και με σύμβαση peer-to-peer. Δεν χρειάζεται πια να ιδρύσεις σύλλογο. Την τιμή τη συμφωνείτε μεταξύ σας, ακόμη και δωρεάν.',
      ),
      (
        'Ενεργειακή κοινότητα: λιγότερες χρεώσεις στο κοινό ρεύμα',
        'Σε μια κοινότητα ανανεώσιμης ενέργειας (EEG) δεν πληρώνεις φόρο ηλεκτρισμού ούτε εισφορά για τις ανανεώσιμες για το ρεύμα που μοιράζεσαι. Στην τοπική ή περιφερειακή ζώνη και το τέλος δικτύου είναι χαμηλότερο.',
      ),
      (
        'Μια σύντομη αιχμή στο άναμμα δεν μετράει από μόνη της',
        'Για τη νέα τιμή της υψηλότερης αιχμής σου μετράει ο μέσος όρος ενός ολόκληρου τετάρτου. Λίγα λεπτά υψηλής ισχύος όταν ανάβεις μια συσκευή δεν κάνουν από μόνα τους ακριβό εκείνο το τέταρτο.',
      ),
      (
        'Από Οκτώβριο 2027: φθηνότερο δίκτυο τις νύχτες του χειμώνα',
        'Από 1 Οκτωβρίου έως 31 Μαρτίου το τέλος δικτύου θα είναι χαμηλότερο κάθε νύχτα από 23:00 έως 05:00, πρώτη φορά τον Οκτώβριο του 2027. Ο διαχειριστής δικτύου πρέπει να διαβάζει τον έξυπνο μετρητή σου κάθε τέταρτο.',
      ),
      (
        'Μέτρηση ανά τέταρτο: συχνά την ενεργοποιείς εσύ',
        'Για το φθηνότερο τέλος δικτύου το καλοκαίρι χρειάζεσαι έξυπνο μετρητή που μετρά κάθε τέταρτο. Συνήθως μπορείς να την ενεργοποιήσεις εσύ στην πύλη πελατών.',
      ),
      (
        'Ένα δυναμικό συμβόλαιο δεν ταιριάζει σε όλους',
        'Με δυναμικό συμβόλαιο η τιμή αλλάζει κάθε ώρα ή και κάθε τέταρτο, και τις τιμές τις μαθαίνεις μόνο την προηγούμενη μέρα. Αν χρησιμοποιείς ρεύμα κυρίως νωρίς το πρωί και το βράδυ, κατά το υπουργείο ένα σταθερό τιμολόγιο είναι μάλλον καλύτερο.',
      ),
      (
        'Κοινωνικό τιμολόγιο: 6 λεπτά ανά kWh για την ενέργεια',
        'Αν έχεις απαλλαγή από το τέλος ORF (όχι ως φοιτητής), πληρώνεις για την ενέργεια μόνο 6 λεπτά ανά kWh, για έως 2.900 kWh τον χρόνο. Δίκτυο, φόροι και τέλη προστίθενται.',
      ),
      (
        'Αντλία θερμότητας: έως 5.000 € επιδότηση το 2027',
        'Αν αντικαταστήσεις θέρμανση πετρελαίου, αερίου, άνθρακα ή ηλεκτρικές θερμάστρες αποθήκευσης με αντλία θερμότητας, παίρνεις έως 5.000 € το 2027, όσο υπάρχουν κονδύλια. Κάνε αίτηση πριν παραγγείλεις: προηγούμενες εργασίες δεν μετράνε.',
      ),
      (
        'Ο ήλιος διαφέρει πολύ ανά περιοχή',
        'Στο Neusiedl am See ο ήλιος λάμπει κατά μέσο όρο περίπου 2.100 ώρες τον χρόνο, στο Krimml μόνο περίπου 1.360 ώρες. Πόσο ηλιακό ρεύμα παράγεις εξαρτάται πολύ από το πού μένεις.',
      ),
      (
        'Περίπου 11 GW ηλιακά πάνελ',
        'Στο τέλος του 2025 η Αυστρία είχε περίπου 11 GW ηλιακά πάνελ. Μόνο το 2025 προστέθηκαν περίπου 1,8 GW.',
      ),
      (
        'Περισσότερα ηλεκτρικά από βενζινοκίνητα και ντίζελ μαζί',
        'Τον Οκτώβριο του 2026 ταξινομήθηκαν στην Αυστρία 8.434 νέα ηλεκτρικά αυτοκίνητα. Για δεύτερο συνεχόμενο μήνα ήταν περισσότερα από τα νέα βενζίνης και ντίζελ μαζί.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Πάνελ πρίζας: κάτω από 800 W',
        'Κάτω από 800 watt δεν χρειάζεσαι σύμβαση πρόσβασης στο δίκτυο. Ενημέρωσε τον διαχειριστή δικτύου δύο εβδομάδες πριν τα ανάψεις.',
      ),
      (
        'Από το 2027: θα μετράει το υψηλότερο τέταρτο της ώρας σου',
        'Από το 2027 ο διαχειριστής δικτύου χρεώνει και με βάση το υψηλότερο τέταρτο της ώρας σου μέσα στον μήνα. Το πότε ξεκινά διαφέρει ανά περιοχή δικτύου. Το αργότερο από την 1η Ιουλίου 2028 ισχύει για όλους. Βάζε τις μεγάλες συσκευές τη μία μετά την άλλη: έτσι η αιχμή μένει χαμηλή.',
      ),
    ],
    Country.ch => const [
      (
        'Η δική σου χρήση αποδίδει περίπου 15⁠–⁠20 Rp ανά kWh περισσότερα από την επιστροφή στο δίκτυο',
        'Το 2026 το ρεύμα από το δίκτυο κοστίζει περίπου 27,7 Rp ανά kWh (διάμεση τιμή). Το ηλιακό ρεύμα που επιστρέφεις αποφέρει 6⁠–⁠13 Rp, ανάλογα με την επιχείρηση ηλεκτρισμού.',
      ),
      (
        'Η χρήση του δικού σου ρεύματος συμφέρει περισσότερο',
        'Από την 1η Ιανουαρίου 2027 το ρεύμα από το δίκτυο κοστίζει περίπου 26,5 Rp ανά kWh (διάμεση τιμή). Το ρεύμα που επιστρέφεις αποφέρει πολύ λιγότερα, άρα η δική σου χρήση εξοικονομεί τα περισσότερα.',
      ),
      (
        "Πολλοί διαχειριστές δικτύου: έγχυση έως 70%",
        "Πολλοί διαχειριστές δικτύου (π.χ. CKW και WWZ) αφήνουν τα νέα συστήματα και όσα έχουν νέο μετατροπέα να εγχέουν το πολύ 70% της ισχύος των πάνελ. Από την 1η Ιανουαρίου 2026 ο νόμος τούς επιτρέπει να περικόπτουν έτσι το πολύ 3% της ετήσιας παραγωγής. Τα ηλιόλουστα μεσημέρια χρησιμοποίησε εσύ περισσότερο.",
      ),
      (
        'Από το 2027 η αμοιβή επιστροφής μπορεί να ακολουθεί την τιμή της αγοράς',
        'Από την 1η Ιανουαρίου 2027 η επιχείρηση ηλεκτρισμού μπορεί να πληρώνει την τιμή τη στιγμή που επιστρέφεις. Τα ηλιόλουστα μεσημέρια αυτή η τιμή είναι συχνά χαμηλή. Τα μικρά συστήματα κρατούν ένα νόμιμο ελάχιστο.',
      ),
      (
        'Έλεγξε το νυχτερινό και το μεσημεριανό τιμολόγιό σου',
        'Πολλές επιχειρήσεις ηλεκτρισμού καταργούν το φθηνό νυχτερινό τιμολόγιο. Κάποιες κάνουν αντίθετα φθηνότερο το μεσημέρι. Δες το τιμολόγιό σου πριν βάλεις μηχανήματα τη νύχτα.',
      ),
      (
        'Πάνελ πρίζας: έως 600 W',
        'Τα μικρά ηλιακά συστήματα πρίζας επιτρέπονται έως 600 watt. Ενημέρωσε τον διαχειριστή δικτύου πριν τα ανάψεις.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Μοιράσου ηλιακό ρεύμα με γείτονες: 40% λιγότερο τέλος δικτύου",
        "Από 1 Ιανουαρίου 2026 μπορείς να φτιάξεις με γείτονες της ίδιας περιοχής δικτύου μια τοπική κοινότητα ηλεκτρικής ενέργειας (LEG). Για το κοινό ηλιακό ρεύμα πληρώνεις 40% λιγότερο τέλος δικτύου, ή 20% αν το ρεύμα πρέπει να περάσει από μετασχηματιστή.",
      ),
      (
        "Μικρά συστήματα: τουλάχιστον 6 Rp ανά kWh",
        "Τα συστήματα κάτω από 30 kW παίρνουν από τον νόμο τουλάχιστον 6 Rp ανά kWh για το ηλιακό ρεύμα που επιστρέφουν. Αν η τιμή της αγοράς είναι χαμηλότερη, ο διαχειριστής δικτύου πληρώνει τη διαφορά κάθε τρίμηνο.",
      ),
      (
        "Τα απότομα πάνελ παίρνουν μπόνους",
        "Έχουν τα πάνελ σου κλίση τουλάχιστον 75 μοιρών, π.χ. σε πρόσοψη; Τότε η Pronovo προσθέτει μπόνους στην εφάπαξ επιδότηση: 400 CHF ανά kW αν είναι ενσωματωμένα στην πρόσοψη, 200 CHF ανά kW αν είναι στερεωμένα πάνω της.",
      ),
      (
        "Εφάπαξ επιδότηση από 2 kW",
        "Η εφάπαξ επιδότηση της Pronovo δίνεται μόνο σε συστήματα τουλάχιστον 2 kW σε σταθερή θέση. Ένα μικρό πάνελ πρίζας δεν δικαιούται.",
      ),
      (
        "2027: ενέργεια και δίκτυο κοστίζουν σχεδόν το ίδιο",
        "Το 2027 ένα συνηθισμένο νοικοκυριό πληρώνει περίπου 11,35 Rp ανά kWh για την ίδια την ενέργεια και 10,94 Rp για το δίκτυο (διάμεση τιμή). Την τιμή του δήμου σου τη βρίσκεις στο strompreis.elcom.admin.ch.",
      ),
      (
        "Τα δυναμικά τιμολόγια δικτύου επιτρέπονται πλέον",
        "Από το 2026 ο διαχειριστής δικτύου μπορεί να χρεώνει δυναμικό τιμολόγιο δικτύου που ανταμείβει την κατανάλωση όταν το δίκτυο είναι ήσυχο. Αν είναι το βασικό του τιμολόγιο, πρέπει να προσφέρει και ένα χωρίς δυναμικό μέρος.",
      ),
      (
        "Πλυντήριο: περίπου 10% του ρεύματός σου",
        "Ένα πλυντήριο ρούχων καταναλώνει κατά μέσο όρο περίπου 10% του ρεύματος ενός νοικοκυριού. Διάλεξε το οικονομικό πρόγραμμα στους 20\u2060–\u206030 βαθμούς: κρατά περισσότερο, αλλά το σύντομο πρόγραμμα θέλει πολύ περισσότερο ρεύμα και νερό.",
      ),
      (
        "Το πλυντήριο πιάτων κερδίζει το πλύσιμο στο χέρι",
        "Ένα σύγχρονο πλυντήριο πιάτων θέλει για τα ίδια πιάτα το μισό νερό και ένα τέταρτο λιγότερο ρεύμα από το πλύσιμο στο χέρι. Βάλ’ το μόνο όταν είναι γεμάτο και μην ξεπλένεις πριν.",
      ),
      (
        "Το ηλιακό ρεύμα καλύπτει σχεδόν 14% της κατανάλωσης",
        "Το 2025 τα ηλιακά πάνελ στην Ελβετία παρήγαγαν 7948 GWh. Αυτό είναι το 13,7% όλου του ρεύματος που κατανάλωσε η χώρα εκείνη τη χρονιά.",
      ),
      (
        "Τον Απρίλιο το ηλιακό ρεύμα άξιζε μόνο 2,3 Rp",
        "Τον Απρίλιο 2026 το ηλιακό ρεύμα άξιζε στην αγορά κατά μέσο όρο μόνο 2,3 Rp ανά kWh (χωρίς ΦΠΑ). Το ρεύμα του δικτύου κοστίζει πάνω από δέκα φορές περισσότερο. Την άνοιξη λοιπόν η δική σου χρήση συμφέρει ακόμη πιο πολύ.",
      ),
      (
        "Δες πόσο ήλιο πιάνει η στέγη σου",
        "Στο sonnendach.ch η ομοσπονδιακή κυβέρνηση δείχνει για κάθε στέγη πόσο ρεύμα και θερμότητα μπορεί να δώσει. Υπάρχει και έκδοση για προσόψεις.",
      ),
      (
        "Ένα αυτοκίνητο μένει σταματημένο 23 ώρες τη μέρα",
        "Σύμφωνα με την EnergieSchweiz, ένα επιβατικό αυτοκίνητο μένει σταματημένο κατά μέσο όρο 23 ώρες τη μέρα. Άρα συχνά υπάρχει χρόνος να φορτίσεις ένα ηλεκτρικό αυτοκίνητο όσο λάμπει ο ήλιος.",
      ),
    ],
    Country.li => const [
      (
        'Ρώτα τι παίρνεις για το ρεύμα που επιστρέφεις',
        'Σύγκρινε τι παίρνεις για το ρεύμα που επιστρέφεις με την τιμή του ρεύματος. Αν το ρεύμα από το δίκτυο κοστίζει περισσότερο, η δική σου χρήση εξοικονομεί τα περισσότερα.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Από το 2027: μετράει το υψηλότερο τέταρτό σου',
        'Από την 1η Ιανουαρίου 2027, η Liechtensteinische Kraftwerke (LKW) χρεώνει και το τέταρτο του μήνα με την υψηλότερη κατανάλωση: 2,10 CHF ανά kW. Από τις 17:00 έως τις 22:00 κάθε kWh κοστίζει 2,10 Rp επιπλέον. Βάζε τις συσκευές τη μία μετά την άλλη.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Έγχυση: η τιμή του χρηματιστηρίου κάθε τετάρτου',
        'Με την αποζημίωση της LKW σε τιμή αγοράς, το ρεύμα που δίνεις στο δίκτυο παίρνει την τιμή του χρηματιστηρίου κάθε τετάρτου, αλλά ποτέ κάτω από μηδέν. Τα ηλιόλουστα απογεύματα η τιμή είναι συχνά χαμηλή: τότε συμφέρει πιο πολύ να το χρησιμοποιείς εσύ.',
      ),
      (
        '303 ώρες με τιμή κάτω από μηδέν',
        'Το 2025 η τιμή στο χρηματιστήριο ρεύματος ήταν κάτω από μηδέν για 303 ώρες. Με τόσα φωτοβολταϊκά, αυτό συμβαίνει όλο και συχνότερα. Η χαμηλότερη ήταν στις 11 Μαΐου μεταξύ 13:00 και 14:00.',
      ),
      (
        'Το δίκτυο κοστίζει λιγότερο το καλοκαίρι',
        'Το 2027 το δίκτυο της LKW κοστίζει 6,70 Rp ανά kWh από 1 Απριλίου έως 30 Σεπτεμβρίου. Από Οκτώβριο έως Μάρτιο είναι 8,80 Rp ανά kWh (χωρίς ΦΠΑ).',
      ),
      (
        'LKWfree: από το 2027 τιμή ανά τέταρτο',
        'Από το 2027 το δυναμικό τιμολόγιο LKWfree ακολουθεί την τιμή του χρηματιστηρίου κάθε τετάρτου, συν 1,40 Rp ανά kWh. Τις αυριανές τιμές τις βλέπεις μια μέρα πριν.',
      ),
      (
        'Άλλο τιμολόγιο; Μόνο από 1 Ιανουαρίου ή 1 Ιουλίου',
        'Στην LKW αλλάζεις τιμολόγιο μόνο από 1 Ιανουαρίου ή 1 Ιουλίου. Δήλωσέ το δύο μήνες πριν: για 1 Ιουλίου, το αργότερο έως τέλος Απριλίου.',
      ),
      (
        'Φωτοβολταϊκά: 650 CHF ανά kWp από το κράτος',
        'Σε υπάρχουσα στέγη το κράτος δίνει 650 CHF ανά kWp, δηλαδή 6.500 CHF για 10 kWp. Ο δήμος συνήθως προσθέτει έως το ίδιο ποσό. Ρώτα τον δήμο σου.',
      ),
      (
        'Επιδότηση; Πρώτα η έγκριση, μετά η αρχή',
        'Ξεκίνα φωτοβολταϊκά ή αντλία θερμότητας μόνο όταν εγκριθεί η επιδότηση. Αν ξεκινήσεις νωρίτερα, χάνεις το δικαίωμα στην επιδότηση.',
      ),
      (
        'Θερμοσίφωνας με αντλία θερμότητας: 750 CHF επιδότηση',
        'Για θερμοσίφωνα με αντλία θερμότητας για ζεστό νερό το κράτος δίνει 750 CHF. Επιδοτείται ένας θερμοσίφωνας ανά κατοικία.',
      ),
      (
        'Ένα στα τρία κτίρια φτιάχνει ηλιακό ρεύμα',
        'Στο τέλος του 2025 το Λιχτενστάιν είχε 3.852 ηλιακά συστήματα, συνολικά 87,1 MWp. Έτσι περίπου το ένα τρίτο των κτιρίων φτιάχνει δικό του ηλιακό ρεύμα.',
      ),
      (
        'Πλύσιμο στους 20 βαθμούς',
        'Τα όχι πολύ βρώμικα ρούχα καθαρίζουν καλά στους 20 βαθμούς, λέει η LKW. Αυτό εξοικονομεί έως 70% ενέργεια σε σχέση με πλύση στους 60 βαθμούς.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Πάνελ πρίζας: έως 600 W',
        'Τα μικρά ηλιακά συστήματα πρίζας επιτρέπονται έως 600 watt. Δήλωσε το σύστημά σου στην LKW. Η LKW προσαρμόζει δωρεάν τον μετρητή σου.',
      ),
    ],
    Country.lu => const [
      (
        'Επιστροφή στο δίκτυο ή δική σου χρήση;',
        'Δες τι παίρνεις για το ρεύμα που επιστρέφεις και σύγκρινέ το με την τιμή του ρεύματος. Αν το ρεύμα από το δίκτυο κοστίζει περισσότερο, η δική σου χρήση συμφέρει περισσότερο.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Σταθερή αποζημίωση για συστήματα από το 2027',
        'Αν το σύστημά σου έως 10 kWp αρχίσει να δίνει ρεύμα στο δίκτυο το 2027, η σταθερή αποζημίωση είναι 0,1293 ευρώ ανά kWh. Από 10 έως 30 kWp είναι 0,1215 ευρώ.',
      ),
      (
        'Klimabonus ή σταθερή αποζημίωση',
        'Αν πάρεις Klimabonus για νέα φωτοβολταϊκά, παραιτείσαι από σταθερή αποζημίωση για το ρεύμα που δίνεις στο δίκτυο. Το πλεόνασμα μπορείς όμως να το πουλάς σε τιμή αγοράς.',
      ),
      (
        'Klimabonus κατευθείαν από το τιμολόγιο',
        'Από την 1η Ιανουαρίου 2027 το Klimabonus για νέα φωτοβολταϊκά, με ή χωρίς μπαταρία, μπορεί να αφαιρείται κατευθείαν από το τιμολόγιο. Η εταιρεία πρέπει να σου δώσει όλο το ποσό ως έκπτωση.',
      ),
      (
        'Μπαταρία σπιτιού: έως 2.250 ευρώ Klimabonus',
        'Για μπαταρία σπιτιού δίπλα στα φωτοβολταϊκά σου παίρνεις Klimabonus. Πρέπει να είναι τουλάχιστον 2 kWh· από 9 kWh παίρνεις το ανώτατο ποσό των 2.250 ευρώ.',
      ),
      (
        'Αντλία θερμότητας: αυξημένο Klimabonus ως 30 Ιουνίου 2027',
        'Αν παραγγείλεις αντλία θερμότητας για υπάρχουσα κατοικία έως τις 30 Ιουνίου 2027, το Klimabonus είναι μεγαλύτερο. Το τιμολόγιο πρέπει τότε να εκδοθεί έως τις 31 Δεκεμβρίου 2028.',
      ),
      (
        'Ο έξυπνος μετρητής σου μετρά κάθε τέταρτο',
        'Ο μετρητής Smarty της Creos καταγράφει την κατανάλωσή σου κάθε τέταρτο της ώρας. Έχει υποδοχή για ξεχωριστή οθόνη ή σύστημα έξυπνου σπιτιού.',
      ),
      (
        'Ιούλιος: έξι φορές περισσότερος ήλιος από τον Δεκέμβριο',
        'Σύμφωνα με τη MeteoLux, τον Ιούλιο ο ήλιος λάμπει κατά μέσο όρο περίπου έξι φορές περισσότερο από τον Δεκέμβριο. Τον χειμώνα λοιπόν τα πάνελ σου βγάζουν πολύ λιγότερο.',
      ),
      (
        'Ο ήλιος είναι η μεγαλύτερη πηγή ρεύματος',
        'Το 2025 το 34% του ρεύματος που παράχθηκε στο Λουξεμβούργο ήρθε από τον ήλιο. Για πρώτη φορά η ηλιακή ενέργεια ξεπέρασε την αιολική.',
      ),
      (
        'Παλιότερο σύστημα; Δωρεάν αλλαγή σε ιδιοκατανάλωση',
        'Το παλιότερο σύστημά σου δίνει όλο το ρεύμα στο δίκτυο; Μπορείς χωρίς επιπλέον κόστος να περάσεις στο να το χρησιμοποιείς εσύ. Επικοινώνησε γι’ αυτό με τον διαχειριστή δικτύου.',
      ),
      (
        'Στεγνωτήριο: διάλεξε «για σιδέρωμα»',
        'Το πρόγραμμα «για σιδέρωμα» καταναλώνει λιγότερη ενέργεια από το «για ντουλάπα». Ακόμα καλύτερα: άπλωσε τα ρούχα έξω και στύψ’ τα καλά πρώτα.',
      ),
      (
        'Επιδότηση ρεύματος και το 2027',
        'Η κυβέρνηση συμφώνησε να συνεχίσει να πληρώνει το 2027 4 λεπτά ανά kWh (με ΦΠΑ) από την τιμή του ρεύματός σου. Ισχύει για νοικοκυριά που καταναλώνουν λιγότερες από 25.000 kWh τον χρόνο.',
      ),
      (
        'Χρεώσεις δικτύου: πρόσεχε την ισχύ σου',
        'Από την 1η Ιανουαρίου 2025 κάθε νοικοκυριό έχει μια ισχύ αναφοράς. Αν χρησιμοποιείς περισσότερο ρεύμα ταυτόχρονα, το επιπλέον κομμάτι κοστίζει περισσότερο ανά kWh. Για τα περισσότερα νοικοκυριά η διαφορά είναι προς το παρόν μικρή. Βοηθά να βάζεις τις συσκευές τη μία μετά την άλλη.',
      ),
    ],
    Country.gb => const [
      (
        'Το δικό σου ηλιακό ρεύμα αξίζει περισσότερο από την επιστροφή',
        'Κάθε μονάδα (kWh) που χρησιμοποιείς εσύ εξοικονομεί περίπου 33p με το ανώτατο όριο τιμής Ιανουαρίου⁠–⁠Μαρτίου 2027. Τα περισσότερα τιμολόγια επιστροφής πληρώνουν από 3p έως 15p ανά μονάδα.',
      ),
      (
        'Δες τι πληρώνει το τιμολόγιο επιστροφής σου',
        'Οι μεγάλοι προμηθευτές πρέπει να σου πληρώνουν περισσότερο από 0p για κάθε μονάδα που επιστρέφεις. Κάποιοι πληρώνουν μόνο περίπου 3p· τα τιμολόγια για τους δικούς τους πελάτες πληρώνουν συχνά 12p έως 15p. Ο προμηθευτής επιστροφής δεν χρειάζεται να είναι ο προμηθευτής ρεύματός σου.',
      ),
      (
        'Παλιό Feed-in Tariff; Κάθε μονάδα που χρησιμοποιείς μετράει',
        'Με παλιό Feed-in Tariff και χωρίς μετρητή επιστροφής, η επιστροφή σου συνήθως υπολογίζεται ως το μισό απ’ όσο βγάζουν τα πάνελ σου. Αν χρησιμοποιείς περισσότερα στο σπίτι, η πληρωμή αυτή δεν μειώνεται.',
      ),
      (
        'Τα πάνελ πρίζας επιτρέπονται από τις 27 Αυγούστου 2026',
        'Σε Αγγλία, Σκωτία και Ουαλία μπορείς να χρησιμοποιήσεις ένα εγκεκριμένο σετ πρίζας έως 800 W ανά σπίτι. Αγόρασε ένα πλήρες σετ. Στη Βόρεια Ιρλανδία δεν επιτρέπεται ακόμη.',
      ),
      (
        'Χωρίς ΦΠΑ στο ρεύμα έως τις 31 Μαρτίου 2027',
        'Δεν υπάρχει ΦΠΑ στο οικιακό ρεύμα από την 1η Οκτωβρίου 2026 έως τις 31 Μαρτίου 2027. Τα ηλιακά πάνελ και οι μπαταρίες που τοποθετεί τεχνικός έχουν επίσης 0% ΦΠΑ μέχρι τότε.',
      ),
      (
        'Βόρεια Ιρλανδία: η δική σου χρήση συμφέρει περισσότερο',
        'Η Power NI χρεώνει περίπου 34p ανά μονάδα με ΦΠΑ από τον Ιούλιο του 2026. Για την επιστροφή πληρώνει 11,88p ανά μονάδα από την 1η Οκτωβρίου 2026 έως τις 30 Σεπτεμβρίου 2027, μία φορά τον χρόνο.',
      ),
      (
        'Ηλεκτρικό αυτοκίνητο: η φόρτιση ίσως ξεκινήσει αργότερα',
        'Οι νέοι οικιακοί φορτιστές αποφεύγουν εξαρχής τις φορτωμένες ώρες των καθημερινών. Μπορείς να το αλλάξεις. Μπορούν και να ξεκινήσουν έως μισή ώρα αργότερα. Η φόρτιση μπορεί να αρχίσει μετά την ώρα που φαίνεται.',
      ),
      (
        'Βάζε το στεγνωτήριο μόνο όταν είναι κάποιος σπίτι',
        'Η πυροσβεστική της Κορνουάλης συμβουλεύει να μην αφήνεις ποτέ πλυντήριο ή στεγνωτήριο να λειτουργεί τη νύχτα ή χωρίς επίβλεψη. Η πυροσβεστική του Λονδίνου συμβουλεύει να καθαρίζεις το φίλτρο του στεγνωτηρίου μετά από κάθε φορτίο.',
      ),
      (
        'Στεγνωτήριο με αντλία θερμότητας; Δες την ανάκληση',
        'Η πυροσβεστική του Λονδίνου ζητά να σταματήσεις ορισμένα στεγνωτήρια με αντλία θερμότητας των Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona και Montpellier. Έλεγξε το δικό σου και δώσ’ το για τροποποίηση.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: οι φθηνές ώρες είναι συνήθως τη νύχτα',
        'Με το Economy 7 έχεις κάθε νύχτα επτά φθηνότερες ώρες, συνήθως από 00:00 έως 07:00. Οι ακριβείς ώρες εξαρτώνται από τον προμηθευτή και τον μετρητή. Δες τον λογαριασμό σου.',
      ),
      (
        'Το ρεύμα είναι ακριβότερο νωρίς το βράδυ',
        'Στη χονδρική αγορά το ρεύμα είναι συνήθως ακριβότερο στη βραδινή αιχμή και φθηνότερο τη νύχτα. Η Ofgem ορίζει ως βραδινή αιχμή το διάστημα 16:00 έως 19:00.',
      ),
      (
        'Αμοιβή για λιγότερο ρεύμα σε ώρες αιχμής',
        'Με το Demand Flexibility Service της NESO, που διαχειρίζεται το ηλεκτρικό σύστημα, ο προμηθευτής σου μπορεί να σε ανταμείψει αν χρησιμοποιείς λιγότερο ρεύμα σε ώρες αιχμής. Χρειάζεσαι έξυπνο μετρητή. Αν το παραλείψεις, δεν κοστίζει τίποτα.',
      ),
      (
        'Πόσο καθαρό είναι το ρεύμα σου; Δες μέρες πριν',
        'Η NESO προβλέπει για κάθε περιοχή της Μεγάλης Βρετανίας πόσο καθαρό είναι το ρεύμα, πάνω από τέσσερις μέρες μπροστά, στο carbonintensity.org.uk. Βάλε τις συσκευές όταν το ρεύμα είναι πιο καθαρό.',
      ),
      (
        'Καθυστερημένη έναρξη: το πολύ μία μέρα μπροστά',
        'Κατά τον νόμο, η καθυστερημένη έναρξη σε νέο πλυντήριο ρούχων, πλυντήριο-στεγνωτήριο ή πλυντήριο πιάτων δεν ρυθμίζεται για περισσότερο από μία μέρα. Ρύθμισέ τη λοιπόν το νωρίτερο την παραμονή των ηλιόλουστων ωρών.',
      ),
      (
        'Πάνελ πρίζας στην Αγγλία: όχι σε ξύλο',
        'Χωρίς οικοδομική άδεια, ένα ηλιακό σετ πρίζας στην Αγγλία δεν επιτρέπεται σε ξύλινο τοίχο, μπαλκόνι, φράχτη ή πόρτα, ούτε σε ξύλινη επένδυση. Διάλεξε σημείο που δεν είναι από ξύλο.',
      ),
      (
        'Χωρίς φόρο εισοδήματος για το ηλιακό ρεύμα που πουλάς',
        'Δεν πληρώνεις φόρο εισοδήματος για ρεύμα που πουλάς από πάνελ στο σπίτι σου. Η προϋπόθεση: να μη σκοπεύεις να παράγεις πολύ περισσότερο ρεύμα απ’ όσο χρησιμοποιεί το σπίτι σου.',
      ),
      (
        'Σέτλαντ: ο Μάιος έχει περισσότερο ήλιο από τον Ιούνιο',
        'Στο Λέργουικ των Σέτλαντ ο ήλιος λάμπει τον Μάιο κατά μέσο όρο περίπου 192 ώρες, περισσότερο από τον Ιούνιο (148 ώρες). Τον Δεκέμβριο μόνο περίπου 21 ώρες.',
      ),
      (
        'Βόρεια Ιρλανδία: το Economy 7 ακολουθεί το ρολόι',
        'Στην Power NI οι επτά φθηνές ώρες είναι 01:00 έως 08:00 τη χειμερινή ώρα και 02:00 έως 09:00 τη θερινή ώρα. Μετακινούνται όταν αλλάζει η ώρα.',
      ),
      (
        'Βόρεια Ιρλανδία: ο Μάιος είναι ο πιο ηλιόλουστος μήνας',
        'Στη Βόρεια Ιρλανδία ο ήλιος λάμπει περισσότερο τον Μάιο και λιγότερο τον Δεκέμβριο. Ιούλιος και Αύγουστος έχουν συχνά λιγότερο ήλιο απ’ ό,τι θα περίμενες, με περισσότερα σύννεφα και δυτικούς ανέμους.',
      ),
    ],
    Country.fr => const [
      (
        'Το δικό σου ηλιακό ρεύμα αξίζει περίπου 0,19 € ανά kWh',
        'Το ρεύμα από το δίκτυο κοστίζει περίπου 0,20 € ανά kWh (tarif Bleu Base από την 1η Αυγούστου 2026). Τα νέα συστήματα (από τις 5 Ιουνίου 2026) παίρνουν μόνο 0,011 € για κάθε kWh που στέλνουν στο δίκτυο.',
      ),
      (
        'Τέλος το ηλιακό μπόνους για νέα συστήματα',
        'Από τις 5 Ιουνίου 2026 τα νέα συστήματα δεν παίρνουν πια την «prime à l’autoconsommation», και η αμοιβή επιστροφής έπεσε στα 0,011 € ανά kWh. Τα παλιότερα συμβόλαια κρατούν την τιμή τους για 20 χρόνια.',
      ),
      (
        'Οι φθηνές ώρες μετακινούνται στο απόγευμα',
        'Η Enedis μετακινεί μέρος των «heures creuses» στο απόγευμα, ανάλογα με την εποχή. Δες τον λογαριασμό σου: οι ώρες σου μπορεί να έχουν αλλάξει.',
      ),
      (
        'Σετ πάνελ πρίζας: ενημέρωσε πρώτα την Enedis',
        'Ένα σετ plug-and-play πρέπει να δηλωθεί στην Enedis με τη δωρεάν σύμβαση CACSI. Το ρεύμα που στέλνει στο δίκτυο δεν πληρώνεται. Γι’ αυτό βάζε τα μηχανήματά σου όσο το σετ παράγει.',
      ),
      (
        'Tempo: κράτα τον ήλιο για τις κόκκινες μέρες',
        'Με την επιλογή Tempo, το ρεύμα στις ώρες αιχμής τις 22 κόκκινες μέρες κοστίζει πάνω από 0,70 € ανά kWh. Μια κόκκινη μέρα, βάλε τα μηχανήματά σου με ηλιακό ρεύμα ή περίμενε μια μπλε μέρα.',
      ),
      (
        'Βάζε το στεγνωτήριο μόνο όταν είσαι σπίτι',
        'Ένας πυροσβέστης συμβουλεύει να μη λειτουργεί το στεγνωτήριο όταν λείπεις ή κοιμάσαι. Καθάριζε το φίλτρο χνουδιού μετά από κάθε χρήση. Κάθε σπίτι χρειάζεται ανιχνευτή καπνού.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Πάνελ στη στέγη; Πρώτα στον δήμο',
        'Για ηλιακά πάνελ σε στέγη καταθέτεις πρώτα «déclaration préalable» στη mairie. Όταν ο φάκελος είναι πλήρης, ο δήμος έχει 1 μήνα να απαντήσει. Αν δεν απαντήσει εγκαίρως, συνήθως σημαίνει ναι.',
      ),
      (
        'ΦΠΑ 5,5% σε μικρά ηλιακά συστήματα',
        'Πάνελ έως 9 kW σε κατοικία έχουν ΦΠΑ 5,5% αντί για 20%. Ο εγκαταστάτης πρέπει να είναι πιστοποιημένος και το ρεύμα να καταναλώνεται επί τόπου. Μια μπαταρία σπιτιού δεν περιλαμβάνεται.',
      ),
      (
        'Έως 3 kWp: χωρίς φόρο στο ρεύμα που πουλάς',
        'Τα χρήματα για ρεύμα από σύστημα έως 3 kWp απαλλάσσονται από φόρο εισοδήματος και κοινωνικές εισφορές. Ισχύει για πώληση όλου ή μόνο του πλεονάσματος, αν το σύστημα δεν είναι για επαγγελματική χρήση.',
      ),
      (
        'Tempo: το αυριανό χρώμα στις 10:30',
        'Η RTE δημοσιεύει κάθε μέρα στις 10:30 το χρώμα Tempo της επόμενης ημέρας. Έτσι ξέρεις εγκαίρως αν το πλυντήριο είναι καλύτερα να πάει σήμερα ή αύριο.',
      ),
      (
        '24 και 31 Δεκεμβρίου δεν είναι ποτέ κόκκινες',
        'Από την 1η Νοεμβρίου 2026, η 24η και η 31η Δεκεμβρίου δεν μπορούν πια να είναι κόκκινες ημέρες Tempo. Μπορούν ακόμη να είναι μπλε ή λευκές.',
      ),
      (
        'Πάντα τουλάχιστον 5 φθηνές ώρες τη νύχτα',
        'Ακόμη και με φθηνές ώρες το απόγευμα, κρατάς τη νύχτα τουλάχιστον 5 φθηνές ώρες στη σειρά, από 23:00 έως 07:00.',
      ),
      (
        'Θερμοσίφωνας με χρονοδιακόπτη; Ρύθμισέ τον εσύ',
        'Ένας θερμοσίφωνας συνδεδεμένος με τον μετρητή ακολουθεί μόνος του τις νέες φθηνές ώρες. Αν έχεις χειροκίνητο χρονοδιακόπτη, θυμήσου να τον αλλάξεις όταν αλλάξουν οι ώρες σου.',
      ),
      (
        'Το ρυθμιζόμενο τιμολόγιο αλλάζει Φεβρουάριο και Αύγουστο',
        'Το tarif Bleu αλλάζει δύο φορές τον χρόνο, τον Φεβρουάριο και τον Αύγουστο. Έλεγξε τότε αν η μετατόπιση της κατανάλωσης εξοικονομεί ακόμη το ίδιο.',
      ),
      (
        'Το μεσημέρι το ρεύμα κοστίζει μερικές φορές κάτω από μηδέν',
        'Το 2025 η χονδρική τιμή ήταν αρνητική για 513 ώρες, κυρίως γύρω στο μεσημέρι από τον Απρίλιο ως τον Αύγουστο. Με σταθερή τιμή δεν το βλέπεις στον λογαριασμό σου.',
      ),
      (
        'Ο νότος έχει σχεδόν διπλάσιο ήλιο',
        'Η Βρέστη και η Ρουέν έχουν περίπου 1.500 ώρες ήλιου τον χρόνο, η Μασσαλία περίπου 2.800. Όσο πιο νότια μένεις, τόσο περισσότερο ρεύμα βγάζουν τα πάνελ σου.',
      ),
      (
        'EcoWatt: το δελτίο καιρού του ρεύματος',
        'Το EcoWatt της RTE και της ADEME δείχνει πόσο φορτωμένο είναι το δίκτυο. Πράσινο: καμία ειδοποίηση. Πορτοκαλί: το δίκτυο είναι πιεσμένο. Κόκκινο: πολύ πιεσμένο, και χωρίς λιγότερη κατανάλωση θα γίνουν διακοπές.',
      ),
      (
        'Μπαταρία σπιτιού: σπάνια συμφέρει στη Γαλλία',
        'Σύμφωνα με το photovoltaique.info, μια μπαταρία για το δικό σου ηλιακό ρεύμα σπάνια αποσβένεται στη Γαλλία, γιατί κοστίζει πολύ. Καλύτερα βάλε τις συσκευές σου όταν έχει ήλιο.',
      ),
    ],
    Country.dk => const [
      (
        'Η χρήση του δικού σου ηλιακού ρεύματος είναι ακόμη καλύτερη από την πώληση',
        'Το πλεόνασμα πληρώνεται με την ωριαία τιμή της αγοράς, συχνά μόνο περίπου 20 øre ανά kWh γύρω στο μεσημέρι την άνοιξη. Η αγορά ρεύματος κοστίζει πολύ περισσότερο, γιατί προστίθενται τέλη δικτύου και ΦΠΑ.',
      ),
      (
        'Απόφυγε τις ώρες 17:00⁠–⁠21:00 τον χειμώνα',
        'Από την 1η Οκτωβρίου έως τις 31 Μαρτίου, οι περισσότεροι διαχειριστές δικτύου χρεώνουν το υψηλότερο τέλος τους από τις 17:00 έως τις 21:00. Τον χειμώνα 2026\u2060–\u206027 στη Radius είναι περίπου 100 øre ανά kWh, έναντι περίπου 11 øre τη νύχτα.',
      ),
      (
        'Ο φόρος ρεύματος είναι σχεδόν μηδέν το 2026 και το 2027',
        'Το Elafgift είναι περίπου 1 øre ανά kWh από την 1η Ιανουαρίου 2026 έως τις 31 Δεκεμβρίου 2027. Πριν ήταν περίπου 90 øre. Το ρεύμα είναι φθηνότερο, οπότε η μεταφορά της χρήσης στον ήλιο εξοικονομεί λίγο λιγότερα.',
      ),
      (
        'Πάνελ μπαλκονιού: όχι σε κανονική πρίζα',
        'Στη Δανία τα ηλιακά πάνελ δεν επιτρέπεται να συνδέονται μέσω κανονικού φις και πρίζας. Τα πάνελ μπαλκονιού επιτρέπονται μόνο όταν τα συνδέει εξουσιοδοτημένος ηλεκτρολόγος σαν κανονικό σύστημα.',
      ),
      (
        'Στεγνωτήριο: ανιχνευτής καπνού και καθαρό φίλτρο',
        'Κατά τη Bolius, ένας ανιχνευτής καπνού που λειτουργεί μπορεί να σώσει ζωές σε φωτιά: δοκίμαζέ τον τακτικά. Καθάριζε το φίλτρο χνουδιού του στεγνωτηρίου μετά από κάθε φορτίο.',
      ),
      (
        'Το τέλος δικτύου αλλάζει μέσα στη μέρα',
        'Κατά το Forbrugerrådet Tænk, το τέλος δικτύου αλλάζει μέσα στη μέρα, με σταθερή ή κυμαινόμενη τιμή. Τον χειμώνα είναι συνήθως υψηλότερο από τις 17:00 έως τις 21:00. Μετάφερε ό,τι μπορείς στις φθηνότερες ώρες.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Μην κλείνεις τον καταψύκτη τις ακριβές ώρες',
        'Η δανική υπηρεσία ενέργειας λέει: μην κλείνεις τον καταψύκτη για να γλιτώσεις λίγες κορόνες. Τα τρόφιμα κρατούν λιγότερο και μετά ο καταψύκτης καταναλώνει περισσότερο ρεύμα για να κρυώσει ξανά.',
      ),
      (
        'Ένα μεγάλο πρόγραμμα eco καταναλώνει λιγότερο',
        'Ένα σύντομο πρόγραμμα πλυντηρίου πιάτων συχνά καταναλώνει περισσότερη ενέργεια από ένα μεγάλο πρόγραμμα eco, λέει το Sparenergi. Διάλεξε eco και άφησέ το να δουλέψει ήρεμα όσο έχει ήλιο.',
      ),
      (
        'Η καθυστερημένη έναρξη δεν κοστίζει σχεδόν τίποτα',
        'Ένα πλυντήριο που περιμένει την ώρα έναρξης καταναλώνει μόνο λίγα watt, λέει το Sparenergi. Η αργότερη έναρξη συμφέρει ακόμη και με σταθερή τιμή ανά kWh: η μεταφορά ρεύματος είναι φθηνότερη τη νύχτα.',
      ),
      (
        'Ο περισσότερος ήλιος: Κάτεγκατ και Μπόρνχολμ',
        'Στη Δανία ο ήλιος λάμπει κατά μέσο όρο περίπου 1.669 ώρες τον χρόνο (1991–2020). Η περιοχή του Κάτεγκατ και το Μπόρνχολμ έχουν τον περισσότερο ήλιο, η κεντρική Γιουτλάνδη τον λιγότερο.',
      ),
      (
        'Τον Ιούνιο πενταπλάσιος ήλιος από τον Δεκέμβριο',
        'Κανονικά ο ήλιος λάμπει περίπου 227 ώρες τον Ιούνιο και μόνο περίπου 43 ώρες τον Δεκέμβριο (DMI, 1991–2020). Τον χειμώνα λοιπόν τα πάνελ παράγουν πολύ λιγότερο ρεύμα.',
      ),
      (
        'Τα πάνελ δουλεύουν και χωρίς ορατό ήλιο',
        'Η Δανία δεν είναι η χώρα με τις περισσότερες ώρες ηλιοφάνειας. Παρ’ όλα αυτά η ηλιακή ενέργεια δουλεύει καλά εκεί, λέει η Energistyrelsen: ο ήλιος δεν χρειάζεται να φαίνεται για να παράγουν τα πάνελ.',
      ),
      (
        'Το πρώτο θαλάσσιο αιολικό πάρκο στον κόσμο',
        'Το πρώτο θαλάσσιο αιολικό πάρκο στον κόσμο είναι δανικό: το Vindeby, ανοιχτά του Lolland, από το 1991. Σήμερα πάνω από το 40% του δανικού ρεύματος έρχεται από ανεμογεννήτριες.',
      ),
      (
        'Περίπου 175.000 ηλιακά συστήματα',
        'Στις 30 Σεπτεμβρίου 2026 η Δανία είχε 175.455 ηλιακά συστήματα συνδεδεμένα στο δίκτυο, συνολικά περίπου 5.468\u00A0MW.',
      ),
      (
        'Ένα στα τέσσερα αυτοκίνητα είναι ηλεκτρικό',
        'Στα τέλη Οκτωβρίου 2026 η Δανία είχε 741.200 ηλεκτρικά αυτοκίνητα: το 24,9% όλων των επιβατικών. Σχεδόν τα 9 στα 10 ανήκουν σε νοικοκυριά.',
      ),
      (
        'Αυτοκίνητο σε πρίζα: έως 6\u00A0A',
        'Μια κοινή δανική πρίζα αντέχει για πολλή ώρα μόνο 6\u00A0A, λέει η Sikkerhedsstyrelsen. Καλύτερα: κύκλωμα φόρτισης με δικό του διαφορικό, από εξουσιοδοτημένο ηλεκτρολόγο (Bolius).',
      ),
      (
        'Έκπτωση φόρου για τοποθέτηση πάνελ ή αντλίας θερμότητας',
        'Η εργασία για ηλιακά πάνελ (και με μπαταρία) ή αντλία θερμότητας μετρά για το håndværkerfradrag: έως 9.200\u00A0kr. ανά άτομο το 2027 (9.000\u00A0kr. το 2026). Τα υλικά δεν μετρούν· μην πληρώνεις μετρητά.',
      ),
      (
        'Πώληση ηλιακού ρεύματος: αφορολόγητο έως 7.000\u00A0kr.',
        'Το ρεύμα που χρησιμοποιείς εσύ είναι αφορολόγητο. Αν πουλάς για πάνω από 7.000\u00A0kr. τον χρόνο, συνήθως το 60% του ποσού πάνω από αυτό μετρά ως εισόδημα (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Η χρήση του δικού σου ηλιακού ρεύματος συχνά συμφέρει περισσότερο',
        'Δες τι παίρνεις για το ρεύμα που επιστρέφεις στο δίκτυο και τι πληρώνεις για το ρεύμα από το δίκτυο. Κοστίζει περισσότερο η αγορά; Τότε χρησιμοποίησε το δικό σου ρεύμα όταν λάμπει ο ήλιος.',
      ),
      (
        'Οι κανόνες διαφέρουν από χώρα σε χώρα',
        'Ο ενεργειακός συμψηφισμός, η αμοιβή επιστροφής, τα πάνελ πρίζας και τα τέλη δικτύου διαφέρουν ανά χώρα και μερικές φορές ανά περιοχή. Ρώτα τον διαχειριστή δικτύου ή τον προμηθευτή ενέργειας τι ισχύει για σένα.',
      ),
      (
        'Πάνελ πρίζας: έλεγξε πρώτα τους κανόνες',
        'Σε κάποιες χώρες επιτρέπεται να συνδέεις μικρά πάνελ σε πρίζα. Σε άλλες μόνο ένας ηλεκτρολόγος επιτρέπεται να τα συνδέσει.',
      ),
      (
        'Στεγνωτήριο: μόνο όταν είσαι σπίτι',
        'Βάζε το στεγνωτήριο μόνο όταν είσαι σπίτι και δεν κοιμάσαι. Καθάριζε το φίλτρο χνουδιού μετά από κάθε χρήση. Φρόντισε να έχεις ανιχνευτή καπνού που λειτουργεί.',
      ),
      (
        'Η πρόγνωση μπορεί να είναι λιγότερο ακριβής εδώ',
        'Εδώ η πρόγνωση προέρχεται από ένα μετεωρολογικό μοντέλο, όχι από μετρήσεις κοντά σου. Ένα σύννεφο μπορεί να έρθει νωρίτερα ή αργότερα από ό,τι δείχνει το μοντέλο. Κοίτα κι εσύ τον ουρανό.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Νότιο ημισφαίριο: καλοκαίρι γύρω στον Δεκέμβριο',
        'Μένεις νότια του ισημερινού; Εκεί το καλοκαίρι έρχεται γύρω στον Δεκέμβριο και ο χειμώνας γύρω στον Ιούνιο. Οι πιο ηλιόλουστοι μήνες πέφτουν γύρω στην Πρωτοχρονιά.',
      ),
      (
        'Τον Ιανουάριο η Γη είναι πιο κοντά στον ήλιο',
        'Κι όμως, στον βορρά είναι τότε χειμώνας. Οι εποχές οφείλονται στην κλίση της Γης, όχι στην απόστασή της από τον ήλιο.',
      ),
      (
        'Το ηλιακό μεσημέρι μετακινείται μέσα στο έτος',
        'Η στιγμή που ο ήλιος είναι στο ψηλότερο σημείο λέγεται ηλιακό μεσημέρι. Μετακινείται μέσα στο έτος, άρα δεν πέφτει κάθε μέρα την ίδια ώρα.',
      ),
      (
        'Τα φωτοβολταϊκά αγαπούν το κρύο',
        'Τα ηλιακά κύτταρα συνήθως δουλεύουν καλύτερα σε χαμηλές θερμοκρασίες. Μια ηλιόλουστη, δροσερή μέρα είναι λοιπόν καλή για τα πάνελ σου.',
      ),
      (
        'Πλύσιμο: η περισσότερη ενέργεια ζεσταίνει νερό',
        'Περίπου το 90% της ενέργειας ενός πλυντηρίου ρούχων πηγαίνει στο ζέσταμα του νερού. Ένα πιο κρύο πρόγραμμα καταναλώνει πολύ λιγότερο ρεύμα.',
      ),
      (
        'Πλυντήριο πιάτων: γεμάτο, χωρίς ξέβγαλμα',
        'Ένα πλυντήριο πιάτων καίει περίπου το ίδιο ρεύμα και νερό μισογεμάτο ή γεμάτο. Το ξέβγαλμα πριν προσθέτει νερό και ενέργεια: απλώς ξύσε τα υπολείμματα.',
      ),
      (
        'Στεγνωτήριο με αντλία θερμότητας: πολύ λιγότερο ρεύμα',
        'Ένα στεγνωτήριο με αντλία θερμότητας καταναλώνει περίπου 70% λιγότερη ενέργεια από ένα συνηθισμένο στεγνωτήριο.',
      ),
      (
        'Το πρώτο πρακτικό ηλιακό κύτταρο είναι του 1954',
        'Ερευνητές της Bell Telephone στις ΗΠΑ έφτιαξαν το 1954 το πρώτο ηλιακό κύτταρο που ήταν πραγματικά χρήσιμο. Τα πάνελ σου χτίζουν πάνω σε αυτό.',
      ),
      (
        'Το 2025 ο ήλιος ξεπέρασε τον άνεμο',
        'Το 2025 τα φωτοβολταϊκά έβγαλαν για πρώτη φορά στον κόσμο περισσότερο ρεύμα από τις ανεμογεννήτριες: 2.778 TWh, 30% περισσότερο από το 2024.',
      ),
      (
        'Σχεδόν παντού 3 έως 5 kWh τη μέρα',
        'Το 93% των ανθρώπων ζει σε χώρα όπου 1 kWp πάνελ δίνει κατά μέσο όρο 3 έως 5 kWh τη μέρα. Στις ηλιόλουστες χώρες η παραγωγή συχνά αλλάζει λίγο μέσα στο έτος.',
      ),
      (
        'Ισπανία: όλο το Σαββατοκύριακο είναι φθηνή ζώνη',
        'Με το ισπανικό τιμολόγιο 2.0TD, το Σάββατο, η Κυριακή και οι εθνικές αργίες με σταθερή ημερομηνία είναι φθηνή ζώνη όλη μέρα. Τις καθημερινές το ρεύμα είναι πιο ακριβό από 10:00 έως 14:00 και από 18:00 έως 22:00 (Θέουτα και Μελίγια: μία ώρα αργότερα).',
      ),
      (
        'Οντάριο: πολύ φθηνό ρεύμα τη νύχτα',
        'Με το τιμολόγιο Ultra-Low Overnight στο Οντάριο (Καναδάς), το ρεύμα κοστίζει 3,7 σεντ ανά kWh κάθε νύχτα από 23:00 έως 07:00. Τις καθημερινές από 16:00 έως 21:00 κοστίζει 37,7 σεντ. Τιμές σε καναδικά σεντ, όπως τις όρισε η OEB από 1 Νοεμβρίου 2026.',
      ),
      (
        'ΗΠΑ: τέλος η φορολογική έκπτωση για φωτοβολταϊκά',
        'Στις ΗΠΑ, η ομοσπονδιακή φορολογική έκπτωση 30% δεν ισχύει για φωτοβολταϊκά ή μπαταρίες σπιτιού που μπήκαν σε λειτουργία μετά τις 31 Δεκεμβρίου 2025.',
      ),
      (
        'Ολική έκλειψη ηλίου στις 2 Αυγούστου 2027',
        'Στις 2 Αυγούστου 2027 ο ήλιος καλύπτεται πλήρως έως 6 λεπτά και 23 δευτερόλεπτα, μεταξύ άλλων σε Μαρόκο, Ισπανία, Αίγυπτο και Σαουδική Αραβία. Τα πάνελ σου βγάζουν τότε για λίγο πολύ λιγότερο ρεύμα.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Δεν έρχεται η ειδοποίηση;';
  @override
  String get hulpIntro =>
      'Το Android περιορίζει εφαρμογές που δεν έχεις ανοίξει για καιρό. '
      'Έτσι συνεχίζουν να έρχονται οι ειδοποιήσεις σου:';
  @override
  String get hulpAlleTelefoons => 'Όλα τα τηλέφωνα';
  @override
  List<String> get hulpAlleStappen => const [
    'Άνοιγε πού και πού το SunMoment — έτσι η εφαρμογή μένει «ενεργή» για το Android.',
    'Ρυθμίσεις → Εφαρμογές → SunMoment → Μπαταρία → διάλεξε «Απεριόριστη», ή κλείσε την «Παύση δραστηριότητας αδρανούς εφαρμογής».',
    'Έλεγξε ότι οι ειδοποιήσεις είναι ανοιχτές: Ρυθμίσεις → Εφαρμογές → SunMoment → Ειδοποιήσεις.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Ρυθμίσεις → Μπαταρία → Όρια χρήσης στο παρασκήνιο → αφαίρεσε το SunMoment από τις «Εφαρμογές σε αδράνεια» και τις «Εφαρμογές σε βαθιά αδράνεια».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Ρυθμίσεις → Εφαρμογές → SunMoment → Εξοικονόμηση μπαταρίας → «Χωρίς περιορισμούς».',
    'Άνοιξε την «Αυτόματη εκκίνηση» για το SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Ρυθμίσεις → Μπαταρία → Για προχωρημένους → κλείσε τη βελτιστοποίηση για το SunMoment.',
    'Άνοιξε την «Αυτόματη εκκίνηση» για το SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Ακόμη καμία ειδοποίηση; Άνοιξε τότε εσύ την εφαρμογή: βλέπεις πάντα το πιο πρόσφατο πλάνο.';
  @override
  String get grpPlaats => 'Τοποθεσία';
  @override
  String get grpDak => "Πάνελ και μπαταρία";
  @override
  String get grpApparaten => 'Συσκευές';
  @override
  String get grpHulp => 'Βοήθεια και πληροφορίες';
  @override
  String get gekochtKort => 'Αγοράστηκε';
  @override
  String get gratisHierKort => 'Δωρεάν σε αυτό το τηλέφωνο';
  @override
  String get gratisHier =>
      'Το Google Play δεν μπορεί να πουλήσει αυτή την εφαρμογή στο τηλέφωνό σου, οπότε εδώ όλα είναι δωρεάν.';
  @override
  String get geenApparatenKort => 'Καμία συσκευή ακόμη';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Κλειστές'
          : [
              if (ochtend != null) 'πρωί $ochtend',
              if (avond != null) 'βράδυ $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'τώρα';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'λιακάδα',
        DayVerdict.wisselend => 'με σύννεφα',
        DayVerdict.weinigZon => 'λίγος ήλιος',
      };
  @override
  String get programmaDuurVraag =>
      'Πόση ώρα κρατά το πρόγραμμα που διαλέγεις συνήθως; (φαίνεται στην οθόνη)';
  @override
  String get programmaDuurEco =>
      'Ένα πρόγραμμα eco διαρκεί συχνά 3 έως 4\u00A0ώρες.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Σήμερα' : 'Αύριο'} δεν μένει ηλιόλουστο διάστημα για: $names.';
  @override
  String get timerStapVraag =>
      "Με τι βήματα πηγαίνει ο χρονοδιακόπτης σου;";
  @override
  String timerStapHint(String uur) =>
      "Πρώτα ανά μισή ώρα και μετά ανά ολόκληρη ώρα; Διάλεξε «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Πάνω από $grens ο χρονοδιακόπτης αυτής της συσκευής πηγαίνει ανά ολόκληρη ώρα. Στα βήματα διάλεξε «$uur».";
  @override
  String timerMerkStapVan(String uren) =>
      "Ο χρονοδιακόπτης αυτής της συσκευής πηγαίνει με βήματα των $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Το μέγιστο διαφέρει ανάλογα με το μοντέλο.";
  @override
  String get timerLetOpKop =>
      "Κάνει κάτι άλλο η συσκευή;";
  @override
  String get timerLetOpStart =>
      "Δεν μετρά αντίστροφα; Δες αν η πόρτα έχει κλείσει καλά και αν πάτησες έναρξη.";
  @override
  String get timerLetOpMeteen =>
      "Ξεκινά αμέσως; Τότε ο χρόνος που διάλεξες είναι μικρότερος από το πρόγραμμα. Διάλεξε μεγαλύτερο.";
  @override
  String get timerLetOpUit =>
      "Την έκλεισες ή κόπηκε το ρεύμα; Τότε ο χρονοδιακόπτης συχνά χάνεται. Ρύθμισέ τον ξανά.";
  @override
  String get timerLetOpSlot =>
      "Δεν αντιδρούν τα κουμπιά; Ίσως είναι ενεργό το κλείδωμα για παιδιά. Συχνά φεύγει αν κρατήσεις πατημένο για λίγα δευτερόλεπτα το κουμπί με το λουκέτο.";
  @override
  String get timerLetOpWasmiddel =>
      "Θα περιμένουν πολύ τα ρούχα; Τότε καλύτερα σκόνη παρά υγρό απορρυπαντικό.";
  @override
  String get accuVeilig =>
      "Φόρτιζε την μπαταρία ποδηλάτου, πατινιού ή σκούτερ μόνο όταν είσαι σπίτι και δεν κοιμάσαι. Βγάλ’ την από την πρίζα όταν γεμίσει.";
  @override
  String get voorbeeldAirco =>
      "Φορητό κλιματιστικό";
  @override
  String get voorbeeldBroodbakmachine =>
      "Αρτοπαρασκευαστής";
  @override
  String get voorbeeldStep =>
      "Ηλεκτρικό πατίνι";
  @override
  String get voorbeeldScooter =>
      "Ηλεκτρικό σκούτερ";
  @override
  String get voorbeeldSlowcooker =>
      "Αργή χύτρα";
  @override
  String get voorbeeldWasDroog =>
      "Πλυντήριο-στεγνωτ.";
  @override
  String get timerMerkStopUit =>
      "Θέλεις ακύρωση; Σβήσε τη συσκευή.";
  @override
  String get timerMerkStopNul =>
      "Θέλεις ακύρωση; Πάτα το κουμπί του χρονοδιακόπτη μέχρι να μη φαίνεται χρόνος.";
  @override
  String get timerMerkStopPauze =>
      "Θέλεις ακύρωση; Πάτα πρώτα έναρξη/παύση και μετά μηδένισε τον χρόνο.";
  @override
  String get timerMerkStopStart =>
      "Θέλεις ακύρωση; Κράτα πατημένο το κουμπί έναρξης για λίγα δευτερόλεπτα.";
  @override
  String get timerMerkStopTimer =>
      "Θέλεις ακύρωση; Κράτα πατημένο το κουμπί του χρονοδιακόπτη για λίγα δευτερόλεπτα.";
  @override
  String get timerMerkStopProgramma =>
      "Θέλεις ακύρωση; Διάλεξε άλλο πρόγραμμα.";
  @override
  String get timerMerkStopMeteen =>
      "Αν μετά πατήσεις άλλη μία φορά το κουμπί του χρονοδιακόπτη, το πρόγραμμα ξεκινά αμέσως.";
  @override
  String get timerMerkStroomWeg =>
      "Κόπηκε το ρεύμα ή βγήκε από την πρίζα; Τότε ο χρονοδιακόπτης χάθηκε. Ρύθμισέ τον ξανά.";
  @override
  String get timerMerkStroomKlok =>
      "Κόπηκε το ρεύμα; Ρύθμισε ξανά το ρολόι και τον χρονοδιακόπτη.";
  @override
  String get timerMerkStroomBlijft =>
      "Το ρολόι συνεχίζει και όταν κοπεί το ρεύμα.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Μη βάζεις χρονοδιακόπτη πρίζας ή άλλον διακόπτη ανάμεσα στην πρίζα και σε αυτή τη συσκευή. Το απαγορεύουν οι οδηγίες.";
  @override
  String get timerMerkTeKort =>
      "Είναι ο χρόνος μικρότερος από το πρόγραμμα; Τότε ξεκινά αμέσως.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: με βήμα χρονοδιακόπτη $stap δεν χωράει στις ώρες με ήλιο. Μπορείς να ανάψεις τη συσκευή με το χέρι στις $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Διαλέγεις στο ρολόι μόνο ώρα έναρξης. Πάρε την από την εφαρμογή.";
  @override
  String get timerMerkVensterUren =>
      "Διαλέγεις στο ρολόι ώρα έναρξης και μετά αριθμό ωρών. Μέτρησε τις ώρες από την έναρξη ως τη λήξη στην εφαρμογή.";
  @override
  String get timerMerkStopKnop =>
      "Θέλεις ακύρωση; Πάτα ακόμη μία φορά το κουμπί του χρονοδιακόπτη.";
  @override
  String get timerMerkSlotOpen =>
      "Είναι κλειδωμένος ο φορτιστής; Τότε η φόρτιση δεν ξεκινά. Ξεκλείδωσέ τον πρώτα.";
  @override
  String get timerMerkLaadklep =>
      "Σύνδεσε το καλώδιο και κλείδωσε το αυτοκίνητο. Μετά πάτα μέσα σε ένα λεπτό το κουμπί στο πορτάκι φόρτισης. Μόνο τότε περιμένει το αυτοκίνητο.";
  @override
  String get timerMerkVenster =>
      "Διαλέγεις στο ρολόι ώρα έναρξης και ώρα λήξης. Πάρε τις ώρες από την εφαρμογή.";
  @override
  String get timerLetOpSchakelklok =>
      "Μη συνδέεις πλυντήριο ρούχων, στεγνωτήριο ή πλυντήριο πιάτων σε χρονοδιακόπτη πρίζας ή έξυπνη πρίζα. Πολλοί κατασκευαστές το απαγορεύουν. Χρησιμοποίησε τον χρονοδιακόπτη της συσκευής.";
  @override
  String timerMerkFout(String modellen) =>
      "Έχεις το $modellen, κατασκευής Αυγούστου–Νοεμβρίου 2024; Από βλάβη μπορεί να ξεκινήσει αμέσως. Ο κατασκευαστής το επισκευάζει δωρεάν.";
  @override
  String get timerMerkStap10 =>
      "Αυτή η συσκευή ρυθμίζεται σε βήματα των δέκα λεπτών.";
  @override
  String get timerMerkEenSchema =>
      "Έχει και ο φορτιστής σου πρόγραμμα; Άναψε μόνο το ένα, αλλιώς ίσως το αυτοκίνητο να μη φορτίσει.";
  @override
  String get apparaatRijstkoker =>
      "Μαγειρευτής ρυζιού";
  @override
  String get apparaatAirco =>
      "Κλιματιστικό";
  @override
  String get timerMerkAlle =>
      "Όλα";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h ώρ.';
    return h == 0 ? '½ ώρ.' : '$h½ ώρ.';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Δοκιμή: απομένει $days ημέρα', other: 'Δοκιμή: απομένουν $days ημέρες')
      : 'Η δωρεάν δοκιμή σου τελειώνει σύντομα';
  @override
  String get ongedaanMaken => 'Αναίρεση';
  @override
  String get apparatenKiezen => 'Επιλογή συσκευών';
  @override
  String get kiesMinstensEen => 'Διάλεξε τουλάχιστον μία συσκευή.';
  @override
  String get apparaatWeg => 'Η συσκευή αφαιρέθηκε.';
  @override
  String get naamNodig => 'Γράψε πρώτα ένα όνομα';
  @override
  String get prijzenWissen => 'Διαγραφή τιμών';
  @override
  String get ogBatterijPerDag => 'Μπαταρία ανά ημέρα';
  @override
  String get nachtMagWel => 'Τη νύχτα είναι εντάξει';
  @override
  String get faqNietGevonden => 'Δεν βρέθηκε ερώτηση.';
  @override
  String get faqZoeken => 'Αναζήτηση στις ερωτήσεις';
  @override
  String get accuInvullen => 'Συμπλήρωσε την μπαταρία σπιτιού';
  @override
  String get feedbackEerstBericht => 'Γράψε πρώτα το μήνυμά σου';
  @override
  String get widgetHandmatig =>
      'Δεν λειτουργεί; Πάτα παρατεταμένα την αρχική οθόνη και διάλεξε Widget → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Όχι νωρίτερα από τις $tijd: η βραδινή ειδοποίηση αφορά το αύριο.';
  @override
  String get huisNietBijgewerkt =>
      'Δεν ενημερώθηκε ακόμη. Δοκίμασε ξανά αργότερα.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Δεν υπάρχει σύνδεση στο διαδίκτυο. Το νοικοκυριό θα ενημερωθεί μόλις υπάρξει ξανά σύνδεση.';
  @override
  String get aiSyncHalf =>
      'Ό,τι έκαναν οι άλλοι στο νοικοκυριό έχει έρθει. Ό,τι έκανε αυτό το τηλέφωνο θα σταλεί την επόμενη φορά.';
  @override
  String get aiWachttijdVoorbij =>
      'Ο χρόνος αναμονής πέρασε. Δοκίμασε ξανά τώρα.';
  @override
  String get aiNieuweCodeLater =>
      'Τα άλλα τηλέφωνα θα το μάθουν μόλις υπάρξει ξανά σύνδεση.';
  @override
  String get huisNuBijwerken => 'Ενημέρωση τώρα';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Αυτόματο αντίγραφο ασφαλείας';
  @override
  String get backupUitleg =>
      'Η εφαρμογή βάζει μόνη της ένα αντίγραφο των δεδομένων σου σε έναν φάκελο που διαλέγεις, για παράδειγμα τα Έγγραφα ή την κάρτα SD. Αυτό γίνεται όταν ανοίγεις την εφαρμογή: μία φορά την εβδομάδα και, μετά από αλλαγή, το πολύ μία φορά τη μέρα. Μένουν τα 2 νεότερα αντίγραφα. Πριν ανοίξεις ένα αρχείο, η εφαρμογή βάζει εκεί και ένα αντίγραφο. Αυτό μένει μέχρι να το σβήσεις εσύ. Δεν χρειάζεσαι λογαριασμό και η εφαρμογή δεν μας στέλνει τίποτα. Ο φάκελος είναι μόνο σε αυτό το τηλέφωνο; Τότε χάνεις το αντίγραφο αν χαθεί ή χαλάσει το τηλέφωνο. Διάλεξε λοιπόν καλύτερα την κάρτα SD, ή βάζε πότε πότε τα αρχεία και σε άλλο μέρος.';
  @override
  String backupMap(String map) => 'Φάκελος: $map';
  @override
  String backupLaatste(String datum) => 'Τελευταίο αντίγραφο: $datum';
  @override
  String get backupNogGeen =>
      'Δεν υπάρχει ακόμη αντίγραφο.';
  @override
  String get backupNu =>
      'Δημιουργία αντιγράφου τώρα';
  @override
  String get backupAndereMap =>
      'Επιλογή άλλου φακέλου';
  @override
  String get backupGeenToegang =>
      'Η εφαρμογή δεν έχει πια πρόσβαση στον φάκελο. Διάλεξε ξανά τον φάκελο.';
  @override
  String get backupMislukt =>
      'Το τελευταίο αντίγραφο δεν πέτυχε. Η εφαρμογή θα ξαναδοκιμάσει αργότερα.';
  @override
  String get backupNietNodig =>
      "Δεν έγινε νέο αντίγραφο ασφαλείας τώρα. Το τελευταίο είναι ακόμη στον φάκελό σου.";
  @override
  String get backupNuNiet =>
      "Δεν δημιουργήθηκε αντίγραφο τώρα. Δοκίμασε ξανά αργότερα.";
  @override
  String get backupTerugzetten =>
      'Επαναφορά; Πάτησε «$verhuisOpenen» και διάλεξε το νεότερο αρχείο σε αυτόν τον φάκελο.';
  @override
  String get backupIphone =>
      'Σε iPhone ή iPad, τα δεδομένα σου είναι στο αντίγραφο ασφαλείας της ίδιας της συσκευής (iCloud ή υπολογιστής), αν το έχεις ενεργό.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Σήμερα τελικά θα είναι κάποιος στο σπίτι"
      : "Αύριο τελικά θα είναι κάποιος στο σπίτι";
  @override
  String nogEenWas(String van, String tot) =>
      "Έχεις κι άλλη πλύση; Βάλ’ την μεταξύ $van και $tot και θα δουλέψει κι αυτή κυρίως με ήλιο.";
  @override
  String nogTeKomen(String kwh) => "Απομένουν για σήμερα: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Επίσης καλά: έναρξη στις $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Καλύτερη μετάφραση; Πες μας';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Μια kWh που χρησιμοποιείς εσύ αξίζει περίπου $bedrag περισσότερο από μια kWh που δίνεις στο δίκτυο.";
  @override
  String get regelWaardeSchatting =>
      "Είναι μια προσεκτική εκτίμηση. Την υπολογίσαμε εμείς με την πηγή παρακάτω.";
  @override
  String regelTotEnMet(String datum) =>
      "Ισχύει έως και $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Δεν βρέθηκε επίσημη πηγή. Αυτό προέρχεται από τη δική μας έρευνα.";
  @override
  String get regelSalderenUitleg =>
      "Μπορείς να αφαιρείς το ρεύμα που δίνεις στο δίκτυο από το ρεύμα που παίρνεις από το δίκτυο.";
  @override
  String get regelIedereenSaldeert =>
      "Εδώ όλοι με φωτοβολταϊκά έχουν ενεργειακό συμψηφισμό.";
  @override
  String get regelPiekKwartier =>
      "Ένα μέρος του τέλους δικτύου σου εξαρτάται από το τέταρτο της ώρας με τη μεγαλύτερη κατανάλωσή σου μέσα στον μήνα. Πολλές μεγάλες συσκευές μαζί το ανεβάζουν.";
  @override
  String get regelPiekVermogen =>
      "Χρησιμοποιείς ταυτόχρονα περισσότερο ρεύμα από την ισχύ αναφοράς σου; Τότε αυτό το επιπλέον μέρος κοστίζει περισσότερο ανά kWh. Για τα περισσότερα νοικοκυριά αυτό κάνει προς το παρόν μικρή διαφορά.";
  @override
  String regelStekkerTot(int watts) =>
      "Ένα σετ πάνελ πρίζας μπορεί να δίνει συνολικά το πολύ $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Μόνο για όσους έχουν ακόμη το παλιό σύστημα: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Τέλος ο ενεργειακός συμψηφισμός";
  @override
  String get regelFeitSalderen =>
      "Ο ενεργειακός συμψηφισμός δεν υπάρχει πια. Πληρώνεις φόρο ενέργειας και ΦΠΑ για όλο το ρεύμα που παίρνεις από το δίκτυο. Το ρεύμα που δίνεις στο δίκτυο δεν αφαιρείται πια.";
  @override
  String get regelFeitMinimumTitel =>
      "Ελάχιστη αμοιβή για το ρεύμα που δίνεις";
  @override
  String get regelFeitMinimum =>
      "Έχεις έναν προμηθευτή και για την αγορά και για την έγχυση ρεύματος, και μια κανονική οικιακή σύνδεση; Τότε παίρνεις για το ρεύμα που δίνεις τουλάχιστον το μισό της τιμής που συμφώνησες για το ρεύμα (χωρίς φόρο ενέργειας και ΦΠΑ). Αυτός ο κανόνας ισχύει το 2027, το 2028 και το 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Χρεώσεις έγχυσης";
  @override
  String get regelFeitKosten =>
      "Σε χρεώνει ο προμηθευτής σου για το ρεύμα που δίνεις στο δίκτυο; Από το 2027 αυτές οι χρεώσεις αναγράφονται ανά kWh στον λογαριασμό σου. Στο συμβόλαιό σου γράφει πώς τις υπολογίζει.";
  @override
  String get regelFeitBatterijTitel =>
      "Διπλός φόρος ενέργειας με μπαταρία σπιτιού";
  @override
  String get regelFeitBatterij =>
      "Έχεις μπαταρία σπιτιού; Από το 2027 ο προμηθευτής σου μπορεί να φροντίσει να μην πληρώνεις δύο φορές φόρο ενέργειας για ρεύμα που αποθηκεύεις και δίνεις ξανά στο δίκτυο. Δεν είναι υποχρεωμένος να το κάνει. Ρώτησε τον προμηθευτή σου.";
  @override
  String get regelFeitTijdTitel =>
      "Πρόγραμμα με τιμές ανά ώρα";
  @override
  String get regelFeitTijd =>
      "Οι μεγάλοι προμηθευτές πρέπει να σου προσφέρουν πρόγραμμα με τιμή που αλλάζει ανάλογα με την ώρα της ημέρας, αν έχεις έξυπνο μετρητή. Ζήτα το από τον προμηθευτή σου.";
  @override
  String get regelFeitOverschotTitel =>
      "Συμψηφισμός πλεονάσματος κάθε μήνα";
  @override
  String get regelFeitOverschot =>
      "Με την απλοποιημένη αντιστάθμιση, το ρεύμα που δίνεις στο δίκτυο συμψηφίζεται κάθε μήνα και δεν αξίζει ποτέ περισσότερο από το ρεύμα που παίρνεις από το δίκτυο εκείνο τον μήνα. Ό,τι περισσεύει χάνεται.";
  @override
  String get regelFeitNegatiefTitel =>
      "Καμία πληρωμή σε αρνητικές τιμές";
  @override
  String get regelFeitNegatief =>
      "Τα νεότερα φωτοβολταϊκά μπορεί να μην πληρώνονται για το ρεύμα που διοχετεύουν στο δίκτυο όσο η τιμή του χρηματιστηρίου είναι κάτω από το μηδέν. Χρησιμοποίησε τότε το δικό σου ηλιακό ρεύμα, για παράδειγμα για το πλυντήριο.";
  @override
  String get regelFeitExportgrensTitel =>
      "Το πολύ 60% στο δίκτυο";
  @override
  String get regelFeitExportgrens =>
      "Μέχρι να μπει έξυπνος μετρητής, τα πάνελ πριν από το 2027 με εγγυημένη τιμή για το ρεύμα που δίνουν στο δίκτυο μπορεί να περιορίζονται στο 60% της ισχύος τους. Ό,τι είναι πάνω από αυτό χάνεται: τα ηλιόλουστα μεσημέρια χρησιμοποίησέ το εσύ, για παράδειγμα για το αυτοκίνητο, τον θερμοσίφωνα ή την μπαταρία.";
  @override
  String get regelFeitExportHelftTitel =>
      "Πάνελ από το 2027: έως 50% στο δίκτυο";
  @override
  String get regelFeitExportHelft =>
      "Τα πάνελ που ξεκινούν το 2027 ή αργότερα μπορεί να περιορίζονται στο 50% της ισχύος τους μέχρι να μπει έξυπνος μετρητής με μονάδα ελέγχου. Από 20\u00A0kWp και πάνω το όριο μπορεί να μείνει και μετά. Έως 2\u00A0kWp το όριο αυτό δεν ισχύει. Τα ηλιόλουστα μεσημέρια χρησιμοποίησε εσύ το υπόλοιπο.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Τέλος δικτύου ανάλογα με την ώρα";
  @override
  String get regelFeitNettariefTijd =>
      "Με αντλία θερμότητας, φορτιστή ή μπαταρία σπιτιού που ο διαχειριστής δικτύου μπορεί να ελέγχει (§ 14a) και έξυπνο μετρητή, μπορείς να διαλέξεις τέλος δικτύου που αλλάζει με την ώρα. Ο διαχειριστής δικτύου ορίζει τις ώρες κάθε χρόνο.";
  @override
  String get regelFeitExportVastTitel =>
      "Λίγο περισσότερα για την έγχυση, για εννέα χρόνια";
  @override
  String get regelFeitExportVast =>
      "Οι πελάτες της PG&E και της SCE που κάνουν αίτηση σύνδεσης για νέα πάνελ πριν από το τέλος του 2027 παίρνουν για εννέα χρόνια λίγο υψηλότερες πιστώσεις για το ρεύμα που δίνουν στο δίκτυο.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Πρόβλημα με τον προμηθευτή σου;";
  @override
  String regelFeitHulp(String naam) =>
      "Κάνε πρώτα παράπονο στην εταιρεία. Δεν βρέθηκε λύση; Ο φορέας $naam σε βοηθά δωρεάν.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Η επιδότηση για μπαταρία μειώνεται";
  @override
  String get regelFeitAccusubsidie =>
      "Η κρατική επιδότηση για μπαταρία στο σπίτι μειώνεται σταδιακά. Μετράει η μέρα που εγκαθίσταται η μπαταρία, όχι η μέρα της παραγγελίας.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Χωρίς φόρο για το ρεύμα που δίνεις";
  @override
  String get regelFeitBelastingvrij =>
      "Δεν πληρώνεις φόρο εισοδήματος για όσα παίρνεις για το ρεύμα που δίνεις στο δίκτυο από το σπίτι, μέχρι ένα όριο τον χρόνο.";
  @override
  String get regelFeitKortingWegTitel =>
      "Τέλος η έκπτωση φόρου για το ρεύμα που δίνεις";
  @override
  String get regelFeitKortingWeg =>
      "Για το ρεύμα που δίνεις στο δίκτυο από το 2026 δεν υπάρχει πια έκπτωση φόρου. Έτσι, αξίζει περισσότερο από πριν να χρησιμοποιείς εσύ το ηλιακό σου ρεύμα.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Η σταθερή τιμή τελειώνει μετά από 10 χρόνια";
  @override
  String get regelFeitTienJaarPrijs =>
      "Παίρνεις σταθερή τιμή για το ηλιακό σου ρεύμα για 10 χρόνια. Μετά διάλεξε νέο αγοραστή ή χρησιμοποίησε περισσότερο εσύ. Χωρίς νέο συμβόλαιο δεν παίρνεις τίποτα.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Το παλιό καθεστώς κρατάει 10 χρόνια";
  @override
  String get regelFeitTienJaarOud =>
      "Έχεις ακόμη το παλιό καθεστώς, όπου το ρεύμα που δίνεις αφαιρείται από την κατανάλωσή σου; Τελειώνει 10 χρόνια μετά την έναρξη των φωτοβολταϊκών σου. Βρες την ημερομηνία. Μετά συμφέρει να χρησιμοποιείς εσύ το ηλιακό ρεύμα.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Επιδότηση για φωτοβολταϊκά στο σπίτι";
  @override
  String get regelFeitSubsidiePanelen =>
      "Μπορείς να πάρεις κρατική επιδότηση για φωτοβολταϊκά στο σπίτι σου. Κάνε αίτηση στον επίσημο ιστότοπο PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Τώρα χωρίς ΦΠΑ σε φωτοβολταϊκά και μπαταρίες";
  @override
  String get regelFeitGeenBtw =>
      "Βάζεις φωτοβολταϊκά ή μπαταρία στο σπίτι; Τώρα δεν πληρώνεις ΦΠΑ. Μετά θα είναι 5%. Αν τα αγοράσεις χωρίς εγκατάσταση, πληρώνεις ΦΠΑ.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Κάτι παραπάνω για το ρεύμα στις ώρες αιχμής";
  @override
  String get regelFeitPiekVergoeding =>
      "Οι διαχειριστές δικτύου πρέπει να πληρώνουν για το ρεύμα που δίνουν τα σπίτια στις ώρες αιχμής. Ρώτα τον προμηθευτή σου ποιες ώρες είναι και τι παίρνεις.";
  @override
  String get regelFeitUurprijsTitel =>
      "Επιλογή ωριαίων τιμών";
  @override
  String get regelFeitUurprijs =>
      "Παίρνεις ακόμη μηνιαία τιμή για το ρεύμα που δίνεις; Μπορείς να ζητήσεις ωριαίες τιμές από τον προμηθευτή σου. Τότε μπορεί να σου πληρωθεί μεγαλύτερο μέρος του υπολοίπου. Δεν μπορείς να γυρίσεις στη μηνιαία τιμή.";
  @override
  String get regelFeitAftrekTitel =>
      "Έκπτωση φόρου για φωτοβολταϊκά του 2026";
  @override
  String get regelFeitAftrek =>
      "Έβαλες και πλήρωσες φωτοβολταϊκά στο σπίτι το 2026; Μπορείς να αφαιρέσεις ένα μέρος από τον φόρο εισοδήματος. Βάλ’ το στη δήλωση για το 2026 και κράτησε τα τιμολόγια.";
  @override
  String get regelFeitDelenTitel =>
      "Μοιράσου το ηλιακό ρεύμα";
  @override
  String get regelFeitDelen =>
      "Το ηλιακό ρεύμα που δεν χρησιμοποιείς μπορείς να το μοιραστείς μέσω του δικτύου με άλλες διευθύνσεις, π.χ. συγγενών ή γειτόνων. Πρέπει πρώτα να το δηλώσεις. Οι κανόνες είναι στην πηγή.";
  @override
  String get regelFeitVerlooptTitel =>
      "Η πίστωσή σου λήγει";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Η πίστωση για το ρεύμα που έδωσες ισχύει $maanden μήνες. Μετά δεν αφαιρείται πια από τον λογαριασμό. Χρησιμοποίησέ την εγκαίρως.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Χρησιμοποίησε την πίστωση για άλλο σπίτι";
  @override
  String get regelFeitAnderHuis =>
      "Σου έμεινε πίστωση για το ρεύμα που έδωσες; Μπορείς να τη χρησιμοποιήσεις και για άλλο σπίτι στο όνομά σου, με τον ίδιο διαχειριστή δικτύου ή προμηθευτή. Ρώτα γι’ αυτό.";
  @override
  String get regelFeitPerMaandTitel =>
      "Συμψηφισμός κάθε μήνα";
  @override
  String get regelFeitPerMaand =>
      "Το ρεύμα που δίνεις συμψηφίζεται μόνο με το ρεύμα που παίρνεις από το δίκτυο τον ίδιο μήνα. Γι’ αυτό, τους ηλιόλουστους μήνες χρησιμοποίησε εσύ όσο περισσότερο μπορείς.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Δήλωσε τα φωτοβολταϊκά σου";
  @override
  String get regelFeitAanmelden =>
      "Τα φωτοβολταϊκά που συνδέονται στο δίκτυο πρέπει να δηλωθούν στην Eskom ή στον δήμο σου. Παίρνεις ρεύμα απευθείας από την Eskom; Τότε η δήλωση είναι προς το παρόν δωρεάν για συστήματα έως 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Θέλεις χρήματα για το ρεύμα σου; Κάνε συμβόλαιο";
  @override
  String get regelFeitContract =>
      "Παίρνεις χρήματα για το ρεύμα που δίνεις μόνο αν έχεις συμβόλαιο με αγοραστή. Χωρίς συμβόλαιο το ρεύμα σου πάει δωρεάν στο δίκτυο.";
  @override
  String get regelFeitHelftTitel =>
      "Πούλησε έως το μισό";
  @override
  String get regelFeitHelft =>
      "Κανονικά μπορείς να πουλήσεις στο δίκτυο έως το μισό ρεύμα της στέγης σου. Ως νοικοκυριό δεν χρειάζεται να δηλώσεις επιχείρηση.";
  @override
  String get regelFeitKortingOverTitel =>
      "Έμεινε πίστωση φόρου από παλιά;";
  @override
  String get regelFeitKortingOver =>
      "Για φωτοβολταϊκά που μπήκαν μετά το 2025 δεν υπάρχει πια ομοσπονδιακή πίστωση φόρου. Σου έμεινε μέρος από παλιότερη πίστωση; Μπορείς να το μεταφέρεις στην επόμενη δήλωσή σου.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Το παλιό καθεστώς τελειώνει σε σταθερή ημερομηνία";
  @override
  String get regelFeitOudeDatum =>
      "Έχεις ακόμη το παλιό καθεστώς, όπου το ρεύμα που δίνεις αφαιρείται από την κατανάλωσή σου; Τελειώνει για όλους την ημερομηνία που φαίνεται εδώ. Μετά συμφέρει να χρησιμοποιείς εσύ το ηλιακό ρεύμα.";
  @override
  String get regelFeitMeldNaTitel =>
      "Νέα φωτοβολταϊκά; Δήλωσέ τα";
  @override
  String regelFeitMeldNa(String naam) =>
      "Δήλωσε τα νέα φωτοβολταϊκά: $naam. Αν το κάνεις μέσα σε τέσσερις εβδομάδες από την έναρξη, είσαι εντός προθεσμίας.";
  @override
  String get regelNetbeheerderDno =>
      "στον διαχειριστή δικτύου της περιοχής σου (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Πρώτα δήλωση, μετά λειτουργία";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Δήλωσε τα φωτοβολταϊκά πριν αρχίσουν να παράγουν ρεύμα: $naam. Συχνά το κάνει η εταιρεία εγκατάστασης. Ρώτησε γι’ αυτό.";
  @override
  String get regelFeitNulBtwTitel =>
      "Χωρίς ΦΠΑ τα φωτοβολταϊκά στο σπίτι";
  @override
  String get regelFeitNulBtw =>
      "Βάζεις φωτοβολταϊκά στο σπίτι σου; Δεν πληρώνεις ΦΠΑ για τα φωτοβολταϊκά και την εγκατάσταση.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Μικρό σύστημα; Χωρίς φόρο εισοδήματος";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Πουλάς ρεύμα από τα φωτοβολταϊκά του σπιτιού σου; Με μικρό σύστημα δεν πληρώνεις φόρο εισοδήματος γι’ αυτό. Η πηγή λέει μέχρι ποιο μέγεθος ισχύει.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Η αμοιβή διαρκεί 20 χρόνια";
  @override
  String get regelFeitTwintigJaar =>
      "Η νόμιμη αμοιβή για το ρεύμα που δίνεις διαρκεί 20 χρόνια. Βρες πότε τελειώνει η δική σου. Έτσι θα διαλέξεις εγκαίρως κάτι νέο.";
  @override
  String get regelFeitUurMarktTitel =>
      "Η αμοιβή ακολουθεί την τιμή της στιγμής";
  @override
  String get regelFeitUurMarkt =>
      "Δεν έχεις άλλη συμφωνία με τον διαχειριστή του δικτύου; Τότε η αμοιβή για το ρεύμα που δίνεις ακολουθεί την τιμή της αγοράς εκείνη τη στιγμή. Τις ηλιόλουστες ώρες μπορεί να είναι χαμηλή. Για μικρά συστήματα μένει μια ελάχιστη αμοιβή.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Μείωση από απόσταση σε έκτακτη ανάγκη";
  @override
  String get regelFeitOpAfstand =>
      "Τα νέα φωτοβολταϊκά πρέπει να μπορούν να μειωθούν ή να σβήσουν από απόσταση. Αυτό γίνεται μόνο σε έκτακτη ανάγκη στο δίκτυο, ως τελευταία λύση. Μερικές φορές ισχύει μόνο από κάποιο μέγεθος και πάνω.";
  @override
  String get regelFeitStopcontactTitel =>
      "Ηλιακό ρεύμα σε διακοπή ρεύματος";
  @override
  String get regelFeitStopcontact =>
      "Κόπηκε το ρεύμα; Πολλά φωτοβολταϊκά έχουν λειτουργία έκτακτης ανάγκης με δική της πρίζα. Βρες από τώρα πού είναι αυτή η πρίζα και πώς ανοίγει αυτή η λειτουργία.";
  @override
  String get regelFeitSteunTitel =>
      "Ενίσχυση για φωτοβολταϊκά στο σπίτι";
  @override
  String regelFeitSteun(String naam) =>
      "Υπάρχει ενίσχυση για φωτοβολταϊκά στο σπίτι σου: $naam. Δες στην πηγή αν μπορείς να την πάρεις. Κάν’ το πριν παραγγείλεις κάτι.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Απλή προβολή';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Δείχνει μόνο τι πρέπει να κάνεις τώρα, με μεγάλα γράμματα.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Περισσότερη αντίθεση';
  @override
  String get meerContrastUitleg =>
      'Πιο σκούρο κείμενο και πιο καθαρά περιγράμματα, ακόμη κι αν το τηλέφωνο δεν το ζητά.';
  @override
  String get planAlleTijden =>
      'Όλες οι ώρες και σημείωση';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Ώρα έναρξης, κουμπί έναρξης και γιατί', other: '$n συσκευές · ώρες έναρξης, κουμπιά και γιατί');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day} ${const [
        'Ιανουαρίου', 'Φεβρουαρίου', 'Μαρτίου', 'Απριλίου', 'Μαΐου',
        'Ιουνίου', 'Ιουλίου', 'Αυγούστου', 'Σεπτεμβρίου', 'Οκτωβρίου',
        'Νοεμβρίου', 'Δεκεμβρίου'
      ][d.month - 1]}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Η εφαρμογή δεν ξέρει ακόμα πώς πληρώνεις το ρεύμα. Γι’ αυτό δεν δίνει ακόμα ώρα. Δες τον λογαριασμό σου: αν έχει δύο διαφορετικές τιμές ανά kWh, έχεις φθηνές ώρες.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Σωστό; Σε μια μπαταρία γράφει συχνά Ah. $ah\u00A0Ah στα $volt\u00A0V είναι $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Η πυροσβεστική της Κορνουάλης συμβουλεύει να μη λειτουργούν πλυντήριο ή στεγνωτήριο τη νύχτα. Καλύτερα όχι τη νύχτα;';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Αυτοκίνητο: φόρτισε από τις $from έως τις $to με $amps\u00A0A ανά φάση. Η αργή φόρτιση κρατά χαμηλά την υψηλότερη αιχμή σου του μήνα.';
  @override
  String get ampMinVraag =>
      "Ποιο είναι το μικρότερο ρεύμα φόρτισης του αυτοκινήτου σου;";
  @override
  String get autoTraagVerlies =>
      'Η αργή φόρτιση χάνει λίγο περισσότερο ρεύμα στον φορτιστή του αυτοκινήτου.';
  @override
  String get frTempoNoot =>
      'Tempo: η εφαρμογή δεν ξέρει ακόμα το χρώμα της ημέρας. Μετρά κάθε μέρα ως μπλε. Τις κόκκινες μέρες οι ακριβές ώρες κοστίζουν πολύ περισσότερο.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Διάλεξε πρώτα μια απάντηση.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Πάνελ: $dak, $wp ανά πάνελ'
      '${hoek == null ? '' : ', κλίση $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Οι ώρες άλλαξαν.'
      '${clockChanged ? ' Η ώρα άλλαξε κατά μία ώρα.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Τόποι που βρέθηκαν: $n';
  @override
  String plaatsGekozen(String naam) => 'Επιλέχθηκε: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Μετακόμισες μέσα στον ίδιο τόπο;';
  @override
  String get helpGetallenFout =>
      'Η εφαρμογή δεν μπορεί να διαβάσει τους αριθμούς τώρα. Δοκίμασε ξανά. Δεν πετυχαίνει; Στείλε μας απλώς ένα κανονικό μήνυμα.';
  @override
  String get checkGetallenFout => 'Η εφαρμογή δεν μπορεί να διαβάσει τους αριθμούς τώρα. Δοκίμασε ξανά.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Οι ώρες ακολουθούν το ρολόι του τόπου $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Για τις τιμές ρεύματος και τις φθηνές ώρες της περιοχής σου, και για τον καιρό. Χωρίς διεύθυνση, χωρίς GPS: αρκεί ένας τόπος κοντά σου.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Ηλιόλουστες μέρες: κάθε μέρα από τις $van έως τις $tot. Θα σε ενημερώσουμε αν αλλάξει.';
  @override
  String get nieuweTelefoonBackup =>
      'Το αυτόματο αντίγραφο ασφαλείας είναι απενεργοποιημένο σε αυτό το τηλέφωνο.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen ημέρες όλα διαθέσιμα. Μετά μένει δωρεάν η πιο ηλιόλουστη στιγμή της ημέρας· για τα υπόλοιπα πληρώνεις μία φορά, αν θέλεις.";
  @override
  String get welkomAuto =>
      "Το ίδιο ισχύει και για το ηλεκτρικό σου αυτοκίνητο.";
  @override
  String get boilerKlokSeizoenDal =>
      "Θερμοσίφωνας: πολύ λίγος ήλιος αυτές τις εβδομάδες. Άφησέ τον να ζεσταίνει στις φθηνές σου ώρες.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Θερμοσίφωνας: πολύ λίγος ήλιος αυτές τις εβδομάδες. Η ώρα δεν αλλάζει τον λογαριασμό σου.";
  @override
  String get boilerVoetDal =>
      "Λίγο ζεστό νερό τον χειμώνα; Πρόσθεσε ένα δεύτερο διάστημα στις φθηνές σου ώρες. Μη ρυθμίζεις τον θερμοσίφωνα κάτω από 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "Λίγο ζεστό νερό τον χειμώνα; Πρόσθεσε ένα δεύτερο διάστημα. Μη ρυθμίζεις τον θερμοσίφωνα κάτω από 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Και άλλο μπαλκόνι;";
  @override
  String get anderBalkonJa =>
      "Ναι, άλλη θέση";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Η νέα σου τοποθεσία: $name. Το σετ μπαλκονιού σου είναι τώρα αλλιώς τοποθετημένο; Τότε η εφαρμογή σβήνει τη σκιά, την ισχύ του μετατροπέα σου και την περσινή παραγωγή. Σβήνει και ό,τι έμαθε η εφαρμογή για το σετ μπαλκονιού σου. Το ημερολόγιο και η εξοικονόμησή σου μένουν."
      : "Η νέα σου τοποθεσία: $name. Άλλη στέγη ή άλλα πάνελ; Τότε η εφαρμογή σβήνει τη σκιά, την ισχύ του μετατροπέα σου και την περσινή παραγωγή. Σβήνει και ό,τι έμαθε η εφαρμογή για τα πάνελ σου. Το ημερολόγιο και η εξοικονόμησή σου μένουν.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'κάτω από $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Έχεις αντίγραφο ασφαλείας; Τότε επανάφερέ το.';
  @override
  String get onleesbaarBackupKnop => 'Επαναφορά αντιγράφου ασφαλείας';
  @override
  String allesWissenBackupMap(String map) =>
      'Τα αντίγραφα ασφαλείας σου στον φάκελο «$map» μένουν εκεί. Μπορείς να τα διαγράψεις εσύ.';
  @override
  String get toegankelijkheid => 'Προσβασιμότητα';
  @override
  String huisVerhuisdDoor(String naam) =>
      'Το τηλέφωνο «$naam» δημιούργησε νέο κωδικό. Ζήτα τον νέο κωδικό και γράψ’ τον παρακάτω.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Κάποιος από το νοικοκυριό σου δημιούργησε νέο κωδικό. Ζήτα τον νέο κωδικό και γράψ’ τον.'
      : 'Το τηλέφωνο «$naam» δημιούργησε νέο κωδικό. Ζήτα τον νέο κωδικό και γράψ’ τον.';
  @override
  String get huisNieuweCodeTitel => 'Νέος κωδικός σύνδεσης';
  @override
  String get huisCodeInvullen => 'Γράψε τον κωδικό';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Να μην εμφανιστεί ξανά';
  @override
  String get tegelLabel => 'Πότε να ξεκινήσω;';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Δίπλα στη συσκευή';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: ξεκινά γύρω στις $aan, τέλος γύρω στις $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Για την εποχή, αυτή είναι μια καλή μέρα.';
  @override
  String get maandZonMinder =>
      'Είχε λιγότερο ήλιο από ό,τι συνήθως για την εποχή. Έφταιγε ο καιρός, όχι εσύ.';
  @override
  String get maandZonMeer =>
      'Είχε περισσότερο ήλιο από ό,τι συνήθως για την εποχή.';
  @override
  String get maandZonGewoon =>
      'Είχε περίπου όσο ήλιο έχει συνήθως η εποχή.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Η ώρα δεν παίζει μεγάλο ρόλο: έναρξη μεταξύ $van και $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: η ώρα δεν παίζει μεγάλο ρόλο, έναρξη μεταξύ $van και $tot";
  @override
  String get heelGoedMoment => "Πολύ καλή στιγμή";
  @override
  String get goedMoment => "Καλή στιγμή";
  @override
  String get prijsVastZonSchatting =>
      "Οι τιμές για αύριο είναι ήδη γνωστές. Πόσος ήλιος θα έχει είναι ακόμη εκτίμηση.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Τελευταίο αντίγραφο: ${datumEind(datum)} Ελέγχθηκε: το αρχείο διαβάζεται κανονικά.';
  @override
  String get backupNietLeesbaar =>
      'Το νέο αντίγραφο δεν διαβάστηκε σωστά. Τα προηγούμενα αντίγραφά σου μένουν. Η εφαρμογή θα ξαναδοκιμάσει αργότερα.';
  @override
  String verhuisInhoud(int beurten) =>
      'Εγγραφές στο ημερολόγιο αυτού του αρχείου: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Όλα όσα έλεγξε η εφαρμογή';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Δεν έχει ληφθεί ακόμη πρόγνωση.'
      : 'Τελευταία λήψη πρόγνωσης: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Η εφαρμογή υποθέτει:';
  @override
  String aannameChipHoek(int hoek) =>
      'κλίση $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt ανά πάνελ';
  @override
  String get aannameChipsKlopt =>
      'Σωστά';
  @override
  String get aannameChipsHint =>
      'Πάτησε για να το αλλάξεις στις Ρυθμίσεις.';
  @override
  String get snelVragen =>
      'Τώρα ή αργότερα;';
  @override
  String get snelVragenUitleg =>
      'Πόσο ήλιο παίρνεις αν ξεκινήσεις άλλη ώρα.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Ξεκινάς στις $tijd, όπως είναι προγραμματισμένο; Τότε το ${approxPercent(pct)} του ρεύματος έρχεται από τον δικό σου ήλιο.';
  @override
  String snelNu(int pct) =>
      'Ξεκινάς τώρα; Τότε είναι ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Καλύτερα αργότερα; Τότε ξεκίνα το αργότερο στις $tijd. Είναι σχεδόν το ίδιο καλό.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Πρέπει να γίνει μέσα σε $duur; Τότε ξεκίνα στις $tijd. Έτσι το ${approxPercent(pct)} έρχεται από τον δικό σου ήλιο.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Νέα πρόγνωση: η έναρξη είναι τώρα στις $nu (ήταν $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Έκλειψη ηλίου $venster: εδώ η σελήνη καλύπτει έως περίπου ${percent(procent)} του ήλιου. Τα πάνελ σου δίνουν τότε λιγότερο ρεύμα.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Ειδικές ώρες σήμερα';
  @override
  String get specialTitel =>
      'Ειδικές ώρες, μόνο σήμερα';
  @override
  String get specialUitleg =>
      'Σου έστειλε μήνυμα για σήμερα ο προμηθευτής ή ο διαχειριστής του δικτύου; Γράψε τις ώρες εδώ. Η εφαρμογή σχεδιάζει σήμερα γύρω από αυτές. Αύριο φεύγουν.';
  @override
  String get specialLieverNiet =>
      'Καλύτερα χωρίς ρεύμα τότε';
  @override
  String get specialJuist =>
      'Χρήση ρεύματος ακριβώς τότε (δωρεάν ή πολύ φθηνό)';
  @override
  String get specialVan =>
      'Από τι ώρα;';
  @override
  String get specialTot =>
      'Μέχρι τι ώρα;';
  @override
  String get specialFout =>
      'Η ώρα λήξης πρέπει να είναι μετά την ώρα έναρξης.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Ζήτησες να μη χρησιμοποιηθεί ρεύμα σήμερα από τις $from έως τις $to. Η εφαρμογή δεν σχεδιάζει τίποτα τότε.'
      : 'Είπες ότι το ρεύμα σήμερα είναι δωρεάν ή πολύ φθηνό από τις $from έως τις $to. Η εφαρμογή διαλέγει αυτές τις ώρες όταν μπορεί.';
  @override
  String get prijsVanafKnop =>
      'Νέα τιμή από μια ημερομηνία';
  @override
  String get prijsVanafUitleg =>
      'Για παράδειγμα, νέο συμβόλαιο από την 1η Ιανουαρίου. Η μέρα μπορεί και να έχει περάσει. Μέχρι εκείνη τη μέρα η εφαρμογή υπολογίζει με την τωρινή σου τιμή, μετά με τη νέα. Ό,τι εξοικονόμησες τα προηγούμενα χρόνια μετράει με την παλιά τιμή. Όμως ό,τι εξοικονόμησες εκείνη τη χρονιά πριν από εκείνη τη μέρα μετράει τότε με τη νέα τιμή.';
  @override
  String get prijsVanafDag =>
      'Από';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Από $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Η εφαρμογή μένει $min λεπτά μακριά από την αρχή και το τέλος των φθηνών ωρών, αν το πρόγραμμα χωράει ακόμα. Το ρολόι του μετρητή σου μπορεί να αποκλίνει λίγο. Αυτά τα $min λεπτά είναι επιλογή της ίδιας της εφαρμογής.';
  @override
  String margeRandPastNiet(int min) =>
      'Με $min λεπτά απόσταση από την αρχή ή το τέλος των φθηνών ωρών, αυτό το πρόγραμμα δεν χωράει. Γι’ αυτό είναι κοντά στο όριο. Τήρησε λοιπόν αυτή την ώρα ακριβώς.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Υπάρχει δέντρο ή σπίτι μπροστά από τον ήλιο; Διάλεξε μέχρι τι ώρα ή από τι ώρα τα πάνελ σου είναι στη σκιά. Εκείνες τις ώρες η εφαρμογή μετρά μόνο το φως του ουρανού, όχι τον ίδιο τον ήλιο. Η εφαρμογή θυμάται τη μέρα που το διαλέγεις. Τους άλλους μήνες ο ήλιος είναι αλλού· τότε η εφαρμογή υπολογίζει μόνη της την ώρα. Ένα δέντρο που ρίχνει τα φύλλα του δεν ακολουθεί αυτόν τον κανόνα.";
  @override
  String get terugleverGrens =>
      "Ο μετατροπέας σου μπορεί να δίνει στο δίκτυο το πολύ";
  @override
  String get terugleverGrensUitleg =>
      "Κενό = κανένα όριο. Το ξέρει ο διαχειριστής δικτύου ή ο εγκαταστάτης σου. Η εφαρμογή το χρησιμοποιεί μόνο για την ώρα φόρτισης της μπαταρίας σου.";
  @override
  String accuLaadPas(String tijd) =>
      "Άφησε την μπαταρία σου να φορτίσει σήμερα μόνο από τις $tijd περίπου. Τότε θα έχει ακόμα χώρο όταν έχεις περισσότερο ηλιακό ρεύμα από όσο μπορείς να δώσεις στο δίκτυο. Δεν μπορεί κάθε εφαρμογή μπαταρίας να ορίσει ώρα έναρξης.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Άφησε την μπαταρία σου να φορτίσει αύριο μόνο από τις $tijd περίπου. Τότε θα έχει ακόμα χώρο όταν έχεις περισσότερο ηλιακό ρεύμα από όσο μπορείς να δώσεις στο δίκτυο. Δεν μπορεί κάθε εφαρμογή μπαταρίας να ορίσει ώρα έναρξης.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Αν ο ήλιος έρθει όπως αναμένεται, έτσι κρατάς περίπου $kwh\u00A0kWh ήλιου που αλλιώς θα χάνονταν πάνω από το όριο έγχυσης των $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "Το SunMoment δεν έχει ακόμη άδεια να χρησιμοποιεί την κάμερα. Ενεργοποίησε την κάμερα στις ρυθμίσεις του τηλεφώνου σου. Ή επικόλλησε ή πληκτρολόγησε τον κωδικό.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Στη Γερμανία και στο Λουξεμβούργο πληρώνεις και τέλος δικτύου ανά kWh (Netzentgelt). Το βλέπεις στον λογαριασμό σου. Πρόσθεσέ το στο «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "Η εφαρμογή δεν προσθέτει το τέλος δικτύου και το τέλος συστήματος της Energinet. Είναι χωριστά στον λογαριασμό σου. Πρόσθεσέ τα στο «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "Έχεις Norgespris; Τότε διάλεξε «$contractEen». Με το Norgespris η τιμή του ρεύματος είναι ίδια κάθε ώρα.";
  @override
  String get tariefPrijzenGelijk =>
      "Οι τιμές σου είναι ίδιες. Τότε η ώρα δεν αλλάζει τίποτα στον λογαριασμό σου. Καλύτερα διάλεξε «$contractEen».";
  @override
  String get blokGelijk =>
      'Η αρχή και το τέλος είναι ίδια. Διάλεξε άλλη ώρα λήξης.';
  @override
  String get alNetUrenAlEr =>
      "Αυτές οι ώρες υπάρχουν ήδη στη λίστα.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Στρογγυλοποιήθηκε σε ολόκληρα τέταρτα της ώρας: $uren.";
  @override
  String get blokHalf =>
      'Διάλεξε ώρα έναρξης και ώρα λήξης. Αλλιώς αυτό το διάστημα δεν μετράει.';
  @override
  String get prijsAndereOok =>
      'Συμπλήρωσε και την άλλη τιμή.';
  @override
  String contractLiepKop(String datum) =>
      "Το συμβόλαιό σου ίσχυε μέχρι τις $datum. Ισχύουν ακόμα οι φθηνές ώρες και η τιμή σου;";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Με τις ωριαίες τιμές που ξέρει τώρα η εφαρμογή, θα πλήρωνες περίπου $verschil λιγότερα ανά kWh από αυτή τη σταθερή τιμή. Μία ή δύο μέρες λένε λίγα για έναν ολόκληρο χρόνο.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Με τις ωριαίες τιμές που ξέρει τώρα η εφαρμογή, αυτή η σταθερή τιμή θα ήταν περίπου $verschil ανά kWh χαμηλότερη. Μία ή δύο μέρες λένε λίγα για έναν ολόκληρο χρόνο.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Θα το ρυθμίσεις αργότερα; Θα δεις τότε τη σωστή ρύθμιση στην εφαρμογή.';
  @override
  String get gisterenAlGezet => 'Ρύθμισες τον χρονοδιακόπτη ήδη χθες το βράδυ; Άφησέ τον όπως είναι.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Θα το ρυθμίσεις αργότερα; Διάλεξε τη ρύθμιση με την οποία τελειώνει γύρω στις $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: βάλ’ το να ξεκινήσει αύριο γύρω στις $tijd.';
  @override
  String get prijsVanafKosten =>
      'Αλλάζει και η χρέωση έγχυσης; Άλλαξέ την κι αυτή εκείνη τη μέρα.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Η ώρα αλλάζει λίγο τον λογαριασμό σου';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Η αντλία θερμότητάς σου χρησιμοποιεί μόνη της τον ήλιο. Μένει πολύ λίγος για τις συσκευές σου.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "καμία";
  @override
  String stroomkaartGoedkoop(String tijden) => "Φθηνά: $tijden";
  @override
  String get stroomkaartTikHint => "Πάτησε σε μια ώρα για περισσότερα.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Μένουν δωρεάν: οι φθηνές ώρες της ημέρας και, μόλις γίνουν γνωστές οι τιμές, της αυριανής.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag ένας κύκλος μιας συσκευής μπορεί να πάρει ${approxKwh(kwhDag)} δικού σου ήλιου, ${isToday ? 'σήμερα' : 'αύριο'} ${approxKwh(kwhNu)}. Η εφαρμογή λέει «άφησε» μόνο όταν μια επόμενη μέρα δίνει τουλάχιστον $grens\u00A0kWh περισσότερο.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag ένας κύκλος μιας συσκευής μπορεί να πάρει ${approxKwh(kwhDag)} δικού σου ήλιου, ${isToday ? 'σήμερα' : 'αύριο'} ${approxKwh(kwhNu)}. ${isToday ? 'Σήμερα' : 'Αύριο'} δεν υπάρχει καλή ηλιόλουστη στιγμή για τις συσκευές σου· εκείνη τη μέρα μάλλον υπάρχει.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Τα ίδια πάνελ; Τότε η εφαρμογή σβήνει τη σκιά και ό,τι έμαθε για τα πάνελ σου. Τα πάνελ σου${batterij ? ' και η μπαταρία σου' : ''} μένουν.";
  @override
  String get verhuisKoppelVraag =>
      "Έρχονται μαζί σου οι συνδεδεμένες συσκευές;";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Συνδεδεμένες: $namen.\n\nΑν τις παίρνεις μαζί σου, κράτησε τις συνδέσεις. Μένουν πίσω; Τότε η εφαρμογή σταματά να τις διαβάζει και σβήνει τα κλειδιά και τους κωδικούς τους από αυτό το τηλέφωνο. Παίρνεις μόνο μερικές; Κράτησέ τες προς το παρόν και αποσύνδεσε τις υπόλοιπες στο «$plek».";
  @override
  String get verhuisKoppelHoud => "Κράτησε τις συνδέσεις";
  @override
  String get verhuisKoppelWeg => "Σβήσε τις συνδέσεις";
  @override
  String verhuisOokGewist(String namen) => 'Σβήνονται επίσης: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Με «$ja» σβήνονται επίσης: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Διάλεξε έναν αριθμό από $van έως $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Σβήνονται επίσης οι δικές σου τιμές ρεύματος και οι απαντήσεις σου για το συμβόλαιο.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Αυτός ο χρονοδιακόπτης δεν φτάνει πιο μακριά από τη διάρκεια του προγράμματος. Τότε η εφαρμογή σού δίνει μια ώρα για να το ανάψεις εσύ.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Ρύθμισες ξανά την εφαρμογή; Τότε διάλεξε «$bestand». Εκεί είναι τα δεδομένα σου από πριν.";
  @override
  String get backupTelefoonKwijt =>
      "Ο φάκελος είναι σε αυτό το τηλέφωνο; Τότε το αντίγραφο χάνεται αν χαθεί ή χαλάσει το τηλέφωνο. Γι’ αυτό βάζε πότε πότε το αρχείο και κάπου αλλού.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Πρώτα η εφαρμογή βάζει ένα αντίγραφο των τωρινών δεδομένων σου στον φάκελο αντιγράφων ασφαλείας. Το αντίγραφο έχει «voor-overzetten» στο όνομα.";
  @override
  String get verhuisKopieMislukt =>
      "Το αντίγραφο δεν έγινε. Δεν άλλαξε τίποτα. Θέλεις να μεταφέρεις τα δεδομένα παρ’ όλα αυτά; Τότε κλείσε πρώτα το αυτόματο αντίγραφο ασφαλείας.";
  @override
  String get backupVoorOverzetten =>
      "Θέλεις να γυρίσεις σε ό,τι είχες πριν μεταφέρεις ένα αρχείο; Τότε διάλεξε το αρχείο με «voor-overzetten» στο όνομα.";
  @override
  String get backupGemaakt => "Το αντίγραφο ασφαλείας έγινε.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Έχεις ψηφιακό μετρητή και το σετ σου δίνει λιγότερο από $watts\u00A0W; Τότε δεν χρειάζεται να το δηλώσεις. Σε κάθε άλλη περίπτωση, δήλωσέ το στον διαχειριστή του δικτύου.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Δεν βρήκαμε εδώ επίσημο όριο. Η εφαρμογή υπολογίζει με σετ έως $watts\u00A0W.";
  @override
  String get regelStekkerMelden =>
      "Δήλωσε το σετ σου στον διαχειριστή του δικτύου.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Κάτω από $watts\u00A0W και με ψηφιακό μετρητή δεν χρειάζεται να δηλώσεις το σετ σου. Από $watts\u00A0W και πάνω, ή με παλιό μετρητή, δήλωσέ το στον διαχειριστή του δικτύου.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Δες επίσης αν οι φθηνές ώρες κοστίζουν πραγματικά λιγότερο. Σε πολλούς προμηθευτές κοστίζουν το ίδιο.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Χρέωση δικτύου πάνω από την ισχύ αναφοράς σου";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Μετακόμισες. Ίσως έχεις τώρα άλλον διαχειριστή δικτύου.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Μετράει πώς φορτίζει το αυτοκίνητό σου, όχι η παροχή του σπιτιού. Δεν ξέρεις; Διάλεξε τη μονοφασική.";
  @override
  String get ampUitleg =>
      "Το βρίσκεις στην εφαρμογή ή στην πινακίδα του φορτιστή σου. Αν το αυτοκίνητό σου φορτίζει με λιγότερο ρεύμα, διάλεξε αυτό που αντέχει το αυτοκίνητο.";
  @override
  String autoGemeten(String kw) =>
      "Μετρήθηκε από τον φορτιστή σου: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Χρήση";
  @override
  String get autoZelfUitleg =>
      "Η εφαρμογή τότε δεν δίνει ώρες φόρτισης για το αυτοκίνητό σου.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Τότε ρύθμισε το ρεύμα φόρτισης στα $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Η εφαρμογή υπολογίζει προς το παρόν με 1 φάση και ρεύμα φόρτισης $amps\u00A0A. Έχεις 3 φάσεις ή άλλο ρεύμα; Τότε άλλαξέ το στο $where."
      : "Η εφαρμογή υπολογίζει προς το παρόν με 1 φάση και ρεύμα φόρτισης $amps\u00A0A. Φορτίζεις με άλλο ρεύμα; Άλλαξέ το εδώ: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Ψυγείο: kWh τον χρόνο (στην ενεργειακή ετικέτα)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Σωστό; Σε μια μπαταρία γράφει συχνά Ah. $ah\u00A0Ah είναι ${withKwh(kwh12)} στα 12\u00A0V, ${withKwh(kwh24)} στα 24\u00A0V ή ${withKwh(kwh48)} στα 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Είσαι σε ταξίδι; Τότε διάλεξε στις $instellingen → $grpPlaatsPanelen → $grpPlaats πού βρίσκεσαι τώρα. Έλεγξε επίσης αν ο προσανατολισμός των πάνελ σου είναι ακόμα σωστός.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} ανά ημέρα";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Σταθερή κατανάλωση ανά ημέρα, χωρίς μεγάλες συσκευές: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Πέφτει η μπαταρία σου κάτω από το ${percent(pct)} του ωφέλιμου μέρους; Τότε η εφαρμογή λέει ότι εκείνη τη μέρα το ρεύμα είναι λίγο. Αυτή είναι η εφεδρεία σου, σε περίπτωση που η πρόγνωση του καιρού κάνει λάθος.";
  @override
  String get aannameOgStart =>
      "Δεν ξέρει η εφαρμογή πόσο γεμάτη είναι η μπαταρία σου; Τότε υπολογίζει σαν το ωφέλιμο μέρος να είναι μισογεμάτο.";
  @override
  String aannameOgWeg(String kwh) =>
      "Λείπεις; Τότε η εφαρμογή υπολογίζει ${withKwh(kwh)} ανά ημέρα. Αν δεν συμπληρώσεις τίποτα, αυτό είναι το ένα τέταρτο της σταθερής κατανάλωσής σου.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Η τιμή στις φθηνές ώρες είναι υψηλότερη από ό,τι στις ακριβές ώρες. Είναι σωστό;";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Μια συμβουλή μετράει μόλις πατήσεις «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Δεν έχεις ηλιακά πάνελ και η εφαρμογή δεν μπορεί να δείξει τις ωριαίες τιμές σου. Όσο ισχύει αυτό, όλα στην εφαρμογή μένουν δωρεάν.";
  @override
  String get gratisVoorJouProefAl =>
      "Δεν έχεις ηλιακά πάνελ και πληρώνεις την ίδια τιμή όλη μέρα. Τότε δεν υπάρχει τίποτα να ξεκλειδωθεί: όλα στην εφαρμογή μένουν δωρεάν. Αν προστεθούν πάνελ, φθηνές ώρες ή ωριαίες τιμές, δεν ξεκινά νέα δωρεάν δοκιμή. Η προηγούμενη δοκιμή σου ισχύει όπως ήταν.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Αυτό το αρχείο είναι πολύ μεγάλο. Ένα αρχείο του SunMoment είναι πολύ μικρότερο. Διάλεξε το αρχείο που έφτιαξε το παλιό σου τηλέφωνο.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Τοποθεσίες: GeoNames (CC BY 4.0). Καμπύλες κατανάλωσης συσκευών: REFIT, University of Strathclyde (CC BY 4.0). Ηλιακό έτος ανά τοποθεσία: PVGIS, © Ευρωπαϊκή Ένωση. Η εφαρμογή έχει επεξεργαστεί αυτά τα δεδομένα.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Κενό = χωρίς όριο. Ο διαχειριστής του δικτύου ή ο εγκαταστάτης σου το ξέρει. Η εφαρμογή βάζει τότε κατά προτίμηση τις συσκευές που καίνε πολύ ρεύμα στις ώρες που τα πάνελ σου δίνουν περισσότερο από αυτό το όριο.";
  @override
  String get eigenGrens =>
      "Μέγιστη ισχύς της παροχής σου";
  @override
  String get eigenGrensUitleg =>
      "Κενό = χωρίς όριο. Για παράδειγμα η κεντρική ασφάλεια ή η ισχύς στο συμβόλαιό σου. Η εφαρμογή σε προειδοποιεί όταν το πλάνο σου συνολικά ξεπερνά το όριο. Μόνο το αυτοκίνητο παίρνει τότε άλλη ώρα ή μικρότερο ρεύμα φόρτισης· τα υπόλοιπα μένουν όπως είναι. Σε kW: 3 × 25\u00A0A είναι περίπου 17 kW, 1 × 40\u00A0A περίπου 9 kW.";
  @override
  String get eigenGrensIt =>
      "Στην Ιταλία τα περισσότερα σπίτια έχουν 3\u00A0kW· ο μετρητής επιτρέπει τουλάχιστον 10% παραπάνω, περίπου 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Το ένα μετά το άλλο, όχι μαζί: έτσι μένεις πιο εύκολα κάτω από το όριό σου των $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Γύρω στις $tijd το πλάνο σου τραβά συνολικά περίπου $kw. Αυτό είναι περισσότερο από το όριό σου των $grens. Βάλε μία συσκευή αργότερα.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Μαζί: $lijst. Η εφαρμογή προσθέτει μια εκτίμηση για την υπόλοιπη κατανάλωση του σπιτιού.";
  @override
  String get eigenGrensDeAuto => "το αυτοκίνητο";
  @override
  String get eigenGrensDeBoiler => "ο θερμοσίφωνας";
  @override
  String eigenGrensAuto(String pad) =>
      "Φορτίζει τότε το αυτοκίνητο; Διάλεξε μικρότερο ρεύμα φόρτισης ($pad) ή φόρτισε αργότερα.";
  @override
  String get klaarVoor =>
      "Έτοιμο πριν από";
  @override
  String get klaarVoorUitleg =>
      "Πρέπει να τελειώσει εγκαίρως; Τότε η εφαρμογή διαλέγει την καλύτερη στιγμή που τελειώνει πριν από αυτή.";
  @override
  String get klaarVoorGeen =>
      "Χωρίς σταθερή ώρα";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (τέλος έως τις $tijd): περίπου $kwh λιγότερος δικός σου ήλιος απ’ ό,τι την καλύτερη στιγμή.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (τέλος έως τις $tijd): σήμερα αυτό δεν χωράει στις ώρες με ήλιο.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Αύριο ο ήλιος δεν θα γεμίσει την μπαταρία σου. Θέλεις να τη φορτίσεις απόψε στις φθηνές ώρες ($van–$tot); Τότε αρκούν περίπου $lo έως $hi\u00A0kWh. Μόνο εκτίμηση: η εφαρμογή δεν είναι συνδεδεμένη με την μπαταρία σου, δεν ξέρει την πραγματική στάθμη και δεν ελέγχει τίποτα.";
  @override
  String get accuNetDynamisch =>
      "Με τιμές που αλλάζουν κάθε ώρα η εφαρμογή δεν δίνει συμβουλή για φόρτιση της μπαταρίας σου από το δίκτυο απόψε: χρειάζεται σταθερές φθηνές ώρες.";
  @override
  String get accuNetNiet =>
      "Αύριο ο ήλιος γεμίζει την μπαταρία σου. Η φόρτιση από το δίκτυο απόψε δεν χρειάζεται τότε. Μόνο εκτίμηση: η εφαρμογή δεν είναι συνδεδεμένη με την μπαταρία σου, δεν ξέρει την πραγματική στάθμη και δεν ελέγχει τίποτα.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Αύριο ο ήλιος δεν θα γεμίσει την μπαταρία σου. Θέλεις να τη φορτίσεις απόψε στις φθηνές ώρες ($van–$tot); Τότε αρκούν περίπου $lo έως $hi\u00A0kWh. Εκτίμηση από τη στάθμη της συνδεδεμένης μπαταρίας σου τώρα. Η εφαρμογή δεν ελέγχει τίποτα.";
  @override
  String get accuNetNietGemeten =>
      "Αύριο ο ήλιος γεμίζει την μπαταρία σου. Η φόρτιση από το δίκτυο απόψε δεν χρειάζεται τότε. Εκτίμηση από τη στάθμη της συνδεδεμένης μπαταρίας σου τώρα. Η εφαρμογή δεν ελέγχει τίποτα.";
  @override
  String get accuZonderPanelen =>
      "Χωρίς πάνελ, η μπαταρία σου φορτίζει μόνο από το δίκτυο.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Αυτό είναι περίπου $lo έως $hi% της μπαταρίας σου.";
  @override
  String get accuNetPiek =>
      "Φόρτιζε αργά, κατανεμημένα σε αυτές τις ώρες, όχι με πλήρη ισχύ: έτσι η φόρτιση δεν δημιουργεί νέα μηνιαία αιχμή.";
  @override
  String get accuNetGrens =>
      "Φόρτιζε αργά, μοιρασμένα σε αυτές τις ώρες, όχι με πλήρη ισχύ: έτσι το σπίτι σου, μαζί με το αυτοκίνητο και άλλες συσκευές, μένει πιο εύκολα κάτω από το δικό σου όριο.";
  @override
  String get vergelijkMetPanelen =>
      "Με πάνελ, αυτός ο υπολογισμός αφορά μόνο το ρεύμα που παίρνεις από το δίκτυο.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Εδώ ο συμψηφισμός γίνεται ανά χρονική ζώνη: το ηλιακό ρεύμα που στέλνεις στο δίκτυο τη μέρα μετράει συνήθως λιγότερο όταν χρησιμοποιείς ρεύμα το βράδυ. Η ιδιοκατανάλωση τη μέρα λοιπόν συμφέρει.";
  @override
  String get regelPiekPerDag =>
      "Ένα μέρος του τέλους δικτύου σου εξαρτάται από το τέταρτο της ώρας με τη μεγαλύτερη κατανάλωσή σου κάθε μέρα. Αυτές οι ημερήσιες αιχμές προστίθενται σε όλο τον λογαριασμό. Πολλές μεγάλες συσκευές μαζί το ανεβάζουν.";
  @override
  String get regelPiekAfschakelen =>
      "Έχεις συμφωνημένη ισχύ. Αν χρησιμοποιείς περισσότερη ταυτόχρονα, ο μετρητής κόβει το ρεύμα και πρέπει να το ξανανάψεις. Πολλές μεγάλες συσκευές μαζί μπορεί να το ρίξουν.";
  @override
  String get piekNotitieAfschakelen =>
      "Η μία μετά την άλλη, όχι μαζί: έτσι μένεις κάτω από τη συμφωνημένη ισχύ και ο μετρητής δεν κόβει το ρεύμα.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Το συμβόλαιο λήγει";
  @override
  String get contractTotUitleg =>
      "Θα γράψεις την ημερομηνία λήξης; Τότε περίπου έξι εβδομάδες πριν θα δεις μία ήρεμη κάρτα για να ξανακοιτάξεις το συμβόλαιό σου.";
  @override
  String get nietIngevuld =>
      "Δεν συμπληρώθηκε";
  @override
  String contractEindeKop(String datum) =>
      "Το συμβόλαιό σου λήγει στις $datum. Καλή στιγμή να ελέγξεις με την ησυχία σου:";
  @override
  String get contractKijkUren =>
      "αν έχει φθηνές ώρες, και ποιες";
  @override
  String get contractKijkTerug =>
      "πόσο σου κοστίζει ή σου αποδίδει το ρεύμα που στέλνεις στο δίκτυο";
  @override
  String get contractKijkSoort =>
      "σταθερή τιμή ή τιμή ανά ώρα";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Σύγκριση έγχυσης";
  @override
  String get terugVergelijkUitleg =>
      "Τι θα σου απέδιδε το ρεύμα που στέλνεις στο δίκτυο με μια άλλη προσφορά; Γράψε τα ποσά μιας προσφοράς που βρήκες εσύ.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Η αποζημίωσή σου τώρα: $vergoeding ανά kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Η χρέωση έγχυσης τώρα: $kosten ανά kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Η χρέωση έγχυσης ανά έτος (σταθερό ποσό ή κλιμάκιο)";
  @override
  String get terugVergelijkVergoeding =>
      "Αποζημίωση της προσφοράς ανά kWh";
  @override
  String get terugVergelijkKosten =>
      "Χρέωση έγχυσης της προσφοράς ανά kWh (καμία: άφησέ το κενό)";
  @override
  String get terugVergelijkVast =>
      "Χρέωση έγχυσης της προσφοράς ανά έτος, σταθερό ποσό ή κλιμάκιο (καμία: άφησέ το κενό)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Αν στείλεις στο δίκτυο όσο και πέρσι (${withKwh(kwh)}), αυτή η προσφορά σού αποδίδει ${approx(bedrag)} περισσότερα τον χρόνο. Είναι εκτίμηση.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Αν στείλεις στο δίκτυο όσο και πέρσι (${withKwh(kwh)}), το δικό σου συμβόλαιο σού αποδίδει ${approx(bedrag)} περισσότερα τον χρόνο. Είναι εκτίμηση.";
  @override
  String get terugVergelijkNodig =>
      "Γράψε την αποζημίωση της προσφοράς και τις kWh που έδωσες στο δίκτυο πέρσι. Τότε η εφαρμογή συγκρίνει.";
  @override
  String get terugVergelijkEigenNodig =>
      "Γράψε πρώτα τη δική σου αποζημίωση ανά kWh. Τότε η εφαρμογή μπορεί να συγκρίνει.";
  @override
  String get terugVergelijkGrens =>
      "Έτσι υπολογίζουμε: οι kWh σου από πέρσι επί την αποζημίωση μείον τη χρέωση ανά kWh, μείον τη χρέωση ανά έτος. Άλλα κόστη και εκπτώσεις δεν περιλαμβάνονται.";
  @override
  String get terugVergelijkUurprijs =>
      "Για ό,τι δίνεις στο δίκτυο παίρνεις την τιμή της ώρας. Γι’ αυτό η εφαρμογή δεν μπορεί να το συγκρίνει με σταθερή αποζημίωση.";
  @override
  String get slimStekkerKopieer =>
      "Αντιγραφή ωρών για έξυπνη πρίζα";
  @override
  String get slimStekkerUitleg =>
      "Απλό κείμενο για την εφαρμογή της πρίζας ή του αυτοκινήτου. Τίποτα δεν συνδέεται ούτε αποστέλλεται.";
  @override
  String slimStekkerAuto(String venster) =>
      "Φόρτιση αυτοκινήτου: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Αντιγράφηκε. Επικόλλησέ το στην εφαρμογή της πρίζας ή του αυτοκινήτου.";
  @override
  String get machineNotitie =>
      "Σημείωση στη συσκευή";
  @override
  String get machineNotitieUitleg =>
      "Μία γραμμή που βλέπεις δίπλα στη συσκευή, για παράδειγμα: διάλεξε το πρόγραμμα Eco 40.";
  @override
  String get systeemTitel =>
      "Το σύστημά σου";
  @override
  String get systeemUitleg =>
      "Για αργότερα: ποιος το εγκατέστησε και ως πότε ισχύει η εγγύηση. Όλα μπορούν να μείνουν κενά. Μπαίνει στο αντίγραφο ασφαλείας σου.";
  @override
  String get systeemInstallateur =>
      "Εγκαταστάτης";
  @override
  String get systeemGeplaatst =>
      "Εγκατάσταση στις";
  @override
  String get systeemGarantie =>
      "Εγγύηση έως";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Στάθμη: ${percent(pct)} ($moment). Η εφαρμογή υπολογίζει από εκεί.";
  @override
  String get boilerOpwarmUren =>
      'Χρόνος ζεστάματος (από κρύο)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Πηγή: MeteoSwiss (ICON-CH), CC BY 4.0, με τροποποιήσεις";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Γεννήτρια: δεν χρειάζεται ${isToday ? 'σήμερα' : 'αύριο'}. Ο ήλιος γεμίζει την μπαταρία έτσι κι αλλιώς.";
  @override
  String ogWeerVoor(String plaats) =>
      "Ο καιρός είναι για: $plaats. Είσαι κάπου αλλού; Διάλεξε τον τόπο ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Περισσότερα από $max; Διάλεξε $max. Στο $pad βάζεις τα υπόλοιπα ως δεύτερη πλευρά της στέγης.";
  @override
  String get aannamePanelenGeschat =>
      "Ο αριθμός των πάνελ είναι εκτίμηση: στη ρύθμιση δεν τον ήξερες ακόμη.";
  @override
  String get accuStandHuisUitleg =>
      "Δες στην εφαρμογή της μπαταρίας ή του μετατροπέα σου. Γράψε το ποσοστό που δείχνει.";
  @override
  String get allInZonderNettarief =>
      "Σε αυτό προστίθεται το τέλος δικτύου του διαχειριστή σου. Η εφαρμογή το υπολογίζει.";
  @override
  String frAchtUren(String duur) =>
      "Στη Γαλλία ένας μετρητής με φθηνές ώρες έχει 8 φθηνές ώρες την ημέρα. Έβαλες ${datumEind(duur)} Λείπει κάποιο διάστημα, για παράδειγμα το απόγευμα;";
  @override
  String totaalBeurten(int runs) =>
      '$runs× με δικό σου ήλιο';
  @override
  String get hetHelePlan =>
      "Όλο το πλάνο";
  @override
  String get gebruiktAanname =>
      "Είναι μια συνηθισμένη χρήση: η εφαρμογή υποθέτει αυτή την κατανάλωση.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: για την εφαρμογή ένα πρόγραμμα διαρκεί ${datumEind(duur)}";
  @override
  String get timerAndersKop =>
      "Δεν ταιριάζει ακριβώς;";
  @override
  String timerAndersUitleg(String geen) =>
      "Το μηχάνημά σου ορίζει μόνο ώρα έναρξης, π.χ. έναρξη στις 10:00; Διάλεξε τότε «$geen» και βάλε την ώρα εσύ. Η εφαρμογή σχεδιάζει τότε μόνο τις μέρες που είναι κάποιος σπίτι. Ο χρονοδιακόπτης δεν πάει τόσο λίγο όσο λέει η εφαρμογή; Βάλε τότε το μηχάνημα μπροστά εκείνη τη στιγμή.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Η μπαταρία πρίζας σου δεν γεμίζει: ο ήλιος σου βάζει μέσα ${approxKwh(kwh)}. Ό,τι βάζεις τη μέρα έρχεται κατευθείαν από τα πάνελ σου.";
  @override
  String kaartSluitenVan(String titel) =>
      "Κλείσιμο: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Υπολογίζεται ως $bedrag ανά kWh.";
  @override
  String get ogGeneratorOok =>
      "Φορτίζεις από ρεύμα ξηράς ή ενώ οδηγείς; Βάλε εδώ αυτές τις ώρες και τα kW.";
  @override
  String get ecoDuurtLanger =>
      "Διαρκεί όμως περισσότερο.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (τέλος έως τις $tijd): κοστίζει περισσότερο από τη φθηνότερη στιγμή.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (τέλος έως τις $tijd): δεν χωράει. Χωρίς αυτή την ώρα λήξης θα υπήρχε μια στιγμή.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Δεν ενημερώθηκε: το σπίτι αυτής της σύνδεσης διαγράφηκε, οπότε η εφαρμογή δεν μοιράζεται πια τίποτα. Για να μοιράζεσαι ξανά, πάτησε «$huisOntkoppelen». Μετά ζήτα τον κωδικό από τον άλλο και πάτησε «$huisHebCode».';
  @override
  String get huisCodeLabel =>
      'Κωδικός σύνδεσης. Χρησιμοποίησε Αντιγραφή ή Κοινοποίηση.';
  @override
  String get uitnodigingUitleg =>
      'Στείλε αυτόν τον κωδικό στο νέο τηλέφωνο ή άφησέ το να σαρώσει τον κωδικό QR. Το τηλέφωνο θα δείξει τότε έναν αριθμό· πάτησε εδώ τον ίδιο αριθμό. Μόνο τότε συνδέεται.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Ισχύει έως τις $tijd, για ένα τηλέφωνο.';
  @override
  String get uitnodigingGeldig =>
      'Ο κωδικός λειτουργεί μία φορά, για 10 λεπτά.';
  @override
  String get uitnodigingMaken =>
      'Δημιουργία πρόσκλησης…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Δεν υπάρχει σύνδεση με τον διακομιστή σύνδεσης. Δοκίμασε ξανά.';
  @override
  String uitnodigingVerzoek(String naam) =>
      'Το $naam θέλει να συνδεθεί. Ποιος αριθμός φαίνεται σε εκείνο το τηλέφωνο;';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Ένα τηλέφωνο θέλει να συνδεθεί. Ποιος αριθμός φαίνεται σε εκείνο το τηλέφωνο;';
  @override
  String get uitnodigingWeigerKnop =>
      'Δεν το ξέρω, απόρριψη';
  @override
  String get uitnodigingGeweigerd =>
      'Απορρίφθηκε. Δεν κοινοποιήθηκε τίποτα.';
  @override
  String get uitnodigingKlaar =>
      'Συνδέθηκε. Μοιράζεστε τώρα τα δεδομένα του σπιτιού.';
  @override
  String get uitnodigingMislukt =>
      'Η σύνδεση απέτυχε. Δεν κοινοποιήθηκε τίποτα· φτιάξε νέο κωδικό.';
  @override
  String get uitnodigingFoutGetal =>
      'Ο αριθμός ήταν λάθος. Δεν κοινοποιήθηκε τίποτα· φτιάξε νέο κωδικό.';
  @override
  String get uitnodigingTeVeel =>
      'Δύο τηλέφωνα χρησιμοποίησαν αυτόν τον κωδικό. Για ασφάλεια σταμάτησε· δεν κοινοποιήθηκε τίποτα.';
  @override
  String get uitnodigingVerlopen =>
      'Αυτός ο κωδικός έληξε. Δεν κοινοποιήθηκε τίποτα.';
  @override
  String get uitnodigingNieuw =>
      'Νέος κωδικός';
  @override
  String get uitnodigingGetalTitel =>
      'Πάτησε αυτόν τον αριθμό στο τηλέφωνο που είναι ήδη συνδεδεμένο';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Πάτησε τον αριθμό $getal στο τηλέφωνο που είναι ήδη συνδεδεμένο.';
  @override
  String get uitnodigingWachten =>
      'Αναμονή για το άλλο τηλέφωνο…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Αναμονή: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Αυτός ο κωδικός δεν λειτουργεί πια. Ζήτησε νέο.';
  @override
  String get hOntkoppeld =>
      'Αποσυνδέθηκε. Αυτό το τηλέφωνο δεν μοιράζεται πλέον τίποτα.';
  @override
  String get hOntkoppeldLater =>
      'Αποσυνδέθηκε. Ο διακομιστής θα ενημερωθεί μόλις υπάρξει ξανά σύνδεση.';
  @override
  String get hTeVaakGeprobeerd =>
      'Πάρα πολλές προσπάθειες σύνδεσης από αυτό το δίκτυο την τελευταία ώρα. Δοκίμασε ξανά σε μία ώρα.';
  @override
  String hTeVaakOver(int m) =>
      'Πάρα πολλές προσπάθειες σύνδεσης από αυτό το δίκτυο την τελευταία ώρα. Δοκίμασε ξανά σε ${_plural(m, one: '1 λεπτό', other: '$m λεπτά')}.';
  @override
  String get hScanGeenCode =>
      'Αυτός ο κωδικός QR δεν είναι κωδικός σύνδεσης. Στρέψε την κάμερα στον κωδικό QR στο άλλο τηλέφωνο.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Εξακολουθεί να μη διαβάζεται. Επανάφερε το αντίγραφο ασφαλείας ή ρύθμισε την εφαρμογή από την αρχή.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Πάρε μαζί και τα κλειδιά των συσκευών (κρυπτογραφημένα)";
  @override
  String get backupSleutelsUitleg =>
      "Έτσι δεν χρειάζεται να συνδέσεις ξανά τις συσκευές σου σε νέο τηλέφωνο. Τα κλειδιά μπαίνουν κρυπτογραφημένα στο αρχείο σου, με μια φράση πρόσβασης που ξέρεις μόνο εσύ.";
  @override
  String get backupSleutelsKies =>
      "Διάλεξε φράση πρόσβασης";
  @override
  String get backupSleutelsWaarschuwing =>
      "Χρησιμοποίησε τουλάχιστον 10 χαρακτήρες. Χωρίς αυτή τη φράση πρόσβασης δεν μπορείς να επαναφέρεις τα κλειδιά. Δεν μπορούμε να σε βοηθήσουμε σε αυτό. Γράψ’ τη σε ασφαλές μέρος.";
  @override
  String get backupSleutelsVeld =>
      "Φράση πρόσβασης";
  @override
  String get backupSleutelsNogEens =>
      "Φράση πρόσβασης ξανά";
  @override
  String get backupSleutelsTeKort =>
      "Χρησιμοποίησε τουλάχιστον 10 χαρακτήρες.";
  @override
  String get backupSleutelsNietGelijk =>
      "Οι δύο φράσεις πρόσβασης δεν είναι ίδιες.";
  @override
  String get backupSleutelsAan =>
      "Ενεργοποίηση";
  @override
  String get backupSleutelsTerugVraag =>
      "Επαναφορά των κλειδιών των συσκευών;";
  @override
  String get backupSleutelsTerugUitleg =>
      "Σε αυτό το αρχείο είναι τα κλειδιά των συσκευών σου, κρυπτογραφημένα. Γράψε τη φράση πρόσβασης για να τα επαναφέρεις. Το παραλείπεις; Τότε συνδέεις ξανά τις συσκευές σου.";
  @override
  String get backupSleutelsFout =>
      "Αυτή η φράση πρόσβασης δεν είναι σωστή. Δοκίμασε ξανά.";
  @override
  String get backupSleutelsOverslaan =>
      "Παράλειψη";
  @override
  String get backupSleutelsKlaar =>
      "Τα κλειδιά των συσκευών σου επανήλθαν.";
  @override
  String get backupSleutelsMislukt =>
      "Η επαναφορά δεν πέτυχε. Σύνδεσε ξανά τις συσκευές σου.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Συνδέσου ξανά σε αυτές τις συσκευές: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "Τα κλειδιά των συσκευών σου δεν μπόρεσαν να μπουν στο αρχείο αυτή τη φορά. Δοκίμασε ξανά αργότερα.";
  @override
  String get backupMetSleutels =>
      "Με τα κλειδιά των συσκευών σου, κρυπτογραφημένα.";
  @override
  String get backupZonderSleutels =>
      "Χωρίς κλειδιά των συσκευών. Φτιάξε νέο αντίγραφο.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Χρησιμοποίησε περισσότερους διαφορετικούς χαρακτήρες.";
  @override
  String get backupSleutelsToon =>
      "Εμφάνιση φράσης πρόσβασης";
  @override
  String get backupSleutelsVerberg =>
      "Απόκρυψη φράσης πρόσβασης";
  @override
  String get backupSleutelsOokHier =>
      "Πάρε τα μαζί και σε αυτό το τηλέφωνο";
  @override
  String backupSleutelsDatum(String datum) =>
      "Αυτό το αρχείο είναι από ${_lidwoordDatum(datumEind(datum))} Χρησιμοποίησε τη φράση πρόσβασης που είχες τότε.";
  @override
  String get backupSleutelsInloggen =>
      "Κάποιες συνδέσεις μπορεί να ζητήσουν ξανά να συνδεθείς.";
  @override
  String get backupSleutelsUitMelding =>
      "Τα νέα αντίγραφα δεν έχουν πια κλειδιά των συσκευών. Τα παλαιότερα αρχεία τα έχουν ακόμη, κρυπτογραφημένα.";
  @override
  String get backupSleutelsVoorstel =>
      "Στα πεδία παρακάτω υπάρχει ήδη μια ισχυρή φράση πρόσβασης για σένα: πέντε τυχαίες αγγλικές λέξεις. Γράψ’ την κάπου ή κράτησέ την στον διαχειριστή κωδικών σου. Μπορείς επίσης να γράψεις τη δική σου.";
  @override
  String get backupSleutelsAndere =>
      "Άλλη φράση πρόσβασης";
  @override
  String get backupSleutelsGekopieerd =>
      "Η φράση πρόσβασης αντιγράφηκε. Φύλαξέ την σε ασφαλές μέρος.";
  @override
  String get backupSleutelsTeZwak =>
      "Αυτή η φράση πρόσβασης μαντεύεται πολύ εύκολα. Κάν’ την μεγαλύτερη με λέξεις που δεν σχετίζονται μεταξύ τους ή χρησιμοποίησε την προτεινόμενη.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Η λίστα με τους κανόνες που αποσύρθηκαν έληξε στις $datum. Η εφαρμογή τη χρησιμοποιεί ακόμα, αλλά δεν μπόρεσε να πάρει νεότερη.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Σύνδεση ξανά";
  @override
  String get verhuisSleutelsInBestand =>
      "Σε αυτό το αρχείο είναι τα κλειδιά των συσκευών σου, κρυπτογραφημένα. Έχε τη φράση πρόσβασης κοντά σου.";
  @override
  String get nieuweTelefoonSleutels =>
      "Επαναφορά κλειδιών των συσκευών";
  @override
  String get huisMetingenDelenAan =>
      "Κοινοποίηση των μετρήσεών μου στο νοικοκυριό";
  @override
  String get uitnodigingGastMislukt =>
      "Αυτό το τηλέφωνο δεν μπόρεσε να αποθηκεύσει τη σύνδεση. Ζήτα νέο κωδικό.";
  @override
  String get uitnodigingWachtOvername =>
      "Αναμονή να το παραλάβει το άλλο τηλέφωνο…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Το άλλο τηλέφωνο δεν το παρέλαβε. Φτιάξε νέο κωδικό.";
  @override
  String get uitnodigingGeenGetal =>
      "Δεν βλέπεις αριθμό στο νέο τηλέφωνο; Τότε πάτησε «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Δεν υπάρχει σύνδεση. Συνεχίζουμε να προσπαθούμε.";
  @override
  String get huisUitlegPrijs =>
      "Σύνδεσε τα τηλέφωνα του σπιτιού σου. Τότε βλέπεις τι έχει ήδη ξεκινήσει κάποιος άλλος. Όλα είναι κρυπτογραφημένα· εμείς δεν μπορούμε να τα διαβάσουμε.";
  @override
  String get huisAlleenZonPrijs =>
      "Το υπόλοιπο νοικοκυριό βλέπει τι έβαλες σήμερα ή χθες και πότε, καθώς και το «$alGedaan». Όσα γλιτώνεις μετράνε μόνο στο δικό σου τηλέφωνο. Το «$vandaagNiet» μένει δικό σου.";
  @override
  String get uitnodigingNieuweApp =>
      "Δεν έχεις ακόμα το SunMoment στο τηλέφωνό σου; Εγκατάστησε την εφαρμογή, πάτησε «$alElders» στην πρώτη οθόνη και επικόλλησε τον κωδικό.";
  @override
  String get uitnodigingEerstApp =>
      "Το άλλο τηλέφωνο δεν έχει ακόμα το SunMoment; Εγκατάστησε πρώτα εκεί την εφαρμογή. Ο κωδικός λειτουργεί μόνο για 10 λεπτά.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Συνολικά περίπου $totaal\u00A0kWp ($wp ανά πάνελ)";
  @override
  String get iOntkoppelenMislukt =>
      "Η αποσύνδεση δεν πέτυχε. Δοκίμασε ξανά.";
  @override
  String get iOostEnWest =>
      "Ανατολικά και δυτικά";
  @override
  String iRichtingGeschat(String richting) =>
      "Μέχρι να το μάθεις, η εφαρμογή υπολογίζει με την πιο ηλιόλουστη πλευρά: $richting.";
  @override
  String get iKwpWeetIk =>
      "Ξέρω τη συνολική ισχύ (kWp)";
  @override
  String get iKwpVeld =>
      "Συνολική ισχύς";
  @override
  String get iKwpUitleg =>
      "Υπάρχει στην προσφορά ή στην εφαρμογή του μετατροπέα. Η εφαρμογή υπολογίζει τον αριθμό των πάνελ.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: αν χρειάζεται, καλύτερα στις $tijd";
  @override
  String get lVoorDeZon =>
      "Πριν από τις ώρες με ήλιο, ώστε ο ήλιος να μείνει για το στεγνωτήριο.";
  @override
  String get bwZonEnPrijs =>
      "Επιλέχθηκε με βάση τον ήλιο και την τιμή του ρεύματος.";
  @override
  String get sJaarBedragFout =>
      "Γράψε ένα ποσό ανά έτος, με κόμμα ή τελεία.";
  @override
  String get sGetalGroterDanNul =>
      "Γράψε έναν αριθμό μεγαλύτερο από 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Χωρίς ήλιο το σπίτι σου χρησιμοποιεί $avondKw\u00A0kW το βράδυ (δικός σου αριθμός) και $nachtKw\u00A0kW τη νύχτα (επιλογή της εφαρμογής).${warmtepompKw == null ? '' : " Η αντλία θερμότητας μετράει και μετά τη δύση του ήλιου: περίπου $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Σύμφωνα με αυτό που συμπλήρωσες, από ό,τι μπαίνει βγαίνει ξανά το ${percent(pct)}. Με αυτό υπολογίζει η εφαρμογή.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Μπαταρία $nu στην τελευταία μέτρηση ($tijd), χαμηλότερη $laag, υψηλότερη $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Μετρήθηκε όσο η εφαρμογή ήταν ανοιχτή, εδώ ή στο τηλέφωνο κάποιου από το νοικοκυριό.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Ξεκίνησε στις $aan · τέλος γύρω στις $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Ξεκίνησε στις $aan · τελείωσε';
  @override
  String get akAllesKlaar =>
      'Όλα τελείωσαν.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "Το SunMoment είναι μια ανεξάρτητη εφαρμογή της Gala Apps. Οι κατασκευαστές που αναφέρονται δεν έφτιαξαν, δεν δοκίμασαν και δεν ενέκριναν την εφαρμογή και δεν δίνουν βοήθεια γι’ αυτήν. Τα εμπορικά σήματα ανήκουν στους κατόχους τους και αναφέρονται εδώ μόνο για να πουν ποια συσκευή μπορείς να διαβάσεις.";
  @override
  String get koppelAlleenEigen =>
      "Σύνδεσε μόνο μια συσκευή που είναι δική σου ή που επιτρέπεται να διαχειρίζεσαι. Αν ανήκει στον ιδιοκτήτη του σπιτιού ή σε κάποιον άλλο, ρώτα πρώτα. Μην παρακάμπτεις ποτέ κωδικό ή άλλη προστασία.";
  @override
  String get koppelGevorderden =>
      "Για προχωρημένους";
  @override
  String get koppelGevorderdenUitleg =>
      "Αυτές οι συσκευές διαβάζονται μέσω Modbus ή άλλης διεπαφής χωρίς κωδικό. Την ενεργοποιείς εσύ ή ο εγκαταστάτης σου. Διάβασε πρώτα την προειδοποίηση.";
  @override
  String get koppelOpenWaarschuwing =>
      "Διάβασε αυτό πριν ενεργοποιήσεις αυτή τη διεπαφή. Δεν έχει κωδικό. Όσο είναι ενεργή, κάθε συσκευή στο οικιακό σου δίκτυο, ακόμα και ενός επισκέπτη ή μια μολυσμένη συσκευή, μπορεί να διαβάσει τη συσκευή σου και μερικές φορές και να την ελέγξει. Μην ανοίξεις στο router θύρα προς αυτή τη συσκευή. Απενεργοποίησε ξανά τη διεπαφή όταν δεν χρησιμοποιείς πια τη σύνδεση: η αποσύνδεση στο SunMoment δεν το κάνει. Έχεις αμφιβολίες; Άφησέ την ανενεργή· η εφαρμογή λειτουργεί και χωρίς σύνδεση.";
  @override
  String get koppelOpenUit =>
      "Απενεργοποίησε ξανά τη διεπαφή στη συσκευή σου όταν δεν τη χρησιμοποιείς πια.";
  @override
  String get koppelNieuwLabel =>
      "Η σύνδεση είναι νέα και ακόμα λίγο δοκιμασμένη. Η δοκιμή δείχνει αμέσως αν λειτουργεί σε σένα.";
  @override
  String get koppelNieuwUitleg =>
      "Αυτή η σύνδεση φτιάχτηκε με βάση την τεκμηρίωση του κατασκευαστή, αλλά δεν έχει επιβεβαιωθεί ακόμα από αναφορά δοκιμής σε πραγματική συσκευή· η δοκιμή παρακάτω δείχνει αμέσως αν λειτουργεί σε σένα.";
  @override
  String get koppelGarantieAlgemeen =>
      "Η εφαρμογή μόνο διαβάζει μετρήσεις και δεν στέλνει ρυθμίσεις στη συσκευή σου. Για την εγγύηση ευθύνεται ο κατασκευαστής· αν έχεις αμφιβολίες, δες τους όρους εγγύησής σου.";
  @override
  String get koppelGarantieMaker =>
      "Η εφαρμογή μόνο διαβάζει· αν έχεις αμφιβολίες, δες τους όρους εγγύησής σου.";
  @override
  String get koppelGarantieBosch =>
      "Η εφαρμογή δημιουργεί μία φορά ένα κλειδί πρόσβασης στην πύλη σου και δεν στέλνει άλλες ρυθμίσεις. Η αποσύνδεση δεν αφαιρεί αυτό το κλειδί από την πύλη. Αν έχεις αμφιβολίες, δες τους όρους εγγύησής σου.";
  @override
  String get koppelGarantieKostal =>
      "Η KOSTAL γράφει ότι κάθε ακατάλληλη χρήση τερματίζει την εγγύηση.";
  @override
  String get koppelGarantieAnker =>
      "Η Anker γράφει ότι η λανθασμένη χρήση μπορεί να επηρεάσει την εγγύηση ή να προκαλέσει ζημιά στη συσκευή.";
  @override
  String get koppelGarantieVictron =>
      "Η Victron παρέχει το Modbus TCP ως έχει, δωρεάν και χωρίς εγγύηση.";
  @override
  String get koppelGarantieFritz =>
      "Η AVM δεν δίνει εγγύηση για αυτή τη διεπαφή και μπορεί να την αλλάξει χωρίς προειδοποίηση.";
  @override
  String get koppelGarantieSunStrong =>
      "Η SunStrong γράφει ότι χρησιμοποιείς αυτή τη διεπαφή με δική σου ευθύνη και ότι η SunStrong δεν αναλαμβάνει καμία ευθύνη.";
  @override
  String get koppelGarantieHomevolt =>
      "Η Tibber γράφει ότι δεν εγγυάται σταθερότητα, υποστήριξη ή συμβατότητα για δικές σου ενσωματώσεις σαν αυτή.";
  @override
  String get koppelGarantieOpenDtu =>
      "Το OpenDTU γράφει ότι χρησιμοποιείς αυτή τη διεπαφή με δική σου ευθύνη και ότι μπορεί να αλλάξει.";
  @override
  String get vKoppelDruk =>
      "Η συσκευή απαντά, αλλά τώρα δεν δίνει δεδομένα. Ίσως μόλις ξεκινά. Δοκίμασε ξανά σε ένα λεπτό.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Ο διακομιστής της $merk ζητά από την εφαρμογή να περιμένει. Δοκίμασε ξανά σε ένα τέταρτο.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Ο διακομιστής της $merk δίνει σφάλμα αυτή τη στιγμή. Δεν μπορείς να κάνεις κάτι γι’ αυτό. Δοκίμασε ξανά αργότερα.";
  @override
  String get vKoppelKaartOnbekend =>
      "Η συσκευή δίνει μια απάντηση που η εφαρμογή δεν γνωρίζει. Πάτησε εδώ για να τη δοκιμάσεις ξανά.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Αυτή δεν είναι η κύρια μονάδα του συστήματος EcoFlow σου. Γράψε τη διεύθυνση IP της κύριας μονάδας.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Το FRITZ!Box σου απαντά, αλλά τώρα δεν βλέπει κανένα FRITZ!Smart Energy 250. Είναι αναμμένο και δηλωμένο στο FRITZ!Box σου;";
  @override
  String get vKoppelGeenVerseMeting =>
      "Η συσκευή απαντά, αλλά τώρα δεν έχει πρόσφατη μέτρηση. Δες στην εφαρμογή της συσκευής αν μετρά ακόμη.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Ημέρες που μέτρησαν: $n από $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Τα πάνελ σου δίνουν περίπου ${percent(pct)} όσων περιμένει η εφαρμογή. Αυτό είναι ασυνήθιστα πολύ. Είναι σωστά ο αριθμός των πάνελ και η ισχύς ανά πάνελ;";
  @override
  String get vWaakhondGrens =>
      "Έχεις δηλώσει όριο για το πόσο μπορείς να δίνεις στο δίκτυο. Τις ηλιόλουστες μέρες το όριο αυτό μπορεί να φρενάρει τα πάνελ σου. Τότε η μικρότερη παραγωγή είναι φυσιολογική.";
  @override
  String get vCsvLeeg =>
      "Δεν υπάρχουν ακόμη χρήσεις στο ημερολόγιό σου. Άρα δεν υπάρχει ακόμη κάτι για κοινοποίηση.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Ανά μήνα';
  @override
  String get perMaandTelefoon =>
      'Αυτοί είναι οι κύκλοι αυτού του τηλεφώνου.';
  @override
  String perMaandEerder(String sinds) =>
      'Για παλιότερους κύκλους η εφαρμογή δεν ξέρει πια τον μήνα. Μετράνε όμως στο «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'Πρώτος κύκλος: $maand';
  @override
  String get balkonOvernemen =>
      'Έχω αυτό το σετ';
  @override
  String get balkonOvernemenUitleg =>
      'Τότε η εφαρμογή προγραμματίζει τις συσκευές σου με τον ήλιο αυτού του σετ.';
  @override
  String klokVerzetOp(String datum) =>
      'Στις $datum αλλάζει η ώρα. Κοίτα ξανά εδώ τότε: η ώρα μπορεί να είναι άλλη.';
  @override
  String meldTijdTip(String tijd) =>
      'Συνήθως ξεκινάς τις συσκευές γύρω στις $tijd. Η ειδοποίηση μπορεί να έρχεται λίγο πριν.';
  @override
  String meldTijdZet(String tijd) =>
      'Βάλε την ειδοποίηση στις $tijd';
  @override
  String get nachtMeten =>
      'Υπολόγισέ το με τον μετρητή ρεύματος';
  @override
  String get nachtMetenUitleg =>
      'Διάβασε τον μετρητή όταν πας για ύπνο και όταν σηκώνεσαι, με τα ψηφία μετά την υποδιαστολή. Εκείνες τις ώρες μη βάλεις πλυντήριο ρούχων ή πιάτων και μη φορτίσεις αυτοκίνητο. Έχει δύο ενδείξεις; Πρόσθεσέ τες.';
  @override
  String get nachtStandAvond =>
      'Ένδειξη πριν τον ύπνο';
  @override
  String get nachtStandOchtend =>
      'Ένδειξη το πρωί';
  @override
  String get nachtUren =>
      'Ώρες ενδιάμεσα';
  @override
  String nachtUitkomst(String watt) =>
      'Το σπίτι σου καταναλώνει τότε περίπου $watt.';
  @override
  String get nachtKanNiet =>
      'Αυτό δεν μπορεί να είναι σωστό. Έλεγξε ξανά τις ενδείξεις και τις ώρες.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Γι’ αυτό ξεκινά γύρω στις $echt και όχι την καλύτερη στιγμή, γύρω στις $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Αν ρυθμίσεις τον χρονοδιακόπτη στις $tijd, ξεκινά την καλύτερη στιγμή.";
  @override
  String aiMorgenAan(String tijd) =>
      'Άναψέ το αύριο στις $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Σήμερα δεν υπάρχει κατάλληλη ώρα για: $namen.' : 'Αύριο δεν υπάρχει κατάλληλη ώρα για: $namen.'} Δεν θέλεις να προγραμματίζεται τίποτα από τις $van έως τις $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: σήμερα από την μπαταρία σου, από τις $tijd" : "$name: αύριο από την μπαταρία σου, από τις $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Τώρα περισσεύουν $kw\u00A0kW, αρκετά για: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Οι τιμές ανά ώρα εδώ είναι πρόβλεψη (τελευταία ενημέρωση: $tijd). Δεν υπάρχει νεότερη τώρα, οπότε οι τιμές μπορεί να διαφέρουν.";
  @override
  String backupLogBestand(String bestand) =>
      "Λείπουν παλαιότερες εγγραφές; Τότε διάλεξε «$bestand». Είναι από πριν χαλάσει το ημερολόγιο.";
  @override
  String get logBeschadigd =>
      "Ένα μέρος του ημερολογίου σου ήταν κατεστραμμένο και δεν μπορούσε να διαβαστεί. Γι’ αυτό μπορεί να λείπουν εδώ παλαιότερες εγγραφές. Από εδώ και πέρα η εφαρμογή συνεχίζει να μετρά κανονικά.";
  @override
  String get opbrengstTitelDag =>
      "Γράψε την παραγωγή των πάνελ σου";
  @override
  String get opbrengstVraagDag =>
      "Πόσες kWh δείχνει η εφαρμογή του μετατροπέα σου για αυτή τη μέρα;";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Η εφαρμογή περίμενε εκείνη τη μέρα $verwacht. Είναι μεγάλη διαφορά. Είναι σωστά ο αριθμός και η μέρα; Τότε πάτησε άλλη μία φορά «$knop».";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Η εφαρμογή περιμένει τώρα ${percent(pct)} λιγότερο. Αυτό οφείλεται στις απαντήσεις σου στο «$vraag»."
      : "Η εφαρμογή περιμένει τώρα ${percent(pct)} περισσότερο. Αυτό οφείλεται στις απαντήσεις σου στο «$vraag».";
  @override
  String get tipLijnLijst =>
      "Μια ζεστή, ηλιόλουστη μέρα άπλωσε τα ρούχα έξω αντί για το στεγνωτήριο.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Τις ώρες που μετρήθηκαν, η εφαρμογή περίμενε $kwh ήλιο.";
  @override
  String csvBereik(int dagen) =>
      "Το αρχείο περιέχει τους κύκλους σου των τελευταίων $dagen ημερών.";
  @override
  String bespaardBekend(String bedrag) =>
      "Εξοικονόμηση στους κύκλους με γνωστή τιμή: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Σταθερές ώρες χωρίς ρεύμα';
  @override
  String get stroomuitvalHint =>
      'Κόβεται το ρεύμα με πρόγραμμα; Συμπλήρωσε τις ώρες.';
  @override
  String get stroomuitvalUitleg =>
      'Κόβεται το ρεύμα σε εσένα με πρόγραμμα; Συμπλήρωσε εδώ αυτές τις ώρες. Η εφαρμογή τότε δεν προγραμματίζει τίποτα σε αυτές, ούτε στο τέταρτο πριν και μετά. Αλλάζει το πρόγραμμα; Άλλαξέ το εδώ, γιατί η εφαρμογή δεν το βρίσκει μόνη της.';
  @override
  String get stroomuitvalDagen =>
      'Ποιες μέρες;';
  @override
  String get stroomuitvalNacht =>
      'Συνεχίζεται μετά τα μεσάνυχτα; Τότε διάλεξε τη μέρα που αρχίζει.';
  @override
  String get stroomuitvalGeenDag =>
      'Διάλεξε τουλάχιστον μία μέρα.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: το ρεύμα κόβεται πριν από την έναρξη. Ο χρονοδιακόπτης μπορεί να χάσει τη ρύθμισή του. Καλύτερα ρύθμισέ τον μετά τις $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Σύμφωνα με το πρόγραμμά σου, τις ηλιόλουστες ώρες δεν έχει ρεύμα ($uren). Γι’ αυτό η εφαρμογή δεν προγραμματίζει τίποτα τότε.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Δεν υπάρχει στιγμή σήμερα για: $namen. Η εφαρμογή δεν προγραμματίζει τίποτα στις ώρες σου χωρίς ρεύμα ($uren).'
          : 'Δεν υπάρχει στιγμή αύριο για: $namen. Η εφαρμογή δεν προγραμματίζει τίποτα στις ώρες σου χωρίς ρεύμα ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Χωρίς ρεύμα σύμφωνα με το πρόγραμμά σου: $uren.';
}
