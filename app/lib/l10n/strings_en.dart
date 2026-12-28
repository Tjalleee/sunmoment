import '../core/day_plan.dart';
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import '../core/place_clock.dart' show clockTexts;
import 'plural.dart';
import 'strings.dart';

/// English plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.en, n, one: one, other: other);

class StringsEn extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'There is only sun in the hours when the app plans nothing ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      "It probably won't get clearly sunnier ${isToday ? 'in the coming days' : 'after tomorrow'}.";
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Water heater: let it heat up in your cheap hours ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Water heater: let it heat up in the cheapest hours ($window).";
  @override
  String get boilerZonderPanelen =>
      "Water heater: let it heat up in the cheapest hours.";
  @override
  String get boilerVoetZonderPanelen =>
      "Do not set the water heater below 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "The start has moved: your notification at $tijd was cancelled.";
  @override
  String get pHerinneringMislukt =>
      "The reminder couldn't be set. Please try again.";
  @override
  String get pHeroAllesGeregeld =>
      "All sorted for today.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Remind me tomorrow at $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "You will get a notification tomorrow at $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: still too far ahead for your timer. You can set it tomorrow from $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "That end time has already passed today. Choose a later time.";
  // P060-5: four-digit amounts are grouped too ("1,500").
  @override
  int get groupFrom => 4;
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "With $scheme exported power is worth about as much as power you use yourself. The timing then matters mainly for the sun, not for your money. The sun times stay.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "With $scheme you get a fixed rate for exported power that is higher than the price of power from the grid. Using it at home then earns no money, until that scheme ends.";
  @override
  String get terugleverenLevertNiets =>
      "Here you get nothing for power you export. Every kWh you use yourself saves the full price of power.";
  @override
  String get terugleverenMinder =>
      "Here you get less for exported power than power from the grid costs. So using it yourself pays.";
  @override
  String get terugkoopEigen =>
      "Here the buyback rate is part of your own contract with your provider. Enter it with your prices ($instellingen → $stroomEnPrijs), and the app shows what using your own power is worth.";
  @override
  String get regelPiekNetbedrijf =>
      "Part of your grid fee depends on how much power you use at once. Your grid company decides how that is measured. Many large appliances at once usually make it higher.";
  @override
  String get regelPiekBlokken =>
      "Part of your grid fee depends on your agreed power per time block. It is the average of your five highest quarter hours per time block, measured from October to September. Above it, you pay extra for the excess. Many large appliances at once make it higher. You can ask your grid company to change your agreed power.";
  @override
  String get piekNotitieAlgemeen =>
      "One after another, not at once: that keeps your highest use low, and with it part of your grid fee.";
  const StringsEn();

  @override
  String get zonnig => 'Sunny day';
  @override
  String get wisselend => 'Partly sunny';
  @override
  String get weinigZon => 'Not much sun';

  @override
  String get vandaag => 'Today';
  @override
  String get morgen => 'Tomorrow';
  @override
  String get besteMoment => 'Sun on your panels';

  @override
  String get deelKnop => 'Share with your household';
  @override
  String get deelOnderwerp => 'Solar plan from SunMoment';
  @override
  String get deelVoet => 'Estimate based on the weather forecast, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Sunny' : 'Partly sunny'} ${isToday ? 'today' : 'tomorrow'}, '
      'best time $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: switch on now, done around $klaar.'
      : '$naam: start $start, done around $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'No good time for big appliances ${isToday ? 'today' : 'tomorrow'}.';
  @override
  String get geenVerwachting =>
      'No forecast for this day yet. Check again later.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas => "If it can't wait, it will run mostly on grid power. If you can, pick the eco programme: it uses less power.";

  @override
  String weekdagKort(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Next few days';
  @override
  String get besteLabel => 'best';
  @override
  String get weekOnzeker => 'The further ahead, the less certain.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Save the laundry for ${isTomorrow ? 'tomorrow' : weekdagLang(weekday)}: '
      'more sun then, around $venster '
      '(${onzeker ? 'still uncertain' : 'estimate'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      "It probably won't get clearly sunnier "
      "${isToday ? 'in the coming days' : 'after tomorrow'}. If the laundry "
      "can't wait, ${isToday ? 'today' : 'tomorrow'} around $venster is your "
      'best chance (partly your own solar).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Save the laundry for ${weekdagLang(weekday)}${onzeker ? ' (still uncertain)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Best chance: $venster';
  @override
  String get kanaalWeek => 'Best laundry day (winter)';
  @override
  String get kanaalWeekUitleg =>
      'Sunday evening: the best laundry day of the week, in the darker half of the year';
  @override
  String weekTitel(int weekday) =>
      'Best laundry day: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Most sun around $venster. Still uncertain: check the app that morning.';
  @override
  String get weerdata =>
      'Weather data: Deutscher Wetterdienst (DWD), ICON world model, licence CC BY 4.0, turned by SunMoment into its own weather files (Bunny.net). On Android sometimes as a backup via Bright Sky. For some places also DMI (HARMONIE DINI) and ECMWF (IFS open data), licence CC BY 4.0, and in the United States NOAA (HRRR). Converted to solar power by SunMoment. Typical solar year per place: PVGIS, © European Union.';
  @override
  String get opnieuw => 'Try again';
  @override
  String get brandveilig =>
      'For safety, better not to run appliances while you sleep or are out. Only use the timer if that is safe for your appliance. Make sure you have a working smoke alarm.';
  @override
  String get teZonnig => 'Forecast too sunny';
  @override
  String get klopte => 'About right';
  @override
  String get teSomber => 'Forecast too gloomy';
  @override
  String get bedanktKalibratie => 'Thanks. The forecast will adjust.';
  @override
  String get batterijNotitie =>
      'With a home battery, timing matters less: your battery already stores the surplus.';
  @override
  String get stekkerbatterijNotitie =>
      'With a plug-in battery, timing still pays off: while heating, the washing machine and dishwasher draw far more than the battery delivers.';
  @override
  String get capaciteitNotitie =>
      'One after another, not at once: that keeps your capacity-tariff peak (Flanders) low.';
  @override
  String get piekNotitie =>
      'One after another, not at once: that keeps your monthly peak low.';
  @override
  String verouderdeData(String tijd) =>
      'No connection — this is the forecast from $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'No new forecast yet — this is the forecast from $tijd.';
  @override
  String get taalEnWeergave => 'Language and appearance';
  @override
  String teVeelVoorEenRichting(int max) =>
      'One direction can have at most $max\u00A0panels. Remove panels from the roof parts first.';
  @override
  String get taalMeertalig => 'Language';
  @override
  String get waarPanelen => 'Where are your panels?';
  @override
  String get panelenOpDak => 'On the roof';
  @override
  String get panelenDakStekker => 'Roof + plug-in panels';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof on the roof + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Roof';
  @override
  String get stekkerDeel => 'Plug-in panels';
  @override
  String deel(int n) => 'Part $n';
  @override
  String get geenAutoBoiler => 'No car or water heater';
  @override
  String get omvormerVraag => 'Power of your inverter';
  @override
  String get omvormerUitleg => 'How many watts may your kit deliver? You '
      'can find this on the inverter or in the manual.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n panel', other: '$n panels');
  @override
  String get timerBereikHint => 'Check how high the number goes, e.g. 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'No morning notification scheduled: it is off. Turn it on in '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'No morning notification scheduled: your phone is in a different time '
      'zone from your panels.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Last background update: $tijd. That is too long '
      'ago: Android is holding the app back.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer set';
  @override
  String get alleenStekker => 'Only plug-in panels';
  @override
  String get stekkerStand => 'How are they mounted?';
  @override
  String get dakRechtop => 'Upright (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Later: $naam at $tijd';
  @override
  String get heroAllesAan => 'Everything is set. The rest takes care of itself.';
  @override
  String get statusStraks => 'Later';
  @override
  String get statusVoorbij => 'Passed';
  @override
  String boilerKlok(String from, String to) =>
      'Water heater: set the time switch to $from⁠–⁠$to. That time works for the coming weeks.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Water heater: set your time switch to $from⁠–⁠$to now.'
      '${clockChanged ? ' The clocks have changed by an hour.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Done';
  @override
  String get boilerKlokSeizoen =>
      'Water heater: too little sun in these weeks. Let it heat up at night.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Enough sun today.' : 'Enough sun tomorrow.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Some sun for the water heater ${today ? 'today' : 'tomorrow'}: the rest comes from the grid.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Little sun left for the water heater ${today ? 'today' : 'tomorrow'}: it uses power from the grid.';
  @override
  String stapVan(int n, int total) => 'Step $n of $total';
  @override
  String besparingKop(String amount) => 'About $amount a year';
  @override
  String get besparingModelKort =>
      'From 2027, if the washing machine, dishwasher and dryer run on your '
      'own solar power (average household).';
  @override
  String get besparingModelExtra =>
      'With an electric water heater or electric car it can be '
      '€40⁠–⁠370 a year.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'The washing machine, dishwasher and dryer can together move about '
      '$kwh kWh a year into the sunny hours. A kWh you use '
      'yourself is worth about $gap more than one you export.';
  @override
  String get besparingAlgemeenExtra =>
      'With an electric water heater or electric car it can be much more.';
  @override
  String get wattPerPaneelKort => 'Watts per panel (on your quote, e.g. 430)';
  @override
  String get codeGekopieerd => 'Code copied.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "The widget is part of the full version.";
  @override
  String get beurtenVolledig =>
      "Keeping track of your runs is part of the full version.";
  @override
  String get autoBoilerVolledig =>
      "Car and water heater are part of the full version.";
  @override
  String proefEinde(String dag, String tijd) =>
      "End of your trial: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. After that, the notifications stop.";
  @override
  String get meldingenVolledig => 'Notifications are part of the full version.';
  @override
  String panelenNaar(bool north) => north
      ? 'The panels now face north, as usual in this place.'
      : 'The panels now face south, as usual in this place.';
  @override
  String avondmeldingAan(String hhmm) =>
      'The evening notification is now on ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'yesterday at $tijd';

  @override
  String get wasmachine => 'Washing machine';
  @override
  String get vaatwasser => 'Dishwasher';
  @override
  String get wasdroger => 'Tumble dryer';

  @override
  String eindtijd(String tijd) => 'Set the end time to $tijd';
  @override
  String startOm(String tijd) => 'Start at $tijd';
  @override
  String get momentVoorbij =>
      'Too late for a full run on the sun.';
  @override
  String get zetNuAan => 'Switch it on now';
  @override
  String get geenApparaten =>
      'Choose in $instellingen → $grpApparaten which appliances to plan.';
  @override
  String get drogerNaThuiskomst =>
      'We only plan the dryer when someone is home, and according to your settings nobody is home during the sunniest part of the day.';
  @override
  String get alleenAlsThuis =>
      'We only plan these appliances when someone is home, and according to your settings nobody is home during the sunniest part of the day.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Still too far ahead for your timer. Set it tomorrow, from $tijd.'
      : 'Still too far ahead for your timer. Set it from $tijd.';
  @override
  String get timerMorgenochtend =>
      'Still too far ahead for your timer. Set it tomorrow morning.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0hour', other: '$h\u00A0hours');
    // Review 24: a half hour in words, as NL, EL and AR do.
    if (h == 0) return 'half an hour';
    return '$h.5\u00A0hours';
  }

  @override
  String urenKort(int h) => '$h\u00A0h';
  @override
  String decimal(double v, {int digits = 1}) => fixedDigits(v, digits);

  @override
  String get welkomTitel => 'The best moment for your appliances';
  @override
  String get welkomUitleg =>
      "In the morning the app tells you when to start, or how many hours to set the delay timer to. With solar panels, on a sunny day your appliance then runs on your own sun: power from your own panels. If you have cheap hours, the app points those out.";
  @override
  String get welkomAutoBoiler => "The app also helps with your electric car and water heater.";
  @override
  String get besparingModel =>
      'From 2027, an average household with solar panels saves an '
      'estimated €10\u2060–\u206070 a year by running the washing machine, '
      'dishwasher and dryer on its own solar power. With an electric water '
      'heater or electric car it can be €40\u2060–\u2060370 a year.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'The washing machine, dishwasher and dryer can together move about '
      '50\u2060–\u2060220\u00A0kWh a year into the sunny hours. A kWh you use '
      'yourself is worth about $gap more than one you export. That is about '
      '$perYear a year. With an electric water heater or electric car it can be '
      'much more.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '€$amount',
    Currency.chf => 'CHF\u00A0$amount',
    Currency.gbp => '£$amount',
    Currency.dkk => 'DKK\u00A0$amount',
  };
  @override
  String get besparingZonderBedrag =>
      'The washing machine, dishwasher and dryer can together move about '
      '50\u2060–\u2060220\u00A0kWh a year into the sunny hours. What that saves '
      'depends on the gap between your electricity price and what you get for '
      'exported power.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'With $scheme your exported power is netted against what you take from '
      'the grid. Running on the sun then saves little on your bill, until '
      'the scheme ends.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Are you still on the old scheme ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'It is closed to new systems. Turn this on if your system is still on it: the app then takes it into account.';
  @override
  String get oudeRegelingAlleenGeld =>
      'On: the app gives no money advice, because on this scheme the time of day changes little on your bill. The sun hours stay.';
  @override
  String get land => 'Country';
  @override
  String get plaats => 'Town';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Netherlands',
    Country.be => 'Belgium',
    Country.de => 'Germany',
    Country.at => 'Austria',
    Country.ch => 'Switzerland',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxembourg',
    Country.gb => 'United Kingdom',
    Country.fr => 'France',
    Country.dk => 'Denmark',
    Country.world => 'Other country',
  };

  @override
  String get stap1Titel => 'Where are your panels?';
  @override
  String get stap1Uitleg =>
      "For the weather and the electricity prices where you live. No address, no GPS: a town nearby is enough.";
  @override
  String get weerdataKort =>
      'Weather: DWD (CC BY 4.0), converted to solar power by SunMoment.';
  @override
  String get opbrengstLink =>
      'Is the estimate right? Enter how much your panels made yesterday';
  @override
  String get ritmeVraag => 'How often do you want a notification?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'About twice a week',
        NudgeRhythm.some => 'About three times a week',
        NudgeRhythm.every => 'Every sunny day',
      };
  @override
  String get ritmeUitleg =>
      'The app picks the sunniest of the coming days. One notification covers all your appliances.';
  @override
  String get meldingSub => 'On the sunniest days.';
  @override
  String startRond(String tijd) => 'Starts around $tijd';
  @override
  String get thuiskomVraag => 'When does someone usually get home?';
  @override
  String get thuiskomWisselt => 'It varies';
  @override
  String get thuiskomAnderUur => 'Other time…';
  @override
  String get thuiskomUitleg =>
      'Then the washing is done by the time you get home, still on solar power. The dryer only runs when someone is in.';
  @override
  String proefNog(int days) =>
      _plural(days, one: 'Free trial: $days day left', other: 'Free trial: $days days left');
  @override
  String proefEindigtOm(String tijd) =>
      "Free trial: ends today at $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Free trial: ends tomorrow at $tijd";
  @override
  String get proefVoorbijTitel =>
      'Your free trial has ended';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Buy' : 'Buy for $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Bought before? Restore your purchase.";
  @override
  String get gekocht =>
      'Purchase complete. Thank you for your support.';
  @override
  String get koopMislukt =>
      'The purchase did not go through. Please try again later.';
  @override
  String get koopWacht =>
      'Your payment is still being processed. This can take a while.';
  @override
  String get winkelWeg =>
      'The Play Store cannot be reached right now. Open the Play Store, check that you are signed in, then try again.';
  @override
  String get geenAankoop =>
      "No purchase found for this Google account. Bought it with another account? Switch to that account in the Play Store and tap again.";
  @override
  String get huisTitel =>
      'Household';
  @override
  String get huisUitleg =>
      'Link the phones in your home. Then the week card counts everyone\'s appliance runs on solar power, and you see what someone else already started. Everything is encrypted; we cannot read it.';
  @override
  String get huisStart =>
      'Show my code';
  @override
  String get huisCodeUitleg =>
      'Send this code to the other phone. There, go to $instellingen, then $grpApp, then $huisTitel, then $huisHebCode, and enter it. Do not share it with anyone else: anyone with the code can see your place and settings, and can change what you share.';
  @override
  String get huisCodeDelen =>
      'Share code';
  @override
  String get huisHebCode =>
      'I have a code';
  @override
  String get huisCodeVeld =>
      'Code from your household';
  @override
  String get huisCodeFout =>
      'This code is not right. Tap “$huisScan” and point the camera at the QR code on the other phone, or copy the whole code and tap “$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'This is this phone\'s own code. Enter the code from the other phone.';
  @override
  String get huisKoppelenMislukt =>
      'Linking did not work. Check the internet connection and try again.';
  @override
  String get huisGeenCodeOpKlembord =>
      'There is no household code on the clipboard. Copy the whole code and paste again.';
  @override
  String get huisBezigBijwerken =>
      'Updating…';
  @override
  String get huisPlakken =>
      'Paste';
  @override
  String get huisKoppelen =>
      'Link';
  @override
  String get huisWelGekoppeld =>
      'Linked.';
  @override
  String get huisOntkoppelen =>
      'Unlink';
  @override
  String get huisOntkoppelenVraag =>
      'Unlink? The other phones will no longer see your appliance runs. Anything that has already come in stays.';
  @override
  String get huisNietGekoppeld =>
      'Not linked';
  @override
  String get huisBerichtOnderwerp =>
      'SunMoment: link code';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Not linked yet. Share the code with the other phone.'
      : 'Linked with $others other ${_plural(others, one: 'phone', other: 'phones')}';
  @override
  String huisLaatst(String when) => 'Last updated: $when';
  @override
  String huisBericht(String code) =>
      'Link your SunMoment with mine: $instellingen, then $grpApp, then $huisTitel, then $huisHebCode. Share this code with nobody else.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Together: $runs× on solar power this week';
  @override
  String get widgetProefVoorbij =>
      'Trial over · open SunMoment';
  @override
  String get volledigTitel =>
      'SunMoment full version';
  @override
  String get eenmalig =>
      'Pay once, no subscription.';
  @override
  String get geenPlaatsGevonden => 'No town found. Try a bigger town nearby.';
  @override
  String get schattingBewolking =>
      'Our weather source has no sunlight measurements here. We estimate the sun from the cloud cover, so this is less precise.';
  @override
  String get aantalPanelen => 'Number of panels';
  @override
  String get richting => 'Which way do the panels face?';
  @override
  List<String> get compass => const [
    'N',
    'NE',
    'E',
    'SE',
    'S',
    'SW',
    'W',
    'NW',
  ];
  @override
  List<String> get compassLong => const [
    'North',
    'North-east',
    'East',
    'South-east',
    'South',
    'South-west',
    'West',
    'North-west',
  ];
  @override
  String get tweedeKant => 'Which way does the second side face?';
  @override
  String get meerDakvlakken =>
      'Panels facing more than one way';
  @override
  String get meerDakvlakkenUitleg =>
      'For example east and west, or a flat and a pitched roof.';
  @override
  String dakvlak(int n) => 'Roof part $n';
  @override
  String get dakvlakToevoegen => 'Add part';
  @override
  String get dakvlakWeghalen => 'Remove part';
  @override
  String get weergave => 'Appearance';
  @override
  String get themaSysteem => 'Same as your phone';
  @override
  String get themaLicht => 'Light';
  @override
  String get themaDonker => 'Dark';
  @override
  String get verdelingVraag => 'How many panels are on each side?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1\u00A0${_plural(n1, one: 'panel', other: 'panels')} · '
      '$kant2: $n2\u00A0${_plural(n2, one: 'panel', other: 'panels')}';
  @override
  String get soortDak => 'Roof type';
  @override
  String get dakSchuin => 'Pitched (${approx('35°')})';
  @override
  String get dakPlat => 'Flat (${approx('12°')})';
  @override
  String get dakSteil => 'Steep (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      "If you fill it in, the app calculates more precisely for your panels. How many kWh did they produce last year? It's in your inverter app.";
  @override
  String get jaarOpbrengstKort => 'How much your panels made last year (optional)';
  @override
  String get jaarOpbrengstFout => 'Enter the whole number, for example 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'That is an unusual number for these panels. Check the number of zeros.';
  @override
  String get batterijVraag =>
      'Do you have a battery for your solar power?';
  @override
  String get batterijNee => 'No';
  @override
  String get batterijThuis => 'Home battery';
  @override
  String get batterijStekker => 'Plug-in battery';
  @override
  String get batterijStekkerUitleg =>
      'Have both? Then pick both.';
  @override
  String get stap3Titel => 'Which appliances should run on solar power?';
  @override
  String get timerVraag => 'What kind of timer does your washing machine have?';
  @override
  String get timerVraagVaatwasser => 'What kind of timer does your dishwasher have?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Dishwasher has the same timer as the washing machine';
  @override
  String get timerVraagDroger => 'What kind of timer does your dryer have?';
  @override
  String get zelfdeTimerDroger => 'Dryer has the same timer as the washing machine';
  @override
  String get eigenApparaatToevoegen =>
      'Add your own appliance';
  @override
  String get eigenApparaatAanpassen =>
      'Your own appliance';
  @override
  String get eigenVoorbeelden =>
      'Quick pick:';
  @override
  String get eigenNaam =>
      'Name';
  @override
  String get eigenNaamHint =>
      'E.g. bread maker';
  @override
  String get eigenVermogen =>
      'How many watts? See the label on the appliance.';
  @override
  String get eigenDuur =>
      'How long does it run?';
  @override
  String get eigenPiekDuur => 'How long does the heavy part last?';
  @override
  String get eigenPiekVraag =>
      'When does it use the most power?';
  @override
  String get eigenPiekGelijk =>
      'About the same the whole time';
  @override
  String get eigenPiekBegin =>
      'Mostly at the start (heating up)';
  @override
  String get eigenTimerVraag =>
      'What kind of timer does it have?';
  @override
  String get eigenWegVraag =>
      'Can it run while nobody is home?';
  @override
  String get eigenNietVoor =>
      'Not for a heater, hob, deep fryer or iron: those should never be left on unattended.';
  @override
  String get weghalen =>
      'Remove';
  @override
  String get wijzigingenBewaren => 'Keep your changes?';
  @override
  String get weggooien => 'Discard';
  @override
  String get voorbeeldEbike =>
      'E-bike battery';
  @override
  String get voorbeeldOntvochtiger =>
      'Dehumidifier';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000},${(w % 1000).toString().padLeft(3, '0')}' : w}\u00A0W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0hour', other: '$h\u00A0hours');
    final ms = _plural(m, one: '$m\u00A0minute', other: '$m\u00A0minutes');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs and $ms';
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
  String get timerKlaarOver => 'Ready in … hours';
  @override
  String get timerStartOver => 'Start in … hours';
  @override
  String get timerEindtijd => clockTexts('End time (e.g. done at 14:00)');
  @override
  String get timerGeen => "No timer";
  @override
  String get timerBereik => 'How far ahead can your timer go?';
  @override
  String get thuisVraag =>
      'Is someone usually home during the day to switch appliances on?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Yes: the app picks the sunniest time of day for each appliance. You '
          'switch it on yourself, or use the timer. The dryer can run during '
          'the day too.'
      : 'No: the washing machine and dishwasher get a timer setting, so they '
          'run in the sun while you are out. The dryer waits until you are '
          'home: it is safer to be there while it runs. With the '
          'evening notification you know the evening before how to set the '
          'timer.';
  @override
  String get infoStekkerTitel => 'What is plug-in solar?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Plug-in (balcony) solar is a few panels you plug into a wall socket '
      'yourself. ${general ? 'How many watts are allowed differs from country to country.' : 'Together they may deliver $watts watts at most.'}\n\n'
      'Under “$omvormerVraag”, choose how many watts your kit may deliver. '
      'Panels on your roof as well? Then that counts for the plug-in panels '
      'only, not for your roof.';
  @override
  String get infoBatterijTitel => 'Home battery or plug-in battery?';
  @override
  String get infoBatterij =>
      'Home battery: a large battery (often 5 to 15 kWh) that an '
      'installer wires in. It stores much of your solar power during the day.\n\n'
      'Plug-in battery: a smaller battery (often 1 to 3 kWh) that you plug '
      'into a wall socket yourself. It usually delivers 800 watts at most. How many watts are allowed differs from country to country.\n\n'
      'You can have both. Then pick both.\n\n'
      'What does this mean for the app? With a home battery, timing matters '
      'less: the battery already stores the surplus. With only a plug-in '
      'battery, timing still pays off: a washing machine draws about '
      '2,000 watts while heating, far more than the battery delivers.\n\n'
      'Power cut? A battery keeps your home running only if it was installed with a backup connection. Ask your installer.';
  @override
  String get infoThuisTitel => 'Why this question?';
  @override
  String get infoThuis =>
      'Your answer changes the plan like this:\n\n'
      '• Yes: the app picks the sunniest time for each appliance. You switch '
      'it on yourself, or use the timer.\n\n'
      '• No: the washing machine and dishwasher get a timer setting, so they '
      'run in the sun while you are out. The app only plans the dryer for '
      'when you are home: it is safer to be there. With the '
      'evening notification you know the evening before how to set the timer.\n\n'
      '• During the day your fridge, router and other appliances also use solar power. '
      'That leaves less for the washing machine. '
      'With someone home, that use is higher: the app assumes about 400\u00A0watts, otherwise 250\u00A0watts. '
      'So the app then plans a bit more carefully.';
  @override
  String get auto2Vraag => "Do you also charge a second electric car at home?";
  @override
  String get auto2ThuisVraag => "When is the second car at home in the daytime?";
  @override
  String get auto2Uitleg =>
      "The second car gets the sun that is left while the first one charges. The cheap hours and the notification stay with the first car.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Second car: set the charging current to $amps\u00A0A, from $from to $to. About $kwh\u00A0kWh from your roof.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Second car: is it at home after all? Then from $from to $to at $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Second car: today too little sun is left after the first car."
      : "Second car: tomorrow too little sun is left after the first car.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Car: set your charger or car app to $amps\u00A0A (charging current), from $from to $to. About $kwh\u00A0kWh from your roof.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Car and water heater' : (car ? 'Electric car' : 'Water heater');
  @override
  String get autoNiet =>
      "Car: not enough sun left today. Charge whenever it suits you.";
  @override
  String get autoVoorbij =>
      "Car: today's sun is over. Charge whenever it suits you.";
  @override
  String get boilerVoet =>
      "Not enough hot water in winter? Add a second block at night. Do not set the water heater below 60\u00A0°C.";
  @override
  String get autoVraag =>
      "Do you charge an electric car at home?";
  @override
  String get autoGeen =>
      "No";
  @override
  String get auto1Fase =>
      "Yes, single-phase (standard)";
  @override
  String get auto3Fasen =>
      "Yes, three-phase";
  @override
  String get ampVraag =>
      "At how many amps per phase does your car charge? Pick the lower of car and charger.";
  @override
  String get boilerVraag =>
      "Do you have a water heater on a time switch, or a heat pump with a hot-water tank?";
  @override
  String get boilerGeen =>
      "No, or I don't know";
  @override
  String get boilerElektrisch =>
      "Electric water heater";
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solar water heater with electric backup';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Heat pump water heater with its own programme";
  @override
  String get ja => 'Yes';
  @override
  String get nee => 'No';
  @override
  String get meldingKnop =>
      'Notify me on sunny days';
  @override
  String get zonderMelding =>
      'Show my plan';
  @override
  String get verder => 'Next';
  @override
  String get terug => 'Back';
  @override
  String get klaar => 'Done';

  @override
  String get instellingen => 'Settings';
  @override
  String get meldingen => 'Notifications';
  @override
  String get ochtendmelding => 'Morning notification';
  @override
  String get tijdOchtendmelding => 'Morning notification time';
  @override
  String get tijdAvondmelding => 'Evening notification time';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Choose a time from 16:00. It disappears at midnight; the plan is then in the app.');
  @override
  String get avondmelding => 'Evening notification: plan for tomorrow';
  @override
  String get privacyBronnen => 'Privacy & sources';
  @override
  String get privacyTekst =>
      'You need no account. The app sends us no data about you that we can read. We can only read a feedback message you send yourself.\n\nFor the weather, your phone itself asks for a forecast (data from weather services such as the German DWD). The forecast is for your own place, and the app combines it with your own panels, roof and appliances. In every country the app first asks our own weather files at Bunny.net (a European company). To keep your location private, your phone downloads the weather for a large region there. From it, your phone itself picks the forecast for your own spot, a square of about 10 km. So nobody gets your exact location, and the forecast is still local. If our weather files fail, an Android phone asks Bright Sky. The app then sends your location, rounded to an area of about 10 km. As with any internet request, the weather service the app asks sees your IP address.\n\nOn an iPhone or iPad the app asks only our own weather files at Bunny.net, in every country.\n\nWithout a household link, all your settings stay on your phone. If you link your household, your list of which appliance you started when goes encrypted through our small script at Bunny.net. Your house\'s settings then also go along encrypted, such as your town, roof, appliances and contract. That way a housemate can take them over with one button. We cannot read any of this. It also carries which appliance you marked Already done today. That never counts as a saving.\n\nWith a dynamic contract your phone also fetches the price file of your price zone from Bunny.net. In Australia (not Western Australia or the Northern Territory) it is the file of your NEM region. In Denmark, once you pick your grid company, it also fetches that company\'s tariff file. Your town is not sent. With every request, also on Android, the service sees your IP address, as with any website.';
  @override
  String get privacyTekstKoppelen =>
      "If you link a meter, inverter or battery, your phone reads it only while the app is open: usually directly in your own Wi-Fi, for a few brands through the maker's service, with a key you make there yourself. That key goes only to that maker, not to us. If you also link your household, the device's address (without a key) and what it measured travel encrypted too.";
  @override
  String get privacyVerklaring => 'Full privacy policy';
  @override
  String get ossLicenties => 'Open-source licences';
  @override
  String get weerdataLicentie => 'Weather data licence (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Notifications are off for SunMoment. Turn them on in the app settings.';

  @override
  String klaarRond(String tijd) => 'done around $tijd, when you get home';

  @override
  String get gedaan => 'Started';
  @override
  String get widgetMeerApparaten => 'More appliances';
  @override
  String mijlpaal(int n) => 'Milestone: your ${_ordinal(n)} run on your own solar power.';
  @override
  String zonweek(int n) => n == 0 ? 'No runs on solar power yet this week' : _plural(n, one: '$n run on solar power this week', other: '$n runs on solar power this week');
  @override
  String get huisVol =>
      'This household is full: it holds 8 phones. Old phones that were not unlinked still count for 90 days. Don\'t want to wait? Tap “$huisNieuweCode” and send the new code to the others in your household.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Can't pay for it right now? Use SunMoment for free.";
  @override
  String get gratisVragenTitel =>
      "Use SunMoment for free";
  @override
  String get gratisVragenUitleg =>
      "Everyone deserves to make smart use of their own sun or cheap hours, even when money is tight for a while. Every kWh of your own solar power that you use yourself is one you do not take from the grid. That's why you can also use SunMoment for free. You get everything on this phone, no questions asked.";
  @override
  String get gratisVragenUitleg2 =>
      "If things get better later, you can still buy it or leave a tip ($instellingen → $volledigTitel). That way you also help others who can't afford it.";
  @override
  String get gratisVragenJa =>
      "Use for free";
  @override
  String get gratisGekozen =>
      "You're using SunMoment for free. Glad you're part of it.";
  @override
  String get gratisGekozenKort =>
      "You're using SunMoment for free.";
  @override
  String get tochKopen =>
      "Buy it anyway";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Can you buy SunMoment now?";
  @override
  String get gratisVraagTekst =>
      "You've been using SunMoment for free for a while. Can you pay for it now? One purchase helps the app keep going, and helps others who can't pay. Carrying on for free is fine too; then nothing changes.";
  @override
  String get gratisDoorgaan =>
      "Continue for free";
  @override
  String get nietMeerVragen =>
      "Don't ask again";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Weather: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Weather: KNMI and German Weather Service (DWD)";
  @override
  String get knmiBron => "Source: KNMI, CC BY 4.0, modified";
  @override
  String bronBewerkt(String bron) =>
      "Source: $bron, modified";
  @override
  String weerKortVan(String namen) => 'Weather: $namen';
  @override
  String get dmiBron => "Source: DMI, CC BY 4.0, modified";
  @override
  String get ecmwfBron =>
      'This service is based on data and products of the European Centre for Medium-Range Weather Forecasts (ECMWF). Source: www.ecmwf.int, licence CC BY 4.0, modified by SunMoment. ECMWF does not accept any liability whatsoever for any error or omission in the data, their availability, or for any loss or damage arising from their use.';
  @override
  String get noaaBron => "Source: NOAA (HRRR), modified";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Choose your brand";
  @override
  String get koppelMerkNietInProef =>
      "This brand is not part of this trial. The app does not read it. Unlink it here.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment has turned this brand off for now, from afar. The app does not read this device now. As soon as the brand is on again, it carries on by itself; you do not need to do anything.";
  @override
  String get koppelNieuwereVersie =>
      "These links come from a newer version of the app. Update the app to change them.";
  @override
  String get koppelModbusWaarschuwing =>
      "Read this before you turn on Modbus. Modbus has no password. While it is on, any device on your home network, including a guest's or an infected one, can read your inverter and, on many models, also change its settings. Choose “read-only” if your device has it. Do not open a port to this device in your router. If a charger or energy manager already uses Modbus, ask your installer first. Turn Modbus off again when you no longer use the link: unlinking in SunMoment does not do that. Not sure? Leave it off; the app works without a link too.";
  @override
  String get koppelModbusZelfAan =>
      "I'll turn it on myself";
  @override
  String get koppelModbusUit =>
      "Turn Modbus off again on your device when you no longer use it.";
  @override
  String get koppelTesterMededeling =>
      "You are testing a trial version. This brand has not yet been tested on a real device. The app only reads measurements and sends no settings. If you need to turn something on on your device, first read the warning at that step, and turn it off again after the test if you don't want to keep it. Never turn off a password for this test. If something goes wrong or you are unsure: stop and email us. Taking part is free and voluntary; you can stop at any time.";
  @override
  String get koppelVerslagUitleg =>
      "With “Send test report” you send Gala Apps: brand, model, firmware, port and rounded measurements. No IP address and no serial number. We also see the name and the email address or number you send it from. We use it to improve linking and to record that a brand works on a real device. We delete your message after 12 months at the latest; we keep the report without your name and address. Sending is voluntary; by sending it you give your consent. To withdraw or delete: email us.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "What does your brand call it?";
  @override
  String get timerMerkIntro =>
      "From manuals we have read. Tap your brand.";
  @override
  String timerMerkNaam(String naam) =>
      "In the manual it is called “$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Choose in the app: “$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "This machine goes in steps of half an hour.";
  @override
  String get timerMerkStapUur =>
      "This machine goes in steps of one hour.";
  @override
  String timerMerkMax(String uren) =>
      "You can set it up to $uren ahead.";
  @override
  String timerMerkMin(String uren) =>
      "The shortest time is $uren.";
  @override
  String get timerMerkBron =>
      "This comes from the brand's manual or help page. Another model may work differently. If so, look in your machine's manual.";
  @override
  String get timerHulpMerkNiet =>
      "Brand not listed? Every brand has its own name for it. Look in your machine's manual.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Only when someone is home";
  @override
  String get thuisAlleenUit =>
      "It may run on its timer while you are out.";
  @override
  String get thuisAlleenAan =>
      "Then we only plan it when someone is home. On a day you are out, it waits until you are back.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: switch on just before you leave. Sun: ${approxPercent(pct)} (after you come home ${approxPercent(later)}). Only do this if it is safe for this appliance.";
  @override
  String zodraThuis(String name) =>
      "$name: switch on as soon as you come home. Every hour later there is less sun.";
  @override
  String get avondMaaktNietUit =>
      "When you come home, the sun is almost gone. Then it does not matter what time you switch something on.";
  @override
  String get eerderWegHint =>
      "Do you leave earlier? Then let the notification come earlier.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: nobody is home in the daytime today."
      : "$names: nobody is home in the daytime tomorrow.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Someone is home tomorrow, and sun is forecast."
      : "Someone is home on ${weekdagLang(weekday)}, and sun is forecast.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "“$tegel” says someone is home in the daytime on ${weekdagLang(weekday)}s.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Are you home at the weekend? Set that under “$tegel”. Then we plan the tumble dryer on those days too."
      : "Are you home at the weekend? Set that under “$tegel”. Then we also plan what waits for someone at home on those days.";
  @override
  String get weekendInstellen => "Set the weekend";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Your plug-in battery is full around $tijd. Whatever you switch on after that runs on sun that would otherwise go to the grid.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Chosen by the app: your plug-in battery ${kw == null ? '' : 'charges and discharges up to $kw kW and '}gives your home power when it needs it. Does it always give the same amount? Then the moment after it is full matters even more.";
  @override
  String get accuStekkerGrootteVraag =>
      "How big is your plug-in battery?";
  @override
  String get accuStekkerZonderGrootte =>
      "Without its size, the app cannot say when it is full. You find the size in your battery's app or manual.";
  @override
  String get accuStekkerHint =>
      "Fill in the size and the app will say when it is full.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculated without your plug-in battery. That is why there is no amount here. Fill in its size under $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "With your plug-in battery, this counts as saved: how much less your house takes from the grid than if the run started at a normal time (between $van and $tot). The app works that out per half hour, with your battery included.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "On sunny days your sun and the cheap hours usually point to the same time: around midday. Then this plan also helps you with a dynamic contract.";
  @override
  String voorproefGeld(String money) =>
      "With your tariff that is worth ${approx(money)} a year.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "With your tariff that is worth ${approx(money)} a year from $year.";
  @override
  String get voorproefZonderKosten =>
      "Do you pay feed-in costs? Enter them and the app counts them too.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'On 4 out of 5 days your panels were within ${percent(pct)} of what the app expected. This is based on the $dagen days you entered.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Do you charge an electric car at home, or do you have a water heater? They use a lot of power. The app then also tells you the cheapest hours for them.'
      : boiler
      ? 'Do you charge an electric car at home, or do you have a water heater? They use a lot of power. The app then plans them on your sun too.'
      : 'Do you charge an electric car at home? The app then also tells you when charging is cheapest.';
  @override
  String get grootTijdschakelaar =>
      'You set the time once. That time works for the coming weeks.';
  @override
  String kanAltijdBij(String group) =>
      'You can always change this in $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Car: you can charge from $from to $to, at $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Loading your day…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Pull down the screen to try again.";
  @override
  String get verouderdOnlineVervolg =>
      "You don't need to do anything: the new forecast will come by itself. Until then the plan is less certain.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Your settings can't be read";
  @override
  String get instellingenOnleesbaarTekst =>
      "The app can't read your settings right now. Try again. Still not working? Then set up the app again. You can also send us a report.";
  @override
  String get opnieuwInstellen =>
      "Set up again";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Corsica is not covered yet. Its rules for electricity you export differ from those of mainland France.';
  @override
  String get tariefBandUitleg =>
      'The app works out your savings with your price for the cheap hours above, not with this price.';
  @override
  String get tariefBandLeeg =>
      'Fill in your price for the cheap and the expensive hours above.';
  @override
  String get tariefUurUitleg =>
      'What you pay per kWh on average, including tax and VAT. So not just the part added on top of the wholesale price.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Up to and including $jaar you still had net metering. What you did then only counts for the feed-in costs."
      : "Up to and including $jaar you still had net metering. What you did then does not count in money.";
  @override
  String get koopPuntAuto => "Charging the car in the cheap hours";
  @override
  String get koopPuntKlein => "When your solar power is enough for charging and small devices";
  @override
  String get proefNietGestartKort => "Free trial not started";
  @override
  String get proefWachtGoedkeuring =>
      "The free trial is still waiting for approval. Is this a child's account? Then a parent must say yes first, on their own device. You will not be charged for it.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "The wholesale price is below zero ${isToday ? "today" : "tomorrow"} from $van to $tot. Even so, another time is cheaper, because grid costs are higher in those hours.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "The wholesale price is below zero now, until $tot. Even so, another time is cheaper, because grid costs are higher in those hours.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "In Germany the wholesale price is below zero ${isToday ? "today" : "tomorrow"} $uren.";
  @override
  String get deMeestalNl => "In the Netherlands it usually is too then.";
  @override
  String get deMeestalBe => "In Belgium it usually is too then.";
  @override
  String get deAdviesDynamisch =>
      "With your dynamic contract, better not to export then. If needed, switch off your inverter in your inverter's app. Run big appliances in those hours.";
  @override
  String get deAdviesVast =>
      "With a fixed price or net metering you don't need to do anything. Just use your own solar power.";
  @override
  String deGoedkoopst(String uren) =>
      "By the German price, the cheapest three hours are $uren. They are usually the cheapest for you too.";
  @override
  String get deBron =>
      "Based on the German wholesale price, not your own price. Source: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Source: German wholesale price, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "In Austria the wholesale price may then be below zero too.";
  @override
  String get deKanOokCh =>
      "In Switzerland the wholesale price may then be below zero too.";
  @override
  String get deKanOokCz =>
      "In Czechia the wholesale price may then be below zero too.";
  @override
  String get de51Nieuw =>
      "Newer systems may get no payment for exported power in those hours. Use or store your own solar power then.";
  @override
  String get de51Mogelijk =>
      "Did your system start on or after 25 February 2025? Then you may get no payment for exported power in those hours. Use or store your own solar power then.";
  @override
  String get deNieuwVraag =>
      "System started on or after 25 February 2025";
  @override
  String get deNieuwUitleg =>
      "Then you may get no payment for exported power in hours with a wholesale price below zero.";
  @override
  String de60Voorstel(String watt) =>
      "Suggested: 60% of the system's power, $watt. New systems without a smart meter often may not feed in more. Change it if yours is different.";
  @override
  String get deVanaf2027Vraag =>
      "System started on or after 1 January 2027";
  @override
  String get deVanaf2027Uitleg =>
      "Then you may often feed in no more than 50% of the system's power, instead of 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Suggested: 50% of the system's power, $watt. Systems started in 2027 or later often may not feed in more until a smart meter with a control box is fitted. Change it if yours is different.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Suggested: 50% of the system's power, $watt. Systems of 20\u00A0kWp or more started in 2027 or later often may not feed in more, even with a smart meter. Change it if yours is different.";
  @override
  String get netUrenTitel =>
      "Cheap grid hours (§ 14a, module 3)";
  @override
  String get netUrenUitleg =>
      "Do you have a grid fee that changes with the time of day for your heat pump, EV charger or home battery? Choose your grid company. If it is not in the list, enter the cheap hours from its price sheet.";
  @override
  String get netUrenOpRekening =>
      'On your electricity bill, look for “Netzbetreiber”. It can be a different company than your supplier.';
  @override
  String get netUrenZoek =>
      'Search by name or place';
  @override
  String get netUrenOmgeving =>
      'In your area';
  @override
  String get netUrenAlle =>
      'All grid companies';
  @override
  String netUrenVanafDag(String datum) =>
      "From $datum your grid fee depends on the time of day. The app then plans in the cheaper hours.";
  @override
  String get netUrenZelf =>
      "The app does not have this company's hours. Enter them yourself from the price sheet.";
  @override
  String get netUrenToevoegen =>
      "Add hours";
  @override
  String get netUrenGeen =>
      "Not filled in";
  @override
  String get deAdviesEigenApp =>
      "Check your own price app; if the price there is negative, better not to export.";
  @override
  String get gbMeterOpGmt => 'My meter stays on GMT all year';
  @override
  String get gbWintertijdUren =>
      "Some meters stay on GMT all year and do not change for British Summer Time. Then in summer your cheap hours start an hour later by the clock. Check your bill or ask your supplier.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Your battery charges more slowly than your panels produce. From around $tijd some of your solar power already goes to the grid: a good moment for your appliances.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Water heater: too little sun in these weeks. Let your heat pump follow its own programme.";
  @override
  String get warmtepompBoilerVoet =>
      "Does your heat pump have a programme that sometimes makes the water extra hot (against legionella, a bacterium)? Leave it on.";
  @override
  String get boilerBalkonDal =>
      "Water heater: your balcony panel is too small for the water heater. Let it heat up in your cheap hours.";
  @override
  String get boilerBalkonEenPrijs =>
      "Water heater: your balcony panel is too small for the water heater. The time makes no difference to your bill.";
  @override
  String get boilerBalkonNacht =>
      "Water heater: your balcony panel is too small for the water heater. Let it heat up at night.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "This is an estimate: the app does not know how full your battery is. Check how full it is and enter it in the app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Spare today: ${approxKwh(kwh)} for big appliances.'
      : 'Spare tomorrow: ${approxKwh(kwh)} for big appliances.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      "If it can't wait: keep an eye on the battery.";
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Tomorrow the time does not matter';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Your battery gets hardly any sun tomorrow.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Does your contract say “dynamic”, or does your supplier's app show a price per hour, per half hour or per quarter hour? Then choose “$contractUur”.";
  @override
  String get contractUurWel =>
      "The app fetches the hourly prices for your area every day and tells you when your appliances run cheapest.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "The clock on your phone is not right. Set the time to automatic in your phone's settings, so the times in the app are right.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Your evening notification failed to arrive ${_plural(n, one: 'once', other: '$n times')} in the last few days. Phones often stop apps to save battery.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Works when notifications are on ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (machine clock not changed yet? Then $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explanation: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "This number is for your previous place and does not count here. Once you know what your panels made here in a year, fill that in.";
  @override
  String get wegVervangVraag =>
      "You already planned this trip. Do you want to replace it with the new one?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Your plan couldn't be made just now. It isn't your internet connection. Please try again.";
  @override
  String get autoNietMorgen =>
      "Car: not enough sun tomorrow to charge. Charge whenever it suits you.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Your battery: tomorrow evening ${approxKwh(kwh)}${ochtend ? ', enough until morning' : tot == null ? '' : ', enough until ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: tomorrow evening from your battery, from $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Your low rate applies all day tomorrow. The time does not matter.';
  @override
  String get frSeizoenUren =>
      'In France your cheap hours can differ between summer and winter. Check them on your bill when the season changes (1 April and 1 November).';
  @override
  String get landVraagPerioden =>
      'Does your bill show a different price per kWh for P1, P2 and P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'today $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Day and night tariff";
  @override
  String get tariefTijdvakken => "Time-of-use tariff";
  @override
  String get tariefNachtLaag => "Ultra-low overnight tariff";
  @override
  String get tariefMiddag => "Cheap midday hours";
  @override
  String get tariefNetUren => "Grid tariff by time of day";
  @override
  String get salderenNaam => "net metering";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Redeem a code';
  @override
  String get huisTeGroot =>
      'There is too much to share. Your housemates won\'t see new runs from this phone for now. Please try again later.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "At $tijd you gave the level: about $kwh\u00A0kWh. From then on the app uses that.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "At $tijd your linked battery showed about $kwh\u00A0kWh. From then on the app uses that.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "The best moment for your appliances: on your own sun or in the cheap hours."
          : zon
              ? "The best moment for your appliances: on your own sun."
              : "The best moment for your appliances: in the cheap hours.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      '$dag a wash can get ${approxKwh(kwhDag)} of your own solar power, ${isToday ? 'today' : 'tomorrow'} ${approxKwh(kwhNu)}. ${isToday ? 'Today' : 'Tomorrow'} has no good sunny moment for your appliances; that day probably does.';
  @override
  String get regelNaVensterZon =>
      "It no longer fits in the sunniest part of the day. After that, the sun still covers a large part of the run; how much is shown above.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "When to switch on?";
  @override
  String get inAgendaBestand =>
      "Share as calendar file";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'This comparison is slightly in favour of your own contract: the app put these runs in that contract\'s cheap hours.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'The times are on the clock at home.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'The terms or the privacy policy have changed. They are in $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Share your cheap hours (to print, for example)";
  @override
  String get koelkastTitel =>
      "Cheap hours for the next 7 days";
  @override
  String get koelkastVoet =>
      "The fixed hours of your electricity contract. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Today's hourly prices are missing. Check your internet and try again.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Choose your country first.";
  @override
  String get adStekkerTelt =>
      "Plug-in panels count too.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "For the weather where you are. No address, no GPS: a town nearby is enough.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Starting an appliance? Tap “$timer” or “$aan”. Then it counts here.';
  @override
  String get dagenWeerLanger =>
      'The days are getting longer again.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "This number is for your previous panels and no longer counts. Once you know what your current panels produce in a year, fill that in.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Earlier runs are also counted at your current prices. If your prices change, this amount changes with them.";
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
      'Better wait until ${isTomorrow ? 'tomorrow' : weekdagLang(weekday)}: '
      'more sun then, around $venster '
      '(${onzeker ? 'still uncertain' : 'estimate'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      "It probably won't get clearly sunnier "
      "${isToday ? 'in the coming days' : 'after tomorrow'}. If it "
      "can't wait, ${isToday ? 'today' : 'tomorrow'} around $venster is your "
      'best chance (partly your own solar).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Best to wait until ${weekdagLang(weekday)}${onzeker ? ' (still uncertain)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Best day for your appliances: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      "Saving didn't work. Is your phone full? Free up some space and try again.";
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'from $van to $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Thanks. The forecast stays as it is.";
  @override
  String get terugbetaaldBewaard => "Your settings and your log are kept.";
  @override
  String allesWissenBewaar(String knop) =>
      "This cannot be undone. Want to keep your data? Then first tap “$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Your other homes go too: $namen.";
  @override
  String get allesWissenHuishouden =>
      "This phone also leaves your household. Your housemates keep their own data.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Want to keep getting notifications? Tap this or open the app. Otherwise the notifications stop on their own.";
  @override
  String get laatsteVoorStilLente =>
      "After that you get at most one more notification, when the sun is back in spring.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Your batteries are ${percent(a)} and ${percent(b)} full.";
  @override
  String get kanaalLopend =>
      "Runs under way";
  @override
  String get kanaalLopendUitleg =>
      "When an appliance will be done, while it runs";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam done around $tijd";
  @override
  String get snelWanneerKort =>
      "When?";
  @override
  String get snelWanneerLang =>
      "Washing machine: when?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Settings → Battery → App launch → SunMoment → turn off “Manage automatically” and turn on all switches.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Settings → Apps → SunMoment → App battery usage → choose “Unrestricted”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Settings → Battery → Power saving settings → App battery management → SunMoment → turn on “Allow background activity”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Touch and hold the SunMoment icon → App info → Battery → Battery optimisation → choose “Not optimised”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "What you can do";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Compare your price with an offer that has cheap hours, using your own numbers.";
  @override
  String get eenPrijsTipsUitleg =>
      "Ways to use less electricity, with the source.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Just trying it out: your settings stay as they are.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "The app cannot read this file. Choose a file that SunMoment made (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Sunday: best laundry day of the week";
  @override
  String get weekKeuzeUitleg =>
      "One notification on Sunday evening, only when one day is clearly sunnier.";
  @override
  String get kanaalOverzicht =>
      "Overviews";
  @override
  String get kanaalOverzichtUitleg =>
      "Sunday evening: the best laundry day of the week. On the 1st of the month: your last month on solar power.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Yesterday: expected $verwacht, actual $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Yesterday the app expected $verwacht. It doesn't know what your panels really produced.";
  @override
  String get recordSindsBegin =>
      "Expected to be the sunniest day since you started using the app.";
  @override
  String recordSinds(String datum) =>
      "Expected to be the sunniest day since ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notification when the price is low";
  @override
  String get prijsMeldingUitleg =>
      "At most one a day, only in the daytime.";
  @override
  String get prijsMeldingNegatief =>
      "Wholesale price below zero";
  @override
  String prijsMeldingOnder(String grens) =>
      "Your price below $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Enter your own price per kWh to choose your own limit too.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Wholesale price below zero: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "What you pay then depends on your contract.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Low price: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Your price will then be below $grens per kWh, including your own taxes and markup.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Your phone couldn't store the key for your meter just now. Try again in a moment.";
  @override
  String get nietBewaard =>
      "Your phone couldn't save this just now. Try again in a moment.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Your battery gets hardly any sun today.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Done: your panels are producing $kw\u00A0kW now.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Check: are the rules in the app still right? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Check: which brands for linking are turned off for now? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Rules where you live";
  @override
  String get regelsUitleg =>
      "These are the rules that apply to your place. Each one shows its source and when we checked it.";
  @override
  String get regelsGeen =>
      "The app has no rules of its own for your place. It works with what you fill in.";
  @override
  String get regelsVerouderd =>
      "Some rules for your place have not been checked for a long time. They come back after an app update.";
  @override
  String get regelBesparing =>
      "What a kWh of your own sun saves";
  @override
  String get regelRegeling =>
      "Feed-in scheme";
  @override
  String get regelOudeRegeling =>
      "Old feed-in scheme";
  @override
  String get regelPiek =>
      "Grid charge on your peak demand";
  @override
  String get regelSpitsuren =>
      "Peak hours on the grid";
  @override
  String get regelStekker =>
      "Plug-in solar panels";
  @override
  String get regelFeestdagen =>
      "Public holidays with cheap hours";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "This year's list is not out yet. Until then the app counts a public holiday as an ordinary working day.";
  @override
  String regelTarief(String naam) =>
      "Tariff $naam";
  @override
  String regelNagekeken(String datum) =>
      "Checked on $datum";
  @override
  String get regelStatusGeldt =>
      'Applies now';
  @override
  String get regelStatusBesloten =>
      'Decided, not in force yet';
  @override
  String regelVanaf(String datum) =>
      "Applies from $datum";
  @override
  String get regelKloptNiet =>
      "Is this wrong?";
  @override
  String regelFeedback(String id) =>
      "Rule $id is wrong.\nWhat is different?\nDo you know the official source? Put the link here:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Measured by your meter, in the suggested hours: $kwh from your own sun.";
  @override
  String get gemetenAlleenOpen =>
      "Only measured while Today was open. The estimate above counts all hours.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "A week of little sun so far. When a sunny day comes, you'll see it here.";
  @override
  String stekkerMinderDan(int watts) =>
      "Here your kit must deliver less than $watts watts in total.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Your phone couldn't read the key for your meter just now. Try again in a moment: the link stays as it is.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Here, panels may not be plugged into a socket. Only an authorised electrician may connect them, as a fixed installation.";
  @override
  String get stekkerRegelsOnbekend =>
      "We don't know the rules for balcony kits here. How many watts are allowed, and whether you may plug a kit in yourself, differs per country. Check the local rules before you connect it.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Is there a password on your Shelly? Then the app cannot read it for now. Keep the password on.";
  @override
  String get koppelStapHuawei =>
      "Ask your installer to turn on Modbus TCP in your Huawei dongle or inverter. The app only reads.";
  @override
  String get koppelStapSungrow =>
      "Ask your installer to turn on Modbus TCP in your Sungrow WiNet-S, or use the inverter's LAN port. Type the IP address here.";
  @override
  String get koppelStapOpenDtu =>
      "Keep read access without a password on in OpenDTU's security settings.";
  @override
  String get koppelStapApsystems =>
      "Turn on local mode in the AP EasyPower app. The app reads through port 8050.";
  @override
  String get koppelStapMarstek =>
      "Turn on the Open API in the Marstek app. If that does not work, ask Marstek support. Type your battery's IP address here.";
  @override
  String get koppelStapHomey =>
      "Turn on the local API in your Energy Dongle's settings in the Homey app. The IP address is shown there too. The app only reads a meter without encryption, as in the Netherlands and Belgium.";
  @override
  String get koppelStapSparky =>
      "The local API is on from firmware 95 (Flint: 105). You can check it in the Chargee app: Profile → My House → Local API. The app only reads a meter without encryption, as in the Netherlands and Belgium.";
  @override
  String get koppelStapSmartGateways =>
      "Connect the gateway to your wifi as the Smart Gateways manual says. Type the gateway's IP address here; you can find it in your router. The app reads port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Type your EcoTracker's IP address here; you can find it in your router. No connection? Check in the everHome app that Lokaler HTTP-Server is on.";
  @override
  String get aqKoppelStapAdres =>
      "Type this device's IP address here; you can find it in your router. The app only reads.";
  @override
  String get aqKoppelStapGoEController =>
      "In the go-e app, turn on your Controller's local HTTP API v2. Type the Controller's IP address here. The app only reads the grid and the panels.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Type your SmartEVSE's IP address. The app reads the meter its menu calls EV METER; if that is Disabled, there is no power to read.";
  @override
  String aqKoppelMenu(String pad) =>
      "In the maker's menu: $pad. In another language it may be called something else.";
  @override
  String get koppelStapEvcc =>
      "Type the IP address of the device that runs evcc here; you can find it in your router. The app reads your home battery, your panels and what your charger is charging now from evcc, port 7070. It never controls anything. If evcc has a grid meter, the app also reads what it measures.";
  @override
  String get koppelStapIammeter =>
      "Connect your IAMMETER to your wifi. Type its IP address here; you can find it in your router. The app only reads the power, without the IAMMETER cloud.";
  @override
  String get koppelStapIotawatt =>
      "In IoTaWatt, name the series for your grid connection Grid and the one for your panels Solar. Turn on “Allow negative values” for Grid, so the app sees when you feed in. Is there a password on your IoTaWatt? Then the app cannot read it for now. Keep the password on.";
  @override
  String get koppelStapEchonet =>
      "Type the IP address of your HEMS controller, home battery or inverter here; you can find it in your router. The app asks it over ECHONET Lite what your panels, home battery and meter are doing now. It never controls anything.";
  @override
  String get koppelStapAmsReader =>
      "Give your AMS reader a fixed address in your router and type that IP address here. The app reads the power from the reader itself, without a cloud. A password on the reader can stay on.";
  @override
  String get koppelShellyKanalen =>
      "Add up all channels";
  @override
  String get koppelShellyKanalenHulp =>
      "Your Shelly has more than one channel. Do they measure the whole house together? Turn this on. Does a channel measure only your panels or one appliance? Leave it off.";
  @override
  String get koppelTekenOm =>
      "Swap plus and minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "A purchase is tied to your Apple Account. Housemates with their own account need to buy the app themselves.";
  @override
  String get koopAccountGoogle =>
      "A purchase is tied to your Google account. Housemates with their own account need to buy the app themselves.";
  @override
  String get geldTerugIos =>
      "Not happy? You can ask Apple for a refund at reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Trial not started · open SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Link your meter or inverter (beta)';
  @override
  String get koppelProefUitleg =>
      'New: the app only reads, on your own wifi. A test report helps us.';
  @override
  String get koppelStuurVerslag =>
      'Send test report';
  @override
  String get koppelVerslagVraag =>
      'It works. Want to help us? Send the short test report. It has no address or serial number in it.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimated)';
  @override
  String get heleDagUren => 'all day';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Your power is cheaper at set hours. Without the app, a machine often runs in those cheap hours. So there is no amount here. Enter the prices per kWh of your hours in $instellingen → $stroomEnPrijs; then the app works out the amount.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panels under snow";
  @override
  String get sneeuwUitleg =>
      "Today the app does not plan on sun. The app leaves this day out when it learns how much your panels make.";
  @override
  String get sneeuwGezet =>
      "Panels under snow: today the app does not count on the sun.";
  @override
  String get buurDelen => "Tell a neighbour with panels";
  @override
  String get buurTekst =>
      "SunMoment tells you when your washing machine and dishwasher are best run on your own solar power.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "$kw\u00A0kW to spare now.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Last week: ${_plural(n, one: 'once', other: '$n times')} on your own sun.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Meter";
  @override
  String get koppelGroepOmvormer =>
      "Inverter";
  @override
  String get koppelGroepBatterij =>
      "Battery";
  @override
  String get koppelBatterijViaOmvormer =>
      "Is your battery connected to your inverter (for example BYD)? Then link the inverter. It shows the battery too.";
  @override
  String get koppelIpNakijken =>
      "Also check that the IP address is right. You'll find it in your router or in the device's app.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Not answering, while your other device does. Is it switched on, or did your router give it another IP address?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Note: by its own clock this reading is from $tijd. Is the device still getting data, and is its clock right?";
  @override
  String get koppelPoortDicht =>
      "The device is there, but it won't let the app in. The link is probably still off.";
  @override
  String get koppelNacht =>
      "It's dark now. Some inverters sleep then and don't answer. Try again during the day.";
  @override
  String get koppelStapHomeWizardV2 =>
      "For a P1 meter with the new API (v2). Tap Test. Then press the button on your P1 meter when the app asks.";
  @override
  String get koppelDrukKnop =>
      "Now briefly press the button on your P1 meter. The app is waiting.";
  @override
  String get koppelKnopTeLaat =>
      "The button wasn't pressed. Tap Test again.";
  @override
  String get koppelCertFout =>
      "This device can't prove it's a real HomeWizard meter. The app won't talk to it.";
  @override
  String get koppelSleutelWeg =>
      "The app no longer has permission to read your meter. Tap Test and press the button again.";
  @override
  String get koppelStapKostal =>
      "Ask your installer to turn on Modbus/SunSpec (TCP) in your KOSTAL inverter. Type the IP address here.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "More about buying";
  @override
  String get liveMinderZon =>
      "Your panels are producing less than expected right now.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Your inverter is reporting a fault. Check its own app or call your installer.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "What would a home battery do?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "With a $size\u00A0kWh battery: about ${oneOrRange(low, high)}\u00A0kWh a day from the battery for your home, over the next $n days.";
  @override
  String get batterijCheckGeen =>
      "In the coming days too little sun is left over to charge a battery.";
  @override
  String get batterijCheckUitleg =>
      "An estimate from the weather forecast and the power use the app expects. You can use 90% of the battery, and 89% of what goes in comes back out. Not advice to buy, and nothing about payback time.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "From kilometres";
  @override
  String get autoKmVeld =>
      "Kilometres between two charges";
  @override
  String get autoVerbruikVeld =>
      "Your car's use (kWh per 100\u00A0km, shown on your car's screen)";
  @override
  String get autoTweeAutos =>
      "Two cars on one charger? Add up what they charge together.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "What a day looks like (example)";
  @override
  String get voorbeeldLabel =>
      "Example, not your home";
  @override
  String voorbeeldDag(String from, String to) =>
      "A sunny day. The best time for your appliances is between $from and $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: switch it on at $at";
  @override
  String get voorbeeldUitleg =>
      "This is what Today looks like. Once set up, the app uses your place, panels and appliances. Amounts only appear with your own details.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Smart plug (Shelly)";
  @override
  String get stekkerUitleg =>
      "Switch an appliance on with a Shelly plug in your own wifi. Only when you press the button, never by itself. Not for the dryer. Only let an appliance run when that is safe. Only works with an appliance that carries on by itself with the programme you already chose after a power cut. Try that first.";
  @override
  String stekkerAdres(String name) =>
      "Address of the plug for $name";
  @override
  String get stekkerKnop =>
      "On via plug";
  @override
  String get stekkerFout =>
      "The plug did not respond. Switch the appliance on yourself.";
  @override
  String get stekkerWachtwoord =>
      "Plug password (only if you set one)";
  @override
  String get stekkerFoutWachtwoord =>
      "The plug asks for a password, or the password is wrong. Switch the appliance on yourself.";
  @override
  String get stekkerFoutGeweigerd =>
      "The plug refuses to switch on: it has protected itself (too much power, too hot or a voltage fault). The appliance is not on.";
  @override
  String stekkerTimer(int minutes) =>
      "The plug is on, but a timer on the plug switches it off by itself in $minutes min. If your programme takes longer, turn that timer off in Shelly's app.";
  @override
  String get stekkerFoutHttps =>
      "This plug only talks securely (HTTPS, like new Shellys). The app cannot do that on iPhone and iPad yet. Switch the appliance on yourself.";
  @override
  String get stekkerFoutAnder =>
      "A different device than before answers at this address. Nothing was switched on. If it is your new plug, enter the address again.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Other SunSpec inverter";
  @override
  String get koppelStapSma =>
      "Ask your installer to turn on Modbus in your SMA inverter. After that the app reads without a password. Type the IP address here.";
  @override
  String get koppelStapSolarEdge =>
      "Ask your installer to turn on Modbus TCP in your SolarEdge inverter; it only works over a network cable. Only one device can connect at a time. The app tries port 1502 and 502 by itself.";
  @override
  String get koppelStapSunSpec =>
      "Ask your installer to turn on Modbus TCP (SunSpec). Tell them: the app only reads.";
  @override
  String get koppelStapVictron =>
      "On your Victron GX screen: Settings → Integrations → Modbus TCP Server → on. Choose read-only if you can.";
  @override
  String get koppelStapZendure =>
      "In the Zendure app, add HEMS and then close it again. That turns on the local API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Done: your battery is ${percent(pct)} full now.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Your battery will be full around $tijd; switch your appliances on after that.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Link your meter or inverter";
  @override
  String get koppelIntro =>
      "Is there a smart meter or inverter on your wifi? Then the app shows what you really generate right now. Read only, only at home.";
  @override
  String get koppelZoeken =>
      "Looking for meters that announce themselves on your wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Search again";
  @override
  String get koppelNietsGevonden =>
      "No meter found that announces itself on your wifi. Most brands don't: choose your brand below.";
  @override
  String get koppelKiesMerk =>
      "Or choose your brand";
  @override
  String get koppelIpAdres =>
      "IP address";
  @override
  String get koppelIpHulp =>
      "You'll find it in your router's app or on the device's small screen. It looks like 192.168.1.23.";
  @override
  String get koppelTest =>
      "Test";
  @override
  String get koppelBewaar =>
      "Save";
  @override
  String get koppelOntkoppel =>
      "Unlink";
  @override
  String koppelLaatstGezien(String tijd) =>
      "last seen $tijd";
  @override
  String get koppelNogNietGezien =>
      "not seen yet";
  @override
  String koppelGeluktTerug(String kw) =>
      "Done: your meter says you're feeding $kw\u00A0kW into the grid now.";
  @override
  String get koppelStapHomeAssistant =>
      "In Home Assistant, make a long-lived access token under your profile → Security and paste it below. Type the IP address of your Home Assistant (port 8123). The app reads the grid, panels and battery as your Energy dashboard knows them. Best make a separate user without admin rights for it.";
  @override
  String get koppelStapYouless =>
      "Type the IP address of your YouLess; you find it in your router. The app reads the power from the YouLess itself, without a cloud. Is there a password on it? Then the app cannot read it, because the app does not log in. Leave the password on.";
  @override
  String get koppelStapEsphome =>
      "Type the IP address of your SlimmeLezer or other ESPHome P1 reader. ESPHome's web server must be on; on the SlimmeLezer it is on by default. The app only reads the power.";
  @override
  String get koppelStapPowerfox =>
      "Type the IP address of your poweropti and, below, the device ID from the label. The local link only works with the paid powerfox PRO service and firmware v2.02.07 or newer.";
  @override
  String get koppelStapWattwaechter =>
      "Type the IP address of your WattWächter. Did you turn on API security? Then paste the read token from Einstellungen → API-Sicherheit below. If it gives no power, first unlock your meter's PIN.";
  @override
  String get koppelStapSmaMeter =>
      "Type the IP address of your SMA Energy Meter or Sunny Home Manager. The meter sends its readings into your network by itself; your router must let multicast through.";
  @override
  String get koppelStapFritz =>
      "Type the IP address of your FRITZ!Box (usually 192.168.178.1) and a FRITZ!Box user with the Smart Home right; best make a separate user for it. The app only reads what your FRITZ!Smart Energy 250 measures.";
  @override
  String get koppelStapTasmota =>
      "Type the IP address of your Tasmota device. For a plug, leave Value empty. For an IR reader on your meter, type the name from your script, for example SML.Power_curr. If there is a web password, fill it in.";
  @override
  String get koppelStapGoodwe =>
      "Turn on Modbus TCP in the SEMS+ app; your inverter must be online for this. If that does not work, ask your installer. Type the IP address of your inverter here. The app only reads.";
  @override
  String get koppelStapAnker =>
      "In the Anker app, turn on Modbus TCP under the third-party settings (Three-Party Control). Type the IP address of your Solarbank or Smart Meter here. Works with Solarbank Max, XE and 4 E5000 Pro, not with Solarbank 1, 2 or 3.";
  @override
  String get koppelStapPeblar =>
      "On your Peblar's web page, make a token for the local API under the advanced settings and paste it below. Type the charger's IP address here. Firmware 1.6 or newer.";
  @override
  String get koppelStapGoE =>
      "In the go-e app, turn on the local HTTP API v2. Type your charger's IP address here. The app only reads whether the car charges and how fast.";
  @override
  String get koppelStapNrgkick =>
      "In the NRGkick app, turn on the local API. Type the IP address here. If you set a user name and password for the API, fill them in.";
  @override
  String get koppelStapKebaP30 =>
      "Ask your installer to turn on the UDP interface with DIP switch DSW1.3 inside the charger. Type the IP address here. Do not use Modbus at the same time.";
  @override
  String get koppelStapKebaP40 =>
      "In the KEBA eMobility app, turn on Modbus TCP. Type your charger's IP address here. Do not use the UDP interface at the same time.";
  @override
  String get koppelStapCfos =>
      "Type the IP address of your cFos Power Brain. If the web page has a password, fill in the user and password.";
  @override
  String get koppelStapWarp =>
      "Type the IP address of your WARP charger. The app reads its built-in meter; a WARP without a meter gives no power.";
  @override
  String get koppelStapSessy =>
      "Type the IP address of your Sessy and the user name and password printed on the dongle. The app reads the battery's charge and power.";
  @override
  String get koppelStapSessyP1 =>
      "Type the IP address of your Sessy P1 dongle and the user name and password printed on the dongle. The app reads what you take from and feed into the grid.";
  @override
  String get koppelStapFenecon =>
      "Type the IP address of your FEMS. The read interface comes with FEMS. Did you change the guest password? Then fill in the new one below.";
  @override
  String get koppelStapIndevolt =>
      "In the Indevolt app, turn on the local interface (HTTP). Type your battery's IP address here.";
  @override
  String get koppelStapEcoflow =>
      "Turn on Modbus TCP for your EcoFlow STREAM, as EcoFlow describes. Type the IP address of your system's main unit here. The app only reads.";
  @override
  String get koppelStapBluetti =>
      "Turn on Modbus TCP on your BLUETTI's web page. Type the IP address here. The app only reads.";
  @override
  String get koppelStapBluettiMeter =>
      "Turn on Modbus TCP on your BLUETTI S Meter's web page. Type the IP address here. The app only reads.";
  @override
  String get koppelStapHomevolt =>
      "Ask Tibber support to turn on your Homevolt's local interface. Then type the IP address and the password of your Homevolt's web page here.";
  @override
  String get koppelWaaromInstallateur =>
      "Why through your installer?";
  @override
  String get koppelWaaromZo =>
      "Why is this needed?";
  @override
  String get koppelWaaromSma =>
      "SMA ships with Modbus off. Turning it on needs an installer login, in the same menu as the grid settings, which SMA protects with an extra Grid Guard code. That's why your installer does this. After that, the app reads without a password.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec sits in your KOSTAL's advanced settings. Those aren't open to the owner: logging in as installer needs the installer's service code. After that, the app reads without a password.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP is off by default. It's turned on in SolarEdge Go, the installers' app, in the menu used to commission the inverter. That's why you ask your installer.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Good to know: a SolarEdge inverter allows only one Modbus connection at a time, and only over a network cable. If a home battery, energy manager, evcc or another app already uses it, only one of the two can connect: the app or that system. The app then says it can't reach the inverter. In that case, link that system instead (the app also reads evcc and Home Assistant) or a separate meter, such as a P1 meter or a Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 for Modbus TCP is off by default on the WiNet-S, and Sungrow advises turning on only what's needed. Sungrow doesn't say whether owners may do this themselves; your installer can.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP is turned on in the SEMS+ app. GoodWe doesn't say whether a regular owner account can do that. If you can't, your installer can. The app only reads.";
  @override
  String get koppelWaaromKebaP30 =>
      "The DIP switch is inside the charger. To reach it, the housing has to come off, and behind it is mains voltage. That's a job for an electrician: don't open the charger yourself.";
  @override
  String get koppelWaaromHomevolt =>
      "The Homevolt's local interface is off by default. Only Tibber support can turn it on; they first check whether it's possible for your battery. After that, you set your own password for your Homevolt's web page.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox only opens the poweropti's local interface with the paid PRO service. Without PRO, the app can't read your poweropti, even with the right device ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "The app only reads. With a token from a separate user without admin rights, the app gets no more access than it needs. Want to stop? Delete that token or that user in Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Tells the app what you feed in or take from the grid right now.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Tells the app what your panels produce right now.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Tells the app how full your battery is.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Tells the app whether your car is charging.";
  @override
  String get koppelZoekMerk =>
      "Search for your brand";
  @override
  String get koppelZoekGeen =>
      "No brand found.";
  @override
  String get koppelZoekViaHub =>
      "Brand not listed? If you use evcc or Home Assistant, link that instead: they read many other brands.";
  @override
  String get koppelGHomeWizardVraag =>
      "Do you have a HomeWizard meter or Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "The app cannot read HomeWizard devices directly. Do you already read your HomeWizard in your own Home Assistant or evcc? Then link that: the app reads your meter there.";
  @override
  String get koppelGHomeWizardAndere =>
      "Or link another P1 reader the app does know:";
  @override
  String get koppelKlaarToken =>
      "Have ready: the IP address and a token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Have ready: the IP address and the password.";
  @override
  String get koppelKlaarLogin =>
      "Have ready: the IP address, the user name and the password.";
  @override
  String get koppelKlaarApparaatId =>
      "Have ready: the IP address and the device ID from the label.";
  @override
  String get koppelVraagModbusAan =>
      "Ask your installer whether Modbus TCP is on.";
  @override
  String get koppelSolarEdgeBezet =>
      "Is another system already using the Modbus connection? Your SolarEdge allows only one at a time, and only over a network cable.";
  @override
  String get koppelStapKostalKsem =>
      "In your KOSTAL Smart Energy Meter's web page, turn on “TCP Slave” for Modbus and save the settings. If you can't, ask your installer. Type your KSEM's IP address here. The app only reads. Leave Modbus encryption (TLS) off; the app reads on port 502.";
  @override
  String get koppelStapNeurio =>
      "Type the IP address of your Neurio sensor or Generac PWRview; you find it in your router. The app reads the sensor in your own network, without an account.";
  @override
  String get koppelStapSolakon =>
      "Your Solakon ONE must be in your network, with Modbus TCP on. Type its IP address here; you find it in your router. The app sees the grid only if a Solakon meter is connected. The app only reads.";
  @override
  String get koppelStapSunEnergyXt =>
      "In the SunEnergyXT app, turn on your battery's local mode. Type your battery's IP address here; you find it in the SunEnergyXT app. The app only listens and sends nothing to the battery. A test can take up to 11 seconds. While local mode is on, the SunEnergyXT app cannot control the battery, and cloud strategy changes are blocked. Turn local mode off again to undo this.";
  @override
  String get koppelLoginFout =>
      "The device does not accept the password or token. Check it, type it again and tap Test.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Your FRITZ!Box blocks logins for a while after a wrong password. Wait a few minutes, check the password and tap Test.";
  @override
  String get koppelFritzStrooilicht =>
      "The FRITZ!Smart Energy 250 sees stray light. Check that it sits straight and firmly on your meter's optical port.";
  @override
  String get koppelFritzGeenWaarden =>
      "The FRITZ!Smart Energy 250 gets no values from your meter right now. Is it on the meter's optical port? Try again in a minute.";
  @override
  String get koppelSolakonMeter =>
      "Solakon meter or current clamp connected";
  @override
  String get koppelStekkerVraag =>
      "What is behind this plug? The app uses a plug only for balcony panels, never as your grid connection.";
  @override
  String get koppelStekkerBalkon =>
      "Balcony panels";
  @override
  String get koppelStekkerAnders =>
      "Something else";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Good to know: while local mode is on, you can no longer control the battery with the SunEnergyXT app. If you turn local mode off again, you can, but then this app can no longer read the battery.";
  @override
  String get koppelStapMennekes =>
      "Ask your installer to turn on the Modbus TCP server for energy management systems in your charger. Type your charger's IP address here. Works with the AMTRON 4You 500 and 4Business 700. The app only reads.";
  @override
  String get koppelWaaromMennekes =>
      "MENNEKES's quick guide says only a qualified electrician may turn on the Modbus TCP server in the charger. That's why you ask your installer.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistant's local API needs a local password: set one under “Configuration → Configure local access”. Type your SolarAssistant's IP address here and paste a token from your SolarAssistant below. The app only reads.";
  @override
  String get koppelStapSunStrong =>
      "Type the IP address of your PVS5 or PVS6 here; you find it in your router. Type your PVS's serial number below; it's in the SunStrong Connect app or on the label. Needs firmware 2025.06 or newer on a PVS6, 2025.11 or newer on a PVS5. The app only reads.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong makes the password for your PVS's local API from its serial number. The app works it out from the serial number itself and never shows it. Only that password stays on this phone, in the secure storage; the serial number doesn't.";
  @override
  String get koppelStapBosch =>
      "Works with the K 40 RF (MX400) from Bosch, Buderus and IVT, firmware 15.00.01 or newer. Type the gateway's IP address here; you find it in your router. Type Login and Pass from the gateway's label below. Press the WLAN and Wireless buttons on the gateway together for 1 second (the lights blink blue) and tap Test within 5 minutes. The app only reads.";
  @override
  String get koppelWaaromBosch =>
      "Bosch asks once for Login and Pass from the label and a press on the buttons: that shows you can reach the gateway. The app uses the label's password once to get a token and doesn't store it. Only the token stays on this phone, in the secure storage.";
  @override
  String get koppelKlaarSerienummer =>
      "Have ready: the IP address and your PVS's serial number.";
  @override
  String get koppelKlaarLabel =>
      "Have ready: the IP address and Login and Pass from the gateway's label. You also press two buttons on the gateway.";
  @override
  String get koppelSerienummer =>
      "Serial number";
  @override
  String get koppelLabelLogin =>
      "Login (label)";
  @override
  String get koppelLabelPass =>
      "Pass (label)";
  @override
  String get koppelDrukKnoppen =>
      "Now press the WLAN and Wireless buttons on your gateway together for 1 second. The app is waiting.";
  @override
  String get koppelKnoppenTeLaat =>
      "The buttons weren't pressed. Tap Test again.";
  @override
  String get koppelCertAnders =>
      "This device shows a different certificate than the first time. That's why the app won't connect to it. Did you replace the device? Unlink it and link it again.";
  @override
  String get koppelGroepWarmtepomp =>
      "Heat pump";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Tells the app what your heat pump uses now and how hot your water heater is.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "It works: your heat pump is using $kw\u00A0kW now.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "It works: the water in your water heater is $graden\u00A0°C now.";
  @override
  String get koppelGroepCloud =>
      "Via the internet, with your own key";
  @override
  String get koppelGroepCloudUitleg =>
      "For brands the app cannot read on your wifi, or when that does not work. You make a key yourself in your account with the brand.";
  @override
  String get koppelWerktViaInternet =>
      "Works via the internet: the app reads the brand's server, not the device on your wifi.";
  @override
  String get koppelStapFoxEss =>
      "Log in to Fox ESS Cloud. In your personal center, under API management, generate an API key. Below, choose the server you log in to and paste the key. The app only reads, at most once a minute.";
  @override
  String get koppelStapSenec =>
      "Log in to developer.senec.com with your existing SENEC account. Subscribe to a product there; this gives you a subscription key. Paste it below. The app only reads, at most once a minute.";
  @override
  String get koppelStapVictronVrm =>
      "Does the link with your GX on your wifi not work, or are you away from home? Then create an access token in VRM and paste it below. The app only reads, at most once a minute.";
  @override
  String koppelWaaromCloud(String merk) =>
      "The data goes from the $merk server straight to this phone, with your own key. There is no server of ours in between. The key stays only on this phone, in its secure storage. Want to stop? Unlink here, or delete the key in your account with $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Have ready: a key you make yourself in your account with $merk.";
  @override
  String get koppelCloudSleutel =>
      "Your own key";
  @override
  String get koppelKiesInstallatie =>
      "You have more than one installation in VRM. Choose below which one the app reads; it is tested at once.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "The key does not work (any more). Make a new one in your account with $merk, paste it here and tap Test.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw will replace $oud. The app reads one device of each kind.";
  @override
  String get koppelAdresKloptNiet =>
      "This address isn't right. It looks like 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Your key works, but there is no system in your account with $merk. Make the key in the account your installation belongs to.";
  @override
  String get koppelFoxServerNakijken =>
      "Did you choose the server you log in to above?";
  @override
  String get koppelViaInternetKort =>
      "via the internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "The key was wiped from this phone. Delete it in your account with $merk too.";
  @override
  String get koppelOntkoppelVraag =>
      "Unlink?";
  @override
  String get koppelOntkoppelUitleg =>
      "The app stops reading and wipes the key or password from this phone. You can link again later.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "The app stops reading. You can link again later.";
  @override
  String get koppelToonSleutel =>
      "Show text";
  @override
  String get koppelVerbergSleutel =>
      "Hide text";
  @override
  String get koppelOpslaanVraag =>
      "The test worked. Do you want to save this device before you go back?";
  @override
  String koppelGekoppeld(String label) =>
      "Linked: $label. The app now shows your real measurements.";
  @override
  String get koppelTestBezig =>
      "Testing…";
  @override
  String get koppelNietOpIphone =>
      "This brand doesn't work on iPhone yet. The app does not read it here.";
  @override
  String get koppelIntroCloud =>
      "Link your meter, inverter, battery, EV charger or heat pump. Then the app shows what you really generate and use right now. The app only reads: most brands on your own wifi, a few via the internet with your own key.";
  @override
  String get koppelProefUitlegCloud =>
      "New: the app only reads, on your own wifi or via the internet with your own key. A test report helps us.";
  @override
  String get koppelSerienummerKort =>
      "Type the whole serial number of your PVS, as on the label.";
  @override
  String get koppelGekoppeldKort =>
      "linked";
  @override
  String koppelGeluktWatt(String w) =>
      "Done: your meter says $w\u00A0W now.";
  @override
  String koppelZoekAantal(int n) =>
      "Brands found: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "The brand's server is not answering right now. Do you have internet? Try again in a few minutes.";
  @override
  String get onlineApparaatCloud =>
      "Your linked device, via the brand's server";
  @override
  String get onlineStuurtSleutel =>
      "Sent: your own key for that brand. Back: the readings of your device.";
  @override
  String get eigenPrijsTitel =>
      "Your own electricity price";
  @override
  String get eigenPrijsNiet =>
      "With your own Tibber account";
  @override
  String get eigenPrijsUitleg =>
      "Do you have a dynamic contract with Tibber? Then log in with your own Tibber account. The app then plans with your own price per quarter hour, everything included. This is a beta, in test versions only.";
  @override
  String get eigenPrijsWaarom =>
      "Why?";
  @override
  String get eigenPrijsWaaromTekst =>
      "The prices go from Tibber straight to this phone. There is no server of ours in between. Your login stays encrypted on this phone. Want to stop? Tap Disconnect here: the app then deletes your login and your prices. If you turn on the encrypted backup of device keys, your login goes into the backup, encrypted with your passphrase. To withdraw your permission completely, do it in your Tibber account.";
  @override
  String get eigenPrijsInloggen =>
      "Log in to Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "After logging in you land on a SunMoment page. Copy the address of that page and paste it here.";
  @override
  String get eigenPrijsPlakVeld =>
      "Address after logging in";
  @override
  String get eigenPrijsKoppel =>
      "Connect";
  @override
  String get eigenPrijsGekoppeld =>
      "Connected. The app plans with your own price.";
  @override
  String get eigenPrijsBron =>
      "Source: Tibber (your own contract)";
  @override
  String get eigenPrijsOntkoppel =>
      "Disconnect";
  @override
  String get eigenPrijsOpnieuw =>
      "Log in to Tibber again to keep using your own price.";
  @override
  String get eigenPrijsFout =>
      "Connecting did not work. Log in again and paste the new address.";
  @override
  String get eigenPrijsKiesHuis =>
      "Which home?";
  @override
  String get eigenPrijsGeenHuis =>
      "There is no home in your Tibber account.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Your own price is below zero ${isToday ? "today" : "tomorrow"} from $van to $tot: you get paid for the electricity you use then. Anything that has to run anyway is best run then.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Your own price is below zero now, until $tot: you get paid for the electricity you use. Anything that has to run anyway is best run now.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Your prices are known until $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Today's prices are known. Tomorrow's usually come in the course of the afternoon.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Your prices for today and tomorrow are known.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "No prices from Tibber have come in yet. The app will try again later.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Your Tibber price is in $munt. The app cannot handle that currency yet, so it plans without your own price.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Your Tibber price is in $munt, but the app works in $hier here. So it plans without your own price.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "This is not the address after logging in. Copy the address of the SunMoment page and paste it here.";
  @override
  String get eigenPrijsGeweigerd =>
      "You did not give Tibber permission. Nothing has been linked.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber cannot be reached right now. Try again shortly with the same address.";
  @override
  String get eigenPrijsPlakken =>
      "Paste";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Disconnect?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "The app deletes your Tibber login and your prices on this phone. After that it plans without your own price again.";
  @override
  String thuisPrijsNiet(String bron) =>
      "With the prices from $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Source: $bron (in your home)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Plan with the prices from $bron";
  @override
  String get thuisPrijsVoor =>
      "The app then plans with these prices, not with the hourly prices it fetches itself.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "The app reads your electricity prices on your own wifi, straight from $bron. They stay on this phone. The app takes the price as $bron gives it. Are taxes and markup not in it? Then the amounts in the app are without them too.";
  @override
  String thuisPrijsLezen(String bron) =>
      "The app is asking $bron for the prices.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron gives no prices. Set up your electricity price there first.";
  @override
  String thuisPrijsVast(String bron) =>
      "In $bron the price is the same all day. So for the price it does not matter when you switch something on.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron asks for a password. The app cannot read the prices then.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron cannot be reached right now. The app can only read the prices at home, on your own wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "The app cannot read the answer from $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron gives the prices in $munt. The app cannot plan with that currency.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron gives the prices in $munt, but the app works in $hier here. Check that the currency in $bron is right.";
  @override
  String get thuisPrijsDagNiet =>
      "The prices for this day are not on this phone yet.";
  @override
  String get thuisPrijsOpen =>
      "Open the app at home, on your own wifi. It then fetches them.";
  @override
  String get onlineEigenPrijs =>
      "Your own electricity price, at Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Sent: your own Tibber login. Back: your own prices.";
  @override
  String get onlineViaInternet =>
      "A device you linked via the internet, with your own key, does appear in this list.";
  @override
  String get koppelGroepLaadpaal =>
      "EV charger";
  @override
  String koppelGeluktLaden(String kw) =>
      "It works: your charger is charging at $kw\u00A0kW now.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Stays only on this phone, in its secure storage.";
  @override
  String get koppelApparaatId =>
      "Device ID";
  @override
  String get koppelWachtwoord =>
      "Password";
  @override
  String get koppelWachtwoordAlsAan =>
      "Password (only if it is on)";
  @override
  String get koppelGebruiker =>
      "User name";
  @override
  String get koppelMeetwaarde =>
      "Value";
  @override
  String get koppelMeetwaardeHulp =>
      "Empty for a plug. For a meter reader, for example SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "First fill in the key or password.";
  @override
  String koppelGeluktAf(String kw) =>
      "Done: your meter says you're taking $kw\u00A0kW from the grid now.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Done: your inverter says your panels are producing $kw\u00A0kW now.";
  @override
  String get koppelGelukt =>
      "Done: the device answers.";
  @override
  String get koppelStapHomeWizard =>
      "Turn on the local API for your P1 meter in the HomeWizard app.";
  @override
  String get koppelStapFronius =>
      "Have a Fronius GEN24? Open your inverter's web page, go to Communication → Solar API and turn it on. If that doesn't work, ask your installer.";
  @override
  String get koppelApiUit =>
      "The local API is still off.";
  @override
  String get koppelNietBereikbaar =>
      "Can't reach it. Are you at home on your wifi?";
  @override
  String get koppelToestemming =>
      "Can the app use your home network? Turn on Local Network in Settings → SunMoment.";
  @override
  String get koppelOnbekend =>
      "This device gives an answer the app doesn't know. Is the brand you chose right? Then send us the test report below.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'This device asks for a password. The app does not log in, so it cannot read it for now.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'This device asks for a password or token. Fill it in below and tap Test again.';
  @override
  String get amKoppelBezet =>
      'The device answers, but other apps are reading it right now. Try again in a minute.';
  @override
  String get amKoppelMeterPin =>
      "Your WattWächter is not getting a power reading from your meter yet. Is it on the meter's optical port? If it still gives nothing, first unlock your meter's PIN.";
  @override
  String get amKoppelEsphomeNamen =>
      'Your ESPHome reader has no sensors named “Power Consumed” and “Power Produced”. The app only reads those names, as the SlimmeLezer has them.';
  @override
  String get amKoppelLocalNaam =>
      "Doesn't the name work? Then type the IP address; you can find it in your router.";
  @override
  String get amKoppelShellyGeenEm =>
      'This Shelly has no energy meter the app reads. The app reads a Shelly EM, 3EM, Pro 3EM, Pro EM or EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      "The device answers, but is not getting data from your meter right now. Is it properly on the meter's port? Try again in a minute.";
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant answers, but your Energy dashboard does not know a grid, panels or battery yet. Set them up there and tap Test again.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'The app cannot find that value in your Tasmota device. It does give: $paden. Type one of them under Value.';
  @override
  String get koppelGeenThuisAdres =>
      "This isn't an address on your own wifi. The app sends nothing there.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Appliances via Home Connect (beta)";
  @override
  String get hcUitleg =>
      "For Bosch, Siemens, Neff, Gaggenau and Constructa. The app sees when your washing machine, dryer or dishwasher is done.";
  @override
  String get hcWaarom =>
      "You log in on Home Connect's own page, in your browser. The app never sees your password. The key stays on this phone. Only if you turn on the encrypted backup of device keys does it go into the backup, encrypted with your passphrase. The app only starts something when you tap.";
  @override
  String get hcKoppel =>
      "Link Home Connect";
  @override
  String get hcCodeUitleg =>
      "Log in on the Home Connect page. Does it ask for a code? Then type this code:";
  @override
  String get hcOpenPagina =>
      "Open the page";
  @override
  String get hcKopieerCode =>
      "Copy the code";
  @override
  String get hcWachten =>
      "Waiting until you are logged in…";
  @override
  String get hcVerlopen =>
      "The code has expired. Please try again.";
  @override
  String get hcGeweigerd =>
      "You gave no permission. Nothing is linked.";
  @override
  String get hcGekoppeld =>
      "Linked with Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect shows no washing machine, dryer or dishwasher.";
  @override
  String get hcKiesMachine =>
      "Which machine is this?";
  @override
  String get hcNietGekozen =>
      "Not chosen yet. Tap to choose.";
  @override
  String get hcOntkoppelVraag =>
      "The Home Connect key leaves this phone. Your machines notice nothing. The permission you gave stays at Home Connect until you withdraw it there.";
  @override
  String hcKlaarOm(String tijd) =>
      "Done at $tijd (says your machine)";
  @override
  String hcStartOm(String tijd) =>
      "Starts at $tijd (says your machine)";
  @override
  String hcNaAdvies(String duur) =>
      "That is $duur later than we suggest.";
  @override
  String hcVoorAdvies(String duur) =>
      "That is $duur before the advice.";
  @override
  String get hcZoalsAdvies =>
      "That is exactly the advice.";
  @override
  String get hcGeenEindtijd =>
      "Your machine has no end time yet.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Set end time to $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Set start time to $tijd";
  @override
  String get hcBevestigTitel =>
      "Set the machine?";
  @override
  String hcBevestigEind(String tijd) =>
      "Your machine starts the chosen programme later and is done at $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Your dishwasher starts the chosen programme at $tijd.";
  @override
  String get hcInstellen =>
      "Set";
  @override
  String get hcNietVerbonden =>
      "Your machine is not connected to Home Connect now.";
  @override
  String get hcBedieningUit =>
      "Turn on remote control on the machine.";
  @override
  String get hcStartUit =>
      "Turn on remote start on the machine. It stays on for about 24\u00A0hours.";
  @override
  String get hcLokaalBezig =>
      "Someone is using the buttons on the machine now. Try again soon.";
  @override
  String get hcNietKlaar =>
      "Your machine is not ready to start. Turn it on and close the door.";
  @override
  String get hcGeenProgramma =>
      "First choose a programme on the machine.";
  @override
  String get hcGelukt =>
      "Done. Your machine is set.";
  @override
  String hcFout(String tekst) =>
      "Home Connect reports: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect cannot be reached now. Please try again later.";
  @override
  String get hcOpnieuwKoppelen =>
      "The link no longer works. Link Home Connect again.";
  @override
  String get hcVernieuw =>
      "Read again";
  @override
  String get hcStaatWacht =>
      "Your machine is now waiting for its start time.";
  @override
  String get hcStaatDraait =>
      "Your machine is running now.";
  @override
  String get hcGeenStarttijd =>
      "Your machine reports no start time yet. Check on the machine whether the time is set.";
  @override
  String get hcNietInAccount =>
      "This machine is no longer in your Home Connect account.";
  @override
  String hcVoegEerstToe(String machines) =>
      "In Home Connect: $machines. Add them to your appliances in the app first.";
  @override
  String get hcOpslagSlot =>
      "Your phone's secure storage cannot be read right now. Unlock your phone and try again.";
  @override
  String get hcOntkoppelTitel =>
      "Unlink?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: your washing machine, dryer or dishwasher (test version only)";
  @override
  String get onlineStuurtHomeConnect =>
      "Sent: your Home Connect key, and the time when you set it.";
  @override
  String liveOver(String kw) =>
      "$kw\u00A0kW to spare now: a good moment to switch something on.";
  @override
  String liveVanNet(String kw) =>
      "You're taking $kw\u00A0kW from the grid now.";
  @override
  String livePanelen(String kw) =>
      "Your panels are producing $kw\u00A0kW now.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Your car is charging at $kw\u00A0kW now.";
  @override
  String liveAutosLaden(String kw) =>
      "Your cars are charging at $kw\u00A0kW together now.";
  @override
  String get liveAutoDuurUur =>
      "That charging comes from the grid now, in an expensive hour.";
  @override
  String get liveWachtAlsHetKan =>
      "Your panels are producing much less than expected right now. Wait if you can.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Measured now: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Your battery is ${percent(pct)} full.";
  @override
  String get liveBatterijVol =>
      "Battery full: what you switch on now comes from the sun.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Charts";
  @override
  String get grafiekStroom =>
      "Power";
  @override
  String get grafiekGisteren =>
      "Yesterday";
  @override
  String get grafiekZon =>
      "Sun, measured";
  @override
  String get grafiekZonVerwacht =>
      "Sun, expected";
  @override
  String get grafiekVanNet =>
      "From the grid";
  @override
  String get grafiekNaarNet =>
      "To the grid";
  @override
  String get grafiekHuis =>
      "Home";
  @override
  String get grafiekHuisUitleg =>
      "Home use is worked out: grid plus sun plus battery.";
  @override
  String get grafiekBesteUren =>
      "Best hours";
  @override
  String get grafiekPrijzen =>
      "Electricity prices";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Higher means more expensive. You see amounts once you fill in your own price per kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Below the line the price is below zero.";
  @override
  String get grafiekBatterij =>
      "Battery";
  @override
  String get grafiekApparaten =>
      "Appliances";
  @override
  String get grafiekAuto =>
      "Car charging";
  @override
  String get grafiekWarmtepomp =>
      "Heat pump";
  @override
  String get grafiekPerDag =>
      "Per day";
  @override
  String get grafiek7Dagen =>
      "7 days";
  @override
  String get grafiek30Dagen =>
      "30 days";
  @override
  String get grafiekAlleenOpen =>
      "Measured while the app was open.";
  @override
  String get grafiekGeenMeting =>
      "Measured charts appear once you link a meter, inverter or battery.";
  @override
  String get grafiekNogNiets =>
      "Nothing to show yet.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sun: highest $kw at $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "From the grid $vanNet, to the grid $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Battery now $nu, lowest $laag, highest $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: highest $kw, today $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sun $zon, from the grid $vanNet, to the grid $naarNet.";
  @override
  String get grafiekNu =>
      "Now";
  @override
  String get grafiekGoedkoopsteUur =>
      "Cheapest hour";
  @override
  String get grafiekDeelsGemeten =>
      "Partly measured";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct self-used";
  @override
  String get grafiekGemiddeldPerDag =>
      "Average per day";
  @override
  String get grafiekGemiddeld =>
      "Average";
  @override
  String get grafiekSamenVandaag =>
      "Total today";
  @override
  String get grafiekTotNu =>
      "So far";
  @override
  String get grafiekNietGemeten =>
      "Not measured";
  @override
  String get grafiekToonTabel =>
      "Show as table";
  @override
  String get grafiekVerbergTabel =>
      "Hide table";
  @override
  String get grafiekKTijd =>
      "Time";
  @override
  String get grafiekKDag =>
      "Day";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Measured by your $bron at $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "While you are on net metering, the time of day saves no money."
        : "While you are on net metering, using it yourself is only worth the feed-in costs: ${approx(kosten)} per kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu From $vanaf, using it yourself is worth ${approx(later)} per kWh more than feeding it in.";
  }
  @override
  String opDag(int weekday) => const ['on Monday', 'on Tuesday', 'on Wednesday', 'on Thursday', 'on Friday', 'on Saturday', 'on Sunday'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Your phone is blocking notifications from SunMoment.";
  @override
  String get betalingNogVerwerkt => "Your payment is still being processed. This can take a while.";
  @override
  String get betalingNogVerwerktVervolg =>
      "You don't need to pay again. Later, tap “$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Check again";
  @override
  String get winkelBezig => "Working, one moment…";
  @override
  String get terugbetaaldTekst => "The full version is off: the store no longer shows your purchase. This happens after a refund, or when the store is signed in with another account.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Today the time no longer matters.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Cheap tomorrow: $venster.";
  @override
  String get geenWeerbericht => "No forecast";
  @override
  String get geenWeerberichtTekst => "Once it works again, you'll see your moment.";
  @override
  String get meldTochThuistijd => "Notify anyway, on home time";
  @override
  String meldingenTijdThuis(String plaats) => "Notifications follow $plaats time.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "From tomorrow your battery will be running low. Better do the laundry today." : "From tomorrow your battery will be running low.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "From tomorrow: $woord up to and including ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "The sun does not rise here these days.";
  @override
  String get gebruikGoedkopeUren => "Use the cheap hours.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Wait until tomorrow." : "Wait until ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Has to be today? $venster." : "Has to be tomorrow? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen days free, then pay once if you want to.";
  @override
  String get kiesEerstPlaats => "Choose your town first.";
  @override
  String get kiesPlaatsUitLijst => "Tap your town in the list.";
  @override
  String get zonVoorbijVandaag => "Today's sun is over.";
  @override
  String get zonnigsteUrenVoorbij => "Today's sunniest hours are over.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Free for $days more day', other: 'Free for $days more days');
  @override
  String get weerKort => "Weather: German Weather Service (DWD)";
  @override
  String get prijsRedenMinstDuur => "The least expensive time that fits.";
  @override
  String get jaMeldHetMe => "Yes, let me know";
  @override
  String get eenPrijsAnders =>
      "Another contract? Change it here.";
  @override
  String get alElders => "Already using SunMoment elsewhere?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Least expensive";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Do you have this tariff: $naam? Cheap: $uren.";
  @override
  String get landVraagDureUren =>
      "Does power cost more at set hours for you?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Less sun tomorrow.";
  @override
  String get rekenhulpTitel => "What is your own power worth?";
  @override
  String get rekenhulpUitleg => "Fill in what a kWh from the grid costs and what you get for a kWh you export. Then you see what a kWh from your own roof is worth.";
  @override
  String get zelfGebruikGeenWinst => "With your tariff, using your own power saves no money. The time does not matter.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Here your solar power earns more when you export it. So your appliances are planned in the cheapest hours, not on the sun.";
  @override
  String get boilerOpPrijs =>
      "Water heater: let it heat up in the cheapest hours, not on the sun. Your solar power earns more when you export it.";
  @override
  String get zonGelijkPrijsTelt =>
      "Here your solar power earns at least as much when you export it. So your appliances are planned in the cheapest hours, not on the sun.";
  @override
  String get boilerOpPrijsGelijk =>
      "Water heater: let it heat up in the cheapest hours, not on the sun. Your solar power earns at least as much when you export it.";
  @override
  String get zonAllesVerkocht =>
      "All your solar power is sold. What you use at home comes from the grid. The time does not matter for your bill.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Here power you export earns more than power from the grid costs. Better to run your appliances when the sun is not on your panels, for example after sunset${rond == null ? '' : ' (around $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Better after sunset';
  @override
  String autoMorgenZon(String kwh) =>
      "Tomorrow your roof gives the car about $kwh\u00A0kWh. Tonight, charge only what you need tomorrow morning.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "e-bike", 'laptop' => "laptop", 'phone' => "phone or power bank", 'tools' => "tool batteries", 'mower' => "robot mower", _ => id };
  @override
  String get kleineApparatenVraag => "What do you like to charge with solar power?";
  @override
  String get kleineApparatenUitleg => "The Today screen then shows when your panels give enough for it. What each charger uses is an estimate.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "From $van to $tot your panels give enough for: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balcony kit";
  @override
  String get salderenKlopt => "That's right";
  @override
  String get salderenAnders => "Mine is different";
  @override
  String get salderenToch => "Still want to run on your own sun?";
  @override
  String get salderenDagzinAan => "Show the best moment";
  @override
  String get huisgenootVraag => "Not living alone? Link your housemate: then you both see what is already running.";
  @override
  String get autoThuisVraag => "When is the car at home in the daytime?";
  @override
  String get autoAlleenWeekend => "Only at the weekend";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Not much sun today. Wait until $dag." : "Not much sun tomorrow. Wait until $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculated without a home battery. Have one? Add it under $waar.";
  @override
  String salderenZin(String plaats) =>
      "In $plaats you usually have net metering: what you export is offset against what you use. The time of day then changes little on your bill.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'When do you want to hear it?';
  @override
  String get wanneerOchtend => 'In the morning';
  @override
  String get wanneerAvond => 'The evening before';
  @override
  String get wanneerMoment => 'When it is time';
  @override
  String get wanneerAllebei => 'Morning and the evening before';
  @override
  String get wanneerMomentUitleg => 'The notification comes when the appliance should go on.';
  @override
  String get kanaalDag => 'Daily notification';
  @override
  String get kanaalDagUitleg => 'The best moment for your appliances';
  @override
  String get stilVraag => 'The app went quiet for a while because you had not opened it. Were you away?';
  @override
  String get stilTerug => "Yes, I'm back";
  @override
  String get stilGeen => 'No notifications, thanks';
  @override
  String get ietsAnders => 'Something else?';
  @override
  String get balkonsetTelt => 'A balcony kit counts too.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Not much sun today. Cheap: $venster.' : 'Not much sun tomorrow. Cheap: $venster.';
  @override
  String get proefVoorbijGrijs => "Your trial is over. You're not missing anything today: there is little sun.";
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Sunny $window.';
  @override
  String redenWisselend(String window) => 'Partly sunny: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Setting it later? Pick the setting that makes it start around $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Have it start around $tijd';
  @override
  String get timerWeetNietUitleg =>
      "Not sure which timer your machine has? Then the app tells you when it should start.";
  @override
  String regelTimerAanname(String uren) =>
      'The app assumes a timer that reaches at most $uren ahead.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'More';
  @override
  String get grpPlaatsPanelen => 'Place and panels';
  @override
  String get grpMeldingenThuis => 'Notifications and home';
  @override
  String get tipsTitel => 'Tips';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Here you are paid more for your solar power than power from the grid costs. Using it yourself then earns no money. That is why the app shows no amount.';
  @override
  String get maandBlokken =>
      'Here your price depends on how much power you use per month, not on the hour.';
  @override
  String get gratisTot24Kwh =>
      'At most 24\u00A0kWh a day is free in these hours. Above that you pay your cheapest rate from the other hours. Check your contract.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "You still have net metering until $jaar. Until then the time of day changes little on your bill. After that: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "You still have net metering until $jaar. Under “Export payment per kWh”, enter what your supplier pays per kWh for power you export. That counts from $jaar. Not sure? Leave the field empty.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} used";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Of that, $kwh extra because of the time";
  @override
  String waaromGebruikt(String kwh) =>
      "This run uses $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Switch it on now and it runs entirely on sun."
      : pct >= 50
          ? "Switch it on now and it runs mostly on sun."
          : "Switch it on now and it runs partly on sun.";
  @override
  String get faqTitel =>
      "Frequently asked questions";
  @override
  String get faqNietErbij =>
      "Can't find your question? Send us a message.";
  @override
  String get faqAlleenEngels =>
      "";
  @override
  String get aannameThuis =>
      "The app assumes someone is home during the day.";
  @override
  String kloptNietPad(String a, String b) =>
      "Not right? Change it under $a → $b.";
  @override
  String get perWeekAanname =>
      "These are usual numbers; you did not enter them yourself. Not right? Tap “$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "With these numbers the app picks the sunniest days of the week for each appliance. Today's plan does not change. A dash (–) means: no number yet, so no weekly suggestion for that appliance.";
  @override
  String get tijdAanpassen =>
      "Change time";
  @override
  String get anderMoment =>
      "Started at another time";
  @override
  String get anderMomentUitleg =>
      "Pick the time. The app counts the sun of that moment.";
  @override
  String dagMeesteZon(String venster) =>
      "Most sun around $venster.";
  @override
  String get dagPlanKomt =>
      "The plan with times comes the day before, under “$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Without panels the sun changes nothing on your bill. The app cannot tell if it will rain.";
  @override
  String get plaatsGeenPostcode =>
      "Searching by postcode is not possible. Type the name of your town, or of a larger town nearby.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: on a flat roof, tilted on a frame. $dakPlatLiggend: the panels really lie flat.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "someone in your home";
  @override
  String get terugOpDieTelefoon =>
      "Only that phone can take it back.";
  @override
  String get zelfInvullen =>
      "No, I'll fill it in myself";
  @override
  String get proefAppleVraagt =>
      "Apple will then ask you to confirm a free purchase. You will not be charged.";
  @override
  String proefStartIosLater(int dagen) =>
      "On iPhone and iPad you start the trial yourself, with the button “${proefStartKnop(dagen)}” under $instellingen → $volledigTitel. You are never charged automatically.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Send us a message via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "See the full version";
  @override
  String get typJePlaats =>
      "Type your town";
  @override
  String get geenGpsRegel =>
      "The app doesn't ask for your location. Just type your town.";
  @override
  String get huisgenootStart =>
      "Does a housemate already use SunMoment? Scan or paste the code";
  @override
  String get huisgenootStartGeen =>
      "You're linked. Your housemate's settings aren't here yet, so please answer the questions here.";
  @override
  String get huisgenootStartOffline =>
      "No internet. Try again later, or answer the questions yourself.";
  @override
  String herinnerMeOm(String tijd) =>
      "Remind me at $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "You will get a notification at $tijd.";
  @override
  String get gewoneDagLabel =>
      "No weather forecast: this is an ordinary day at this time of year.";
  @override
  String get verwachtingTeOud =>
      "Your last forecast is more than three days old, so it is no longer used.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer to $uren · done around $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer to $uren · starts around $tijd";
  @override
  String get andersMenu =>
      "Another time";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "No notification today, as expected. On a day with enough sun you will hear from the app again."
          : "No notification today, as expected. You will hear from the app again on the first day with enough sun. Expected: $dag.";
  @override
  String get exportWeetJe =>
      "Do you know how much power you exported last year? Then the app counts more precisely.";
  @override
  String get invullen =>
      "Fill in";
  @override
  String get welkomKlein =>
      "No account · a few short questions";
  @override
  String get instellingenBewaard =>
      "Your settings are saved.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Around this time a lot of sun falls on your panels, so ${bijnaAlles ? 'almost all' : 'a large part'} of this run comes from your own sun.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "I miss (put an x between the brackets):\n[ ] hourly prices in my country\n[ ] charging the home battery from the grid\n[ ] something else:\n";
  @override
  String get huisNogEenTelefoon =>
      "Link another phone";
  @override
  String get huisWatGedeeld =>
      "What is shared?";
  @override
  String get huisTelefoonNaam =>
      "What is this phone called?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Only your household sees this name. For example: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Linked with: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Still to do on this phone";
  @override
  String get nieuweTelefoonUitleg =>
      "A few things do not come along in the file. Sort them out here.";
  @override
  String get nieuweTelefoonHuis =>
      "Was your household linked? First unlink your old phone, if you still can. Then link this phone again.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Link this phone";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "From ${datumKort(eind)} you get less for the power you feed in. That is when this app helps you most.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Today' : 'Tomorrow'} $venster electricity costs far more than usual.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Today' : 'Tomorrow'} the time of day makes little difference.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Between $van and $tot, exporting costs you money. Use as much of your solar power as you can yourself then.";
  @override
  String get uurWilIk =>
      "Tell us you want this";
  @override
  String get contractCheckAuto =>
      "The car is not counted. It probably makes the biggest difference for you.";
  @override
  String get contractCheckGroot =>
      "The home battery and the heat pump are not counted. The result is only about the washing machine, dishwasher and dryer.";
  @override
  String get tariefStaatOp =>
      "It is on your yearly statement.";
  @override
  String tariefResultaat(String gap) =>
      "Using it yourself is now worth ${approx(gap)} per kWh more than feeding it in.";
  @override
  String get exportPerUur =>
      "My export price changes every hour";
  @override
  String get exportPerUurUitleg =>
      "The app then uses the wholesale price for each hour. It does not know your supplier's fees or surcharges, so the amount is an estimate. Do you get a fixed price for what you export? Then leave this off.";
  @override
  String get uurTerugGeenBedrag =>
      "You get a different price every hour for what you feed in. The app can only work out the amount for today, with today's prices and your own price per kWh. So here you see kWh and no amount.";
  @override
  String somUurTerug(String gap) =>
      "You get a different price every hour for what you feed in. The app compares with an ordinary time of day: your own price, averaged over the day, minus the wholesale price in the sunny hours, weighted by how much sun there is then. Today that is $gap per kWh. The app does not know your supplier's fees for feeding in.";
  @override
  String get tariefKostenHoe =>
      "How do you pay feed-in costs?";
  @override
  String get tariefKostenPerKwh =>
      "Per kWh";
  @override
  String get tariefKostenVast =>
      "Fixed amount per month or band";
  @override
  String get tariefKostenVastUitleg =>
      "The app does not count a fixed amount per run: one wash on the sun does not change it. Feeding in less can bring you into a lower band.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "The rest (${approxKwh(kwh)}) comes from the grid." : "The rest (${approxKwh(kwh)}): from $from to $to.";
  @override
  String get autoOp1FaseMeer =>
      "On 1 phase, more of it comes from your roof.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Car: little sun left over ${today ? 'today' : 'tomorrow'}. Need to charge anyway? It is sunniest from $from to $to.";
  @override
  String get ampMinUitleg =>
      "Can't set the charging current lower? Then choose the same as above.";
  @override
  String get autoDeelsNet =>
      "Part of it comes from the grid.";
  @override
  String get autoZelf =>
      "Yes, my charger handles it itself";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Water heater: set your heat pump's hot-water programme to $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Chosen by the app: on a day with a forecast, the temperature counts. From 18\u00A0°C up, the app counts nothing; at freezing or below, the full power; in between, part of it.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Is the car at home after all? Then from $from to $to at $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Your battery: tonight ${approxKwh(kwh)}${ochtend ? ', enough until morning' : tot == null ? '' : ', enough until ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Your battery is full around $tijd. After that your sun goes to the grid: that is the best moment for your appliances.";
  @override
  String get accuVangtAlles =>
      "Your battery does not fill up, so it takes in all your surplus. The time of day then matters little.";
  @override
  String accuNietVol(String kwh) =>
      "Your battery does not fill up: your sun puts ${approxKwh(kwh)} into it. What you run in the daytime comes straight from your roof.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Your car and water heater take ${approxKwh(kwh)} of sun first. That does not go into your battery."
          : car
              ? "Your car takes ${approxKwh(kwh)} of sun first. That does not go into your battery."
              : "Your water heater takes ${approxKwh(kwh)} of sun first. That does not go into your battery.";
  @override
  String get omvormerGrens =>
      "Your inverter delivers at most";
  @override
  String get omvormerGrensUitleg =>
      "Empty = no limit. The power is on your inverter or in its app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "That is much more than your panels together ($panels). Is the number right? A typo makes every forecast wrong.";
  @override
  String omvormerVeelMinder(String panels) =>
      "That is much less than your panels together ($panels). Is the number right? The app then never counts more on a sunny day.";
  @override
  String get basisVerbruik =>
      "Your home always uses about";
  @override
  String leegIsAanname(String v) =>
      "Empty = $v (chosen by the app).";
  @override
  String get avondVerbruik =>
      "In the evening your home uses about";
  @override
  String get boilerVermogen =>
      "Power of your water heater";
  @override
  String get ogWegVerbruik =>
      "When I am away, per day";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Between $van and $tot your kit gives ${approx(watt)} more than your home uses. A good moment for: charging or an appliance up to $watt.";
  @override
  String get balkonAllesZelf =>
      "What your kit gives today, your home already uses itself (fridge, router). You don't need to plan anything for it.";
  @override
  String get aannamesTitel =>
      "What does the app assume?";
  @override
  String get aannameEigen =>
      "Chosen by the app";
  @override
  String get aannameZelf =>
      "Filled in";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Your home without appliances: $thuis when someone is home, $weg when nobody is home and at night.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverter: no limit filled in. The app uses the power of your panels." : "Inverter: at most $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Of your panels' power, ${percent(pct)} is lost in cables, the inverter and dirt on the panels. That is the standard value of PVGIS (European Commission).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Water heater: $kw kW, $duur a day.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balcony kit: no power filled in. The app uses $watt. That is the limit for balcony kits, not the power of your own kit."
          : "Balcony kit: at most $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Here your kit may deliver at most $watts watts in total.";
  @override
  String get stekkerRegelsVerschilt =>
      "How many watts are allowed, and whether you may connect it yourself, differs per country.";
  @override
  String get stekkerRegelsKnop =>
      "See the rules where you live";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balcony kit: no power filled in. The app uses $watt${usual ? ', the usual size' : ''}. How many watts are allowed differs from country to country.";
  @override
  String get aannameBron =>
      "Number with a source";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "At home in the daytime: ${overdag == null ? 'differs per day' : overdag ? 'yes' : 'no'}.${terug == null ? '' : " Home again around $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "The app counts one dishwasher run as about $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "The app counts one dryer run as about $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "The link did not open. The address is now on your clipboard.";
  @override
  String get controleTitel =>
      "How to check it yourself";
  @override
  String get controleOpbrengst =>
      "What your panels made in a day: compare with your inverter's app.";
  @override
  String get controleNet =>
      "Less exported to the grid: look at your meter reading.";
  @override
  String get controleBesparing =>
      "Saving: that is an estimate. You cannot measure it.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'What you change here is saved at once.';
  @override
  String get planVerandertVraag =>
      'Your plan will change. Continue?';
  @override
  String get doorgaanKnop =>
      'Continue';
  @override
  String gewijzigd(String wat) =>
      'Changed: $wat';
  @override
  String get ongedaanGemaakt =>
      'Undone.';
  @override
  String get paneelMinder =>
      'One panel fewer';
  @override
  String get paneelMeer =>
      'One panel more';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: one run fewer per week';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: one more run per week';
  @override
  String get anderDakVraag =>
      'A different roof too?';
  @override
  String get anderDakJa =>
      'Yes, different roof';
  @override
  String get zelfdePanelen =>
      'No, same panels';
  @override
  String get vorigeInstellingenTerug =>
      'Restore previous settings';
  @override
  String get vorigeInstellingenUitleg =>
      'You get back the settings from before you took them over. This works for 24 hours.';
  @override
  String get terugzetten =>
      'Restore';
  @override
  String get allesWissen =>
      'Erase everything and start over';
  @override
  String get nietAllesGewist =>
      "Not everything could be erased. Try again.";
  @override
  String get allesWissenUitleg =>
      'Your settings and your savings on this phone will be removed. Your purchase stays.';
  @override
  String get wissenKnop =>
      'Erase';
  @override
  String get nlVoorlichting =>
      'Dutch consumer information';
  @override
  String get woordenlijstTitel =>
      'Glossary';
  @override
  String get paarDagenWeg =>
      'I\'m away for a few days…';
  @override
  List<(String, String)> get woordenlijst => const [
        // P018-5 (29 Nov 2026): the Dutch word on the bill, for who
        // lives in the Netherlands and reads the app in English.
        ('Net metering (in the Netherlands: salderen)',
            'Power you feed in is set off against power you take from the grid.'),
        ('Feed-in costs (in the Netherlands: terugleverkosten)',
            'What your supplier charges you for power you feed in.'),
        ('Feed-in tariff (in the Netherlands: terugleververgoeding)',
            'What your supplier pays you per kWh you feed in.'),
        ('Wp and kWp',
            'Watt peak: what a solar panel produces in a standard test with bright sun (1,000\u00A0W/m², 25\u00A0°C). Outdoors it is usually a bit less, on a cold clear day sometimes more. 1\u00A0kWp is 1,000\u00A0Wp.'),
        // Bills in the UK, Ireland, India and elsewhere (Ofgem: "each unit
        // of electricity ... calculated in kilowatt hours (kWh)").
        ('Unit (on your bill)',
            'Another word for kWh. One unit of electricity is 1\u00A0kWh.'),
        ('Inverter',
            'The box that makes the power from your panels fit for your home.'),
        ('Capacity tariff',
            'You also pay for your peak demand (your highest use at any one moment), not only for your total use.'),
        ('Dynamic contract',
            'The price of your power changes every hour or quarter hour, with the price on the power market.'),
        // P018-3 (29 Nov 2026): the app's own frequent words.
        ('Run', 'One time an appliance runs, for example one wash.'),
        ('Own sun',
            'Power from your own solar panels that you use straight away.'),
        ('Wholesale price',
            'The price of power on the power market, without taxes and without your supplier\'s costs.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'The sun is back';
  @override
  String get meldingenUit => 'Notifications are off';
  @override
  String get hulpTandwiel =>
      '“Settings” here means your phone\'s settings (the gear icon), not the settings in SunMoment.';
  @override
  String get hulpLaatZien =>
      'Not working? Show this screen to someone who can help you.';
  @override
  String get hulpAndereTelefoons => 'Other phones';
  @override
  String get testNietGezien => 'Didn\'t see it?';
  @override
  String get watTeldeMee => 'What was counted';
  @override
  String get weggehaald => 'Removed';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} from your ${balkon ? 'balcony kit' : 'roof'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} extra from your ${balkon ? 'balcony kit' : 'own roof'} by running at this time";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "This run gets ${approxKwh(kwh)} from your ${balkon ? 'balcony kit' : 'roof'}: ${approxPercent(pct)} of what it uses.";
  @override
  String waaromTijdstip(String kwh) =>
      "The difference, ${approxKwh(kwh)}, is extra because of the time. That counts as saved.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "These runs use ${approxKwh(kwh)} of the ${withKwh(over)} that is left over.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Expected ${isToday ? 'today' : 'tomorrow'}: ${approxKwh(kwh)} from your balcony kit";
  @override
  String get batterijNietOplost =>
      "What your battery does not solve: once it is full, the rest goes to the grid. On a grey day it does not fill up; then direct sun counts. And a heavy run in the evening empties it before the night.";
  @override
  String get batterijNetLaden =>
      "The app does not yet count charging from the grid.";
  @override
  String get batterijNetLadenStand =>
      "Does it charge from the grid at night? Then enter how full it is in the morning, under “$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "In your battery's app this is often called reserve. Reserve ${percent(10)}? Choose ${percent(90)}. Is the size already the usable part? Choose ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "More about your battery";
  @override
  String get onlineThuisnetwerk =>
      "The app reads your linked devices in your own home network while the app is open. That does not go over the internet, so it is not in this list.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "battery" : "battery ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "empty";
  @override
  String ogTegelLaagst(int pct) =>
      "lowest ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "around $tijd";
  @override
  String ogRendement(int pct) =>
      "Of what goes into your battery, about ${percent(pct)} comes back. That figure is from one maker of lithium batteries (Tesla Powerwall 3, datasheet 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Of what goes into your lead-acid battery, about ${percent(pct)} comes back. That figure is from a study for the US Department of Energy (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Chosen by the app: without sun your house uses $avondKw\u00A0kW in the evening and $nachtKw\u00A0kW at night.${warmtepompKw == null ? '' : " Your heat pump is added after the sun too: about $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "With your home battery, this counts as saved: how much less your house takes from the grid than if the run started at a normal time (between $van and $tot). The app works that out per half hour, with your battery included.";
  @override
  String get geldBatterijOnbekend =>
      "You have a home battery, but the app does not know its size. So there is no amount here. Enter the size in $instellingen → $grpPlaatsPanelen → $grpDak; then the app includes your battery in the sum.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Not needed";
  @override
  String timerZetVanaf(String tijd) =>
      "Set the timer from $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Nothing to do yet. You'll get a notification at $tijd.";
  @override
  String get landGewijzigdPrijzen =>
      "Country changed. Your prices were cleared.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'This translation has not been checked yet. Seen a mistake? Tell us.';
  @override
  String get nogNietNagekeken => 'not checked yet';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "With everything included you then pay $prijs per kWh on average.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "With everything included you then get money back: $prijs per kWh on average.";
  @override
  String get autoNaApparaten =>
      "Start charging when your other appliances are done, not at the same time.";
  @override
  String get uurprijsGeenBedrag =>
      "With hourly prices a kWh is worth something different every hour. The app does not know those prices for your area yet. So you see kWh and no amount.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Your price during the run, everything included: $prijs per kWh on average. At an ordinary moment ($van–$tot) that day: $gewoon on average.";
  @override
  String get tipEigenDroger =>
      "Worked out for your own dryer (see $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "With panels the app plans on your own sun: in sunny hours your own power is cheapest. On grey days, look in your supplier's app.";
  @override
  String get uurGeenLeverancier =>
      "For the cheap hours, look in your supplier's app.";
  @override
  String get uurKiesZelf =>
      "Choose your cheap hours yourself";
  @override
  String get salderenGestoptTitel =>
      "Net metering has ended";
  @override
  String get salderenGestoptTekst =>
      "Solar power you use yourself is now worth more than power you feed in. Enter your new export payment and feed-in costs so that the amount is right.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Days in your trial on which the app had a plan for you: $dagen. You have not ticked a run yet, so no saving has been counted.";
  @override
  String get nooitVanzelf =>
      "You don't have to do anything. You'll never be charged automatically.";
  @override
  String get koopGratisDal =>
      "Stays free: today's cheap hours.";
  @override
  String koopVia(String winkel) =>
      "You pay once, through $winkel. There are no recurring charges.";
  @override
  String get proefWinkelWeg =>
      "The App Store is not answering right now, so the trial cannot start yet. Check that you are online and signed in to the App Store.";
  @override
  String get herstelNogNiets =>
      "No purchase found yet. Try again in a minute. Also check that you are signed in with the account you used to buy it.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Which appliances, and which timer?";
  @override
  String get toonMijnPlan =>
      "Show my plan";
  @override
  String get timerKlaarOverUitleg =>
      "You choose in how many hours the programme is finished.";
  @override
  String get timerStartOverUitleg =>
      "You choose in how many hours the programme starts (delay start).";
  @override
  String get timerEindtijdUitleg =>
      "You choose a clock time at which the programme is finished.";
  @override
  String get timerGeenUitleg =>
      "You switch the machine on yourself. The app tells you when.";
  @override
  String get timerHulpKnop =>
      "How do I see this on my machine?";
  @override
  String get timerHulpTitel =>
      "How do I set the timer?";
  @override
  List<String> get timerHulpStappen => [
        "Load the machine and choose the programme.",
        "Press the button with the small clock until the number matches what the app says.",
        "Press start. The machine waits and starts by itself. Then tap “$timerGezet” in the app.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "How to tell: you cannot choose less time than the programme takes. Choose 3 hours and it is finished in 3 hours.";
  @override
  String get timerHerkenStartOver =>
      "How to tell: can you choose less time than the programme takes, such as 1 hour? Then you have this timer. Choose 3 hours and it starts in 3 hours.";
  @override
  String get timerHulpMerk =>
      "Every brand has its own name for it: delay start, end time, ready in. Not sure? Look in your machine's manual.";
  @override
  String get zoLaten =>
      "Leave as is";
  @override
  String get geenMeldingen =>
      "No notifications";
  @override
  String get meldingenLaterAan =>
      "You can always turn them on in $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Would you like a notification about this in the morning?";
  @override
  String get plaatsTypHint =>
      "Type the first letters";
  @override
  String get plaatsNietGevonden =>
      "Is your village not in the list? Pick the nearest bigger town. That is accurate enough.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: nothing to do tonight. Set the timer tomorrow morning.';
  @override
  String get testMeldingKnop => 'Send a test notification';
  @override
  String testMeldingTitel(String titel) => 'Example: $titel';
  @override
  String get testMeldingUitleg =>
      'This is a test. Your morning notification will look like this.';
  @override
  String get testMeldingGestuurd =>
      'Test notification sent. Don\'t see it? Look at “$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'The test notification could not be sent.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "At home and away";
  @override
  String get stilleUrenTitel =>
      "Don't plan while you sleep";
  @override
  String stilleUrenTijden(String from, String to) =>
      "From $from to $to.";
  @override
  String get thuisKortIemand =>
      "Someone home in the day";
  @override
  String get thuisKortWeg =>
      "Nobody home in the day";
  @override
  String thuisKortVanaf(String tijd) =>
      "Home from $tijd";
  @override
  String get thuisKortPerDag =>
      "Different per weekday";
  @override
  String get stilleUrenAanKort =>
      "not while you sleep";
  @override
  String wegKort(String datum) =>
      "away to $datum inclusive";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · export $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · export $back · costs $cost";
  @override
  String warmtepompKort(String kw) =>
      "Heat pump: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "In Denmark the app adds your grid company's tariff for each hour by itself. Do not enter it here.";
  @override
  String get allInNettariefKies =>
      "In Denmark the app adds your grid company's tariff for each hour. First choose your grid company under $instellingen → $stroomEnPrijs. Until then you see no amounts.";
  @override
  String get meldingOplossen =>
      "Fix it";
  @override
  String get batterijVooraf =>
      "Your phone limits this app's battery use. A notification can then come late or not at all. Set the app's battery use to “Unrestricted”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "You can also start the trial later, when the sun is back.${zon ? ' Until then today\'s sunniest moment stays free.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "No run or tip followed has been counted yet in your $dagen-day trial: there was little sun.";
  @override
  String proefNietsGeteld(int dagen) =>
      "No run or tip followed has been counted yet in your $dagen-day trial.";
  @override
  String get thuisWisselt =>
      "Varies by day";
  @override
  String get thuisWisseltDagen =>
      "Tap the days when someone is home in the daytime.";
  @override
  String get thuisWisseltMeer =>
      "You can choose a time for each day in $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Prefer not to run it at night?";
  @override
  String get nieuwTijden =>
      "The app now chooses your start times more precisely. They can differ from what you are used to.";
  @override
  String get nieuwOverdagWeg =>
      "Nobody home during the day? The app now says what to do before you leave and what to do when you come home.";
  @override
  String get nieuwAutoZon =>
      "Your car now gets a charging time on your own solar power more often.";
  @override
  String get nieuwLangApparaat =>
      "A pool pump, or anything else that runs for hours, now gets the sunniest hours.";
  @override
  String get nieuwTimerStap =>
      "Does your timer move in steps of 2 or 3 hours? You can now enter that with your appliances. Then the advice fits your timer.";
  @override
  String get nieuwKoppelenZon =>
      "New: link your meter, inverter or home battery, usually on your own wifi. Then the app shows what your panels really deliver right now and what is left over.";
  @override
  String get nieuwKoppelenAccu =>
      "New: link your inverter or battery, usually on your own wifi. Then the app shows how full your battery really is right now and what your panels deliver.";
  @override
  String get nieuwKoppelenMeter =>
      "New: link your smart meter on your own wifi. Then the app shows what your home is taking from the grid right now. Read only, only at home.";
  @override
  String get nieuwGrafieken =>
      "New under “$meerKnop”: $grafiekTitel. There you see what your linked devices have measured, also per day.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "New under “$meerKnop”: $grafiekTitel. There you see today's electricity prices, and tomorrow's as soon as they are known.";
  @override
  String get nieuwHuisgenoten =>
      "Housemates now link with an invite that works for 10 minutes. A phone that is already linked approves the new one. After that you also share the linked devices and what they measure.";
  @override
  String get nieuwSleutels =>
      "New: your device keys can go into your backup, encrypted with a passphrase only you know. Then you do not have to link your devices again on a new phone.";
  @override
  String get nieuwJapan =>
      "New in Japan: the app now knows the JEPX electricity prices for your area. Does your price change every hour? Then choose “$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "How big is your home battery?";
  @override
  String get accuWeetNiet =>
      "I don't know";
  @override
  String get accuZonderGrootte =>
      "Without its size, the app does not estimate the evening. You find the size in your battery's app or manual.";
  @override
  String get accuHint =>
      "Fill in the size and the app will estimate the evening.";
  @override
  String get accuBruikbaar =>
      "Usable part";
  @override
  String get accuRendement => "Round-trip efficiency (from the datasheet)";
  @override
  String get accuVermogen =>
      "Charging and discharging, up to";
  @override
  String accuStandaard(String v) =>
      "Don't know? Leave it: the app then uses $v.";
  @override
  String get accuStandVraag =>
      "How full is it now?";
  @override
  String accuStand(int pct, String tijd) =>
      "Level: ${percent(pct)} (at $tijd). The app counts from there.";
  @override
  String get accuUitlegTitel =>
      "How the app estimates your battery";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "The app counts per half hour.\n\nYour battery only charges with sun that your house and the planned appliances do not use, and no faster than you set. Without sun it gives power to your house: $avondKw\u00A0kW in the evening, $nachtKw\u00A0kW at night (chosen by the app). Of what goes in, about ${percent(rt)} comes back. That figure is from one manufacturer (Tesla Powerwall 3, datasheet 2023); yours may differ. If the app does not know how full it is, it takes yesterday's estimate, or else: empty at midnight. Everything is an estimate.";
  @override
  String accuTot(String tijd) =>
      "Enough until about $tijd.";
  @override
  String get accuTotOchtend =>
      "Enough until the morning.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: this evening from your battery, from $tijd";
  @override
  String accuAuto(String kwh) =>
      "Estimate: about $kwh\u00A0kWh from your battery. What the car takes, your house no longer gets at night.";
  @override
  String accuWhyStartStand(String kwh) =>
      "At midnight it held about $kwh\u00A0kWh: from the level you gave.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "At midnight it held about $kwh\u00A0kWh: yesterday's estimate.";
  @override
  String get accuWhyStartLeeg =>
      "We do not know how full it was: we assume it was empty at midnight.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Your battery: $kwh\u00A0kWh, ${percent(pct)} usable, charging and discharging up to $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Today the sun charges it with about $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "After the sun, your house uses about $kwh\u00A0kWh of it (fridge, lights).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: about $kwh\u00A0kWh from your battery.";
  @override
  String accuOverzicht(String kwh) =>
      "From your battery for your appliances: about $kwh\u00A0kWh of your own solar power (estimate).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Stays out of today\'s plan and notifications.';
  @override
  String get alGedaanUitleg =>
      'Not counted as a saving.';
  @override
  String get alGedaan =>
      'Already done';
  @override
  String get alGedaanNietGeteld =>
      'Already done. Not counted as a saving.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: does not fit today. You don\'t want anything planned between $van and $tot.'
          : '$naam: does not fit tomorrow. You don\'t want anything planned between $van and $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: nobody is home today to switch it on.'
          : '$naam: nobody is home tomorrow to switch it on.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: does not fit in the cheap hours in the daytime today. Switch it on whenever it suits you."
          : "$naam: does not fit in the cheap hours in the daytime tomorrow. Switch it on whenever it suits you.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: no moment outside the expensive hours today.'
          : '$naam: no moment outside the expensive hours tomorrow.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'On 3 phases there is too little sun left today: that needs at least $kw.'
          : 'On 3 phases there will be too little sun left tomorrow: that needs at least $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'On 1 phase it can charge from $van to $tot, if your charger or car can do that.';
  @override
  String widgetKlaar(String tijd) =>
      'ready $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop is what it can save. What it saves for you shows under $overzichtTitel after a few weeks.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Your trial has started';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'The app can really help you now, so your free $dagen-day trial runs from today. Just trying it out? Change your settings ($pad) back within ${_plural(proberen, one: '$proberen day', other: '$proberen days')} and this trial will not count. You can only do this once.';
  @override
  String avondNachtStil(String van, String tot) =>
      '“Don\'t plan while you sleep” is on ($van to $tot). So you will not get this notification: the app plans nothing at night then.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '“Don\'t plan while you sleep” is on ($van to $tot). You only get this notification for a cheap night outside those hours.';
  @override
  String get stilleUrenAuto => 'Does not apply to the car: it charges quietly.';
  @override
  String get autoBoilerWarmtepompTitel => 'Car, water heater and heat pump';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Your heat pump uses the sun itself today (${approx('$kw\u00A0kW')}). Too little is left for your appliances.'
          : 'Your heat pump uses the sun itself tomorrow (${approx('$kw\u00A0kW')}). Too little is left for your appliances.')
      : 'Your heat pump uses ${approx('$kw\u00A0kW')} of the sun in the daytime. The times allow for this.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Not updated: another home is in use now.";
  @override
  String huisKoppelingHuis(String naam) =>
      "This link belongs to “$naam”. The app shares runs and settings only while that home is in use.";
  @override
  String get huisAlleenZon =>
      "Only runs on solar count. Your housemates also see “Already done”, for today only. “Not today” stays yours. They also see when you started an appliance.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Copy settings from phone $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Copy settings from phone: $name";
  @override
  String get huisgenootVeranderd =>
      "Your housemate changed something. Use it here too?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Set differently on this phone: $wat. Using it here replaces this too.';
  @override
  String get huisgenootBekijken =>
      "View";
  @override
  String get pauzeSamenTitel =>
      "Pause";
  @override
  String get pauzeSamenUitleg =>
      "No notifications for a while. Away? Then no plan and widget either. On the last evening, the notification about the next day still comes.";
  @override
  String get pauzeOokPlan =>
      "Also hide the plan and widget (I'm away)";
  @override
  String get huisToevoegenNog =>
      "Add another home";
  @override
  String get jeGegevens =>
      "New phone";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Our maths is public';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Homes";
  @override
  String get huisToevoegen =>
      "Add a second home";
  @override
  String get huisToevoegenUitleg =>
      "A holiday home, for example. Each home has its own place, panels, appliances and log.";
  @override
  String get huisToevoegenKnop =>
      "Add";
  @override
  String get huisNaamDit =>
      "Name of this home";
  @override
  String get huisNaamNieuw =>
      "Name of the new home";
  @override
  String get huisNaamThuis =>
      "Home";
  @override
  String get huisNaamVakantie =>
      "Holiday home";
  @override
  String get huisNieuwStart =>
      "The new home starts with the same settings, without a log. Then choose that home's place and panels in Settings ($grpPlaatsPanelen).";
  @override
  String huisWisselMislukt(String name) =>
      "Switching didn't work. You stay in $name. Please try again later.";
  @override
  String huisWisselVraag(String name) =>
      "Switch to $name? The app starts again with that home's settings and log.";
  @override
  String get huisWisselen =>
      "Switch";
  @override
  String get huisInGebruik =>
      "In use";
  @override
  String get huisHernoemen =>
      "Rename";
  @override
  String get huisVerwijderen =>
      "Remove home";
  @override
  String huisVerwijderVraag(String name) =>
      "Remove $name? That home's settings and log will be deleted. This cannot be undone.";
  @override
  String huisOpties(String naam) =>
      "Options for $naam";
  @override
  String get huisAppBreed =>
      "Language, notifications and your purchase apply to all homes. Housemates belong to one home. A file for a new phone holds all homes.";
  @override
  String batterijAvond(String kwh) =>
      "Estimate: after the sun, your battery gives about $kwh\u00A0kWh for the evening.";
  @override
  String get batterijWhyTitel =>
      "How we estimate your battery";
  @override
  String get batterijWhyRendement =>
      "Of the sun that goes in, about 89% comes back out: part is lost while charging, part while discharging. That figure is from one manufacturer (Tesla Powerwall 3, datasheet 2023). Your battery may differ.";
  @override
  String get batterijWhyOnzeker =>
      "This is an estimate: the sun, your real use and your battery's level may differ.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Pool pump";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "I'll run the generator for $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "How long?";
  @override
  String get ogGeneratorKw =>
      "How many kW go into the battery?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Counts on that day as +$kwh\u00A0kWh, at the moment the battery is at its lowest. These are your own figures.";
  @override
  String ogGenerator(String kwh) =>
      "Generator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "In %";
  @override
  String get ogInVolt =>
      "In volts";
  @override
  String get ogVoltUitleg =>
      "Measure the voltage when the battery has not charged for 6 hours and has supplied almost nothing. For example early in the morning, before the sun is on the panels, with as much as possible switched off. Under load, the battery looks emptier than it is. The table is for flooded lead-acid batteries at 25 °C (source: Trojan). For AGM or gel it is an estimate.";
  @override
  String get inAgenda =>
      "Add to calendar";
  @override
  String agendaTitel(String apparaat) =>
      "Switch on: $apparaat";
  @override
  String get agendaMislukt =>
      "No calendar found on this phone.";
  @override
  String get csvKnop =>
      "Export log as a spreadsheet (CSV)";
  @override
  String get fooiUitleg =>
      "A tip helps pay for the servers behind the weather, the electricity prices and sharing with housemates, and for the cost of developing the app itself, such as GitHub. That keeps SunMoment free of ads and accounts, and free to use for anyone who can't pay. Tips are optional and don't unlock anything extra.";
  @override
  String fooiKnop(String prijs) =>
      "Tip $prijs";
  @override
  String get fooiDank =>
      "Thank you for your tip.";
  @override
  String get fooiMinder =>
      "One fewer";
  @override
  String get fooiMeer =>
      "One more";
  @override
  String get fooiAantal =>
      "Number of tips";
  @override
  String get fooiAantalInPlay =>
      "More than one? Choose the number on Google Play's payment screen.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Your own price per kWh";
  @override
  String get allInUitleg =>
      "With hourly prices you pay more than the wholesale price. Enter what is added per kWh, as it says on your bill or contract: taxes and your supplier's markup, both without VAT. Then you see what each run costs, in cents. Without these numbers you only see cheap and expensive. Clear the fields to remove your price.";
  @override
  String get allInBelasting =>
      "Taxes per kWh (without VAT)";
  @override
  String get allInOpslag =>
      "Supplier's markup per kWh (without VAT)";
  @override
  String get allInBtw =>
      "VAT";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Example: at a wholesale price of $beurs per kWh you pay $prijs per kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag with your price";
  @override
  String get vergelijkFormule =>
      "Work out the average with your own price";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Average of the $uren hours the app knows, each hour counting the same. Your annual bill is more exact: it counts when you really used power.";
  @override
  String get voorproefTitel =>
      "Export per year";
  @override
  String get voorproefVeld =>
      "kWh exported last year (from your annual bill)";
  @override
  String voorproefTekst(String kwh) =>
      "You export ${approxKwh(kwh)} a year.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "With $n ${_plural(n, one: "run", other: "runs")} a week on your own sun, you export ${approxKwh(kwh)} less a year. This is an estimate.";
  @override
  String get voorproefStaffels =>
      "Some suppliers charge feed-in costs in steps (tiers): above a certain number of kWh you pay a higher amount. Your own supplier can tell you how it works for you.";
  @override
  String balkonTitel(int watt) =>
      "What would $watt W give on my balcony?";
  @override
  String get balkonUitleg =>
      "Only a try-out: your settings do not change. The app assumes ordinary solar panels of 430\u00A0Wp each. Choose below how strong your kit is.";
  @override
  String get balkonRechtop =>
      "Upright (on the balcony railing)";
  @override
  String get balkonSchuin =>
      "Tilted (on the ground or a flat roof)";
  @override
  String balkonJaar(String kwh) =>
      "In an ordinary year ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Today, with the current weather: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "This is what the panels make. You only save on what your home uses at that moment; the rest often goes to the grid without payment.";
  @override
  String get balkonNietOpgeslagen =>
      "This is an estimate in kWh. Nothing has been saved. The app assumes a balcony without shade. If shade falls on it, you get less.";
  @override
  String get stroomkaartTitel =>
      "Price per hour";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Price per hour. Cheap: $goedkoop. Expensive: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "With your price: from ${approx(laag)} to ${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "At home, day by day";
  @override
  String get weekroosterUitleg =>
      "For example at home on Monday and at work on Wednesday. The dryer and machines without a timer then wait until someone is home.";
  @override
  String get weekroosterThuis =>
      "At home";
  @override
  String get weekroosterWegWisselt =>
      "Away, time varies";
  @override
  String weekroosterWegTot(String tijd) =>
      "Away, home from $tijd";
  @override
  String get weekroosterGelijk =>
      "Same every day";
  @override
  String get huisInstellingenOvernemen =>
      "Copy settings from your housemate";
  @override
  String get huisInstellingenVraag =>
      "Use your housemate's settings?";
  @override
  String get huisInstellingenUitleg =>
      "Your place, roof, appliances, timers, contract and prices, grid company and car become your housemate's. Your notifications, language, “$grpThuisWeg”, purchase and the link stay yours.";
  @override
  String get huisInstellingenKnop =>
      "Use these";
  @override
  String get huisInstellingenKlaar =>
      "Settings taken over";
  @override
  String get huisInstellingenFout =>
      "That didn't work. Please try again later.";
  @override
  String get huisInstellingenDelen =>
      "Your housemates also get your place, roof, appliances, timers, contract, prices and car, encrypted, so they can take them over. That never happens by itself. They also see the name of this phone.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Share my settings with housemates";
  @override
  String wegVanTot(String van, String tot) =>
      "Away from $van to $tot inclusive";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "You're away up to and including $tot. No plan and no notifications until you're back.${offGrid ? " The app only keeps track of the battery." : ""}";
  @override
  String get wegTerug =>
      "I'm back";
  @override
  String get wegWidget =>
      "You're away";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "You're away tomorrow";
  @override
  String get dakPlatLiggend =>
      'Lying flat (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Flat roof facing east and west? Make it two parts';
  @override
  String get warmtepompVraag =>
      'Heat pump for heating';
  @override
  String warmtepompKw(String kw) =>
      'In the daytime in winter ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'An estimate. In winter a heat pump also uses power in the daytime. That power goes to the heat pump first, so less sun is left for your appliances. On milder days the app counts less, on warm days nothing. Your heat pump\'s app may show how much it uses in the daytime. Do not count hot water here. The app asks about that at the water heater.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Cheap tonight: $venster';
  @override
  String get avondmeldingNacht =>
      'Evening notification: cheap night';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "What the app sends";
  @override
  String get privacyKopWeer =>
      "Weather";
  @override
  String get privacyKopHuisgenoten =>
      "Household";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "No account. The app sends us nothing we can read.",
        "Only a feedback message you send yourself reaches us.",
        "All your settings stay on your phone, unless you link your household. With a dynamic contract your phone also fetches the price file of your price zone from Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Your phone itself asks for the forecast (data from weather services such as the German DWD). As with any internet request, the weather source sees your IP address.",
        "Your forecast is made for your own place. From our own weather files at Bunny.net, your phone downloads the weather for a large region and picks your spot itself, so nobody learns where you live. As with any internet request, Bunny.net sees your IP address, but not your location or your settings.",
        "Bright Sky is only a backup: if our own weather files fail, an Android phone asks Bright Sky for the weather. Bright Sky then gets your location, rounded to an area of about 10 km. Not on iPhone and iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Only if you link your household.",
        "Then your list of which appliance you started when, and your house's settings (town, roof, appliances, contract), go encrypted through our small script at Bunny.net. It also carries which appliance you marked Already done today. That never counts as a saving.",
        "We cannot read it. A housemate takes over your settings only with one button, never by itself.",
      ];
  @override
  String get privacyAllesLezen =>
      "Read it all";
  @override
  String get beloftesKop =>
      "Promises you can check";
  @override
  String get belofteAccount =>
      "No account";
  @override
  String get belofteAccountCheck =>
      "You never create an account with us or log in to us.";
  @override
  String get belofteTracking =>
      "No tracking";
  @override
  String belofteTrackingCheck(String online) =>
      "In “$online” you see the app's latest requests, and where they went.";
  @override
  String get belofteData =>
      "Your data is yours";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: all your data in one file.";
  @override
  String get belofteSom =>
      "Every saving has a sum";
  @override
  String get belofteSomCheck =>
      "Tap the (i) next to a saving.";
  @override
  String get belofteOnafhankelijk =>
      "Independent";
  @override
  String get belofteOnafhankelijkCheck =>
      "No deals with energy companies. No ads, no subscription.";
  @override
  String get helpVerbeterenTitel =>
      "Help improve SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Send a few numbers you read first";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment has no tracking software. Want to help? Then send these numbers. You see them below, exactly as they will appear in the email. Nothing is sent automatically: you send the email yourself, and you can delete anything first.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'about\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Everything is free for you";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "You have no solar panels and pay the same price all day. Then there is nothing to unlock: everything in the app stays free. If you add panels, cheap hours or hourly prices, you can start the free $dagen-day trial yourself here."
      : "You have no solar panels and pay the same price all day. Then there is nothing to unlock: everything in the app stays free. If you add panels, cheap hours or hourly prices, the free $dagen-day trial starts then.";
  @override
  String get koopMens =>
      "Your purchase pays for the weather forecasts and keeps the app free of ads, with no SunMoment account.";
  @override
  String get vergelijkEenUitleg =>
      "You pay the same price all day. Would a contract with cheap hours save you money? Enter the prices of an offer you found yourself.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Your price now: $prijs per kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Price in the cheap hours, all in";
  @override
  String get vergelijkDuur =>
      "Price in the expensive hours, all in";
  @override
  String get vergelijkEigenPrijsNodig =>
      "First enter your own price per kWh. Then the app can compare.";
  @override
  String get vergelijkEenAltijd =>
      "With these prices your own price is always cheaper.";
  @override
  String get vergelijkUrenAltijd =>
      "With these prices a contract with cheap hours is always cheaper. Even its price in the expensive hours is lower than your own price.";
  @override
  String vergelijkDrempel(int procent) =>
      "Cheap hours only save money if you use more than ${percent(procent)} of your power in the cheap hours.";
  @override
  String get vergelijkUurUitleg =>
      "You have a contract with hourly prices. Compare what you paid on average with one fixed price.";
  @override
  String get vergelijkGemiddeld =>
      "Average paid per kWh, all in (from your bill)";
  @override
  String get vergelijkVast =>
      "Fixed price to compare with, all in";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "With hourly prices you paid about $verschil per kWh less than this fixed price.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "This fixed price is about $verschil per kWh lower than what you paid with hourly prices.";
  @override
  String get vergelijkGelijk =>
      "With these prices it costs about the same.";
  @override
  String get vergelijkZonderPrijzen =>
      "Fill in both prices above, then the app compares.";
  @override
  String get vergelijkGrens =>
      "Only the price per kWh counts here. Monthly fixed costs and discounts are not included; compare those yourself. The app names no suppliers.";
  @override
  String get prijzenVeranderdTitel =>
      "Have your prices changed?";
  @override
  String get prijzenVeranderdTekst =>
      "Prices can change, for example in a new year or with a new contract. Take a look at your latest bill or your supplier's app. With the right prices, the amounts in the app are right.";
  @override
  String get prijzenNakijken =>
      "Check prices";
  @override
  String get prijzenKloppen =>
      "Still right";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Rules and amounts for your country last checked on ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Power and price';
  @override
  String get zonnepanelenGeen =>
      'Solar panels: none';
  @override
  String get geenAuto =>
      'No car';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Car: $phases phase, $amps\u00A0A', other: 'Car: $phases phases, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 cars';
  @override
  String get kwhPerBeurtVraag =>
      'How much power does one run use?';
  @override
  String kwhStandaard(String v) =>
      'Not sure? Leave it at $v.';
  @override
  String get drogerSoortVraag =>
      'What kind of dryer do you have?';
  @override
  String get drogerCondens =>
      'Condenser or vented dryer';
  @override
  String get drogerWarmtepomp =>
      'Heat pump dryer';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'A heat pump dryer uses much less power. We count about $kwh per run. That is an estimate: if you know the exact number, change it below.';
  @override
  String get stilleUrenUitleg =>
      'The app plans no run in these hours, even when power is cheapest then. Useful if you do not want to disturb the neighbours.';
  @override
  String get stilleUrenVan =>
      'From';
  @override
  String get wakkerUrenTitel =>
      'When are you awake?';
  @override
  String get stilleUren2Titel =>
      'Also a rest time in the day';
  @override
  String get stilleUrenTot =>
      'Until';
  @override
  String get resetTitel =>
      'One setting was reset';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'At start-up the app could not read one setting, so it has been reset to its default. Please check in Settings that everything is right.' : 'At start-up the app could not read one setting, under “$groep”, so it has been reset to its default. Please check there in Settings that everything is right.';
  // r4-c
  @override
  String get crashKaartTitel => 'Something went wrong';
  @override
  String get crashKaartTekst =>
      'Would you like to send a report? You will see what is in it first. Nothing is sent automatically.';
  @override
  String get crashKaartKnop => 'View report';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Not today';
  @override
  String get vandaagNietAlle => 'All: not today';
  @override
  String get alGedaanNietOpZon => 'Already done (not on solar)';
  @override
  String get alGedaanTeltNiet => 'Already done, not on solar power. Not counted as a saving.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: not today or already done';
  @override
  String drogerMorgen(String tijd) => 'Tomorrow at $tijd the dryer does fit in the sun.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'In winter: on Sunday evening the best laundry day of the week, if there is one. And on a sunny day a notification in the morning.';
  @override
  String get meldingAvondSub =>
      'The evening before a sunny day: what to set up for tomorrow.';
  @override
  String meldingGemist(int n) =>
      'Your morning notification failed to arrive ${_plural(n, one: 'once', other: '$n times')} in the last few days. Phones often stop apps to save battery.';
  @override
  String get balkUitlegKnop => 'What do the bars mean?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sun and temperature';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Today, most sun between $from and $to.'
          : 'Tomorrow, most sun between $from and $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Little sun today.' : 'Little sun tomorrow.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Up to $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'up to $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Hanging the washing outside? Sun and warmth help. The app cannot tell if it will rain.';
  @override
  String somInJaar(int jaar, String som) => 'In $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Your data in one file';
  @override
  String get verhuisUitleg =>
      'Put your settings and your log in one file. Send it to yourself, for example by email or to your cloud storage. Then open it here on your new phone. The file is also a copy of your data that you can read.\n\nThe file contains your town, so only share it with yourself. Your household\'s key is not in it: link the new phone again. Get your purchase back with “$herstelKnop” in $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Make and share file';
  @override
  String get verhuisOpenen =>
      'Open file';
  @override
  String get verhuisVervangVraag =>
      'Move your data here?';
  @override
  String get verhuisOverzetten =>
      'Move here';
  @override
  String get verhuisKlaar =>
      'Done: your data is now on this phone.';
  @override
  String get verhuisFoutGeenBestand =>
      'This is not a SunMoment file.';
  @override
  String get verhuisFoutNieuwer =>
      'This file comes from a newer version of SunMoment. Update the app first.';
  @override
  String get verhuisFoutKapot =>
      'This file is damaged. Choose another SunMoment file, such as an older backup, or make a new file.';
  @override
  String get verhuisGeenDeelscherm =>
      'Sharing does not work on this phone.';
  @override
  String get verhuisHuizenOntbreken =>
      "Note: only the home in use is in this file.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: my data';
  @override
  String get verhuisNotitie =>
      'Your settings and log from SunMoment. Open SunMoment on your new phone and tap “$alElders → $verhuisStart” on the first screen. Or later: $instellingen → $grpApp → $jeGegevens. It contains your town: only share it with yourself.';
  @override
  String get verhuisStart =>
      'New phone or a backup? Restore your data';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Shade on your balcony panel?'
      : 'Shade on your roof?';
  @override
  String get schaduwUitleg =>
      'Is there a tree or a building in front of the sun? Choose until when or from when your panels are in the shade. In those hours the app only counts light from the sky, not the sun itself. Shade moves with the seasons, so this is an estimate.';
  @override
  String get schaduwTot =>
      'Shade until about';
  @override
  String get schaduwVanaf =>
      'Shade from about';
  @override
  String get schaduwGeen =>
      'None';
  @override
  String ampSpoken(int amps) => '$amps ${_plural(amps, one: 'ampere', other: 'amperes')}';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilowatt hour', other: 'kilowatt hours')}';
  @override
  String get autoKlaarVraag =>
      'By what time does the car need to be full?';
  @override
  String get autoKwhVraag =>
      'How much do you usually charge?';
  @override
  String get autoKwhUitleg =>
      'About how many kWh a usual charge adds to the battery. Many cars and chargers show this after charging. If you don\'t know, the app names the whole cheap block.';
  @override
  String get autoKwhWeetNiet =>
      'Don\'t know';
  @override
  String get autoKwhAnders =>
      "Other amount";
  @override
  String get autoZelfZetten =>
      'The app does not start charging itself. Set this time in your car\'s app or on your charger.';
  @override
  String get autoTijdMaaktNietUit =>
      'Car: prices hardly differ from hour to hour. The time makes (almost) no difference to your bill.';
  @override
  String get autoPrijzenNogNiet =>
      "Car: the hourly prices up to the hour the car must be full are not out yet. They usually come out during the afternoon or evening.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'The settings and log on this phone will be replaced by those in the file.'
      : 'The settings and log on this phone will be replaced by those in the file from ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      "Your housemates will notice: this phone's runs are replaced.";
  @override
  String verhuisAlleenHuis(String naam) =>
      "Only the home $naam is replaced. Your other homes stay as they are.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "The other homes in the file are not added: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "The other homes in the file are added: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Car: charge from $from to $to. Electricity is cheapest then.'
          : 'Car: charge from $from to $to ($kwh\u00A0kWh). Electricity is cheapest then.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Car: electricity is equally cheap at every hour until $to. Charge whenever it suits you.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Car: charge from $from to $to ($kwh\u00A0kWh). The cheap hours alone are too short for that.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Car: there is not enough time until $to for $kwh\u00A0kWh. Charge from $from to $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'About $fits\u00A0kWh fits in that time. Want more? Under $waar, set the time the car needs to be full to later.';
  // top10-c
  @override
  String get feedbackZin =>
      'This sentence is wrong';
  @override
  String get feedbackZinUitleg =>
      'Is there a sentence in the app that is wrong or reads oddly? Copy it below and add how it would be better. Your language and the names of the last screens you visited are included; you can see them below.';
  @override
  String get feedbackZinSjabloon =>
      'The sentence in the app:\n\nBetter like this:\n';
  @override
  String get maandDelenTip =>
      'Share as a picture';
  @override
  String get deelPlaatjeUitleg =>
      'This is the picture you share. It shows no name and no town.';
  @override
  String get deelOpPlay =>
      'SunMoment · on Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · on the App Store';
  @override
  String get weerdataKortZonder =>
      'Weather: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'From ${weekdagLang(weekday)} your battery gets tight.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'From ${weekdagLang(weekday)} your battery gets tight. Better do the laundry on ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'A kWh then costs $at, at an ordinary moment $normal. That is not cheaper, so the app counts no saving here.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Winter: little sun';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Your balcony kit gets little sun until about ${maandNaam(maand)}. On a sunny day you still see the best moment here.'
      : 'Your panels get little sun until about ${maandNaam(maand)}. On a sunny day you still see the best moment here.';
  @override
  String netTip(String van, String tot) =>
      "Kind to the grid: between $van and $tot, use as little electricity as you can. Lights, TV and laptop are no problem.";
  @override
  String get netTipBron =>
      'Source: Dutch government (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Opens in your browser';
  @override
  String get nieuwTitel =>
      'What\'s new';
  @override
  String get nieuwTekst =>
      "You can now link your meter, inverter or home battery, usually on your own wifi. Then you see what is really happening right now, also in charts under “$meerKnop”.";
  @override
  String get onlineTitel =>
      'What did the app do online?';
  @override
  String get onlineUitleg =>
      'The last 50 times the app fetched or sent something over the internet. This list stays on your phone. Does it say “Failed”? That is normal if you had no internet for a while. The app tries again later. Bunny.net and Bright Sky are the servers where the app gets the weather and the prices. Not in this list: buying, tips and ratings. Your phone handles those itself with Google Play or the App Store.';
  @override
  String get onlineLeeg =>
      'Nothing yet.';
  @override
  String get onlineWissen =>
      "Clear list";
  @override
  String get onlineVaakGelezen =>
      "What the app reads online every minute, such as a device over the internet, shows only its last 10 times here.";
  @override
  String get onlineWeerBestanden =>
      'Weather (own weather files, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Weather (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Electricity prices (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Grid tariff (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Sent: a large area around your town (about the size of a country). Not where you live.';
  @override
  String get onlineStuurtPlaats =>
      'Sent: your town, rounded to about 10\u00A0km, and the date';
  @override
  String get onlineStuurtZone =>
      'Sent: your price zone and the date';
  @override
  String get onlineStuurtNetbedrijf =>
      'Sent: your grid company';
  @override
  String get onlineStuurtNiets =>
      'Sent: nothing about you';
  @override
  String get onlineStuurtHuis =>
      'Sent: a random code for your household and for this phone (not your phone number), and a check number. The rest is encrypted.';
  @override
  String get onlineGelukt =>
      'Done';
  @override
  String get onlineNietNieuw =>
      'Done, nothing new';
  @override
  String get onlineMislukt =>
      'Failed';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Feed-in costs per kWh';
  @override
  String get tariefKostenVraag =>
      'What do you pay per kWh you feed in? If you pay nothing, leave it empty.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'That is more than your electricity price. Do you mean $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'While you have net metering, every kWh you use yourself saves you the feed-in costs: about $cost.';
  @override
  String get tariefSaldeertVraag =>
      'While you have net metering, timing saves little. Do you pay feed-in costs? Enter them under “Your electricity price”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'With your tariff, every kWh you use yourself saves $now now (feed-in costs), and from $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'With your tariff: buying electricity costs $prijs per kWh, exporting pays $terug and costs $kosten. So every kWh you use yourself saves $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'While you have net metering, what you export is offset against what you take from the grid. But you pay feed-in costs on everything you export. So every kWh you use yourself saves $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Feed-in costs: the amount you entered yourself, from your annual statement or price list.';
  @override
  String get waarom => 'Why?';
  @override
  String get waaromMoment => 'Why this moment?';
  @override
  String waaromVan(String naam) => '$naam: why this moment?';
  @override
  String get zoRekenenWe => 'How we count';
  @override
  String get bronnenKop => 'Sources';
  @override
  String get weerBronHint => 'Shows the weather source';
  @override
  String get alleBronnen => 'All sources';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'At an ordinary moment (a start between $van and $tot) that is ${approxKwh(kwh)} on average (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'The app compares start times half an hour apart and picks the start where the sun covers the runs best.';
  @override
  String get regelNaWas => 'The dryer only starts once the washing machine is done.';
  @override
  String regelNaVenster(int pct, int min) =>
      'It no longer fits in the sunniest part of the day. After that, the sun still covers ${approxPercent(pct)}; from ${percent(min)} the app plans it anyway.';
  @override
  String get regelNaElkaar =>
      'Two appliances never heat up at the same time: the next one starts after the previous one has heated up.';
  @override
  String regelTimerPast(String uren) =>
      'Your timer reaches at most $uren ahead; this moment is within that.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Your timer reaches at most $uren ahead. So you set it from $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'You said someone is at home in the daytime.'
      : 'You said nobody is at home in the daytime. Then the timer starts the run, and the dryer only runs when someone is home.';
  @override
  String regelThuiskomst(String tijd) =>
      'You come home around $tijd: the run will have just finished by then.';
  @override
  String get regelOffGrid =>
      'Off-grid: the app only plans what your battery and inverter can handle.';
  @override
  String waaromSchatting(String tijd) =>
      'An estimate from the forecast of $tijd. The further ahead, the less certain.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'At the best moment your panels give only ${approxKwh(kwh)} more of your own solar power than at an ordinary moment. Below $grens\u00A0kWh the app names no time.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      '$dag a wash can get ${approxKwh(kwhDag)} of your own solar power, ${isToday ? 'today' : 'tomorrow'} ${approxKwh(kwhNu)}. The app only says “save the laundry” when a later day gives at least $grens\u00A0kWh more.';
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'With your tariff: buying electricity costs $prijs per kWh, exporting pays $terug. So every kWh you use yourself saves $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      "You haven't entered your own tariff. The app uses the estimate for your country: a kWh you use yourself saves $bereik. We take the low end: $laag.";
  @override
  String get bronSchatting =>
      "Estimate for your country: SunMoment's own research into electricity prices and export payments (October–November 2026).";
  @override
  String get somNietGeteld =>
      'Not counted: the rest of your power use, and what a home battery does.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Only runs you marked “$aan” or “$timer” count.';
  @override
  String somBeurten(int n, String kwh) =>
      '${_plural(n, one: '$n run', other: '$n runs')}: ${approxKwh(kwh)} extra in total because of the time.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Ordinary moment ($van–$tot): $prijs per kWh on average.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Your habit ($uren): $prijs per kWh on average.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam at the planned moment: $prijs per kWh on average.';
  @override
  String get somPrijzenEigen => 'Prices: the ones you entered.';
  @override
  String somPrijzenVast(String bron) =>
      'Prices: the fixed prices that come with these hours ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Today" : "Tomorrow"} from $van to $tot there is a chance of a negative price. This is an estimate, so it is not certain. If something has to run anyway, that is a good time.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "There is a chance of a negative price now, until $tot. This is an estimate, so it is not certain. If something has to run anyway, now is a good time.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Between $van and $tot there is a chance of a negative price: exporting may cost you money then. Use as much of your solar power as you can yourself then.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Estimated price during the run: $prijs per kWh on average, probably between $lo and $hi. At an ordinary time ($van–$tot) that day: $gewoon on average. An estimate, not the wholesale price.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Wholesale price during the run: $prijs per kWh on average. At an ordinary time ($van–$tot) that day: $gewoon on average.';
  @override
  String beursZonder({required bool net}) => net
      ? "Including your grid company's grid tariff, excluding taxes and your supplier's markup."
      : "Excluding taxes, grid costs and your supplier's markup.";
  @override
  String regelWakker(String van, String tot) =>
      'What you switch on yourself, and the dryer, the app only plans between $van and $tot.';
  @override
  String get regelGoedkoopst =>
      'The app picks the cheapest moment that is still possible.';
  @override
  String get somGoedkoopBeurt =>
      'For each run we look at the price difference: the price we compare with, minus the price at that moment. That difference times the run\'s kWh is your saving. We use your own prices from when you marked it.';
  @override
  String get somTip => 'Per tip: the kWh from the source × your own price.';
  @override
  String somMetUren(String som) => 'With your cheap hours: $som';
  @override
  String somMetEenPrijs(String som) => 'With one price: $som';
  @override
  String somOpZon(String som) => 'On your own sun: $som';
  @override
  String somGoedkoopTips(String geld) => 'Cheap hours and tips: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sun: ${approxKwh(zon)}. Fixed use: ${approxKwh(vast)}. Planned runs: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Battery: ${approxKwh(begin)} at the start of the day, ${approxKwh(eind)} at the end.';
  @override
  String ogSomKrap(String reserve) =>
      'Tight means: the battery ends the day below ${approxKwh(reserve)}, or runs empty. The app keeps that much back itself, as a reserve.';
  @override
  String get taalLandWijzig => 'Change';
  @override
  String get beveiligingMail =>
      'Security problem? Email us.';
  @override
  String get meldingAanzetten => 'Turn on';
  @override
  String get urenOntbreken =>
      'Choose which hours are cheaper. Until then the app uses one price.';
  @override
  String urenVerlopen(String naam) =>
      'The app is not sure that your hours ($naam) are still right. Update the app, or enter your cheap hours yourself. Until then the app uses one price.';
  @override
  String get urenKiezen =>
      'Choose your cheap hours';
  @override
  String get uurprijzenNogNiet =>
      "The hourly prices for this day are not in yet. Tomorrow's usually come during the afternoon or evening.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "There is no connection, so the hourly prices for this day have not come in.";
  @override
  String dektMetZon(int pct) => 'Sun covers ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sun';
  @override
  String morgenTijd(String tijd) => 'tomorrow $tijd';
  @override
  String startMorgenRond(String tijd) => 'Starts tomorrow around $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Your grid company is in East Denmark (DK2), your town in West Denmark (DK1). The app uses your grid company\'s prices.'
      : 'Your grid company is in West Denmark (DK1), your town in East Denmark (DK2). The app uses your grid company\'s prices.';
  @override
  String get teWeinigZonKort =>
      'Your panels give too little power for your appliances.';
  @override
  String get huisOnder16 =>
      'Are you under 16? Then ask a parent first.';
  @override
  String get huisQrUitleg =>
      'Side by side? Scan this code with the other phone: $huisHebCode, then $huisScan.';
  @override
  String get huisQrLabel =>
      'Code as a QR code. Scan it with the other phone';
  @override
  String get huisScan =>
      'Scan the code';
  @override
  String get huisScanUitleg =>
      'Point the camera at the QR code on the other phone.';
  @override
  String get huisGeenCamera =>
      'The camera does not work here. Paste or type the code.';
  @override
  String get kwhWatIs =>
      'What is kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh is an amount of electricity. The app counts one wash as about $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'The longer the bar, the more sun that day.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Your panels give too little power for your appliances ${isToday ? 'today' : 'tomorrow'}. Switch them on whenever it suits you.';
  @override
  String get zonVergelijk =>
      clockTexts('Compared with an ordinary time between 07:00 and 22:00: only the extra power from your own sun counts as saved.');
  @override
  String get checkMeldingKlaar => 'The next notification is scheduled';
  @override
  String get checkMeldingGeen =>
      'No notification scheduled right now. Normal when no good moment is coming up, or when it is not one of your notification days.';
  @override
  String get checkGeplandGeenPanelen =>
      'No morning notification scheduled. Normal when no cheap moment is left today, or when today is not one of your notification days.';
  @override
  String proefStartKort(int dagen) =>
      'The trial starts when you tap the button and lasts $dagen days.';
  @override
  String get plaatsVraag =>
      'Where do you live?';
  @override
  String get apparatenVraag =>
      'Which appliances do you use?';
  @override
  String get meldingGoedkoop =>
      'Notify me about the cheap hours';
  @override
  String get ogOpHetNet =>
      'Connected to the grid';
  @override
  String get koopGeeftJe =>
      'Buy once and you get:';
  @override
  String get netbedrijfGeen =>
      'No grid company with this name.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Compared with your habit: the average price from $uren that day.';
  @override
  String planScheeltGewoonte(String money) =>
      'Compared with your habit, this plan saves you about $money';
  @override
  String get netbedrijfVraag =>
      'Your grid company';
  @override
  String get netbedrijfHint =>
      'The name is on your bill.';
  @override
  String get netbedrijfZoek =>
      'Search';
  @override
  String get netbedrijfNietGeladen =>
      'The list could not be loaded. Check your internet connection and try again.';
  @override
  String get contractCheckTitel =>
      'Does your contract suit you?';
  @override
  String get contractCheckKanNiet =>
      'Does your contract suit you? The app cannot work that out for this contract yet.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Runs last month: $beurten. With your cheap-hours contract they cost ${approx(eigen)}, with one price ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Runs since $sinds: $beurten. With your cheap hours they cost ${approx(eigen)}, with one price ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Runs last month: $beurten of $nodig. The contract check shows from $nodig runs.';
  @override
  String get contractCheckPast =>
      'For these appliances, your contract suits you.';
  @override
  String get contractCheckNiet =>
      'For these appliances, one price would have been cheaper.';
  @override
  String get contractCheckScope =>
      'Only for your washing machine, dishwasher and dryer. The rest of your electricity is not counted.';
  @override
  String get prijsEenVergelijk =>
      'One price all day (to compare)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notification when it gets cheap';
  @override
  String get nuGoedkoopUitleg =>
      'When the cheap hours start and you have not told the app yet that your machine is on.';
  @override
  String get nuGoedkoopTitel =>
      'Cheap now';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Good moment for: $apparaten. Cheap until $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Try SunMoment free for $dagen days';
  @override
  String proefStartUitleg(int dagen) =>
      'The trial starts when you tap the button and lasts $dagen days. After that, only today\'s sunniest moment stays free.';
  @override
  String get proefStartDicht =>
      'After the trial, these are locked until you buy:';
  @override
  String proefStartPrijs(String prijs) =>
      'The full version costs $prijs, paid once. No subscription.';
  @override
  String proefStartKnop(int dagen) =>
      'Start $dagen days free';
  @override
  String proefGestart(int dagen) =>
      'Your trial has started: everything is open for $dagen days.';
  @override
  String proefUitlegVast(int dagen) =>
      'The trial lasts $dagen days from the day you started it.';
  @override
  String get winkelWegIos =>
      'The App Store cannot be reached right now. Open the App Store, check that you are signed in, then try again.';
  @override
  String get geenAankoopIos =>
      'No purchase found for this Apple Account.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Last background update: $tijd. Open SunMoment now and then to keep your notifications right.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'The $tijd notification has not arrived yet.';
  @override
  String get hulpIntroIos =>
      'This keeps your notifications coming:';
  @override
  List<String> get hulpStappenIos => const [
        'Open SunMoment now and then. The app then sets up the notifications for the coming days.',
        'Check that notifications are on: Settings → Notifications → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Turn on Background App Refresh: Settings → General → Background App Refresh → SunMoment. Low Power Mode pauses it.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Press and hold an empty spot on your Home Screen. Then add the SunMoment widget.';
  @override
  String get vooruitTitel =>
      'Sun possible today';
  @override
  String get vooruitTekst =>
      'The weather forecast is old. Open SunMoment to see today\'s plan.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'In your trial: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten run', other: '$beurten runs'),
        if (tips > 0) _plural(tips, one: '$tips tip followed', other: '$tips tips followed'),
      ].join(' and ')}, ${approxKwh(kwh)} used${geld == null ? '' : '. That saved you about $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      '${approxStart(_plural(beurten, one: '$beurten more run', other: '$beurten more runs'))} and you have earned back $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'By our estimate, that is already more than the $prijs SunMoment costs.';
  @override
  String get terugverdiendTitel =>
      'SunMoment has paid for itself (estimate)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Since you started, it saved you ${approx(bespaard)}. SunMoment cost $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'How it works: the app picks the sunniest days, about 2 or 3 a week, ${timer ? 'and tells you how many hours to set the timer to' : 'and tells you what time to switch your appliance on'}. Grey day? Then it tells you whether waiting pays off.${knop ? ' Tap “${timer ? timerGezet : gedaan}” when you do it; that is all you need to remember.' : ''}'
      : 'How it works: every day you see what you can do today to save. Tap the button when you do it: then the app counts what you save.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Cheap today' : 'Cheap tomorrow'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'The time does not matter';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Battery tonight ${approxPercent(pct)}' : 'Battery tomorrow night ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'With your electricity price, the time does not matter. So the app sends no notifications.';
  @override
  String get ritmeElkeDag => 'Every day';
  @override
  String get panelenOngeveer => 'About how many panels?';
  @override
  String panelenGeschat(String panelen) =>
      'The app then uses $panelen. The plan is an estimate.';
  @override
  String get meerDetails => 'More details';
  @override
  String get meesteZon => 'most sun';
  @override
  String get panelenVraag =>
      'Do you have solar panels?';
  @override
  String get contractVraag =>
      'How do you pay for your electricity?';
  @override
  String get contractEen =>
      'The same price all day';
  @override
  String get contractVast =>
      'Cheaper at set hours';
  @override
  String get contractUur =>
      'A different price every hour or quarter hour';
  @override
  String get contractHint =>
      'Look at your bill or your supplier\'s app. Two or more different prices per kWh: cheaper at set hours. One price, or the same price twice: the same price all day.';
  @override
  String get contractDk =>
      clockTexts('Almost every grid company charges more from 17:00 to 21:00. The app takes that into account.');
  @override
  String get contractUurGeen =>
      "The app cannot show hourly prices for your area. For those, look in your supplier's app.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "For now the app no longer shows hourly prices here: we may no longer use those prices. For them, look in your supplier's app.";
  @override
  String get welkeUren =>
      'Which hours are cheaper?';
  @override
  String get eigenUren =>
      'My own hours';
  @override
  String get goedkoopVan =>
      'Cheap from';
  @override
  String get goedkoopTot =>
      'to';
  @override
  String get weekendGoedkoop =>
      'Cheap all weekend';
  @override
  String get extraBlok =>
      'Another cheap block';
  @override
  String get weekendEigenUren =>
      'Other cheap hours at the weekend';
  @override
  String get seizoenEigenUren =>
      'Other cheap hours in summer or winter';
  @override
  String get seizoenUitleg =>
      'Choose the months with other hours. In the other months the hours above apply.';
  @override
  String get seizoenMaanden =>
      'In which months?';
  @override
  String get seizoenGeenMaand =>
      'Choose at least one month. Without a month these hours never apply.';
  @override
  String get seizoenWeekendVoorrang =>
      'At the weekend, what you chose for the weekend applies, also in these months.';
  @override
  String get nlVoorstel =>
      'This is how it usually is. In some regions it is different: check your contract.';
  @override
  String get prijzenVraag =>
      'What does a kWh cost? You may leave this empty.';
  @override
  String get bandLaag =>
      'Free or very cheap';
  @override
  String get bandDal =>
      'Cheap hours';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Part of the programme runs in the cheap hours ($tijd).";
  @override
  String get bandMidden =>
      'Normal hours';
  @override
  String get bandPiek =>
      'Expensive hours';
  @override
  String get prijsPerKwh =>
      'Price per kWh';
  @override
  String get geenGoedkoopMoment =>
      'No cheap moment fits today any more.';
  @override
  String get heleDagGoedkoop =>
      'Your low rate applies all day today. The time does not matter.';
  @override
  String get eenPrijs =>
      'You pay the same price all day. Then the time does not matter.';
  @override
  String get prijsUitnodiging =>
      'Enter your prices to see what it saves.';
  @override
  String get prijzenInvullen =>
      'Enter prices';
  @override
  String get goedkoopTitel =>
      'Cheap hours and tips';
  @override
  String get goedkoopUitleg =>
      clockTexts('Compared with the average price from 07:00 to 22:00 that day.');
  @override
  String get tipKop =>
      'Tip';
  @override
  String get tipWas30 =>
      'Wash at 30\u00A0°C instead of 40\u00A0°C. That uses half to a third of the electricity.';
  @override
  String get tipWasEco =>
      'Choose the eco 40-60 programme. It uses 25% less electricity on average than cotton.';
  @override
  String get tipWasVol =>
      'Always wash a full drum.';
  @override
  String get tipVaatEco =>
      'Set the dishwasher to eco. That saves more than 25% electricity.';
  @override
  String get tipVaatVol =>
      'Only start the dishwasher when it is completely full. It then runs less often: always full instead of three-quarters full saves almost 20% electricity.';
  @override
  String get tipVoorspoelen =>
      'No need to pre-rinse the dishes with hot water.';
  @override
  String get tipLijn =>
      'It is sunny today. Hang the washing outside instead of using the dryer.';
  @override
  String get tipWarmtepomp =>
      'A heat pump dryer uses about 70% less electricity than a normal dryer.';
  @override
  String get doeIk =>
      'I do this';
  @override
  String get nietVoorMij =>
      'Not for me';
  @override
  String get tipGeteld =>
      'Counted';
  @override
  String contractHintLand(String naam) =>
      'On your bill it is called: $naam.';
  @override
  String bron(String b) =>
      'Source: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} in the cheap hours';
  @override
  String tipScheelt(String x) =>
      'Saves ${approx(x)} each time.';
  @override
  String goedkoopWeek(int n) =>
      'This week $n× in the cheap hours';
  @override
  String tipsAantal(int n) =>
      'Tips done: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Cheap: $uren${weekend ? ', all weekend' : ''}${zondag ? ', all day Sunday' : ''}${feestdagen ? ' and on public holidays' : ''}';
  @override
  String get huisNieuweCode =>
      'Make a new link code';
  @override
  String get huisNieuweCodeVraag =>
      'Do this if someone has the code who should not see your runs, for example on an old phone. This phone then only uses the new code. Ask the others in your household to enter the new code once, soon: until then, anyone with the old code can still see what they share.';
  @override
  String get huisNieuweCodeKnop =>
      'Make new code';
  @override
  String get huisNieuweCodeGemaakt =>
      'New code made. Send it to the other phones in your household.';
  @override
  String get huisVerhuisd =>
      'Someone in your household made a new code. Ask for the new code and enter it below.';
  @override
  String get huisOpnieuwKoppelen =>
      'After restoring a backup, this phone is no longer linked. Link it again.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notification scheduled for $tijd.',
        DayNote.sent => 'Notification sent at $tijd.',
        DayNote.heldBack => 'The $tijd notification has not arrived yet: Android is holding it back.',
        DayNote.off => 'No notification: the morning notification is off.',
        DayNote.quiet => 'No notification: notifications are paused.',
        DayNote.noForecast => 'No notification: there was no forecast yet.',
        DayNote.trialOver => 'No notification: the trial has ended.',
        DayNote.trialNotStarted => 'No notification: the trial has not started yet.',
        DayNote.otherZone => 'No notification: your phone was in another time zone.',
        DayNote.noGoodMoment => 'No notification: no good sunny moment.',
        DayNote.rhythm => 'No notification: not one of your sunniest days.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'No notification: the same sun as the days before, when you already got one.',
        DayNote.notRun => 'No notification: the app did not get a chance to plan.',
      };
  @override
  String get meldingPerDag => 'Per day';
  @override
  String get checkAllesGoed => 'On this phone, everything is set for the notification.';
  @override
  String get fixMeldingen => 'Turn on notifications';
  @override
  String get fixBatterij => 'Open battery setting';
  @override
  String fixUitleg(String merk) => 'Help for $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} of power from your own panels';
  @override
  String planScheelt(String money) => 'This plan saves you about $money';
  @override
  String get overzichtTitel =>
      "Your savings";
  @override
  String get dezeWeek => 'This week';
  @override
  String get dezeMaand => 'This month';
  @override
  String get sindsBegin => 'Since you started';
  @override
  String waardVanaf(String money, int year) =>
      'Once net metering ends ($year), the same amount of your own solar power is worth ${approx(money)}. What you do until then still falls under net metering.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimate: about what each run uses. Money: the extra power from your own sun, times how much more a kWh of it is worth than one exported.'
      : 'Estimate: about what each run uses.';
  @override
  String get overzichtSamen =>
      'Week and month include your household. Since you started: only your own runs.';
  @override
  String get voorwaarden => 'Terms';
  @override
  String get koopGeldTerug =>
      "Not happy? You get your money back within 14 days.";
  @override
  String get ogVraag =>
      "No connection to the power grid (home, cabin, boat, camper)";
  @override
  String get ogVraagUitleg =>
      'For a cabin, boat, camper or home with only panels and a battery. The app then works in kWh and battery, not money.';
  @override
  String get ogTitel =>
      'Off-grid and battery';
  @override
  String ogKort(String kwh, int pct) =>
      'Battery $kwh\u00A0kWh, ${percent(pct)} usable';
  @override
  String get ogBatterijKwh =>
      'How big is your battery?';
  @override
  String get ogBatterijKwhHint =>
      'Volts × Ah ÷ 1,000. For example 12\u00A0V × 200\u00A0Ah = 2.4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Battery type';
  @override
  String get ogLithium =>
      'Lithium (LiFePO4)';
  @override
  String get ogLood =>
      'Lead-acid, AGM or gel';
  @override
  String ogBruikbaar(int pct) =>
      'You use at most ${percent(pct)} of the battery';
  @override
  String get ogBruikbaarUitleg =>
      'Lead-acid wears out much sooner if you drain it below half. It also wears if it stays below full for a long time. So charge it to full now and then.';
  @override
  String get ogVerbruik =>
      'Daily use without big appliances';
  @override
  String get ogVerbruikUitleg =>
      'Fridge, lights, pump, charging and your inverter itself. Not the washing machine: the app plans that.';
  @override
  String get ogSchatten =>
      'Help me estimate';
  @override
  String ogApparaat(int n) =>
      'Device $n';
  @override
  String get ogWatt =>
      'Watts';
  @override
  String get ogUren =>
      'Hours a day';
  @override
  String ogSchatting(String kwh) =>
      'Together ${approxKwh(kwh)} a day';
  @override
  String get ogOmvormer =>
      'How many watts can your inverter give?';
  @override
  String get ogOmvormerUitleg =>
      'It is on the rating plate. Leave empty if you don\'t know.';
  @override
  String get ogWaarschuw =>
      'Warn me the evening before a tight day';
  @override
  String get ogKaartTitel =>
      'Your battery';
  @override
  String ogNu(int pct) =>
      'Now ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Tonight ${approxPercent(pct)}' : 'Tomorrow night ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Spare today: ${approxKwh(kwh)} for the laundry.' : 'Spare tomorrow: ${approxKwh(kwh)} for the laundry.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Enough today for your daily use, little left for big appliances.' : 'Enough tomorrow for your daily use, little left for big appliances.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Short of power today: go easy, or plan to run the generator.' : 'Short of power tomorrow: go easy, or plan to run the generator.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'From ${weekdagLang(weekday)} it gets tight. Better do the laundry sooner.';
  @override
  String get ogGeschat =>
      'Estimate: the app does not know how full your battery is.';
  @override
  String get ogStandKnop =>
      'How full is it now?';
  @override
  String get ogStandVraag =>
      'How full is your battery now?';
  @override
  String get ogStandUitleg =>
      'Check your battery monitor or inverter.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Does not fit in your battery today: $names.' : 'Does not fit in your battery tomorrow: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Too heavy for your inverter: $names.';
  @override
  String get ogKoudeWas =>
      "A cold wash doesn't heat the water and needs much less power.";
  @override
  String get ogMeldingTitel =>
      'Power will be tight tomorrow';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Your battery will probably run flat tomorrow around $tijd. Go easy on power, or plan to run the generator.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Your battery will probably run flat tomorrow. Go easy on power, or plan to run the generator.' : 'Your battery will drop to ${approxPercent(pct)} tomorrow. Go easy on power.';
  @override
  String get prijsKop => 'Dynamic contract';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Cheapest time${nacht ? ' (overnight)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Electricity is expensive ${isToday ? 'today' : 'tomorrow'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "The wholesale price is below zero ${isToday ? "today" : "tomorrow"} from $van to $tot. Electricity is at its cheapest of the day then. Anything that has to run anyway is best run then.";
  @override
  String prijsNegatiefNu(String tot) =>
      "The wholesale price is below zero now, until $tot. Electricity is at its cheapest of the day now. Anything that has to run anyway is best run now.";
  @override
  String get prijsBron =>
      'Wholesale prices (dynamic contract): Energinet (www.energidataservice.dk), CC BY 4.0. The app ranks them per day.';
  @override
  String get schattingLabel =>
      "Estimate";
  @override
  String get schattingLabelUitleg =>
      "Estimate, not the exchange price. Tap for an explanation.";
  @override
  String get schattingUitlegTitel =>
      "How we make this estimate";
  @override
  String get schattingKopEigen =>
      "Our own calculation";
  @override
  String get schattingKopHoe =>
      "How we calculate";
  @override
  String get schattingKopGoed =>
      "How good is the estimate?";
  @override
  String get schattingKopBronnen =>
      "Sources";
  @override
  String get schattingKopNiet =>
      "What we do not use";
  @override
  String get schattingEigen =>
      "The hourly prices in the app are an estimate that SunMoment makes itself. It is not the real exchange price, and the real price can differ. That is why, with an estimate, you see no amount for what a kWh costs you.";
  @override
  String get schattingMethodeNu =>
      "The power exchange publishes the hourly prices for tomorrow every day. The app does not have those prices for your country, so we work them out ourselves. We start from exchange prices of neighbouring countries, as Energinet publishes them under an open licence, and adjust them with forecasts for wind, sun and electricity use in Germany and Denmark.";
  @override
  String get schattingMethodeVooruit =>
      "For days that have no price yet, we calculate ahead. We only look at the real prices of the last few days in that area, and at the day and the hour. We do not use weather forecasts here. The further ahead, the less certain.";
  @override
  String schattingFout(String cent) =>
      "On average the estimate was about $cent cents per kWh off the real price.";
  @override
  String schattingTop3(int n) =>
      "Looking at the 3 cheapest hours of a day, the estimate got on average $n out of 10 of those hours right.";
  @override
  String schattingBand(int n) =>
      "Sometimes you see a range: “probably between … and …”. In $n out of 10 cases the real price was inside that range.";
  @override
  String get schattingNietTeMeten =>
      "We cannot measure this for your country itself, because we do not have the real price. So we measure it in similar areas where we do know the real price. In your country the estimate can be further off.";
  @override
  String get schattingAchterafGemeten =>
      "We measure this by comparing the estimate with the real price afterwards.";
  @override
  String schattingGemetenOp(String waar) =>
      "Measured on: $waar.";
  @override
  String get schattingZekerHoog =>
      "How sure: high.";
  @override
  String get schattingZekerMiddel =>
      "How sure: medium. Use the estimate as a guide, not a promise.";
  @override
  String get schattingZekerLaag =>
      "How sure: low. Use the estimate only as a rough guide.";
  @override
  String schattingBijgewerkt(String datum) =>
      "These figures were updated on $datum.";
  @override
  String get schattingBronnenUitleg =>
      "The estimate is our own work, made from open data. We have modified that data. The makers of that data did not make or approve the estimate.";
  @override
  String get schattingNiet =>
      "Nothing about you goes with it: the app only fetches the file of your price area, which is the same for everyone there. As with every request, the server sees your IP address (see the privacy statement). We use no paid data from the power exchange, only open data with a licence or with written permission.";
  @override
  String get schattingTwijfel =>
      "Not sure? Check your supplier's app: it shows your real price.";
  @override
  String get schattingWebsite =>
      "More explanation on our website";
  @override
  String get schattingNietBeschikbaar =>
      "There is no estimate of the hourly price for your area right now. The app then uses no hourly prices.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "In areas similar to yours, the estimate was on average about $cent cents per kWh off the real exchange price.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Which hours will be cheapest is hard to say a few days ahead. Of the 3 cheapest hours of a day, the estimate got on average only $n out of 10 right, about as often as simply looking at last week. The estimate mainly tells you whether a day will be cheap or dear.";
  @override
  String get schattingAchtervoegsel =>
      " (estimate)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Hourly prices in New Zealand only come on the day itself, usually during the morning.";
  @override
  String get prijsBronNz =>
      "Hourly prices in New Zealand: Electricity Authority forecast, CC BY 4.0. The app ranks them per day.";
  @override
  String prijsBronPse(String dag) =>
      "Hourly prices in Poland: RCE from PSE S.A. (raporty.pse.pl), retrieved on $dag. The app has processed the data and ranks it per day.";
  @override
  String get prijsOntarioRpp =>
      "Most households in Ontario pay a fixed time-of-use rate. Only choose this if your electricity price moves with the market every hour.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Expected cheap${nacht ? ' (overnight)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "The expected wholesale price is below zero ${isToday ? "today" : "tomorrow"} from $van to $tot. Electricity is then likely at its cheapest of the day. Anything that has to run anyway is best run then.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "The expected wholesale price is below zero now, until $tot. Electricity is likely at its cheapest of the day now. Anything that has to run anyway is best run now.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Expected wholesale price during the run: $prijs per kWh on average. At an ordinary time ($van–$tot) that day: $gewoon on average.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Expected wholesale price below zero: $venster";
  @override
  String get prijsBronIeso =>
      "Hourly prices in Ontario: IESO. © Independent Electricity System Operator; see the terms of use at www.ieso.ca. The app ranks them per day.";
  @override
  String get prijsSchattingBron =>
      'Estimated hourly prices: our own estimate, not the exchange price. Made from neighbouring countries\' exchange prices (Source: Energinet, www.energidataservice.dk) and German forecasts (Source: Bundesnetzagentur | SMARD.de), CC BY 4.0, modified. The real price can differ.';
  @override
  String get prijsBronAemo =>
      'Wholesale prices (dynamic contract) in Australia. Source: AEMO. The app ranks them per day.';
  @override
  String tariefBedoelJe(String amount) =>
      'That is too much for 1 kWh. Do you mean $amount?';
  @override
  String get tariefTitel =>
      'Your electricity price';
  @override
  String get tariefPrijsKort =>
      'Electricity price per kWh';
  @override
  String get tariefPrijsVraag =>
      'What do you pay per kWh? Taxes and VAT included. It is on your bill or in your supplier\'s app.';
  @override
  String get tariefTerugKort =>
      'Export payment per kWh';
  @override
  String get tariefTerugVraag =>
      'What do you get per kWh you export? If you get nothing, enter 0.';
  @override
  String get tariefSaldeerVraag =>
      'I have net metering / my meter runs backwards';
  @override
  String get tariefSaldeerUitleg =>
      'What you export is offset against what you take from the grid.';
  @override
  String get tariefSaldeerTot =>
      'Until the end of which year?';
  @override
  String get tariefWeetNiet =>
      'Don\'t know';
  @override
  String get btwFout =>
      "Enter a percentage from 0 to 50, such as 20 or 5.5.";
  @override
  String get tariefFout =>
      'Enter an amount per kWh, with a comma or a point.';
  @override
  String tariefSchatting(String gap) =>
      'Estimate for your country: a kWh you use yourself is worth about $gap more than one you export.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Do you get paid for what you export after all? Then enter your own tariff.';
  @override
  String get tariefUitnodiging =>
      'Enter your electricity price to see what you save.';
  @override
  String get tariefInvullen =>
      'Enter electricity price';
  @override
  String get metJouwTarief =>
      'with your tariff';
  @override
  String get tariefSaldeert =>
      'While you have net metering, timing saves little on your bill.';
  @override
  String get tariefGeenVerschil =>
      'With your tariff, using power yourself is worth no more than exporting it. Timing then saves little.';
  @override
  String maandBespaard(String money) =>
      'That saved you ${approx(money)}';
  @override
  String get tariefWissen =>
      'Clear';
  @override
  String maandNaam(int month) => const [
        'January', 'February', 'March', 'April', 'May', 'June', 'July',
        'August', 'September', 'October', 'November', 'December'
      ][month - 1];
  @override
  String maandTitel(int month) => '${maandNaam(month)} on solar power';
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Together: ' : ''}${_plural(runs, one: '$runs run', other: '$runs runs')} on solar power, '
      'on ${_plural(days, one: '$days day', other: '$days days')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'About $kwh\u00A0kWh used at a good time (estimate)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Together: ' : ''}${_plural(runs, one: '$runs run', other: '$runs runs')} on solar power this week, '
      'on ${_plural(days, one: '$days day', other: '$days days')}';
  @override
  String get kaartSluiten => 'Close';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep',
        'Oct', 'Nov', 'Dec'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 days';
  @override
  String get pauzeWeek => '1 week';
  @override
  String get pauze2Weken => '2 weeks';
  @override
  String get pauzeDatum => 'Pick a date…';
  @override
  String pauzeTot(String datum) => 'Paused up to and including $datum';
  @override
  String pauzeKort(String datum) => 'paused to $datum inclusive';
  @override
  String pauzeVandaag(String datum) => 'Notifications paused up to and including $datum';
  @override
  String pauzeCheck(String datum) =>
      'Your notifications are paused up to and including ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Turn back on';
  @override
  String get snelMorgenKort => 'Tomorrow';
  @override
  String get snelMorgenLang => 'Tomorrow\'s plan';
  @override
  String get snelDelenKort => 'Share';
  @override
  String get snelDelenLang => 'Share the plan';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Your balcony kit hasn\'t had this much sun since ${d.day} ${maandNaam(d.month)}.'
      : 'Your roof hasn\'t had this much sun since ${d.day} ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Your balcony kit hasn\'t had this much sun in ${_plural(maanden, one: '$maanden month', other: '$maanden months')}.'
      : 'Your roof hasn\'t had this much sun in ${_plural(maanden, one: '$maanden month', other: '$maanden months')}.';
  @override
  String get perWeekKop => 'Per week';
  @override
  String get perWeekGeleerd => 'That is how often you switched them on.';
  @override
  String get kloptGisteren => 'Was yesterday right?';
  @override
  String get weetJePrecies => 'Know the exact figure? Enter the kWh';
  @override
  String get nietPerWeek => 'never';
  @override
  String zetTimerOp(String uren) => 'Set the timer to $uren';
  @override
  String klaarRondZin(String tijd) => 'Done around $tijd.';
  @override
  String startZelfRond(String tijd) => 'It starts by itself around $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Set ${_plural(n, one: 'the timer', other: 'the timers')} '
      '${vanaf == null ? 'tomorrow morning' : 'tomorrow, from $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Your plan for ${isToday ? 'today' : 'tomorrow'}';
  @override
  String get kiesEerstTimer => 'First choose your timer';
  @override
  String voorstelLabel(String namen) => 'suggested: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Saved. $n more ${_plural(n, one: 'day', other: 'days')} and the forecast adapts to your panels.';
  @override
  String get opbrengstLeert => 'Saved. The forecast adapts to your panels.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'The app now expects ${percent(pct)} ${lager ? 'less' : 'more'}. It learned that from $dagen days you entered.';
  // begin il
  @override
  String get ilTitel =>
      'Learn from your inverter';
  @override
  String get ilUitleg =>
      'In the evening the app reads how much power your panels made that day. That way the forecast fits your roof better and better. The device must measure all your panels.';
  @override
  String get ilWacht =>
      'No full day measured yet. Open the app two evenings in a row, after sunset and at home.';
  @override
  String ilControle(int n) =>
      'Days measured: $n of 5. After that the app learns from them.';
  @override
  String ilAnders(String paneel) =>
      'The readings are far from what the app expects. So the app does not learn from them. Does the device measure all your panels? Are your details under “$paneel” right?';
  @override
  String ilLeert(int n) =>
      'The app is learning from your panels. Days measured: $n.';
  @override
  String get ilWeg =>
      'The measured days are gone. What you entered yourself stays.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'The app now expects ${percent(pct)} ${lager ? 'less' : 'more'}. It learned that from how much your panels made.';
  @override
  String get ilFactorGoed =>
      'The forecast matches how much your panels made.';
  @override
  String ilMarge(int pct) =>
      'On 4 out of 5 days your panels were within ${percent(pct)} of what the app expected.';
  @override
  String ilWaakhond(String titel) =>
      'Is “$titel” on? Then what the app measures itself counts too. What you enter yourself comes first.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'The forecast matches what you entered ($dagen days).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Make the most of ${isToday ? 'today' : 'tomorrow'}: probably '
      '${switch (n) { 2 => 'two', 3 => 'three', _ => 'a few' }} days with much less sun after it.';
  @override
  String get grijsNa => ' Less sun after that.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Per week: $lijst.${geleerd ? ' That is how often you switched them on.' : ''}';
  @override
  String get voorstelAanpassen => 'Adjust';
  @override
  String get hoeVaakPerWeek => 'How often does each appliance run a week?';
  @override
  String get geenVoorstel => 'No suggestion';
  @override
  String heroTimerNu(String namen) => 'Set the timer now: $namen';
  @override
  String heroAanNu(String namen) => 'Switch on now: $namen';
  @override
  String get statusTimerNu => 'Set timer now';
  @override
  String get statusAanNu => 'Switch on now';
  @override
  String get timerGezet => 'Timer set';
  @override
  String timerGezetRond(String tijd) => 'Timer set · starts around $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: timer is set';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Expected ${isToday ? 'today' : 'tomorrow'}: ${approxKwh(kwh)} from your roof';
  @override
  String get koopGratis => 'Stays free: today\'s sunniest moment.';
  @override
  String get koopOok => 'Buy once and you also get:';
  @override
  List<String> get koopPunten => const [
        'Your plan with timer settings',
        'Notifications',
        'Tomorrow and the coming days',
        'The widget',
        'Car and water heater',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat started';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Noted.'
          : '$apparaat started. Noted.';
  @override
  String aangezetOm(String tijd) => 'Started at $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat has been started';
  @override
  String get opbrengstFout => 'Enter a number, for example 12.5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Yesterday the app expected $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "That is more than your panels can give in one day. Does it say Wh? Then divide by 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Times are in $plaats time. Notifications are paused while your phone is in another time zone.';
  @override
  String zonweekBespaard(String money) => 'Saved since you started: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'From $year this saves you about $money';
  @override
  String get waakhond => 'Panel watchdog';
  @override
  String get waakhondUnknown =>
      "Not enough data yet. Now and then, enter how much your panels made that day, and the app will keep an eye on whether your panels deliver what they should.";
  @override
  String waakhondHealthy(int pct) =>
      'Your panels deliver about ${percent(pct)} of what the app expects. Looks healthy.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Your panels deliver about ${percent(pct)} of what the app expects: a bit less than normal. Keep an eye on it (shade, dirt?).';
  @override
  String waakhondCheck(int pct) =>
      'For a while now your panels have delivered only about ${percent(pct)} of what the app expects. Check your system: look in your inverter app, and contact your installer while it is still under warranty.';
  @override
  String get voerOpbrengstIn => 'Enter how much your panels made yesterday';
  @override
  String get opbrengstVraag =>
      'How many kWh did your inverter app show for yesterday?';
  @override
  String get opbrengstVeld =>
      'Made by your panels yesterday';
  @override
  String get waakhondUitlegTitel =>
      "What does the watchdog do?";
  @override
  String get waakhondUitleg =>
      "Every day the app works out how much power your panels should make.\n\nNow and then, enter what your inverter app shows. The watchdog then compares those two numbers. Only days with enough sun count.\n\nOnce you have entered at least 5 such days, the watchdog puts the average of the latest days you entered (at most 20) next to what was expected. You see the result here on the Today screen. If it is clearly too low, something may be wrong: an inverter that keeps dropping out, a broken panel, dirt or new shade.\n\nThe app also uses what you enter to adjust the forecast. Recent days count most.\n\nIf you enter nothing, the watchdog does nothing.";
  @override
  String get begrepen =>
      "Got it";
  @override
  String get opslaan => 'Save';
  @override
  String get annuleren => 'Cancel';
  @override
  String get opbrengstBedankt => 'Saved. The watchdog is on it.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Today' : 'Tomorrow';
    final dayLower = isToday ? 'today' : 'tomorrow';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} less because of heat on your balcony kit (estimate).'
          : '$day ${approxPercent(pct)} less because of heat on your roof (estimate).',
      ExplanationKind.heavyClouds =>
        'Heavy clouds $dayLower: your panels deliver little.',
      ExplanationKind.mixedClouds =>
        '$day probably partly cloudy: the sun comes and goes.',
      ExplanationKind.evenGrey =>
        '$day probably evenly grey (fog or a thin cloud layer): your panels deliver less all day.',
      ExplanationKind.clearCool =>
        'Clear and cool enough — top conditions for your panels.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: clear skies, but at this time of year the sun is too low for your balcony kit.'
          : '$day: clear skies, but at this time of year the sun is too low for your roof.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Sunny today' : 'Partly sunny today'}: $window';
  @override
  String get tikVoorPlan => ' Tap for your full plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Sunny tomorrow' : 'Partly sunny tomorrow'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: set the timer to $uren tonight. It will then be done around $tijd tomorrow.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: set the timer to $uren tonight. It will then start around $tijd tomorrow.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: set the end time to $tijd tonight.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: switch it on tomorrow at $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: still too far ahead for your timer. Set it tomorrow morning.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: still too far ahead for your timer. You can set it from $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Not much sun today' : 'Not much sun tomorrow';
  @override
  String get widgetOud => 'Open SunMoment for a new plan';
  @override
  String widgetBijgewerkt(String tijd) => 'updated $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'updated ${opDag(weekday)} at $tijd';
  @override
  String get widgetPinTitel => 'Put SunMoment on your home screen';
  @override
  String get widgetPinUitleg => "See today's plan without opening the app.";
  @override
  String get widgetPinKnop => 'Add widget';
  @override
  String get nietNu => 'Not now';

  @override
  String get feedbackTitel => 'Feedback & help';
  @override
  String get feedbackRij => 'Send us a message';
  @override
  String feedbackNaar(String email) => 'Our email address: $email';
  @override
  String get feedbackUitleg =>
      'Something not right, or an idea? Your message goes through your own mail or messaging app. Write in any language you like.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Something is wrong',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idea',
    FeedbackKind.melding => 'Notification not arriving',
    FeedbackKind.anders => 'Something else',
  };
  @override
  String get feedbackBericht => 'Your message';
  @override
  String get feedbackTechInfo => 'Include technical info';
  @override
  String get feedbackTechUitleg =>
      'Helps to fix problems. No name or address, but your place and settings: below you see exactly what is included. Your mail app does send your email address.';
  @override
  String get feedbackVersturen => 'Send';
  @override
  String get feedbackKopieer => 'Copy';
  @override
  String get feedbackGekopieerd => 'Copied. Paste it into a mail or message.';
  @override
  String get feedbackGeenApp =>
      'No app found to send it with. The text is copied; paste it into a mail or message.';
  @override
  String get feedbackGeenAppVraag =>
      'No app found to send it with. Copy the text, to paste it into a mail or message yourself?';
  @override
  String get techInfoKop => 'Technical info (you may delete this)';
  @override
  String get beoordeel => 'Rate SunMoment';
  @override
  String get checkTitel => 'Notification check';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Notifications are on for SunMoment'
      : 'Notifications are off for SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'The “$naam” category is on'
      : 'The “$naam” category is off in Android';
  @override
  String get checkBatterijOfStop =>
      "Battery saving may block the notification. Or did you force stop SunMoment in the phone's settings? Then the planned notifications are gone until you open the app again.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Battery: unrestricted'
      : 'Battery saving may block the notification';
  @override
  String checkGepland(bool ok) => ok
      ? 'The next morning notification is scheduled'
      : 'No morning notification scheduled. Normal with little sun, or when it is not one of your sunniest days.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'No background update yet. That happens within a day.'
      : 'Last background update: $tijd';
  @override
  String get openAppInstellingen => 'Open app settings';

  @override
  String weetjesTitel(Country c) => 'Good to know';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Switch appliances on one after another', 'Washing machines and dishwashers draw most power while heating up. One after another, more of it fits into your solar power.');
  static const _weetje2 = ('Home battery: do the maths first', 'A battery often takes many years to pay for itself. Do the sums with your own usage.');
  static const _weetje3 = ('Run the dryer only when someone is home', 'Safety experts advise not to run the dryer when nobody is home. Put a smoke alarm in the room where it stands.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Net metering ends in one go on 1\u00A0January 2027',
        'There is no slow phase-out. From then on, power you use yourself is worth much more than power you export.',
      ),
      (
        'A fixed contract usually does not keep net metering',
        'From 2027, you pay energy tax and VAT on all power from the grid, even with a fixed contract. Only if your contract explicitly promises net metering might that be different. Read it.',
      ),
      (
        'From 2027: using it yourself is worth about €0.22⁠–⁠0.30 per kWh',
        'Exporting earns almost nothing net on most fixed contracts: 0 to 3 cents per kWh.',
      ),
      (
        'Don\'t switch your panels off',
        'With a fixed contract it does not pay. Only with a dynamic contract, at negative prices, can it make sense.',
      ),
      (
        'A home battery usually does not pay off (yet)',
        'It often lasts about 10 years, but paying it back can take 15 years or more. There is no subsidy.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'The grid is busiest from 16:00 to 21:00',
        'The government asks people to use less power in those hours. Lights, laptops, TV and cooking are no problem then.',
      ),
      (
        'Panels on your roof: usually no permit needed',
        'The panels must have the same slope as the roof. Sometimes you do need a permit, for example if the local zoning plan does not allow them. Your municipality knows.',
      ),
      (
        'Register your solar panels',
        'This is required by law and is done at energieleveren.nl. The grid company needs this information.',
      ),
      (
        'Register your home battery too',
        'Is your battery connected to the grid, with a power of 0.8\u00A0kW or more? Then register it yourself at energieleveren.nl.',
      ),
      (
        'Solar panels on your home: 0% VAT',
        'Installation is VAT-free too. Panels with more functions, such as PVT panels, solar collectors or panels in windows, do have 21% VAT.',
      ),
      (
        'VAT on exported power: usually nothing to do',
        'If you export power, you officially count as a VAT business. With no VAT number and at most 15,000 watt-peak of panels, you need to do nothing.',
      ),
      (
        'May is the sunniest month',
        'In May the sun shines on average 223 hours in the Netherlands, more than in any other month.',
      ),
      (
        'Ten times less sunlight in December than in June',
        'Over a whole day, sunlight in December is only a tenth of that in June. So your panels make much less power in winter.',
      ),
      (
        'The west coast gets the most sun',
        'So do the western Wadden Islands. With wind from the sea, the cold sea water means fewer cumulus clouds form.',
      ),
      (
        'In summer the sun is strongest around half past one',
        'Not at noon: in the Netherlands the sun is highest around half past one in summer. That is when it is strongest.',
      ),
      (
        'In 2025 power had a negative price for 581 hours',
        'That was on the power exchange, about 7% of the year. The cause: more solar and wind power than needed, on sunny and windy days in spring and summer.',
      ),
      (
        'Dishwasher: choose the eco programme',
        'It takes longer, but uses more than 25% less power than the standard programme. Always running it full instead of three-quarters full saves almost 20% more.',
      ),
    ],
    Country.be => const [
      (
        'Exporting earns little',
        'You get only a few cents per kWh you put on the grid. Grid power easily costs 25 cents or more. Using your own solar power saves the most.',
      ),
      (
        'Capacity tariff: avoid big peaks',
        'Each month your grid company measures the quarter hour in which you take the most power from the grid. You pay on the average of these monthly peaks over 12 months, at least 2.5 kW. Switch appliances on one after another, not at once.',
      ),
      (
        'Cheap grid hours from 11:00 to 17:00',
        'Since 2026 the day/night tariff has cheap hours every day from 11:00 to 17:00, as well as at night. That fits the sunny hours.',
      ),
      (
        'Older systems: backwards-running meter until 2030',
        'Systems up to 10\u00A0kW from before 2024 keep it until the end of 2030, also with a digital meter. For them, timing earns little now. Newer or larger systems do not have it.',
      ),
      (
        'Plug-in panels: stay under 800\u00A0W',
        'Below 800\u00A0W with a digital meter you do not need to register. With an old meter you must tell Fluvius within 30 days.',
      ),
      (
        'Check your use in Mijn Fluvius',
        'With a digital meter you can see there, per quarter hour, what you take from and feed into the grid.',
      ),
      (
        'Brussels: new grid tariffs in 2028 and 2030',
        'From 1 January 2028 part of the grid fee depends on the power available to your home, not on when you use it. From 1 January 2030 there are three blocks: peak 17:00\u2060–\u206022:00, day 07:00\u2060–\u206017:00, night 22:00\u2060–\u206007:00.',
      ),
      (
        'Exclusive night tariff stops on 1 January 2028',
        'Then the exclusive night tariff for a boiler or storage heating ends, and so does the signal that switches them on. Until then the grid switches such a boiler: it needs no timer.',
      ),
      _weetje2,
      (
        'Run the dryer when you are home',
        'Fire services advise this. Make sure you have a working smoke alarm.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'July is the sunniest month, not June',
        'June has the longest days, but on average the sun shines most in July. That is what Belgium\'s weather institute (KMI) measures in Uccle.',
      ),
      (
        'Dynamic contract: a price for every quarter hour',
        'With a dynamic contract your electricity price changes every quarter hour. Tomorrow\'s prices are known a day ahead. You need a digital meter for it.',
      ),
      (
        'Heat pump water heater: hot water from solar power',
        'A heat pump water heater uses much less power than an ordinary electric one. Let it heat the water when your panels make power, around midday.',
      ),
      (
        'Exporting does not count towards your peak',
        'For the capacity tariff only the power you take from the grid counts. If your panels send a lot of power to the grid, your peak does not go up.',
      ),
      (
        'Grid fees in 2027: about €\u00A0498 a year',
        'In 2027 an average household in Flanders pays about €\u00A0498 in grid fees for electricity, VAT included. That is €\u00A035 more than in 2026.',
      ),
      (
        'A digital meter for everyone by July 2029',
        'By 1\u00A0July 2029 at the latest, every old meter in Flanders must be replaced by a digital meter.',
      ),
      (
        'The Stroomvoorspeller shows sun and wind near you',
        'This Flemish government website estimates every hour how much power comes from sun and wind, also per municipality. There is a forecast for tomorrow too.',
      ),
      (
        'Tarif Impact: three prices a day',
        'With a digital meter you can ask your supplier for the tarif Impact. The grid then costs least from 01:00 to 07:00 and from 11:00 to 17:00, and most from 17:00 to 22:00.',
      ),
      (
        'Weekends have expensive hours too',
        'Since 2026 the weekend is no longer all cheap on the day/night tariff. On Saturday and Sunday too, power costs more from 07:00 to 11:00 and from 17:00 to 22:00.',
      ),
      (
        'Digital meter: free, for everyone by the end of 2029',
        'Replacing an old meter with a digital meter is free. By 31\u00A0December 2029 every meter in Wallonia should be digital.',
      ),
      (
        'Brussels: a smart meter on request, at no extra cost',
        'Every Brussels household can ask Sibelga to fit a smart meter at no extra cost. You only pay for a new connection or an extra meter.',
      ),
      (
        'Brussels: the whole weekend is off-peak',
        'With a day/night meter in Brussels you pay the low rate at night, all weekend and on public holidays. The higher rate applies only on weekdays during the day.',
      ),
    ],
    Country.de => const [
      (
        'Using your own power pays the most',
        'New small systems get about 7.7 cents for each kWh sent to the grid (2026). Grid power costs about 37 cents on average. So every kWh you use yourself is worth much more.',
      ),
      (
        'Solar Peak Act: use power at midday',
        'Since 25 February 2025, new systems without a smart meter may send at most 60% of their peak power to the grid. With a smart meter, there is no payment when wholesale prices are negative.',
      ),
      (
        'Balcony solar: power you export earns almost nothing',
        'Balcony systems may have an inverter of up to 800\u00A0W and panels of up to 2,000\u00A0W. Register them in the Marktstammdatenregister. Power that goes to the grid is almost never paid for.',
      ),
      _weetje1,
      (
        'Home battery: do the maths first',
        'A battery does not pay off for every home. It depends on your electricity price, your feed-in pay and how much power you use in the evening.',
      ),
      (
        'Run the dryer only when someone is home',
        'Stiftung Warentest advises not to run the dryer unattended, for example when you are out. Put a smoke alarm in the room where it stands.',
      ),
      (
        'EV charger or heat pump: the grid may turn it down',
        'The grid company may turn down new EV chargers, heat pumps and home batteries, but never switch them off. You can only get a cheaper grid fee by time of day with one of these devices. It then counts for all power through the same meter.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'No VAT on solar panels and home batteries',
        'You pay no VAT on solar panels on or near your home. The inverter, the fitting and a home battery are included too.',
      ),
      (
        'Renting or in a flat: you may ask for balcony solar',
        'A landlord must in principle allow balcony solar; a different look alone is no reason to say no, the Federal Court of Justice ruled. In a flat you own, the owners must allow it too, but may decide how.',
      ),
      (
        'No income tax on your solar power',
        'What panels up to 30 kWp on a family home earn is free of income tax. This includes the pay for power you send to the grid.',
      ),
      (
        'Every supplier must offer a dynamic tariff',
        'Since 2025, every electricity supplier must offer a dynamic tariff. You need a smart meter for it. You may ask for one yourself; a one-off fee of up to 100 euros counts as fair.',
      ),
      (
        'Exchange prices change every quarter hour',
        'Since October 2025, the power exchange sets a price for each quarter hour. Bids for the next day must be in by 12:00, so in the afternoon tomorrow\'s prices are known.',
      ),
      (
        '573 hours with a negative electricity price',
        'In 2025, the wholesale price for power was below zero in 573 hours, more than in 2024 (457 hours). With a dynamic tariff, such hours are the cheapest time to run the washing machine.',
      ),
      (
        'Much less sun in winter',
        'In June and July, more than 160 kWh of sunlight falls on each square metre per month on average; in December less than 20 kWh. So your panels make much less power in winter.',
      ),
      (
        'Cold, sunny days are good for solar panels',
        'Solar panels work more efficiently when it is cold. A clear, cold day therefore gives quite a lot of power.',
      ),
      (
        'A short wash does not save power',
        'A short programme saves time, not energy. The temperature matters much more than the length. For normal washing, choose the Eco programme.',
      ),
      (
        'Dishwasher: do not rinse first',
        'A full dishwasher on the Eco programme uses less than washing up by hand. Do not rinse the dishes first, certainly not with warm water.',
      ),
      (
        '2025: a record year for solar power',
        'In 2025, 16% of all power made in Germany came from solar panels: 70.1 billion kWh. That is the most in a full year since the count began in 2018.',
      ),
      (
        'Sharing your solar power with others',
        'Since 1\u00A0June 2026 your grid company must make it possible to share power from your system with others in its grid area (energy sharing). They still buy the rest of their power from a supplier.',
      ),
    ],
    Country.at => const [
      (
        'Using it yourself is usually worth more',
        'Many suppliers pay only about 2\u2060–\u20606 cents for each kWh you feed in (2026). OeMAG pays the market price, which is set anew each month. Grid power costs much more.',
      ),
      (
        'New systems: grid company may cap export at 70%',
        'For a new or bigger system, the grid company may limit what you feed in to 70% of your panel power. A home then feeds in only about 2% less a year. Use more yourself on sunny middays.',
      ),
      _weetje1,
      (
        'Home battery: do the maths first',
        'A battery often takes many years to pay for itself. Some states give a subsidy, for example Burgenland. Do the sums with your own usage.',
      ),
      _weetje3,
      (
        'Summer: cheaper grid from 10:00 to 16:00',
        'From 1 April to 30 September the grid fee per kWh is 20% lower every day from 10:00 to 16:00 (2026). This time window comes back in 2027. You need a smart meter that reads your use every quarter hour.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Share solar power without setting up a club',
        'Under the new electricity law (ElWG) you may also share solar power through a peer-to-peer contract. You no longer need to set up an association. You agree the price yourself, and it may even be free.',
      ),
      (
        'Energy community: fewer charges on shared power',
        'In a renewable energy community (EEG) you pay no electricity tax and no renewables contribution on shared power. In the local or regional zone the grid fee is lower too.',
      ),
      (
        'A short peak when you switch on does not count by itself',
        'For the new price on your highest peak, the average of a whole quarter hour counts. A few minutes of high power when you switch on a device does not by itself make that quarter hour expensive.',
      ),
      (
        'From October 2027: cheaper grid on winter nights',
        'From 1 October to 31 March the grid fee will be lower every night from 23:00 to 05:00, for the first time in October 2027. Your grid company must be able to read your smart meter every quarter hour.',
      ),
      (
        'Quarter-hour metering: often you can switch it on yourself',
        'The cheaper summer grid fee needs a smart meter that measures every quarter hour. You can usually switch this on yourself in the customer portal.',
      ),
      (
        'A dynamic contract does not suit everyone',
        'With a dynamic contract the price changes every hour or even every quarter hour, and you only learn the prices the day before. If you use power mostly early in the morning and in the evening, a fixed tariff is probably better, says the ministry.',
      ),
      (
        'Social tariff: 6 cents per kWh for the energy',
        'If you are exempt from the ORF fee (not as a student), you pay only 6 cents per kWh for the energy, for up to 2,900 kWh a year. Grid fees, taxes and levies come on top.',
      ),
      (
        'Heat pump: up to €5,000 subsidy in 2027',
        'Replace heating on oil, gas, coal or electric storage heaters with a heat pump and you get up to €5,000 in 2027, while funds last. Apply before you order anything: work done earlier does not count.',
      ),
      (
        'Sunshine differs a lot by region',
        'In Neusiedl am See the sun shines about 2,100 hours a year on average, in Krimml only about 1,360 hours. How much solar power you make depends a lot on where you live.',
      ),
      (
        'About 11 GW of solar panels',
        'At the end of 2025 Austria had about 11 GW of solar panels. About 1.8 GW was added in 2025 alone.',
      ),
      (
        'More electric cars than petrol and diesel together',
        'In October 2026, 8,434 new electric cars were registered in Austria. For the second month in a row, that was more than new petrol and diesel cars together.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in solar: under 800\u00A0W',
        'Below 800 watts you need no grid access contract. Tell your grid company two weeks before you switch it on.',
      ),
      (
        'From 2027: your highest quarter-hour will count',
        'From 2027 your grid company also charges for your highest quarter-hour of the month. When this starts differs per grid area. By 1 July 2028 at the latest it applies to everyone. Run large appliances one after another: that keeps the peak low.',
      ),
    ],
    Country.ch => const [
      (
        'Using your own power earns about 15⁠–⁠20\u00A0Rp more per kWh than exporting',
        'In 2026 grid power costs about 27.7 Rp per kWh (median). Exported solar power earns 6\u2060–\u206013 Rp, depending on your utility.',
      ),
      (
        'Using your own power pays the most',
        'From 1 January 2027 grid power costs about 26.5 Rp per kWh (median). Exported solar power earns much less, so using it yourself saves the most.',
      ),
      (
        "Many grid companies cap feed-in at 70% of panel power",
        "Many grid companies (such as CKW and WWZ) let new systems, and systems with a new inverter, feed in at most 70% of their panel power. Since 1 January 2026 the law lets them cut off at most 3% of your yearly production this way. Use more yourself on sunny middays.",
      ),
      (
        'From 2027, export pay may follow the market price',
        'From 1 January 2027 your utility may pay the price at the moment you export. On sunny middays that price is often low. Small systems keep a legal minimum.',
      ),
      (
        'Check your night and midday tariff',
        'Many utilities are dropping the cheap night tariff. Some now make midday cheaper instead. Look at your tariff sheet before you run machines at night.',
      ),
      (
        'Plug-in solar: up to 600\u00A0W',
        'Small plug-in solar systems are allowed up to 600\u00A0watts. Tell your grid company before you switch them on.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Share solar power with neighbours: 40% off the grid fee",
        "Since 1 January 2026 you may form a local electricity community (LEG) with neighbours in the same grid area. For the shared solar power you pay 40% less grid fee, or 20% if the power must pass a transformer.",
      ),
      (
        "Small systems: at least 6\u00A0Rp per kWh",
        "Systems under 30 kW get a legal minimum of 6\u00A0Rp per kWh for exported solar power. If the market price is lower, your grid company pays the difference every quarter.",
      ),
      (
        "Steep panels earn a bonus",
        "Are your panels tilted at least 75 degrees, as on a facade? Then Pronovo adds a bonus to the one-off subsidy: CHF 400 per kW if they are built into the facade, CHF 200 per kW if they are mounted on it.",
      ),
      (
        "One-off subsidy from 2 kW",
        "Pronovo's one-off subsidy is only for systems of at least 2 kW in a fixed place. A small plug-in panel does not qualify.",
      ),
      (
        "2027: energy and grid cost about the same",
        "In 2027 a typical household pays about 11.35\u00A0Rp per kWh for the energy itself and 10.94\u00A0Rp for the grid (median). Your municipality's price is on strompreis.elcom.admin.ch.",
      ),
      (
        "Dynamic grid tariffs are now allowed",
        "Since 2026 your grid company may charge a dynamic grid tariff that rewards using power when the grid is quiet. If that is its standard tariff, it must also offer a tariff without a dynamic part.",
      ),
      (
        "Washing machine: about 10% of your power",
        "A washing machine uses about 10% of a household's electricity on average. Choose the eco programme at 20\u2060–\u206030 degrees: it takes longer, but the quick programme uses much more power and water.",
      ),
      (
        "A dishwasher beats washing by hand",
        "A modern dishwasher uses half the water and a quarter less power than washing the same dishes by hand. Start it only when it is full, and do not rinse first.",
      ),
      (
        "Solar covers almost 14% of use",
        "In 2025 solar panels in Switzerland made 7,948 GWh of electricity. That is 13.7% of all the electricity the country used that year.",
      ),
      (
        "In April, solar power was worth only 2.3\u00A0Rp",
        "In April 2026 solar power was worth only 2.3\u00A0Rp per kWh on the market on average (without VAT). Grid power costs over ten times as much, so using your own power pays off even more in spring.",
      ),
      (
        "See how much sun your roof gets",
        "On sonnendach.ch the federal government shows for each roof how much electricity and heat it can produce. There is also a version for facades.",
      ),
      (
        "A car stands still 23 hours a day",
        "According to EnergieSchweiz, a car stands still 23 hours a day on average. So there is often time to charge an electric car while the sun shines.",
      ),
    ],
    Country.li => const [
      (
        'Ask what you get for exported power',
        'Compare what you get for exported power with your electricity price. If grid electricity costs more, using it yourself saves the most.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'From 2027: your highest quarter hour counts',
        'From 1 January 2027 Liechtensteinische Kraftwerke (LKW) charges CHF 2.10 per kW for your highest quarter-hour of the month, and 2.10 Rp per kWh more from 17:00 to 22:00. Switch appliances on one after another.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Export: the wholesale price of each quarter hour',
        'With LKW\'s market-price payment, exported power gets the wholesale price of each quarter hour, but never less than zero. On sunny afternoons that price is often low: using power yourself then pays the most.',
      ),
      (
        '303 hours with a price below zero',
        'In 2025 the price on the power exchange was below zero for 303 hours. With so many solar panels this happens more and more. It was lowest on 11 May between 13:00 and 14:00.',
      ),
      (
        'The grid costs less in summer',
        'In 2027 the grid at LKW costs 6.70 Rp per kWh from 1 April to 30 September. From October to March it is 8.80 Rp per kWh (without VAT).',
      ),
      (
        'LKWfree: from 2027 a price per quarter hour',
        'From 2027 the dynamic tariff LKWfree follows the wholesale price of each quarter hour, plus 1.40 Rp per kWh. You see tomorrow\'s prices a day ahead.',
      ),
      (
        'Another tariff? Only on 1 January or 1 July',
        'At LKW you can only change tariff on 1 January or 1 July. Tell them two months ahead: for 1 July by the end of April.',
      ),
      (
        'Solar panels: CHF 650 per kWp from the state',
        'On an existing roof the state gives CHF 650 per kWp, so CHF 6,500 for 10 kWp. Your municipality usually adds up to the same amount. Ask your municipality.',
      ),
      (
        'Subsidy? First the approval, then start',
        'Only start on solar panels or a heat pump once the subsidy has been approved. If you start earlier, you lose your right to the subsidy.',
      ),
      (
        'Heat pump water heater: CHF 750 subsidy',
        'For a heat pump water heater the state gives CHF 750. One water heater per home gets the subsidy.',
      ),
      (
        'One in three buildings makes solar power',
        'At the end of 2025 Liechtenstein had 3,852 solar systems with 87.1 MWp in total. So about a third of all buildings make their own solar power.',
      ),
      (
        'Wash at 20 degrees',
        'Laundry that is not very dirty gets clean at 20 degrees, says LKW. That saves up to 70% energy compared with washing at 60 degrees.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in solar: up to 600\u00A0W',
        'Small plug-in solar systems are allowed up to 600 watts. Register yours with LKW. LKW adapts your meter free of charge.',
      ),
    ],
    Country.lu => const [
      (
        'Export or use it yourself?',
        'Check what you get for exported power and compare it with your electricity price. If grid electricity costs more, using it yourself pays the most.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Fixed export pay for systems from 2027',
        'If your system up to 10 kWp starts exporting in 2027, the fixed payment is 0.1293 euros per kWh. From 10 to 30 kWp it is 0.1215 euros.',
      ),
      (
        'Klimabonus or a fixed export payment',
        'If you get the Klimabonus for new solar panels, you give up a fixed payment for exported power. You can still sell your surplus at the market price.',
      ),
      (
        'Klimabonus straight off the invoice',
        'From 1 January 2027 the Klimabonus for new solar panels, with or without a battery, can come straight off the invoice. The company must pass the full amount on to you as a discount.',
      ),
      (
        'Home battery: up to 2,250 euros Klimabonus',
        'You get a Klimabonus for a home battery with your solar panels. The battery must hold at least 2 kWh; from 9 kWh you get the maximum of 2,250 euros.',
      ),
      (
        'Heat pump: higher Klimabonus until end of June 2027',
        'If you order a heat pump for an existing home by 30 June 2027, the Klimabonus is higher. The invoice must then be issued by 31 December 2028.',
      ),
      (
        'Your smart meter measures every quarter hour',
        'The Smarty meter from Creos stores your electricity use every quarter hour. The meter has a port for a separate display or a smart home system.',
      ),
      (
        'July: six times as much sun as December',
        'According to MeteoLux, the sun shines about six times as long in July as in December on average. So your panels make much less power in winter.',
      ),
      (
        'The sun is the biggest power source',
        'In 2025, 34% of the electricity made in Luxembourg came from the sun. It was the first time solar overtook wind.',
      ),
      (
        'Older system? Switch to own use for free',
        'Does your older system export all its power to the grid? You can switch to using it yourself at no extra cost. Contact your grid company for this.',
      ),
      (
        'Dryer: choose iron-dry',
        'The iron-dry programme uses less energy than cupboard-dry. Even better: hang your washing outside and spin it well first.',
      ),
      (
        'Electricity discount also in 2027',
        'The government has agreed to keep paying 4 cents per kWh (incl. VAT) of your electricity price in 2027. This is for households that use less than 25,000 kWh a year.',
      ),
      (
        'Grid costs: mind your power',
        'Since 1 January 2025 every household has a reference power level. If you use more power at once, that extra part costs more per kWh. For most households this makes little difference for now. Running appliances one after another helps.',
      ),
    ],
    Country.gb => const [
      (
        'Your own solar power is worth more than export',
        'Each unit (kWh) you use yourself saves about 33p at the January\u2060–\u2060March 2027 price cap. Most export tariffs pay between 3p and 15p per unit.',
      ),
      (
        'Check what your export tariff pays',
        'Big suppliers must pay you more than 0p for each unit you export. Some pay only about 3p; tariffs for their own customers often pay 12p to 15p. Your export supplier does not have to be your power supplier.',
      ),
      (
        'Old Feed-in Tariff? Every unit you use counts',
        'With an old Feed-in Tariff and no export meter, your export is usually counted as half of what your panels make. Using more at home does not lower that payment.',
      ),
      (
        'Plug-in solar has been allowed since 27\u00A0August 2026',
        'In England, Scotland and Wales you may use one approved plug-in kit of up to 800 W per home. Buy a complete kit. It is not allowed in Northern Ireland yet.',
      ),
      (
        'No VAT on electricity until 31\u00A0March 2027',
        'There is no VAT on home electricity from 1 October 2026 to 31 March 2027. Solar panels and batteries fitted by an installer also have 0% VAT until then.',
      ),
      (
        'Northern Ireland: using it yourself pays the most',
        'Power NI has charged about 34p per unit including VAT since July 2026. For export it pays 11.88p per unit from 1 October 2026 to 30 September 2027, paid once a year.',
      ),
      (
        'Electric car: the charge point may start later',
        'New home charge points are set to avoid the busy weekday hours. You can change that. They may also start up to half an hour later than set, so charging can begin after the time shown.',
      ),
      (
        'Run the dryer only when someone is home',
        'Cornwall Fire and Rescue advises never to leave a washing machine or tumble dryer running overnight or unattended. London Fire Brigade advises cleaning the dryer filter after every load.',
      ),
      (
        'Heat pump tumble dryer? Check the recall',
        'London Fire Brigade asks you to stop using certain heat pump tumble dryers by Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona and Montpellier. Check yours and have it fixed.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: cheap hours are usually at night',
        'With Economy 7 you get seven cheaper hours every night, usually from 00:00 to 07:00. The exact hours depend on your supplier and meter, so check your bill.',
      ),
      (
        'Power costs the most in the early evening',
        'On the wholesale market, power usually costs the most in the evening peak and the least at night. Ofgem names 16:00 to 19:00 as the evening peak.',
      ),
      (
        'Get paid to use less power at busy times',
        'With the Demand Flexibility Service of NESO, which runs the power system, your supplier can reward you for using less power at busy times. You need a smart meter. Skipping a turn costs nothing.',
      ),
      (
        'How clean is your power? Look days ahead',
        'NESO forecasts how clean the power is in each region of Great Britain, more than four days ahead, on carbonintensity.org.uk. Run your machines when the power is cleanest.',
      ),
      (
        'Delay start: at most one day ahead',
        'By law, the delay start of a new washing machine, washer-dryer or dishwasher cannot be set more than one day ahead. So set it up no earlier than the day before the sunny hours.',
      ),
      (
        'Plug-in solar in England: not on wood',
        'Without planning permission, a plug-in solar kit in England may not be fixed to a wooden wall, balcony, fence or gate, or to timber cladding. Choose a place that is not wood.',
      ),
      (
        'No income tax on the solar power you sell',
        'You pay no income tax on power you sell from panels at your home. The condition: you do not plan to make much more power than your home uses.',
      ),
      (
        'Shetland: May is sunnier than June',
        'In Lerwick on Shetland the sun shines about 192 hours in May on average, more than in June (148 hours). In December it is only about 21 hours.',
      ),
      (
        'Northern Ireland: Economy 7 moves with the clocks',
        'At Power NI the seven cheap hours run from 01:00 to 08:00 in winter time and from 02:00 to 09:00 in summer time. They move when the clocks change.',
      ),
      (
        'Northern Ireland: May is the sunniest month',
        'In Northern Ireland the sun shines most in May and least in December. July and August often have less sun than you might expect, with more cloud and westerly winds.',
      ),
    ],
    Country.fr => const [
      (
        'Your own solar power is worth about €0.19 per kWh',
        'Grid power costs about €0.20 per kWh (tarif Bleu Base since 1 August 2026). New systems (from 5 June 2026) get only €0.011 for each kWh sent to the grid.',
      ),
      (
        'No more solar bonus for new systems',
        'Since 5 June 2026 new systems no longer get the “prime à l\'autoconsommation”, and export pay fell to €0.011 per kWh. Older contracts keep their rate for 20 years.',
      ),
      (
        'Cheap hours are moving to the afternoon',
        'Enedis is moving part of the “heures creuses” to the afternoon, depending on the season. Check your bill: your hours may have changed.',
      ),
      (
        'Plug-in solar kit: tell Enedis first',
        'A plug-and-play solar kit must be declared to Enedis with the free CACSI agreement. Power it sends to the grid is not paid. So run your machines while the kit is producing.',
      ),
      (
        'Tempo: save solar for the red days',
        'With the Tempo option, peak-hour power on the 22 red days costs more than €0.70 per kWh. On a red day, run your machines on solar power, or wait for a blue day.',
      ),
      (
        'Run the dryer only when you are home',
        'A firefighter advises not to run the dryer when you are out or asleep. Clean the lint filter after each use. Every home needs a smoke alarm.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Solar panels on your roof? Tell the town hall first',
        'For solar panels on a roof, you first file a “déclaration préalable” with the mairie. Once your file is complete, the town has 1 month to reply. No reply in time usually means yes.',
      ),
      (
        '5.5% VAT on small solar systems',
        'Panels of up to 9 kW on a home get 5.5% VAT instead of 20%. The installer must be certified and the power must be used on site. A home battery is not included.',
      ),
      (
        'Up to 3 kWp: no tax on power you sell',
        'Money for power from a system of up to 3 kWp is free of income tax and social charges. This holds for selling all or only your surplus, if the system is not used for work.',
      ),
      (
        'Tempo: tomorrow\'s colour is out at 10:30',
        'Every day at 10:30, RTE publishes the Tempo colour for the next day. So you know in time whether to run the washing machine today or tomorrow.',
      ),
      (
        '24 and 31 December are never red',
        'Since 1 November 2026, 24 and 31 December can no longer be red Tempo days. They can still be blue or white.',
      ),
      (
        'Always at least 5 cheap hours at night',
        'Even with cheap hours in the afternoon, you keep at least 5 cheap hours in a row at night, between 23:00 and 07:00.',
      ),
      (
        'Water heater on a timer? Reset it yourself',
        'A water heater connected to your meter follows the new cheap hours by itself. If you use a manual timer, remember to change it when your hours change.',
      ),
      (
        'The regulated price changes in February and August',
        'The tarif Bleu changes twice a year, in February and in August. Check then whether shifting your use still saves as much.',
      ),
      (
        'Power sometimes costs less than nothing at midday',
        'In 2025, the wholesale price was negative for 513 hours, mostly around midday from April to August. With a fixed price, you do not see this on your bill.',
      ),
      (
        'The south gets almost twice as much sun',
        'Brest and Rouen get about 1,500 hours of sun a year, Marseille about 2,800. The further south you live, the more power your panels make.',
      ),
      (
        'EcoWatt: the weather forecast for power',
        'EcoWatt from RTE and ADEME shows how busy the grid is. Green: no alert. Orange: the grid is tight. Red: very tight, and outages are likely unless use goes down.',
      ),
      (
        'Home battery: rarely worth it in France',
        'According to photovoltaique.info, a battery for your own solar power rarely pays off in France, because it costs a lot. Run your machines while the sun shines instead.',
      ),
    ],
    Country.dk => const [
      (
        'Using your own solar power still beats selling it',
        'Surplus is paid at the hourly market price, often only about 20 øre per kWh around midday in spring. Buying power costs much more, because grid tariffs and VAT come on top.',
      ),
      (
        'Avoid 17:00\u2060–\u206021:00 in winter',
        'From 1 October to 31 March, most grid companies charge their highest tariff from 17:00 to 21:00. At Radius it is about 100 øre per kWh in winter 2026\u2060–\u206027, against about 11 øre at night.',
      ),
      (
        'Electricity tax is almost zero in 2026 and 2027',
        'Elafgift is about 1 øre per kWh from 1 January 2026 to 31 December 2027. It was about 90 øre before. Electricity is cheaper, so moving use to the sun saves a bit less.',
      ),
      (
        'Balcony panels: not in a normal socket',
        'In Denmark, solar panels may not be connected through an ordinary plug and socket. Balcony panels are allowed only when an authorised electrician connects them like a normal system.',
      ),
      (
        'Tumble dryer: smoke alarm and a clean filter',
        'Bolius: a working smoke alarm can save lives in a fire, so test it regularly. Clean the lint filter of the tumble dryer after every load.',
      ),
      (
        'The grid tariff changes during the day',
        'Forbrugerrådet Tænk: with a fixed or a variable price, the grid tariff still changes during the day. In winter it is usually highest from 17:00 to 21:00. Move what you can to the cheapest hours.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Do not switch off the freezer in expensive hours',
        'The Danish Energy Agency says: do not switch off the freezer to save a few kroner. Your food keeps less well, and afterwards the freezer uses more power to get cold again.',
      ),
      (
        'A long eco programme uses less energy',
        'A short dishwasher programme often uses more energy than a long eco programme, says Sparenergi. Choose eco and let it run calmly while the sun shines.',
      ),
      (
        'Delayed start costs almost nothing',
        'A washing machine waiting for its start time uses only a few watts, says Sparenergi. Starting later pays even with a fixed price per kWh: moving power through the grid costs less at night.',
      ),
      (
        'Most sun around the Kattegat and on Bornholm',
        'In Denmark the sun shines about 1,669 hours a year on average (1991–2020). The Kattegat region and Bornholm get the most sun, central Jutland the least.',
      ),
      (
        'Five times as much sun in June as in December',
        'Normally the sun shines about 227 hours in June and only about 43 hours in December (DMI, 1991–2020). So solar panels make much less power in winter.',
      ),
      (
        'Panels work without visible sun',
        'Denmark is not the country with the most sunshine hours. Still, solar power works well here, says the Danish Energy Agency: the sun does not have to be visible for panels to make power.',
      ),
      (
        'The world\'s first offshore wind farm',
        'The world\'s first offshore wind farm is Danish: Vindeby, off Lolland, from 1991. Today more than 40% of Danish electricity comes from wind turbines.',
      ),
      (
        'About 175,000 solar systems',
        'On 30 September 2026, Denmark had 175,455 solar systems connected to the grid, together about 5,468\u00A0MW.',
      ),
      (
        'One in four cars is electric',
        'At the end of October 2026, Denmark had 741,200 electric cars: 24.9% of all cars. Almost 9 in 10 of them belong to households.',
      ),
      (
        'Charging a car from a socket: at most 6\u00A0A',
        'An ordinary Danish socket can take only 6\u00A0A for a long time, says Sikkerhedsstyrelsen. Better: a charging circuit with its own RCD, fitted by an authorised electrician (Bolius).',
      ),
      (
        'Tax deduction for fitting panels or a heat pump',
        'The labour for fitting solar panels (also with a battery) or a heat pump counts for the håndværkerfradrag: up to 9,200\u00A0kr. per person in 2027 (9,000\u00A0kr. in 2026). Materials do not count; do not pay cash.',
      ),
      (
        'Selling solar power: tax-free up to 7,000\u00A0kr.',
        'Power you use yourself is tax-free. If you sell power for more than 7,000\u00A0kr. a year, usually 60% of the amount above that counts as income (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Using your own solar power often pays most',
        'Check what you get for power you export, and what you pay for power from the grid. Does buying cost more? Then use your own power when the sun shines.',
      ),
      (
        'Rules differ from country to country',
        'Net metering, feed-in pay, plug-in panels and grid tariffs differ by country and sometimes by region. Ask your grid company or energy supplier what applies to you.',
      ),
      (
        'Plug-in panels: check the rules first',
        'In some countries you may plug small panels into a socket. In others only an electrician may connect them.',
      ),
      (
        'Dryer: only when you are home',
        'Only run the dryer when you are home and awake. Clean the lint filter after each use. Make sure you have a working smoke alarm.',
      ),
      (
        'The forecast may be less precise here',
        'Here the forecast comes from a weather model, not from measurements nearby. A cloud can come earlier or later than the model shows. Look at the sky yourself too.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'South of the equator: summer around December',
        'Live south of the equator? Then summer comes around December and winter around June. There the sunniest months fall around the turn of the year.',
      ),
      (
        'In January the Earth is closest to the sun',
        'Yet it is winter in the north then. The seasons come from the tilt of the Earth, not from its distance to the sun.',
      ),
      (
        'Solar noon moves through the year',
        'The moment the sun is highest is called solar noon. It shifts through the year, so it does not fall at the same clock time every day.',
      ),
      (
        'Solar panels like the cold',
        'Solar cells generally work best at low temperatures. So a sunny, cool day is good for your panels.',
      ),
      (
        'Washing: most energy heats the water',
        'About 90% of the energy a washing machine uses goes into heating water. A cooler wash uses much less power.',
      ),
      (
        'Dishwasher: run it full, skip the rinse',
        'A dishwasher uses about the same power and water half full or full. Rinsing first adds water and energy: just scrape off the food.',
      ),
      (
        'Heat pump dryer: much less power',
        'A heat pump dryer uses around 70% less energy than a conventional dryer.',
      ),
      (
        'The first practical solar cell dates from 1954',
        'Researchers at Bell Telephone in the United States made the first practical solar cell in 1954. Your panels build on it.',
      ),
      (
        'In 2025 solar overtook wind',
        'In 2025 solar panels made more power than wind turbines worldwide for the first time: 2,778 TWh, 30% more than in 2024.',
      ),
      (
        'Almost everywhere 3 to 5 kWh a day',
        '93% of people live in a country where 1 kWp of panels gives 3 to 5 kWh a day on average. In sunny countries what panels make often changes little through the year.',
      ),
      (
        'Spain: the whole weekend is off-peak',
        'On the Spanish 2.0TD tariff, Saturday, Sunday and fixed-date national holidays are off-peak all day. On weekdays power costs most from 10:00 to 14:00 and from 18:00 to 22:00 (Ceuta and Melilla: an hour later).',
      ),
      // Source: OEB, oeb.ca/consumer-information-and-protection/
      // electricity-rates (opened 4 Dec 2026): ULO 3.7/37.7 ¢/kWh
      // from 1 November 2026.
      (
        'Ontario: very cheap power at night',
        'On the Ultra-Low Overnight plan in Ontario (Canada), power costs 3.7 cents per kWh every night from 23:00 to 07:00. On weekdays from 16:00 to 21:00 it costs 37.7 cents. Prices in Canadian cents, set by the OEB from 1 November 2026.',
      ),
      (
        'United States: no more tax credit for solar panels',
        'In the United States, the 30% federal tax credit does not apply to solar panels or home batteries placed in service after 31 December 2025.',
      ),
      (
        'Total solar eclipse on 2 August 2027',
        'On 2 August 2027 the sun is fully covered for up to 6 minutes 23 seconds, in Morocco, Spain, Egypt and Saudi Arabia among others. Your panels then make much less power for a while.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Notification not arriving?';
  @override
  String get hulpIntro =>
      "Android restricts apps you haven't opened for a while. "
      'This keeps your notifications coming:';
  @override
  String get hulpAlleTelefoons => 'All phones';
  @override
  List<String> get hulpAlleStappen => const [
    'Open SunMoment now and then — that keeps the app “active” for Android.',
    'Settings → Apps → SunMoment → Battery → choose “Unrestricted”, or turn off “Pause app activity if unused”.',
    'Check that notifications are on: Settings → Apps → SunMoment → Notifications.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Settings → Battery → Background usage limits → remove SunMoment from “Sleeping apps” and “Deep sleeping apps”.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Settings → Apps → SunMoment → Battery saver → “No restrictions”.',
    'Turn on “Autostart” for SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Settings → Battery → Advanced → turn off optimisation for SunMoment.',
    'Turn on “Autostart” for SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Still no notification? Then open the app yourself: you always see the latest plan.';
  @override
  String get grpPlaats => 'Location';
  @override
  String get grpDak => "Panels and battery";
  @override
  String get grpApparaten => 'Appliances';
  @override
  String get grpHulp => 'Help and info';
  @override
  String get gekochtKort => 'Bought';
  @override
  String get gratisHierKort => 'Free on this phone';
  @override
  String get gratisHier =>
      'Google Play cannot sell this app on your phone, so everything is free here.';
  @override
  String get geenApparatenKort => 'No appliances yet';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) => ochtend == null && avond == null
      ? 'Off'
      : [if (ochtend != null) 'morning $ochtend', if (avond != null) 'evening $avond'].join(' · ');
  @override
  String get nuLabel => 'now';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sunny',
        DayVerdict.wisselend => 'partly sunny',
        DayVerdict.weinigZon => 'not much sun',
      };
  @override
  String get programmaDuurVraag =>
      'How long does your usual programme take? (see the display)';
  @override
  String get programmaDuurEco =>
      'An eco programme often takes 3 to 4\u00A0hours.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'No sunny slot left ${isToday ? 'today' : 'tomorrow'} for: $names.';
  @override
  String get timerStapVraag =>
      "What steps does your timer move in?";
  @override
  String timerStapHint(String uur) =>
      "Half hours at first and whole hours later? Then choose “$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Above $grens this machine's timer moves in whole hours. For the steps, choose “$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "This machine's timer moves in steps of $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "How far ahead it goes differs per model.";
  @override
  String get timerLetOpKop =>
      "Is the machine doing something else?";
  @override
  String get timerLetOpStart =>
      "Not counting down? Check that the door is properly closed and that you pressed start.";
  @override
  String get timerLetOpMeteen =>
      "Does it start right away? Then the time you chose is shorter than the programme. Choose a longer time.";
  @override
  String get timerLetOpUit =>
      "Did you switch it off, or was there a power cut? Then the timer is often gone. Set it again.";
  @override
  String get timerLetOpSlot =>
      "Do the buttons do nothing? The child lock may be on. Often you turn it off by holding the button with the lock for a few seconds.";
  @override
  String get timerLetOpWasmiddel =>
      "Does the laundry have to wait long? Then powder is better than liquid detergent.";
  @override
  String get accuVeilig =>
      "Only charge the battery of a bike or scooter when you are home and awake. Unplug it once it is full.";
  @override
  String get voorbeeldAirco =>
      "Portable air con";
  @override
  String get voorbeeldBroodbakmachine =>
      "Bread maker";
  @override
  String get voorbeeldStep =>
      "E-scooter";
  @override
  String get voorbeeldScooter =>
      "Electric moped";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Washer-dryer";
  @override
  String get timerMerkStopUit =>
      "Want to cancel? Switch the machine off.";
  @override
  String get timerMerkStopNul =>
      "Want to cancel? Press the timer button until no time is shown.";
  @override
  String get timerMerkStopPauze =>
      "Want to cancel? Press start/pause first, then set the time to zero.";
  @override
  String get timerMerkStopStart =>
      "Want to cancel? Hold the start button for a few seconds.";
  @override
  String get timerMerkStopTimer =>
      "Want to cancel? Hold the timer button for a few seconds.";
  @override
  String get timerMerkStopProgramma =>
      "Want to cancel? Choose another programme.";
  @override
  String get timerMerkStopMeteen =>
      "If you press the timer button once more after that, the programme starts right away.";
  @override
  String get timerMerkStroomWeg =>
      "Was there a power cut, or was it unplugged? Then the timer is gone. Set it again.";
  @override
  String get timerMerkStroomKlok =>
      "Was there a power cut? Then set the clock and the timer again.";
  @override
  String get timerMerkStroomBlijft =>
      "The clock keeps running during a power cut.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Do not put a time switch or any other switch between the socket and this machine. The manual forbids it.";
  @override
  String get timerMerkTeKort =>
      "Is the time shorter than the programme? Then it starts right away.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: does not fit in the sun with timer steps of $stap. You can switch it on yourself at $tijd.";
  @override
  String get timerMerkVensterStart =>
      "You choose only a start time on the clock. Copy it from the app.";
  @override
  String get timerMerkVensterUren =>
      "You choose a start time on the clock and then a number of hours. Count the hours from the start time to the end time in the app.";
  @override
  String get timerMerkStopKnop =>
      "Want to cancel? Press the timer button once more.";
  @override
  String get timerMerkSlotOpen =>
      "Is the charger locked? Then charging does not start. Unlock it first.";
  @override
  String get timerMerkLaadklep =>
      "Connect the cable and lock the car. Then press the button in the charging flap within a minute. Only then does the car wait.";
  @override
  String get timerMerkVenster =>
      "You choose a start time and an end time on the clock. Copy them from the app.";
  @override
  String get timerLetOpSchakelklok =>
      "Do not connect a washing machine, dryer or dishwasher to a time switch or smart plug. Many makers forbid it. Use the timer on the machine itself.";
  @override
  String timerMerkFout(String modellen) =>
      "Do you have the $modellen, made from August to November 2024? A fault can make it start right away. The maker repairs it for free.";
  @override
  String get timerMerkStap10 =>
      "This machine's timer moves in steps of ten minutes.";
  @override
  String get timerMerkEenSchema =>
      "Does your charger have a schedule too? Then switch on only one of them, or the car may not charge.";
  @override
  String get apparaatRijstkoker =>
      "Rice cooker";
  @override
  String get apparaatAirco =>
      "Air conditioner";
  @override
  String get timerMerkAlle =>
      "All";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0h';
    return h == 0 ? '½\u00A0h' : '$h½\u00A0h';
  }
  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Trial: $days day left', other: 'Trial: $days days left')
      : 'Your free trial is almost over';
  @override
  String get ongedaanMaken => 'Undo';
  @override
  String get apparatenKiezen => 'Choose appliances';
  @override
  String get kiesMinstensEen => 'Choose at least one appliance.';
  @override
  String get apparaatWeg => 'Appliance removed.';
  @override
  String get naamNodig => 'Fill in a name first';
  @override
  String get prijzenWissen => 'Clear prices';
  @override
  String get ogBatterijPerDag => 'Battery by day';
  @override
  String get nachtMagWel => 'Night is fine';
  @override
  String get faqNietGevonden => 'No question found.';
  @override
  String get faqZoeken => 'Search the questions';
  @override
  String get accuInvullen => 'Fill in home battery';
  @override
  String get feedbackEerstBericht => 'Write your message first';
  @override
  String get widgetHandmatig =>
      'Not working? Press and hold your home screen and choose Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Not earlier than $tijd: the evening notification is about tomorrow.';
  @override
  String get huisNietBijgewerkt =>
      'Not updated yet. Try again later.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'No internet connection. The household is updated as soon as there is a connection again.';
  @override
  String get aiSyncHalf =>
      'What your housemates did has come in. What this phone did goes along next time.';
  @override
  String get aiWachttijdVoorbij =>
      'The wait is over. Try again now.';
  @override
  String get aiNieuweCodeLater =>
      'The other phones hear about it as soon as there is a connection again.';
  @override
  String get huisNuBijwerken => 'Update now';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatic backup';
  @override
  String get backupUitleg =>
      'The app puts a copy of your data in a folder you choose, for example Documents or your SD card. It does this when you open the app: once a week, and after a change at most once a day. The newest 2 copies are kept. Before you open a file, the app also puts a copy there. It stays until you delete it yourself. You need no account and the app sends nothing to us. Is the folder only on this phone? Then the copy is gone if your phone is lost or broken. So it is better to choose your SD card, or now and then put the files somewhere else.';
  @override
  String backupMap(String map) => 'Folder: $map';
  @override
  String backupLaatste(String datum) => 'Last backup: $datum';
  @override
  String get backupNogGeen =>
      'No backup made yet.';
  @override
  String get backupNu =>
      'Make a backup now';
  @override
  String get backupAndereMap =>
      'Choose another folder';
  @override
  String get backupGeenToegang =>
      'The app can no longer reach the folder. Choose the folder again.';
  @override
  String get backupMislukt =>
      'The last backup did not work. The app will try again later.';
  @override
  String get backupNietNodig =>
      "No new backup was made just now. The last backup is still in your folder.";
  @override
  String get backupNuNiet =>
      "No backup was made just now. Please try again later.";
  @override
  String get backupTerugzetten =>
      'To restore, tap “$verhuisOpenen” and choose the newest file in that folder.';
  @override
  String get backupIphone =>
      'On your iPhone or iPad, your data is in the device\'s own backup (iCloud or your computer), if you have that turned on.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Someone is home today after all"
      : "Someone is home tomorrow after all";
  @override
  String nogEenWas(String van, String tot) =>
      "Got another wash? Start it between $van and $tot and it runs mostly on sun too.";
  @override
  String nogTeKomen(String kwh) => "Still to come: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Also good: start at $tijd";
  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Better translation? Let us know';
  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "A kWh you use yourself is worth about $bedrag more than a kWh you feed into the grid.";
  @override
  String get regelWaardeSchatting =>
      "This is a careful estimate. We worked it out ourselves with the source below.";
  @override
  String regelTotEnMet(String datum) =>
      "Applies up to and including $datum";
  @override
  String get regelAlleenOnderzoek =>
      "No official source found. This comes from our own research.";
  @override
  String get regelSalderenUitleg =>
      "You may subtract the power you feed into the grid from the power you take from the grid.";
  @override
  String get regelIedereenSaldeert =>
      "Here everyone with solar panels has net metering.";
  @override
  String get regelPiekKwartier =>
      "Part of your grid fee depends on the quarter hour with your highest use of the month. Many large appliances at once make it higher.";
  @override
  String get regelPiekVermogen =>
      "Do you use more power at once than your reference power? Then that extra part costs more per kWh. For most households this makes little difference for now.";
  @override
  String regelStekkerTot(int watts) =>
      "A plug-in solar kit may deliver at most $watts watts in total.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Only for those who still have the old scheme: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "No more net metering";
  @override
  String get regelFeitSalderen =>
      "You can no longer use net metering. You pay energy tax and VAT on all power you take from the grid. Power you feed into the grid no longer reduces that.";
  @override
  String get regelFeitMinimumTitel =>
      "Minimum payment for power you feed in";
  @override
  String get regelFeitMinimum =>
      "Do you have one supplier for both buying and feeding in power, and a normal home connection? Then you get at least half of the price you agreed for power (without energy tax and VAT), for the power you feed in. This rule applies in 2027, 2028 and 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Feed-in costs";
  @override
  String get regelFeitKosten =>
      "Does your supplier charge feed-in costs? From 2027 they are on your bill per kWh. Your contract says how your supplier works them out.";
  @override
  String get regelFeitBatterijTitel =>
      "Energy tax twice with a home battery";
  @override
  String get regelFeitBatterij =>
      "Do you have a home battery? From 2027 your supplier can prevent you from paying energy tax twice on power you store and feed back into the grid. Your supplier does not have to do this. Ask your supplier.";
  @override
  String get regelFeitTijdTitel =>
      "Plan with prices by the hour";
  @override
  String get regelFeitTijd =>
      "Large retailers must offer a plan whose price changes with the time of day if you have a smart meter. Ask your retailer for it.";
  @override
  String get regelFeitOverschotTitel =>
      "Feed-in settled each month";
  @override
  String get regelFeitOverschot =>
      "With simplified compensation, power you feed in is settled each month and is never worth more than the power you take from the grid that month. Anything left over is lost.";
  @override
  String get regelFeitNegatiefTitel =>
      "No payment at negative prices";
  @override
  String get regelFeitNegatief =>
      "Newer solar panels may get no feed-in payment while the wholesale price is below zero. Use your own solar power at those times, for example for the washing machine.";
  @override
  String get regelFeitExportgrensTitel =>
      "At most 60% fed in";
  @override
  String get regelFeitExportgrens =>
      "Until a smart meter is fitted, panels from before 2027 with a feed-in tariff may be limited to feeding in 60% of their power. Anything above that is lost: on sunny middays, use it yourself, for example for the car, the water heater or the home battery.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panels from 2027: at most 50% fed in";
  @override
  String get regelFeitExportHelft =>
      "Panels that start in 2027 or later may be limited to feeding in 50% of their power until a smart meter with a control box is fitted. From 20\u00A0kWp the limit may stay after that too. Up to 2\u00A0kWp this limit does not apply. Use the rest yourself on sunny middays.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Grid fee by time of day";
  @override
  String get regelFeitNettariefTijd =>
      "With a heat pump, EV charger or home battery the grid company may control (§ 14a) and a smart meter, you can choose a grid fee that changes with the time of day. Your grid company sets the hours each year.";
  @override
  String get regelFeitExportVastTitel =>
      "Slightly more for exports, for nine years";
  @override
  String get regelFeitExportVast =>
      "PG&E and SCE customers who apply to connect new solar panels before the end of 2027 get slightly higher credits for the power they feed in, for nine years.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problem with your supplier?";
  @override
  String regelFeitHulp(String naam) =>
      "Complain to the company first. No solution? $naam helps you for free.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Home battery rebate keeps shrinking";
  @override
  String get regelFeitAccusubsidie =>
      "The government rebate on a home battery goes down in steps. The day the battery is installed counts, not the day you order it.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "No tax on power you feed in";
  @override
  String get regelFeitBelastingvrij =>
      "You pay no income tax on what you get for power you feed in from home, up to a limit per year.";
  @override
  String get regelFeitKortingWegTitel =>
      "No more tax credit for feeding in";
  @override
  String get regelFeitKortingWeg =>
      "You no longer get a tax credit for power you have fed in since 2026. That makes using your own solar power worth more than before.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fixed price ends after 10 years";
  @override
  String get regelFeitTienJaarPrijs =>
      "You get a fixed price for your solar power for 10 years. After that, choose a new buyer or use more of it yourself. Without a new contract you get nothing for it.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "The old scheme lasts 10 years";
  @override
  String get regelFeitTienJaarOud =>
      "Do you still have the old scheme, where power you feed in is taken off what you use? It ends 10 years after your solar panels started. Look up that date. After it, using your solar power yourself is the smarter choice.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Subsidy for solar panels at home";
  @override
  String get regelFeitSubsidiePanelen =>
      "You can get a government subsidy for solar panels on your home. Apply on the official website, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "No VAT on solar panels and batteries now";
  @override
  String get regelFeitGeenBtw =>
      "Having solar panels or a home battery installed? You pay no VAT now. After that it will be 5%. If you buy them without installation, you do pay VAT.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Extra for feeding in at busy times";
  @override
  String get regelFeitPiekVergoeding =>
      "Grid companies must pay a rebate for the power that homes feed in at busy times. Ask your retailer which hours those are and what you get.";
  @override
  String get regelFeitUurprijsTitel =>
      "Choosing prices by the hour";
  @override
  String get regelFeitUurprijs =>
      "Do you still get one price per month for power you feed in? You can ask your supplier for prices by the hour. A larger part of your leftover credit can then be paid out. You cannot go back to a monthly price.";
  @override
  String get regelFeitAftrekTitel =>
      "Tax deduction for solar panels from 2026";
  @override
  String get regelFeitAftrek =>
      "Did you have solar panels installed at home and paid for in 2026? You can take part of the cost off your income tax. Put it in your tax return for 2026 and keep the invoices.";
  @override
  String get regelFeitDelenTitel =>
      "Sharing solar power";
  @override
  String get regelFeitDelen =>
      "You can share solar power you do not use with other addresses through the grid, such as family or neighbours. You have to register this first. The source tells you the rules.";
  @override
  String get regelFeitVerlooptTitel =>
      "Your credit expires";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Credit for power you fed in stays valid for $maanden months. After that it no longer comes off your bill, so use it in time.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Use credit for another home";
  @override
  String get regelFeitAnderHuis =>
      "Do you have credit left from power you fed in? You can also use it for another home in your name, with the same grid company or supplier. Ask about it.";
  @override
  String get regelFeitPerMaandTitel =>
      "Offset month by month";
  @override
  String get regelFeitPerMaand =>
      "Power you feed in is only offset against power you take from the grid in the same month. So use as much as you can yourself in sunny months.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Register your solar panels";
  @override
  String get regelFeitAanmelden =>
      "Solar panels connected to the grid must be registered with Eskom or your municipality. Do you get your power directly from Eskom? Then registering is free for now for systems up to 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Want money for your power? Get a contract";
  @override
  String get regelFeitContract =>
      "You only get money for power you feed in if you have a contract with a buyer. Without one, your power goes to the grid for free.";
  @override
  String get regelFeitHelftTitel =>
      "Sell up to half";
  @override
  String get regelFeitHelft =>
      "You can normally sell up to half of the power from your roof to the grid. As a household you do not need to register a business for that.";
  @override
  String get regelFeitKortingOverTitel =>
      "Tax credit left from earlier years?";
  @override
  String get regelFeitKortingOver =>
      "There is no federal tax credit for solar panels installed after 2025. Do you have part of an earlier credit left? You can carry it over to your next tax return.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Old scheme ends on a fixed day";
  @override
  String get regelFeitOudeDatum =>
      "Do you still have the old scheme, where power you feed in is taken off what you use? It ends for everyone on the date shown here. After it, using your solar power yourself is the smarter choice.";
  @override
  String get regelFeitMeldNaTitel =>
      "New solar panels? Register them";
  @override
  String regelFeitMeldNa(String naam) =>
      "Register new solar panels: $naam. Do it within four weeks of the start and you are on time.";
  @override
  String get regelNetbeheerderDno =>
      "with your regional grid company (the DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Register first, then switch on";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Register solar panels before they start making power: $naam. Your installer often does this. Ask about it.";
  @override
  String get regelFeitNulBtwTitel =>
      "No VAT on solar panels at home";
  @override
  String get regelFeitNulBtw =>
      "Having solar panels installed on your home? You pay no VAT on the panels and the installation.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Small system? No income tax";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Do you sell power from solar panels on your own home? With a small system you pay no income tax on that. The source tells you up to what size.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Payment lasts 20 years";
  @override
  String get regelFeitTwintigJaar =>
      "The legal payment for power you feed in lasts 20 years. Look up when yours ends, so you can choose something new in time.";
  @override
  String get regelFeitUurMarktTitel =>
      "Payment follows the price of the moment";
  @override
  String get regelFeitUurMarkt =>
      "No other agreement with your grid company? Then the payment for power you feed in follows the market price of that moment. It can be low in sunny hours. Small systems keep a minimum payment.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Solar turned down remotely in an emergency";
  @override
  String get regelFeitOpAfstand =>
      "It must be possible to turn new solar panels down or off remotely. This only happens in an emergency on the grid, as a last resort. Sometimes it only applies from a certain size.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solar power when the power goes out";
  @override
  String get regelFeitStopcontact =>
      "Is the power out? Many solar panels have an emergency mode with its own socket. Find out now where that socket is and how to switch the emergency mode on.";
  @override
  String get regelFeitSteunTitel =>
      "Support for solar panels at home";
  @override
  String regelFeitSteun(String naam) =>
      "There is support for solar panels on your home: $naam. Check at the source whether you can get it. Do that before you order anything.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Simple view';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Shows only what to do next, in large letters.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'More contrast';
  @override
  String get meerContrastUitleg =>
      'Darker text and clearer edges, even if your phone does not ask for it.';
  @override
  String get planAlleTijden =>
      'All times and check-off';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Start time, start button and why', other: '$n appliances · start times, start buttons and why');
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
      'The app does not know yet how you pay for electricity, so it cannot give a time yet. Look at your bill: if it shows two different prices per kWh, you have cheap hours.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Is that right? A battery label often gives Ah. $ah\u00A0Ah at $volt\u00A0V is $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Cornwall Fire and Rescue advises against leaving a washing machine or tumble dryer running overnight. Prefer not to run it at night?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Car: charge from $from to $to at $amps\u00A0A per phase. Slow charging keeps your highest peak of the month low.';
  @override
  String get ampMinVraag =>
      "What is the lowest charging current of your car?";
  @override
  String get autoTraagVerlies =>
      'Slow charging loses a little more power in the car\'s charger.';
  @override
  String get frTempoNoot =>
      'Tempo: the app does not know the colour of the day yet. It counts every day as a blue day. On red days your peak hours cost much more.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Choose an answer first.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panels: $dak, $wp per panel'
      '${hoek == null ? '' : ', tilt $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} The times have changed.'
      '${clockChanged ? ' The clocks have changed by an hour.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Towns found: $n';
  @override
  String plaatsGekozen(String naam) => 'Chosen: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Moved within this place?';
  @override
  String get helpGetallenFout =>
      'The app cannot read the numbers right now. Try again. Still not working? Then just send us a normal message.';
  @override
  String get checkGetallenFout => 'The app cannot read the numbers right now. Try again.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Times are in $plaats time.";
  @override
  String get plaatsUitlegZonder =>
      "For the electricity prices and cheap hours where you live, and for the weather. No address, no GPS: a town nearby is enough.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Sunny days: every day between $van and $tot. The app will let you know when that changes.';
  @override
  String get nieuweTelefoonBackup =>
      'The automatic backup is off on this phone.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen days with everything open. After that, today's sunniest moment stays free; for the rest you pay once, if you want to.";
  @override
  String get welkomAuto =>
      "The app also helps with your electric car.";
  @override
  String get boilerKlokSeizoenDal =>
      "Water heater: too little sun in these weeks. Let it heat up in your cheap hours.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Water heater: too little sun in these weeks. The time makes no difference to your bill.";
  @override
  String get boilerVoetDal =>
      "Not enough hot water in winter? Add a second block in your cheap hours. Do not set the water heater below 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Not enough hot water in winter? Add a second block. Do not set the water heater below 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "A different balcony too?";
  @override
  String get anderBalkonJa =>
      "Yes, different spot";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Your new place: $name. Does your balcony kit hang differently now? Then the app clears the shade, your inverter's power and how much your balcony kit made last year. What the app learned about your balcony kit goes too. Your log and your savings stay."
      : "Your new place: $name. A different roof or other panels? Then the app clears the shade, your inverter's power and how much your panels made last year. What the app learned about your panels goes too. Your log and your savings stay.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'under $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Do you have a backup? Then put it back.';
  @override
  String get onleesbaarBackupKnop => 'Restore your backup';
  @override
  String allesWissenBackupMap(String map) =>
      'Your backups in the folder “$map” stay there. You can delete them yourself.';
  @override
  String get toegankelijkheid => 'Accessibility';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam made a new code. Ask $naam for the new code and enter it below.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Someone in your household made a new code. Ask for the new code and enter it.'
      : '$naam made a new code. Ask $naam for the new code and enter it.';
  @override
  String get huisNieuweCodeTitel => 'New link code';
  @override
  String get huisCodeInvullen => 'Enter code';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => "Don't show again";
  @override
  String get tegelLabel => 'When to run?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'At the machine';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam starts around $aan, done around $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'For this time of year, this is a good day.';
  @override
  String get maandZonMinder =>
      'There was less sun than usual for this time of year. That was the weather, not you.';
  @override
  String get maandZonMeer =>
      'There was more sun than usual for this time of year.';
  @override
  String get maandZonGewoon =>
      'There was about as much sun as usual for this time of year.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "The time matters little: start between $van and $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: the time matters little, start between $van and $tot";
  @override
  String get heelGoedMoment => "Very good moment";
  @override
  String get goedMoment => "Good moment";
  @override
  String get prijsVastZonSchatting =>
      "Tomorrow's prices are fixed. How much sun there will be is still an estimate.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Last backup: ${datumEind(datum)} Checked: the file can be read.';
  @override
  String get backupNietLeesbaar =>
      'The new backup could not be read back properly. Your earlier backups stay. The app will try again later.';
  @override
  String verhuisInhoud(int beurten) =>
      'Entries in the log of this file: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Everything the app checked';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'No forecast fetched yet.'
      : 'Forecast last fetched: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'The app assumes:';
  @override
  String aannameChipHoek(int hoek) =>
      '$hoek° tilt';
  @override
  String aannameChipWatt(String watt) =>
      '$watt per panel';
  @override
  String get aannameChipsKlopt =>
      'That\'s right';
  @override
  String get aannameChipsHint =>
      'Tap to change it in Settings.';
  @override
  String get snelVragen =>
      'Start now or later?';
  @override
  String get snelVragenUitleg =>
      'How much sun you get if you start at another time.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Start at $tijd, as planned? Then ${approxPercent(pct)} of the power comes from your own sun.';
  @override
  String snelNu(int pct) =>
      'Start now? Then it is ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Prefer later? Then start at $tijd at the latest. That is almost as good.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Need it done within $duur? Start at $tijd. Then ${approxPercent(pct)} comes from your own sun.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'New forecast: the start is now $nu (was $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Solar eclipse $venster: here the moon covers up to about ${percent(procent)} of the sun. Your panels give less power then.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Special hours today';
  @override
  String get specialTitel =>
      'Special hours, today only';
  @override
  String get specialUitleg =>
      'Did your supplier or grid company send a message about today? Enter the hours here. The app plans around them today. Tomorrow they are gone.';
  @override
  String get specialLieverNiet =>
      'I want to use no power then';
  @override
  String get specialJuist =>
      'Use power then (free or extra cheap)';
  @override
  String get specialVan =>
      'From what time?';
  @override
  String get specialTot =>
      'Until what time?';
  @override
  String get specialFout =>
      'The end time must be after the start time.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'You asked to use no power today from $from to $to. The app plans nothing then.'
      : 'You said power is free or extra cheap today from $from to $to. The app picks those hours when it can.';
  @override
  String get prijsVanafKnop =>
      'New price from a date';
  @override
  String get prijsVanafUitleg =>
      'For example, a new contract from 1 January. The day may also be in the past. Until that day the app uses your current price, and after that the new one. What you saved in earlier years keeps the old price. But what you saved earlier in that same year is then counted at the new price.';
  @override
  String get prijsVanafDag =>
      'From';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'From $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'The app stays $min minutes away from the start and end of the cheap hours, if the programme still fits. The clock of your meter can be a little off. These $min minutes are the app\'s own choice.';
  @override
  String margeRandPastNiet(int min) =>
      'With a margin of $min minutes from the start or end of the cheap hours, this programme does not fit. That is why it is close to the edge, so keep to this time exactly.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Is there a tree or a building in front of the sun? Choose until when or from when your panels are in the shade. In those hours the app only counts light from the sky, not the sun itself. The app remembers the day you choose this. In other months the sun stands differently; then the app works out the time itself. A tree that loses its leaves does not follow this.";
  @override
  String get terugleverGrens =>
      "Your inverter may feed in at most";
  @override
  String get terugleverGrensUitleg =>
      "Empty = no limit. Your grid company or installer knows it. The app only uses it for when your battery charges.";
  @override
  String accuLaadPas(String tijd) =>
      "Let your battery start charging only around $tijd today. Then it still has room when you have more sun than you may feed in. Not every battery app can set a start time.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Let your battery start charging only around $tijd tomorrow. Then it still has room when you have more sun than you may feed in. Not every battery app can set a start time.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "If the sun comes as expected, that keeps about $kwh\u00A0kWh of sun that would otherwise be lost above your feed-in limit of $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment is not allowed to use the camera yet. Turn the camera on in your phone's settings. Or paste or type the code.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "In Germany and Luxembourg you also pay a grid fee per kWh (Netzentgelt). It is on your bill. Add it to “$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "The app does not add Energinet's grid tariff and system tariff. They are separate lines on your bill. Add them to “$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Do you have Norgespris? Then choose “$contractEen”. With Norgespris the electricity price is the same every hour.";
  @override
  String get tariefPrijzenGelijk =>
      "Your prices are the same. Then the time makes no difference to your bill. Better choose “$contractEen”.";
  @override
  String get blokGelijk =>
      'Start and end are the same. Choose a different end time.';
  @override
  String get alNetUrenAlEr =>
      "These hours are already in the list.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Rounded to whole quarter hours: $uren.";
  @override
  String get blokHalf =>
      'Choose both a start and an end time. Otherwise this block does not count.';
  @override
  String get prijsAndereOok =>
      'Fill in the other price too.';
  @override
  String contractLiepKop(String datum) =>
      "Your contract ran until $datum. Are your cheap hours and price still right?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "With the hourly prices the app knows now, you would pay about $verschil per kWh less than this fixed price. One or two days say little about a whole year.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "With the hourly prices the app knows now, this fixed price would be about $verschil per kWh lower. One or two days say little about a whole year.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Setting it later? The app then shows the right setting.';
  @override
  String get gisterenAlGezet => 'Did you set the timer last night? Leave it as it is.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Setting it later? Pick the setting that has it done around $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: have it start tomorrow around $tijd.';
  @override
  String get prijsVanafKosten =>
      'Do your feed-in costs change too? Change them yourself on that day.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'The time of day changes little on your bill';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Your heat pump uses the sun itself. Too little is left for your appliances.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "none";
  @override
  String stroomkaartGoedkoop(String tijden) => "Cheap: $tijden";
  @override
  String get stroomkaartTikHint => "Tap an hour for more.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Stays free: today's cheap hours, and tomorrow's once the prices are in.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      '$dag one appliance run can get ${approxKwh(kwhDag)} of your own solar power, ${isToday ? 'today' : 'tomorrow'} ${approxKwh(kwhNu)}. The app only says “better wait” when a later day gives at least $grens\u00A0kWh more.';
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      '$dag one appliance run can get ${approxKwh(kwhDag)} of your own solar power, ${isToday ? 'today' : 'tomorrow'} ${approxKwh(kwhNu)}. ${isToday ? 'Today' : 'Tomorrow'} has no good sunny moment for your appliances; that day probably does.';
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Same panels? Then the app clears the shade and what it learned about your panels. Your panels${batterij ? ' and your battery' : ''} stay.";
  @override
  String get verhuisKoppelVraag =>
      "Are your linked devices coming along?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Linked: $namen.\n\nIf you take them with you, keep the links. Staying behind? Then the app stops reading them and wipes their keys and passwords from this phone. Only some coming along? Keep them for now and unlink the rest under “$plek”.";
  @override
  String get verhuisKoppelHoud => "Keep the links";
  @override
  String get verhuisKoppelWeg => "Remove the links";
  @override
  String verhuisOokGewist(String namen) => 'Also cleared: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'With “$ja” also cleared: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Choose a number from $van to $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Your own electricity prices and your answers about your contract go too.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "This timer does not reach beyond the length of the programme. The app then gives a time to switch it on yourself.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Did you set up the app again? Then choose “$bestand”. It has your data from before.";
  @override
  String get backupTelefoonKwijt =>
      "Is the folder on this phone? Then the copy is gone if your phone is lost or broken. So now and then, also put the file somewhere else.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "First, the app puts a copy of your current data in your backup folder. That copy has “voor-overzetten” in its name.";
  @override
  String get verhuisKopieMislukt =>
      "Making the copy did not work. Nothing has changed. Still want to move your data here? Then first turn off the automatic backup.";
  @override
  String get backupVoorOverzetten =>
      "Back to how it was before you opened a file? Then choose the file with “voor-overzetten” in its name.";
  @override
  String get backupGemaakt => "Backup made.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Do you have a digital meter and does your kit deliver less than $watts watts? Then you do not need to register it. In all other cases, register it with your grid company.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "We found no official limit here. The app assumes kits of up to $watts watts.";
  @override
  String get regelStekkerMelden =>
      "Register your kit with your grid company.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Below $watts watts and with a digital meter, you do not have to register your kit. From $watts watts, or with an old meter, register it with your grid company.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Also check whether your off-peak rate is really lower. Many suppliers charge the same for both.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Grid charge above your reference power";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "You moved. Your grid company may be different now.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "This is about how your car charges, not about your home's connection. Not sure? Choose 1 phase.${noordAmerika ? ' In the US and Canada a home charger, at 120 or 240 V, is always 1 phase.' : ''}";
  @override
  String get ampUitleg =>
      "You will find this in the app or on the label of your charger. If your car itself charges at a lower current, choose what the car can take.";
  @override
  String autoGemeten(String kw) =>
      "Measured by your EV charger: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Use this";
  @override
  String get autoZelfUitleg =>
      "The app then gives no charging times for your car.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Then set the charging current to $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "The app starts with 1 phase and $amps\u00A0A charging current. Do you have 3 phases or a different current? Then change it in $where."
      : "The app starts with 1 phase and $amps\u00A0A charging current. Do you charge with a different current? Change it in $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Fridge: kWh per year (on its energy label)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Is that right? A battery label often gives Ah. $ah\u00A0Ah is ${withKwh(kwh12)} at 12\u00A0V, ${withKwh(kwh24)} at 24\u00A0V or ${withKwh(kwh48)} at 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "On the road? Then choose where you are now under $instellingen → $grpPlaatsPanelen → $grpPlaats. Also check that the direction of your panels is still right.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} per day";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Fixed use per day, without big appliances: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Does your battery drop below ${percent(pct)} of the usable part? Then the app calls the day tight. That is your reserve, in case the forecast is wrong.";
  @override
  String get aannameOgStart =>
      "Does the app not know how full your battery is? Then it assumes that the usable part is half full.";
  @override
  String aannameOgWeg(String kwh) =>
      "Are you away? Then the app counts ${withKwh(kwh)} per day. If you fill in nothing, that is a quarter of your fixed use.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "The price in the cheap hours is higher than in the expensive hours. Is that right?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'A tip counts as soon as you tap “$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "You have no solar panels, and the app cannot show your hourly prices. As long as that is so, everything in the app stays free.";
  @override
  String get gratisVoorJouProefAl =>
      "You have no solar panels and pay the same price all day. Then there is nothing to unlock: everything in the app stays free. If you add panels, cheap hours or hourly prices, no new free trial starts. Your earlier trial still applies.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "This file is too large. A SunMoment file is much smaller. Choose the file your old phone made.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Places: GeoNames (CC BY 4.0). Appliance power curves: REFIT, University of Strathclyde (CC BY 4.0). Solar year per place: PVGIS, © European Union. The app has modified these data.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Empty = no limit. Your grid company or installer knows it. The app then prefers to put heavy appliances in the hours when your sun goes above that limit.";
  @override
  String get eigenGrens =>
      "Maximum power of your connection";
  @override
  String get eigenGrensUitleg =>
      "Empty = no limit. For example your main fuse or the power in your contract. The app warns when your plan goes above it all together. Only the car then gets another time or a lower charging current; the rest stays. In kW: 3 × 25\u00A0A is about 17 kW, 1 × 40\u00A0A about 9 kW.";
  @override
  String get eigenGrensIt =>
      "In Italy most homes have 3\u00A0kW; the meter allows at least 10% more, so about 3.3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "One after another, not at once: that helps you stay below your limit of $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Around $tijd your plan draws about $kw all together. That is more than your limit of $grens. Start one appliance later.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "At once: $lijst. The app adds an estimate of what the rest of your home uses.";
  @override
  String get eigenGrensDeAuto => "the car";
  @override
  String get eigenGrensDeBoiler => "the water heater";
  @override
  String eigenGrensAuto(String pad) =>
      "Is the car charging then? Choose a lower charging current ($pad) or charge later.";
  @override
  String get klaarVoor =>
      "Ready by";
  @override
  String get klaarVoorUitleg =>
      "Must it be done in time? Then the app picks the best moment that ends before it.";
  @override
  String get klaarVoorGeen =>
      "No fixed time";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam ready by $tijd: about $kwh less of your own solar power than at the best moment.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam ready by $tijd: that does not fit on your sun today.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Tomorrow the sun will not fill your battery. Want to charge it tonight in the cheap hours ($van–$tot)? Then about $lo to $hi\u00A0kWh is enough. Only an estimate: the app is not linked to your battery, does not know the real level and controls nothing.";
  @override
  String get accuNetDynamisch =>
      "With prices that change every hour, the app gives no advice about charging your battery from the grid tonight: it needs fixed cheap hours.";
  @override
  String get accuNetNiet =>
      "Tomorrow the sun fills your battery. Charging from the grid tonight is not needed then. Only an estimate: the app is not linked to your battery, does not know the real level and controls nothing.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Tomorrow the sun will not fill your battery. Want to charge it tonight in the cheap hours ($van–$tot)? Then about $lo to $hi\u00A0kWh is enough. An estimate from your linked battery's level now. The app controls nothing.";
  @override
  String get accuNetNietGemeten =>
      "Tomorrow the sun fills your battery. Charging from the grid tonight is not needed then. An estimate from your linked battery's level now. The app controls nothing.";
  @override
  String get accuZonderPanelen =>
      "Without panels, your battery only charges from the grid.";
  @override
  String accuNetPct(String lo, String hi) =>
      "That is about $lo to $hi% of your battery.";
  @override
  String get accuNetPiek =>
      "Charge slowly, spread over those hours, not at full power: then charging does not set a new monthly peak.";
  @override
  String get accuNetGrens =>
      "Charge slowly, spread over those hours, not at full power: then your home, with the car and other appliances, stays under your own limit more easily.";
  @override
  String get vergelijkMetPanelen =>
      "With panels this sum is only about the power you take from the grid.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Here exports are netted per time block: solar you feed in by day usually counts for less when you use power in the evening. So using it yourself by day pays.";
  @override
  String get regelPiekPerDag =>
      "Part of your grid fee depends on the quarter hour with your highest use of each day. Those daily peaks are added up over the whole bill. Many large appliances at once make it higher.";
  @override
  String get regelPiekAfschakelen =>
      "You have a contracted power. If you use more at once, the meter cuts the power and you have to switch it back on. Many large appliances at once can trip it.";
  @override
  String get piekNotitieAfschakelen =>
      "One after another, not at once: then you stay under your contracted power and the meter does not cut the power.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contract runs until";
  @override
  String get contractTotUitleg =>
      "Fill in the end date? Then about six weeks before it you get one calm card to look over your contract.";
  @override
  String get nietIngevuld =>
      "Not filled in";
  @override
  String contractEindeKop(String datum) =>
      "Your contract runs until $datum. A good moment to look over calmly:";
  @override
  String get contractKijkUren =>
      "whether it has cheap hours, and which";
  @override
  String get contractKijkTerug =>
      "what exporting power costs or earns you";
  @override
  String get contractKijkSoort =>
      "a fixed price or a price per hour";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Compare exporting";
  @override
  String get terugVergelijkUitleg =>
      "What would exporting bring you with another offer? Enter the amounts of an offer you found yourself.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Your export payment now: $vergoeding per kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Your feed-in costs now: $kosten per kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Your feed-in costs per year (fixed amount or band)";
  @override
  String get terugVergelijkVergoeding =>
      "Export payment of the offer, per kWh";
  @override
  String get terugVergelijkKosten =>
      "Feed-in costs of the offer, per kWh (none: leave empty)";
  @override
  String get terugVergelijkVast =>
      "Feed-in costs of the offer per year, as a fixed amount or band (none: leave empty)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "If you export as much as last year (${withKwh(kwh)}), this offer brings you ${approx(bedrag)} more a year. This is an estimate.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "If you export as much as last year (${withKwh(kwh)}), your own contract brings you ${approx(bedrag)} more a year. This is an estimate.";
  @override
  String get terugVergelijkNodig =>
      "Enter the offer's export payment and last year's export. Then the app compares.";
  @override
  String get terugVergelijkEigenNodig =>
      "First enter your own export payment. Then the app can compare.";
  @override
  String get terugVergelijkGrens =>
      "How we count: your kWh of last year times the payment minus the feed-in costs per kWh, minus the feed-in costs per year. Other costs and discounts are not included.";
  @override
  String get terugVergelijkUurprijs =>
      "You get the hourly price for what you export. So the app cannot compare exporting with a fixed payment.";
  @override
  String get slimStekkerKopieer =>
      "Copy times for a smart plug";
  @override
  String get slimStekkerUitleg =>
      "Plain text for your plug or car app. Nothing is linked or sent.";
  @override
  String slimStekkerAuto(String venster) =>
      "Charge car: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copied. Paste it into your plug or car app.";
  @override
  String get machineNotitie =>
      "Note at the machine";
  @override
  String get machineNotitieUitleg =>
      "One line you see when you stand at the machine, for example: choose the Eco 40 programme.";
  @override
  String get systeemTitel =>
      "Your system";
  @override
  String get systeemUitleg =>
      "For later: who installed it and until when the warranty runs. Everything may stay empty. It goes into your backup.";
  @override
  String get systeemInstallateur =>
      "Installer";
  @override
  String get systeemGeplaatst =>
      "Installed on";
  @override
  String get systeemGarantie =>
      "Warranty until";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Level: ${percent(pct)} ($moment). The app counts from there.";
  @override
  String get boilerOpwarmUren =>
      'Heat-up time (from cold)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Source: MeteoSwiss (ICON-CH), CC BY 4.0, modified";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: not needed ${isToday ? 'today' : 'tomorrow'}. The sun fills the battery anyway.";
  @override
  String ogWeerVoor(String plaats) =>
      "The weather is for $plaats. Somewhere else? Choose the place ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "More than $max? Choose $max. Under $pad you add the rest as a second roof part.";
  @override
  String get aannamePanelenGeschat =>
      "The number of panels is an estimate: you did not know it yet at the setup.";
  @override
  String get accuStandHuisUitleg =>
      "Look in the app of your battery or inverter. Enter the percentage it shows.";
  @override
  String get allInZonderNettarief =>
      "Your grid company's grid tariff comes on top. The app does count it.";
  @override
  String frAchtUren(String duur) =>
      "In France a meter with off-peak hours has 8 off-peak hours a day. You entered $duur. Is a block missing, for example in the afternoon?";
  @override
  String totaalBeurten(int runs) =>
      '${_plural(runs, one: '$runs run', other: '$runs runs')} on solar power';
  @override
  String get hetHelePlan =>
      "The whole plan";
  @override
  String get gebruiktAanname =>
      "That is a usual run: the app assumes this use.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: for the app a programme takes $duur.";
  @override
  String get timerAndersKop =>
      "Does it not quite fit?";
  @override
  String timerAndersUitleg(String geen) =>
      "Can your machine only set a start time, like start at 10:00? Then choose “$geen” and set that time yourself. The app then plans only on days when someone is home. Does your timer not go as short as the app says? Then switch the machine on at that moment itself.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Your plug-in battery does not fill up: your sun puts ${approxKwh(kwh)} in it. What you run during the day comes straight from your panels.";
  @override
  String kaartSluitenVan(String titel) =>
      "Close $titel";
  @override
  String geteldAls(String bedrag) =>
      "Counted as $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Charging on shore power or while driving? Enter those hours and kW here.";
  @override
  String get ecoDuurtLanger =>
      "It does take longer.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam ready by $tijd: that costs more than the cheapest moment.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam ready by $tijd: that does not fit. Without that end time there is a moment.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Not updated: the home of this link was removed, so the app shares nothing any more. To share again, tap “$huisOntkoppelen”. Then ask your housemate for the code and tap “$huisHebCode”.';
  @override
  String get huisCodeLabel =>
      'Link code. Use Copy or Share.';
  @override
  String get uitnodigingUitleg =>
      'Send this code to the new phone, or let it scan the QR code. That phone then shows a number; tap the same number here. Only then is it linked.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Valid until $tijd, for one phone.';
  @override
  String get uitnodigingGeldig =>
      'The code works once, for 10 minutes.';
  @override
  String get uitnodigingMaken =>
      'Making an invite…';
  @override
  String get uitnodigingGeenVerbinding =>
      'No connection to the linking server. Try again.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam wants to link. Which number is on that phone?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'A phone wants to link. Which number is on that phone?';
  @override
  String get uitnodigingWeigerKnop =>
      "I don't know it, refuse";
  @override
  String get uitnodigingGeweigerd =>
      'Refused. Nothing was shared.';
  @override
  String get uitnodigingKlaar =>
      "Linked. You now share the household's data.";
  @override
  String get uitnodigingMislukt =>
      "Linking didn't work. Nothing was shared; make a new code.";
  @override
  String get uitnodigingFoutGetal =>
      'That number was wrong. Nothing was shared; make a new code.';
  @override
  String get uitnodigingTeVeel =>
      'Two phones used this code. To be safe it has stopped; nothing was shared.';
  @override
  String get uitnodigingVerlopen =>
      'This code has expired. Nothing was shared.';
  @override
  String get uitnodigingNieuw =>
      'Make a new code';
  @override
  String get uitnodigingGetalTitel =>
      'Tap this number on the phone that is already linked';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tap number $getal on the phone that is already linked.';
  @override
  String get uitnodigingWachten =>
      'Waiting for the other phone…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Waiting for $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'This code no longer works. Ask for a new one.';
  @override
  String get hOntkoppeld =>
      'Unlinked. This phone no longer shares anything.';
  @override
  String get hOntkoppeldLater =>
      'Unlinked. The server is updated as soon as there is a connection again.';
  @override
  String get hTeVaakGeprobeerd =>
      'Too many link attempts from this network in the past hour. Try again in an hour.';
  @override
  String hTeVaakOver(int m) =>
      'Too many link attempts from this network in the past hour. Try again in ${_plural(m, one: '1 minute', other: '$m minutes')}.';
  @override
  String get hScanGeenCode =>
      'This QR code is not a link code. Point the camera at the QR code on the other phone.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Still unreadable. Restore your backup or set up the app again.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Also take the device keys (encrypted)";
  @override
  String get backupSleutelsUitleg =>
      "Then you do not have to link your devices again on a new phone. The keys go into your file encrypted, with a passphrase only you know.";
  @override
  String get backupSleutelsKies =>
      "Choose a passphrase";
  @override
  String get backupSleutelsWaarschuwing =>
      "Use at least 10 characters. Without this passphrase you cannot restore the keys. We cannot help you with that. Write it down in a safe place.";
  @override
  String get backupSleutelsVeld =>
      "Passphrase";
  @override
  String get backupSleutelsNogEens =>
      "Passphrase again";
  @override
  String get backupSleutelsTeKort =>
      "Use at least 10 characters.";
  @override
  String get backupSleutelsNietGelijk =>
      "The two passphrases are not the same.";
  @override
  String get backupSleutelsAan =>
      "Turn on";
  @override
  String get backupSleutelsTerugVraag =>
      "Restore the device keys?";
  @override
  String get backupSleutelsTerugUitleg =>
      "This file holds your device keys, encrypted. Type your passphrase to restore them. If you skip this, you link your devices again.";
  @override
  String get backupSleutelsFout =>
      "This passphrase is not right. Try again.";
  @override
  String get backupSleutelsOverslaan =>
      "Skip";
  @override
  String get backupSleutelsKlaar =>
      "Your device keys are restored.";
  @override
  String get backupSleutelsMislukt =>
      "Restoring did not work. Link your devices again.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Sign in again to these links: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "Your device keys could not go into the file this time. Try again later.";
  @override
  String get backupMetSleutels =>
      "With your device keys, encrypted.";
  @override
  String get backupZonderSleutels =>
      "Without device keys. Make a new backup.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Use more different characters.";
  @override
  String get backupSleutelsToon =>
      "Show passphrase";
  @override
  String get backupSleutelsVerberg =>
      "Hide passphrase";
  @override
  String get backupSleutelsOokHier =>
      "Also take them along on this phone";
  @override
  String backupSleutelsDatum(String datum) =>
      "This file is from ${datumEind(datum)} Use the passphrase you had then.";
  @override
  String get backupSleutelsInloggen =>
      "Some links may still ask you to sign in again.";
  @override
  String get backupSleutelsUitMelding =>
      "New backups no longer hold device keys. Older files still do, encrypted.";
  @override
  String get backupSleutelsVoorstel =>
      "The fields below already hold a strong passphrase for you: five random English words. Write it down or keep it in your password manager. You may also type your own.";
  @override
  String get backupSleutelsAndere =>
      "Another passphrase";
  @override
  String get backupSleutelsGekopieerd =>
      "Passphrase copied. Keep it in a safe place.";
  @override
  String get backupSleutelsTeZwak =>
      "This passphrase is too easy to guess. Make it longer with words that do not belong together, or use the suggested one.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "The list of withdrawn rules expired on $datum. The app still uses it, but could not get a newer one.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Sign in again";
  @override
  String get verhuisSleutelsInBestand =>
      "This file holds your device keys, encrypted. Keep your passphrase at hand.";
  @override
  String get nieuweTelefoonSleutels =>
      "Restore device keys";
  @override
  String get huisMetingenDelenAan =>
      "Share my measurements with housemates";
  @override
  String get uitnodigingGastMislukt =>
      "This phone could not store the link. Ask for a new code.";
  @override
  String get uitnodigingWachtOvername =>
      "Waiting for the other phone to take it over…";
  @override
  String get uitnodigingNietOvergenomen =>
      "The other phone did not take it over. Make a new code.";
  @override
  String get uitnodigingGeenGetal =>
      "Don't see a number on the new phone? Then tap “$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "No connection. We keep trying.";
  @override
  String get huisUitlegPrijs =>
      "Link the phones in your home. Then you see what someone else already started. Everything is encrypted; we cannot read it.";
  @override
  String get huisAlleenZonPrijs =>
      "Your housemates see what you started today or yesterday and when, also “$alGedaan”. What you save counts only on your own phone. “$vandaagNiet” stays yours.";
  @override
  String get uitnodigingNieuweApp =>
      "No SunMoment on your phone yet? Install the app, tap “$alElders” on the first screen and paste the code.";
  @override
  String get uitnodigingEerstApp =>
      "Does the other phone not have SunMoment yet? Install the app there first. The code works for only 10 minutes.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "About $totaal\u00A0kWp in total ($wp per panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Unlinking did not work. Try again.";
  @override
  String get iOostEnWest =>
      "East and west";
  @override
  String iRichtingGeschat(String richting) =>
      "Until you know, the app uses the sunniest side: $richting.";
  @override
  String get iKwpWeetIk =>
      "I know my total power (kWp)";
  @override
  String get iKwpVeld =>
      "Total power";
  @override
  String get iKwpUitleg =>
      "On your quote or in your inverter's app. The app works out the number of panels.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: if it must run, best at $tijd";
  @override
  String get lVoorDeZon =>
      "Before the sun, so the dryer gets the sun.";
  @override
  String get bwZonEnPrijs =>
      "Chosen for the sun and the electricity price together.";
  @override
  String get sJaarBedragFout =>
      "Enter an amount per year, with a comma or a point.";
  @override
  String get sGetalGroterDanNul =>
      "Enter a number above 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Without sun your house uses $avondKw\u00A0kW in the evening (your own figure) and $nachtKw\u00A0kW at night (chosen by the app).${warmtepompKw == null ? '' : " Your heat pump is added after the sun too: about $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "You entered yourself that ${percent(pct)} of what goes in comes back out. The app uses that.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Battery $nu at the last reading ($tijd), lowest $laag, highest $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Measured while the app was open, here or on the phone of someone in your household.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Started at $aan · done around $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Started at $aan · done';
  @override
  String get akAllesKlaar =>
      'All done.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment is an independent app by Gala Apps. The makers named here did not make, test or approve the app and do not give help with it. The brand names belong to their owners and are only here to say which device you can read.";
  @override
  String get koppelAlleenEigen =>
      "Only link a device that is yours or that you may manage. If it belongs to your landlord or someone else, ask first. Never get around a password or other security.";
  @override
  String get koppelGevorderden =>
      "For advanced users";
  @override
  String get koppelGevorderdenUitleg =>
      "These devices are read through Modbus or another interface without a password. You or your installer turn it on. Read the warning first.";
  @override
  String get koppelOpenWaarschuwing =>
      "Read this before you turn this interface on. It has no password. While it is on, any device on your home network, including a guest's or an infected one, can read your device and sometimes control it too. Do not open a port to this device in your router. Turn the interface off again when you no longer use the link: unlinking in SunMoment does not do that. Not sure? Leave it off; the app works without a link too.";
  @override
  String get koppelOpenUit =>
      "Turn the interface on your device off again when you no longer use it.";
  @override
  String get koppelNieuwLabel =>
      "Linking is new and little tested yet. The test shows straight away whether it works for you.";
  @override
  String get koppelNieuwUitleg =>
      "This link was made from the maker's documentation but has not yet been confirmed by a test report from a real device; the test below shows straight away whether it works for you.";
  @override
  String get koppelGarantieAlgemeen =>
      "The app only reads measurements and sends no settings to your device. Your device's warranty is the maker's; if in doubt, check your warranty terms.";
  @override
  String get koppelGarantieMaker =>
      "The app only reads; if in doubt, check your warranty terms.";
  @override
  String get koppelGarantieBosch =>
      "The app creates one access token on your gateway and sends no other settings. Unlinking does not remove that token from the gateway. If in doubt, check your warranty terms.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL writes that any misuse ends the warranty.";
  @override
  String get koppelGarantieAnker =>
      "Anker writes that improper use may affect the warranty or damage the device.";
  @override
  String get koppelGarantieVictron =>
      "Victron provides Modbus TCP as is, for free and without warranty.";
  @override
  String get koppelGarantieFritz =>
      "AVM gives no warranty on this interface and may change it without notice.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong writes that you use this interface at your own risk and that SunStrong takes no liability for it.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber writes that it does not guarantee stability, support or compatibility for custom integrations like this one.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU writes that you use this interface at your own risk and that it may change.";
  @override
  String get vKoppelDruk =>
      "The device answers, but is not giving any data right now. It may just be starting up. Try again in a minute.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "The $merk server asks the app to wait. Try again in a quarter of an hour.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "The $merk server is giving an error right now. There is nothing you can do about that. Try again later.";
  @override
  String get vKoppelKaartOnbekend =>
      "The device gives an answer the app does not know. Tap here to test it again.";
  @override
  String get vKoppelEcoflowHoofd =>
      "This is not the main unit of your EcoFlow system. Type the IP address of the main unit.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Your FRITZ!Box answers, but does not see a FRITZ!Smart Energy 250 right now. Is it switched on and registered with your FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "The device answers, but has no recent measurement right now. Check in the device's own app whether it is still measuring.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Counted so far: $n of $van days.";
  @override
  String vWaakhondHoog(int pct) =>
      "Your panels deliver about ${percent(pct)} of what the app expects. That is remarkably high. Are your number of panels and the power per panel correct?";
  @override
  String get vWaakhondGrens =>
      "You entered a limit for what you may feed into the grid. On sunny days that limit can hold your panels back. Then it is normal that they make less power.";
  @override
  String get vCsvLeeg =>
      "There are no runs in your log yet, so there is nothing to share.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Month by month';
  @override
  String get perMaandTelefoon =>
      'These are the runs of this phone.';
  @override
  String perMaandEerder(String sinds) =>
      'The app no longer knows the month of older runs. They do count in “$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'First run: $maand';
  @override
  String get balkonOvernemen =>
      'I have this kit';
  @override
  String get balkonOvernemenUitleg =>
      'The app then plans your appliances on the sun of this kit.';
  @override
  String klokVerzetOp(String datum) =>
      'On $datum the clocks change by an hour. Look here again then: the time may be different.';
  @override
  String meldTijdTip(String tijd) =>
      'You usually start your appliances around $tijd. The notification can come just before that.';
  @override
  String meldTijdZet(String tijd) =>
      'Set the notification to $tijd';
  @override
  String get nachtMeten =>
      'Work it out with your electricity meter';
  @override
  String get nachtMetenUitleg =>
      'Read your meter when you go to bed and when you get up, with the digits after the point. Run no washing machine or dishwasher and charge no car in those hours. Does it show two readings? Add them up.';
  @override
  String get nachtStandAvond =>
      'Reading at bedtime';
  @override
  String get nachtStandOchtend =>
      'Reading when you get up';
  @override
  String get nachtUren =>
      'Hours in between';
  @override
  String nachtUitkomst(String watt) =>
      'Your home then uses about $watt.';
  @override
  String get nachtKanNiet =>
      'This cannot be right. Check the readings and the hours again.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "That is why it starts around $echt and not at the best moment, around $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Set the timer at $tijd and it does start at the best moment.";
  @override
  String aiMorgenAan(String tijd) =>
      'Switch it on tomorrow at $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'No moment today for: $namen.' : 'No moment tomorrow for: $namen.'} You don\'t want anything planned between $van and $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: today from your battery, from $tijd" : "$name: tomorrow from your battery, from $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "$kw\u00A0kW to spare now, enough for: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "The hourly prices here are a forecast from $tijd. There is no newer one right now, so prices may turn out different.";
  @override
  String backupLogBestand(String bestand) =>
      "Are older entries missing? Then choose “$bestand”. It is from before the log was damaged.";
  @override
  String get logBeschadigd =>
      "Part of your log was damaged and could not be read. That is why older entries may be missing here. From now on the app keeps counting as usual.";
  @override
  String get opbrengstTitelDag =>
      "Enter how much your panels made";
  @override
  String get opbrengstVraagDag =>
      "How many kWh does your inverter app show for this day?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "The app expected $verwacht that day. That is a big difference. Are the number and the day right? Then tap “$knop” once more.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "The app now expects ${percent(pct)} less. That comes from your answers to “$vraag”."
      : "The app now expects ${percent(pct)} more. That comes from your answers to “$vraag”.";
  @override
  String get tipLijnLijst =>
      "On a warm, sunny day, hang the laundry outside instead of using the dryer.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "In the hours that were measured, the app expected $kwh of sun.";
  @override
  String csvBereik(int dagen) =>
      "The file holds your runs of the last $dagen days.";
  @override
  String bespaardBekend(String bedrag) =>
      "Saved in the runs with a known price: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Fixed hours without power';
  @override
  String get stroomuitvalHint =>
      'Is your power cut on a schedule? Fill in the hours.';
  @override
  String get stroomuitvalUitleg =>
      'Is your power cut on a schedule? Fill in those hours here. The app then plans nothing in them, nor in the quarter of an hour before and after. Does the schedule change? Change it here, because the app does not fetch it.';
  @override
  String get stroomuitvalDagen =>
      'On which days?';
  @override
  String get stroomuitvalNacht =>
      'Does it run past midnight? Then choose the day it starts on.';
  @override
  String get stroomuitvalGeenDag =>
      'Choose at least one day.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: the power goes off before the start. That can clear the timer. It is better to set it after $tijd.';
  @override
  String uitvalZon(String uren) =>
      'The power is off in the sunny hours, by your schedule ($uren). That is why the app plans nothing then.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'No moment today for: $namen. The app plans nothing in your hours without power ($uren).'
          : 'No moment tomorrow for: $namen. The app plans nothing in your hours without power ($uren).';
  @override
  String uitvalUren(String uren) =>
      'No power by your schedule: $uren.';
}

String _ordinal(int n) {
  final teen = n % 100 >= 11 && n % 100 <= 13;
  final suffix = teen
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$suffix';
}
