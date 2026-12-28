import 'package:flutter/foundation.dart';

import '../core/appliance_spec.dart';
import '../core/day_plan.dart';
import '../core/explanation.dart';
import '../core/nudge_budget.dart';
import '../core/place_clock.dart' show useRtlText, useWeekStart;
import '../core/shift_share.dart' show kSchuifKwh;
import '../core/tariff.dart' show Band;
import '../core/tips.dart' show TipId;
import '../data/countries.dart';
import '../data/places.dart';
import '../data/savings.dart'
    show
        currencyDecimals,
        exportEarnsNothingHere,
        exportPaysMoreHere,
        monthlyBlocksHere,
        netBillingHere,
        buybackOwnHere,
        zoneNettingHere;
import '../data/world_currencies.dart' show currencyDigits;
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import 'language.dart';
import 'strings_da.dart';
import 'strings_sv.dart';
import 'strings_nb.dart';
import 'strings_fi.dart';
import 'strings_et.dart';
import 'strings_lt.dart';
import 'strings_pl.dart';
import 'strings_cs.dart';
import 'strings_hu.dart';
import 'strings_it.dart';
import 'swiss_it.dart';
import 'american_en.dart';
import 'american_words.dart';
import 'latin_words.dart';
import 'mexican_es.dart';
import 'swiss_fr.dart';
import 'strings_es.dart';
import 'strings_pt.dart';
import 'strings_pt_br.dart';
import 'strings_el.dart';
import 'strings_ro.dart';
import 'strings_ja.dart';
import 'strings_tr.dart';
import 'strings_ar.dart';
import 'strings_he.dart';
import 'strings_de.dart';
import 'strings_en.dart';
import 'strings_fr.dart';
import 'strings_nl.dart';

export 'language.dart';

/// All user-facing text. Every language implements every member, so a missing
/// translation is a compile error instead of an empty label. Never hardcode
/// text in widgets: use [S].
abstract class Strings {
  /// The hours without power on a schedule (load shedding), under "Thuis en
  /// weg": the row and its own screen. [stroomuitvalHint]: under the row
  /// while no hours are filled in.
  String get stroomuitvalTitel;
  String get stroomuitvalHint;
  String get stroomuitvalUitleg;

  /// Above the seven weekdays of one slot, and under them for a slot past
  /// midnight ([stroomuitvalNacht]) or without a day ([stroomuitvalGeenDag]).
  String get stroomuitvalDagen;
  String get stroomuitvalNacht;
  String get stroomuitvalGeenDag;

  /// The power goes off between now and the start: a timer may lose its
  /// setting. [namen]: the appliances; [tijd]: the end of the last slot
  /// before the start.
  String uitvalTimer(String namen, String tijd);

  /// The whole sunny part of the day lies in the hours without power
  /// ([uren]: "09:00–17:00").
  String uitvalZon(String uren);

  /// Appliances the hours without power leave no moment for.
  String uitvalPastNiet(String namen, String uren, {required bool isToday});

  /// Under the car's and boiler's lines: the day's hours without power.
  String uitvalUren(String uren);
  /// Group A (24 Dec 2026): after [pastNietInZon] when the day's sun lies
  /// wholly in the quiet hours ("Niet plannen als je slaapt", someone
  /// asleep by day): why nothing has a sunny moment. [van] and [tot] are
  /// the quiet hours.
  String zonAlleenStil(String van, String tot);
  /// Group A (24 Dec 2026): the first sentence of [besteKans] alone, under
  /// the grey day's head "Beste kans: 12:00–14:00." that names the window
  /// already.
  String besteKansGeenBeter({required bool isToday});
  /// Improvement round of 24 December 2026 (group A): a boiler in a home
  /// without panels with fixed cheap hours ([hours]: "23:00–07:00").
  String boilerZonderPanelenDal(String hours);

  /// Group A (24 Dec 2026): a boiler in a home without panels with hourly
  /// prices: the cheapest stretch of a heat-up ([window]: "02:00–04:00").
  String boilerZonderPanelenVenster(String window);

  /// Group A (24 Dec 2026): a boiler in a home without panels when the
  /// hours are not known (yet).
  String get boilerZonderPanelen;

  /// Group A (24 Dec 2026): the boiler card's footnote without panels (the
  /// last sentence of [boilerVoet]: no second block, no sun).
  String get boilerVoetZonderPanelen;
  /// Group P (round 4): "Herinner me om 13:00" tapped, but the phone did not take the message (an error, or the moment passed meanwhile): said instead of nothing.
  String get pHerinneringMislukt;

  /// Ronde 5, groep V (V7): "Herinner me om 13:00" was asked, then a new forecast (or a settings change) moved the run: the message would come at the old time with the old text, so it was cancelled. Said above the button that asks for the new moment, instead of the reminder going silently. [tijd]: the old moment.
  String vMeldingVervallen(String tijd);

  /// Group P (round 4): the day's card once every run of today is started or left for today ("Vandaag niet", "Al gedaan"), at least one started: [heroAllesAan]'s twin, which only says "Alles aangezet" when every run is.
  String get pHeroAllesGeregeld;

  /// F11 (verbeteringen ronde 2): "Herinner me om 13:00" for a moment
  /// tomorrow ([herinnerMeOm]'s twin).
  String fHerinnerMeMorgen(String tijd);

  /// F11: "Je krijgt om 13:00 een melding." for a moment tomorrow
  /// ([herinneringGezet]'s twin).
  String fHerinneringMorgen(String tijd);

  /// F13 (verbeteringen ronde 2): the evening message when the timer can
  /// only be set tomorrow ([avondVanaf] with "morgen").
  String fAvondVanafMorgen(String name, String tijd);

  /// F5 (verbeteringen ronde 2): "Speciale uren vandaag": the end time typed has already passed today; the end picker opens again with this on top.
  String get fSpecialAlVoorbij;
  const Strings();

  /// A whole number of degrees, kept left to right inside Arabic and
  /// Hebrew text ("35°" and not "°35").
  static String degrees(int n) => '\u2066$n°\u2069';

  /// [swiss]: Switzerland or Liechtenstein ([useRegion]): German without
  /// "ß" and German and Italian with a decimal point (P024-0, P024-1).
  /// [austrian]: Austria, German with "Jänner" (P025-3).
  /// [latin]: Latin America, Spanish with the words used there; [mexican]:
  /// a part of it that writes a decimal point.
  /// [american]: the United States, English with the month first.
  static Strings of(AppLanguage language,
          {bool swiss = false, bool austrian = false, bool mexican = false,
          bool latin = false, bool american = false}) =>
      switch (language) {
    AppLanguage.nl => const StringsNl(),
    AppLanguage.de when swiss => const StringsDeCh(),
    AppLanguage.de when austrian => const StringsDeAt(),
    AppLanguage.de => const StringsDe(),
    AppLanguage.en => american ? const StringsEnUs() : const StringsEn(),
    AppLanguage.fr => swiss ? const StringsFrCh() : const StringsFr(),
    AppLanguage.da => const StringsDa(),
    AppLanguage.sv => const StringsSv(),
    AppLanguage.nb => const StringsNb(),
    AppLanguage.fi => const StringsFi(),
    AppLanguage.et => const StringsEt(),
    AppLanguage.lt => const StringsLt(),
    AppLanguage.pl => const StringsPl(),
    AppLanguage.cs => const StringsCs(),
    AppLanguage.hu => const StringsHu(),
    AppLanguage.it => swiss ? const StringsItCh() : const StringsIt(),
    AppLanguage.es when mexican => const StringsEsMx(),
    AppLanguage.es => latin ? const StringsEsLatam() : const StringsEs(),
    AppLanguage.pt => const StringsPt(),
    AppLanguage.el => const StringsEl(),
    AppLanguage.ro => const StringsRo(),
    AppLanguage.ja => const StringsJa(),
    AppLanguage.ptBR => const StringsPtBr(),
    AppLanguage.tr => const StringsTr(),
    AppLanguage.ar => const StringsAr(),
    AppLanguage.he => const StringsHe(),
  };

  String get appName => 'SunMoment';

  /// Between names in a short list ("Wasmachine, Vaatwasser"); Japanese
  /// uses "、".
  String get listSeparator => ', ';
  /// Names in a short list, without "and": summaries and labels.
  String joinNames(Iterable<String> names) => names.join(listSeparator);

  static double azimuthOfIndex(int i) => i * 45.0;
  static int compassIndex(double azimuthDeg) =>
      (((azimuthDeg % 360) + 360 + 22.5) ~/ 45) % 8;

  // Verdicts
  String get zonnig;
  String get wisselend;
  String get weinigZon;

  // Today screen
  String get vandaag;
  String get morgen;
  String get besteMoment;


  // Deel met huisgenoot
  String get deelKnop;
  String get deelOnderwerp;
  String get deelVoet;
  String deelKop(
      {required bool sunny, required String window, required bool isToday});
  String deelRegel(String naam, String? start, String klaar);
  String geenGoedMoment({required bool isToday});
  String get geenVerwachting;
  String get bewaarDeWas;

  // Beste wasdag (week outlook)
  /// Short weekday name, [weekday] as in DateTime (1 = Monday).
  String weekdagKort(int weekday);
  String weekdagLang(int weekday);
  String get komendeDagen;
  String get besteLabel;
  String get weekOnzeker;
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  });
  String besteKans(String venster, {required bool isToday});
  String widgetBewaarVoor(int weekday, {bool onzeker = false});
  String widgetBesteKans(String venster);
  String get kanaalWeek;
  String get kanaalWeekUitleg;
  String weekTitel(int weekday);
  String weekTekst(String venster);
  String get weerdata;
  String get opnieuw;
  String get brandveilig;
  String get teZonnig;
  String get klopte;
  String get teSomber;
  String get bedanktKalibratie;
  String get batterijNotitie;
  String get stekkerbatterijNotitie;
  String get capaciteitNotitie;
  /// The same for a monthly peak charge outside Flanders (Liechtenstein's
  /// LKW from 2027): no region in the text.
  String get piekNotitie;
  String verouderdeData(String tijd);
  String verouderdeVerwachting(String tijd);

  /// Settings group with the language and the light/dark choice.
  String get taalEnWeergave;
  /// "Meer dakvlakken" stays on: the roof has more panels than one
  /// direction can take ([max] = Settings.maxPanels).
  String teVeelVoorEenRichting(int max);
  /// The word "language" in this language and in English, for the closed
  /// group: findable for who cannot read the language that is on.
  String get taalMeertalig;
  /// One question for where the panels are, with three choices.
  String get waarPanelen;
  String get panelenOpDak;
  String get panelenDakStekker;
  /// The roof's summary with plug-in panels next to it:
  /// "12 op het dak + 2 stekker, zuid".
  String dakStekkerKort(int roof, int plug, String richting);
  /// Title of the one roof part next to the plug-in panels.
  String get dakEnkel;
  /// Title of the plug-in part.
  String get stekkerDeel;
  /// Title of a part when there are only plug-in panels: "Deel 2".
  String deel(int n);
  /// Summary of the car-and-boiler group without either.
  String get geenAutoBoiler;

  /// Question for the plug-in set's inverter power (chips in watts).
  String get omvormerVraag;
  String get omvormerUitleg;

  String get grpApp;

  /// "10 panelen", without the kWp (the steppers in setup and settings).
  String panelenAantal(int n);

  /// Under "how far ahead can the timer go": where to look.
  String get timerBereikHint;

  /// The notification check: why no morning notification is scheduled,
  /// when the app knows: switched off in the settings, or the phone in
  /// another time zone than the panels.
  String get checkGeplandUit;
  String get checkGeplandTijdzone;

  /// The last background run was too long ago ([tijd]).
  String checkAchtergrondOud(String tijd);

  /// The button in the morning notification for a run with a timer, in the
  /// words of the button on Today ("Timer gezet").
  String actieTimerGezet(String apparaat);

  /// Roof settings: the choice for a household with plug-in panels and no
  /// roof panels ([waarPanelen]).
  String get alleenStekker;

  /// The heading above plug-in panels' mounting chips, and the upright
  /// chip.
  String get stekkerStand;
  String get dakRechtop;

  String heroStraks(String naam, String tijd);
  String get heroAllesAan;

  String get statusStraks;
  String get statusVoorbij;

  /// The last setup step: a preview of the plan.

  /// The boiler's time switch: one setting for the coming weeks.
  String boilerKlok(String from, String to);

  /// The setting should change; [clockChanged] after summer or winter time.
  String boilerKlokNu(String from, String to, {required bool clockChanged});

  /// The button under [boilerKlokNu]: the user has set the switch.
  String get boilerKlokIngesteld;

  /// Even a clear day gives too little sun in these weeks.
  String get boilerKlokSeizoen;

  /// The day's sun within the time switch: enough, some, or little.
  String boilerKlokGenoeg({required bool today});
  String boilerKlokDeels({required bool today});
  String boilerKlokWeinig({required bool today});

  /// For screen readers on the setup's progress bar ("Stap 1 van 4").
  String stapVan(int n, int total);

  /// The welcome card's headline: [amount] a year ("Ongeveer €10–70 per jaar").
  String besparingKop(String amount);

  /// [besparingModel] without its amounts, under [besparingKop].
  String get besparingModelKort;
  String get besparingModelExtra;

  /// [besparingAlgemeen] without the amount a year, under [besparingKop].
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh});
  String get besparingAlgemeenExtra;

  /// [besparingFeit] in parts for the welcome card: the amount a year, the
  /// explanation and the line about a boiler or car. Null without an
  /// amount; [besparingFeit] is then shown whole. [plugIn]: a balcony set,
  /// as [besparingFeit]. [share]: how much of the usual shift this system
  /// can carry (core/shift_share.dart); null when that is next to nothing.
  ({String kop, String uitleg, String extra})? besparingDelen(Country c,
      {String? cc,
      Region? region,
      String? adm,
      bool legacyNetting = false,
      bool plugIn = false,
      String? town,
      double share = 1}) {
    if (_shiftKwh(share) == null) return null;
    // Batch 22.17.1: the model's amount is for a roof, never a balcony set.
    if (c.hasSavingsModel && plugIn) return null;
    if (c.hasSavingsModel) {
      return (
        kop: besparingKop(money(Currency.eur, _range(10, 70, share))),
        uitleg: besparingModelKort,
        extra: besparingModelExtra,
      );
    }
    final scheme = legacySchemeFor(c, cc, region, adm: adm, town: town);
    if (legacyNetting && scheme != null) return null;
    final g = savingsGapFor(c, cc,
        region: region, adm: adm, town: town, plugIn: plugIn);
    if (g == null) return null;
    return (
      kop: besparingKop(_perYearText(g, share)),
      uitleg: besparingAlgemeenKort(_gapText(g), kwh: _shiftKwh(share)!),
      extra: besparingAlgemeenExtra,
    );
  }

  /// Group W (round 5): [besparingDelen] with the household's own tariff
  /// [g] ([chooseSavings]: the one gap the whole app uses), so the first
  /// week no longer names the country's range beside the own amounts.
  ({String kop, String uitleg, String extra})? besparingDelenEigen(
      SavingsGap g,
      {double share = 1}) {
    final kwh = _shiftKwh(share);
    if (kwh == null) return null;
    return (
      kop: eigenTarief(besparingKop(_perYearText(g, share))),
      uitleg: besparingAlgemeenKort(_gapText(g), kwh: kwh),
      extra: besparingAlgemeenExtra,
    );
  }

  /// The watts per panel in two parts: the label, and the hint under the
  /// value.
  String get wattPerPaneelKort;

  String get codeGekopieerd;

  /// In the notification group and check while the app is locked.
  String get meldingenVolledig;

  /// Settings, after the trial without buying: under the row that puts the
  /// widget on the home screen, and at the top of the car and boiler part.
  String get widgetVolledig;
  String get autoBoilerVolledig;

  /// "Je besparing" after the trial, in place of [zonweekLeegUitleg]: the
  /// buttons that note a run are not there then.
  String get beurtenVolledig;

  /// During the trial: the day ([datumLang]) and clock time it ends.
  String proefEinde(String dag, String tijd);

  /// Under a message in the last 24 hours of the trial. [einde] is
  /// [proefEindigtOm] or [proefEindigtMorgenOm], without a full stop.
  String proefDaarnaStil(String einde);

  /// Snackbar: a new place on the other half of the world turned the panels.
  String panelenNaar(bool north);

  /// Snackbar: "nobody home" switched the evening notification on.
  String avondmeldingAan(String hhmm);
  String gisterenOm(String tijd);

  // Appliances: the built-in ones' names, read through
  // [ApplianceSpec.name] (core/appliance_spec.dart).
  String get wasmachine;
  String get vaatwasser;
  String get wasdroger;
  String applianceName(String id) =>
      ApplianceSpec.of(id)?.name(this) ??
      switch (customApplianceNames[id]) {
        final String name => isolateOwnName(name,
            rtl: this is StringsAr || this is StringsHe),
        null => id,
      };


  // Timer phrases
  String eindtijd(String tijd);
  String startOm(String tijd);
  String get momentVoorbij;
  String get zetNuAan;
  String get geenApparaten;
  String get drogerNaThuiskomst;

  /// Like [drogerNaThuiskomst], for own appliances that need someone home.
  String get alleenAlsThuis;
  String timerVanaf(String tijd, {required bool morgen});
  String get timerMorgenochtend;
  String uren(Duration d);
  String urenKort(int h);

  /// Decimal number in the language's own notation (3,4 vs 3.4).
  String decimal(double v, {int digits = 1});

  // Welcome (language + country)
  String get welkomTitel;
  String get welkomUitleg;
  /// c5pkg1 (p2-C): the car and boiler sentence, under the panels question
  /// so "Nee" stays above the fold on a 360 dp phone.
  String get welkomAutoBoiler;

  /// [legacyNetting]: the household is still on the closed net-metering
  /// scheme of its country or [region] ([legacySchemeFor]). [adm]: the
  /// world town's state or province; where everyone nets, [tariefSaldeert].
  /// [plugIn]: the household has a balcony set: the country's own amount
  /// for such a set where it has one (Germany: no EEG payment, so the
  /// whole price), as Settings shows it (10 December 2026). A stale one
  /// gives no amount, never the roof's.
  String besparingFeit(Country c,
      {String? cc,
      Region? region,
      String? adm,
      bool legacyNetting = false,
      bool plugIn = false,
      String? town}) {
    // Batch 22.17.1: a balcony set never gets the roof's amount.
    if (c.hasSavingsModel) {
      return plugIn ? besparingZonderBedrag : besparingModel;
    }
    final scheme = legacySchemeFor(c, cc, region, adm: adm, town: town);
    if (legacyNetting && scheme != null) {
      // Research of 29 November 2026: a fixed feed-in above the price is
      // no netting.
      if (legacyPaysFeedIn(c, cc, region, adm: adm, town: town)) {
        return besparingOudeVergoeding(regelingNaam(scheme));
      }
      // Decision of 29 November 2026: no amount to hide here, so only the
      // money advice pauses; the sun times stay.
      final hides = legacyHidesAmountFor(c, cc,
          region: region, adm: adm, town: town, plugIn: plugIn);
      return hides
          ? besparingOudeRegeling(regelingNaam(scheme))
          : besparingOudeZonderBedrag(regelingNaam(scheme));
    }
    final g = savingsGapFor(c, cc,
        region: region, adm: adm, town: town, plugIn: plugIn);
    if (g == null && regionNets(c, adm, cc: cc, town: town)) {
      // Mexico nets (schemes.json everyone-nets-mx) and also prices by the
      // month's total (monthly-blocks-mx, tarifa DAC): say both.
      return monthlyBlocksHere(c, cc, adm: adm, town: town)
          ? '$tariefSaldeert $maandBlokken'
          : tariefSaldeert;
    }
    // The rule book (schemes.json): export pays more than power costs,
    // or the price follows the month's total.
    if (g == null && exportPaysMoreHere(c, cc, adm: adm, town: town)) {
      return terugleverenLoontMeer;
    }
    if (g == null && monthlyBlocksHere(c, cc, adm: adm, town: town)) {
      return '$maandBlokken $besparingZonderBedrag';
    }
    // Research of 29 November 2026: export earns nothing, or is paid
    // below the price (no amount known).
    if (g == null && exportEarnsNothingHere(c, cc, adm: adm, town: town)) {
      return '$terugleverenLevertNiets $besparingZonderBedrag';
    }
    if (g == null && netBillingHere(c, cc, adm: adm, town: town)) {
      return '$terugleverenMinder $besparingZonderBedrag';
    }
    // Persona audit F10: the buyback rate is in the own contract (Texas).
    if (g == null && buybackOwnHere(c, cc, adm: adm, town: town)) {
      return '$terugkoopEigen $besparingZonderBedrag';
    }
    // Cluster kappa (29 November 2026): netting per time block (Kerala).
    if (g == null && zoneNettingHere(c, cc, adm: adm, town: town)) {
      return '$salderenPerTijdvak $besparingZonderBedrag';
    }
    return g == null
        ? besparingZonderBedrag
        : besparingAlgemeen(_gapText(g), _perYearText(g));
  }

  /// The general text without amounts, where the gap is not known yet.
  String get besparingZonderBedrag;

  /// The text for a household still on the old net-metering [scheme].
  String besparingOudeRegeling(String scheme);

  /// Research of 29 November 2026: the text for a household still on an
  /// old [scheme] that pays a fixed feed-in above the price (Israel
  /// 2008–2014, Queensland's and South Australia's 44 c).
  String besparingOudeVergoeding(String scheme);

  /// Decision of 29 November 2026: the text for a household on an old
  /// [scheme] where the app has no amount to hide: exported power is worth
  /// about as much as own use, so the timing matters for the sun, not for
  /// money; the sun times stay.
  String besparingOudeZonderBedrag(String scheme);

  /// The question whether the household still has the old [scheme] (a
  /// switch in the setup and in Settings), and what a yes means.
  String oudeRegelingVraag(String scheme);
  String get oudeRegelingUitleg;

  /// Under the switch when it is on and the old scheme hides no amount
  /// ([Settings.legacyHidesAmount] false): what the yes does.
  String get oudeRegelingAlleenGeld;

  /// The worked-out Dutch savings model ([Country.hasSavingsModel]).
  String get besparingModel;

  /// The general estimate: [gap] is the value of a kWh used at home over
  /// one exported ("€0,15–0,25"), [perYear] what 50–220 kWh a year brings.
  String besparingAlgemeen(String gap, String perYear);

  /// An amount or a range ("10\u2060–\u206045") in [cur], written the way
  /// this language does: "€10–45", "10–45 €", "CHF 10–45".
  String money(Currency cur, String amount);

  /// [money] for any ISO 4217 code: the four the app knows in detail as
  /// usual, any other with its code in front ("SEK 0,80").
  String moneyIso(String iso, String amount) {
    amount = _thousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$iso\u00A0$amount';
  }


  /// [_thousands] for the languages that write [moneyIso] their own way
  /// (Japanese yen, Polish złoty …): every amount is grouped the same.
  String groupThousands(String amount) => _thousands(amount);

  /// What [_thousands] puts between groups of three: a no-break space
  /// where the decimal sign is a comma, else a comma; "’" in Switzerland
  /// (P024-1).
  String get thousandsSeparator =>
      decimal(1.5).contains(',') ? '\u00A0' : ',';

  /// From how many digits [_thousands] groups: five by default ("€1500",
  /// as Polish and Spanish write it); four in English and Japanese, where
  /// a store writes "¥1,500" and "€1,500" (P060-5).
  int get groupFrom => 5;

  /// Whole numbers of [groupFrom] digits and more in [amount] in groups of
  /// three ("297 000" yen or rupiah, "14,448" in English and Japanese), so
  /// they read at a glance. Shorter ones stay as they are ("€1500").
  String _thousands(String amount) {
    final sep = thousandsSeparator;
    return amount.replaceAllMapped(RegExp('(?<![\\d.,])\\d{$groupFrom,}'), (m) {
      final d = m[0]!;
      final out = StringBuffer();
      for (var i = 0; i < d.length; i++) {
        if (i > 0 && (d.length - i) % 3 == 0) out.write(sep);
        out.write(d[i]);
      }
      return out.toString();
    });
  }

  /// [text] with an amount from the user's own tariff, so it is never
  /// taken for the country's estimate: "± €12 (met jouw tarief)".
  String eigenTarief(String text) => '$text ($metJouwTarief)';

  /// What a kWh used at home is worth more, written out ("€0,22–0,30").
  String gapText(SavingsGap g) => _gapText(g);


  /// An amount per kWh as written back into a field ("0,25", "31"): the
  /// decimals it has, at least the currency's own when it has any.
  String perKwhInput(double v, String iso) {
    var n = 0;
    while (n < 4 && ((v * _pow10(n)).round() - v * _pow10(n)).abs() > 1e-6) {
      n++;
    }
    final own = currencyDecimals(iso);
    if (n > 0 && n < own) n = own;
    // Group W (round 5): in a currency without cents a separator before
    // three digits groups thousands ([parsePerKwh]: "2.000" dong), so
    // "30,848" yen read back as 30848: a fourth digit keeps it a decimal.
    if (own == 0 && n == 3) n = 4;
    return decimal(v, digits: n);
  }

  static double _pow10(int n) => [1.0, 10.0, 100.0, 1000.0, 10000.0][n];

  /// An estimated amount in [iso] with [digits] decimals; none for a
  /// currency without cents in daily use (yen, forint …).
  String moneyEstimate(String iso, double amount, {required int digits}) =>
      moneyIso(iso, _estimate(iso, amount, digits));

  // Update 1, C50 (u1money): every currency without decimals
  // ([currencyDecimals]: the dong, the CFA franc, the peso …), not only
  // the short list of [wholeCurrencies]: "VND 2500", never "VND 2500,00".
  String _estimate(String iso, double amount, int digits) =>
      decimal(amount, digits: currencyDecimals(iso) == 0 ? 0 : digits);

  String _gapText(SavingsGap g) {
    final minor = currencyDigits[g.currency] ?? 2;
    final small = minor > 2 ? minor : 2;
    // Update 1 (u1money, dim 28): the digits from the value as written, so
    // 0,999 is "1,0" and 9,97 is "10" (as [moneyText] does), not "1,00"
    // and "10,0".
    var digits = double.parse(g.high.toStringAsFixed(small)) < 1
        ? small
        : (double.parse(g.high.toStringAsFixed(1)) < 10 ? 1 : 0);
    // One whole amount (an own tariff): no ",0".
    if (g.low == g.high && g.low == g.low.roundToDouble()) digits = 0;
    final lo = _estimate(g.currency, g.low, digits);
    final hi = _estimate(g.currency, g.high, digits);
    return moneyIso(g.currency, lo == hi ? lo : '$lo\u2060–\u2060$hi');
  }

  String _perYearText(SavingsGap g, [double share = 1]) =>
      moneyIso(g.currency, _range(50 * g.low, 220 * g.high, share));

  /// [low] to [high], both times [share] and rounded ([roundNicely]).
  static String _range(double low, double high, double share) =>
      '${roundNicely(low * share, down: true)}\u2060–\u2060'
      '${roundNicely(high * share)}';

  /// The kWh a year the big appliances can move into the sun, for a system
  /// that carries [share] of it. Null when that is hardly one run a month.
  static String? _shiftKwh(double share) =>
      220 * share < 15 ? null : _range(50, 220, share);

  /// Rounds an estimate so it does not look more precise than it is: whole
  /// units below 10, then steps of 5, 10 and 50. To the nearest step (a
  /// tie goes down), or always [down] for the low end of a range, so the
  /// range never promises more than the figures behind it.
  static int roundNicely(double v, {bool down = false}) {
    final step = v < 10 ? 1 : (v < 50 ? 5 : (v < 500 ? 10 : 50));
    // A hair of slack against floating point: a value that is really 10
    // must not come out as 9.999999999 and drop a step.
    final n = v / step;
    return (down ? (n + 1e-9).floor() : (n - 0.5 - 1e-9).ceil()) * step;
  }
  String get land;
  String get plaats;
  String countryName(Country c);

  // Onboarding
  String get stap1Titel;
  String get stap1Uitleg;
  /// Short weather credit under the Today screen.
  String get weerdataKort;
  /// The quiet way into the yield watchdog.
  String get opbrengstLink;
  /// How often a nudge may come (core/nudge_budget.dart).
  String get ritmeVraag;
  String ritme(NudgeRhythm r);
  String get ritmeUitleg;
  String get meldingSub;
  /// Small line under a plan card's instruction.
  String startRond(String tijd);
  /// Home time, for people away in the daytime (was the 'zonwekker').
  String get thuiskomVraag;
  String get thuiskomWisselt;

  /// Chip that opens a list of every hour, for a homecoming hour
  /// outside 15-19 (shift work).
  String get thuiskomAnderUur;
  String get thuiskomUitleg;
  // Trial and purchase (lib/data/access.dart)
  String proefNog(int days);
  /// The trial ends later today, at [tijd] (a clock time on the town's
  /// clock). Shown instead of [proefNog] on the last day.
  String proefEindigtOm(String tijd);
  /// The trial ends tomorrow early, within 24 hours, at [tijd].
  String proefEindigtMorgenOm(String tijd);
  String get proefVoorbijTitel;
  String koopKnop(String? price);
  String get herstelKnop;
  String get gekocht;
  String get koopMislukt;
  String get koopWacht;
  String get winkelWeg;

  /// Restoring found no purchase on this Google account.
  String get geenAankoop;

  // Housemates (household sync, lib/sync)
  String get huisTitel;
  String get huisUitleg;
  String get huisStart;
  String get huisCodeUitleg;
  String get huisCodeDelen;
  String get huisHebCode;
  String get huisCodeVeld;
  String get huisCodeFout;
  /// The code entered is this phone's own.
  String get huisCodeEigen;
  /// A valid code, but the join did not get through.
  String get huisKoppelenMislukt;
  /// Paste found no household code on the clipboard.
  String get huisGeenCodeOpKlembord;
  /// What a screen reader says for the household spinner.
  String get huisBezigBijwerken;
  String get huisPlakken;
  String get huisKoppelen;
  String get huisWelGekoppeld;
  /// [others] other phones in the household (0: still waiting; the code
  /// goes to the other phone, the device, not a person).
  String huisGekoppeld(int others);
  String huisLaatst(String when);
  String get huisOntkoppelen;
  String get huisOntkoppelenVraag;
  String get huisNietGekoppeld;
  String get huisBerichtOnderwerp;
  String huisBericht(String code);
  /// The week card's title when the household counts together.
  String zonweekSamen(int runs);
  String get widgetProefVoorbij;
  String get volledigTitel;
  String get eenmalig;
  String get geenPlaatsGevonden;
  /// Under the chart when the sun was estimated from cloud cover.
  String get schattingBewolking;
  String get aantalPanelen;

  /// "Label: value", with the colon as this language writes it.
  String veld(String label, String value) => '$label: $value';

  /// Peak power of a panel ("430 Wp").
  String wp(int watts) => '$watts\u00A0Wp';
  String get richting;
  List<String> get compass;

  /// The compass directions written in full, in the order of [compass].
  List<String> get compassLong;
  String get tweedeKant;
  String get meerDakvlakken;
  String get meerDakvlakkenUitleg;
  String dakvlak(int n);
  String get dakvlakToevoegen;
  String get dakvlakWeghalen;
  String get weergave;
  String get themaSysteem;
  String get themaLicht;
  String get themaDonker;
  String get verdelingVraag;

  /// "Oost: 8 panelen · West: 4 panelen".
  String verdeling(String kant1, int n1, String kant2, int n2);
  String get soortDak;
  String get dakSchuin;
  String get dakPlat;
  String get dakSteil;
  String get jaarOpbrengst;
  String get jaarOpbrengstKort;
  String get jaarOpbrengstFout;
  String get jaarOpbrengstVreemd;
  String get batterijVraag;
  String get batterijNee;
  String get batterijThuis;
  String get batterijStekker;
  String get batterijStekkerUitleg;
  String get stap3Titel;
  String get timerVraag;
  String get timerVraagVaatwasser;
  String get zelfdeTimerVaatwasser;
  String get timerVraagDroger;
  String get zelfdeTimerDroger;
  String get eigenApparaatToevoegen;
  String get eigenApparaatAanpassen;
  String get eigenVoorbeelden;
  String get eigenNaam;
  String get eigenNaamHint;
  String get eigenVermogen;
  String get eigenDuur;
  String get eigenPiekDuur;
  String get eigenPiekVraag;
  String get eigenPiekGelijk;
  String get eigenPiekBegin;
  String get eigenTimerVraag;
  String get eigenWegVraag;
  String get eigenNietVoor;
  String get weghalen;

  /// Leaving the own-appliance form with changes.
  String get wijzigingenBewaren;
  String get weggooien;
  String get voorbeeldEbike;
  String get voorbeeldOntvochtiger;
  String watt(int w);
  String duurKort(int minutes);

  /// [minutes] written out in words for a screen reader (no "h" or "min"):
  /// "2 uur en 15 minuten". The program length stepper reads it.
  String duurVoluit(int minutes);
  String eigenSamenvatting(int watt, int minutes);
  String get timerKlaarOver;
  String get timerStartOver;
  String get timerEindtijd;
  String get timerGeen;
  String get timerBereik;
  String get thuisVraag;
  /// What the answer to [thuisVraag] does to the plan, for the answer given.
  String thuisAntwoord(bool someoneHome);

  /// ⓘ explanations: what the plug-in solar switch, the battery choice and
  /// the "someone home" question mean and change.
  String get infoStekkerTitel;
  String infoStekker(int watts, {bool general = false});
  String get infoBatterijTitel;
  String get infoBatterij;
  String get infoThuisTitel;
  String get infoThuis;
  /// Title of the car/boiler card: only what the household has.
  String autoBoilerTitel({required bool car, required bool boiler});
  String autoAdvies(String from, String to, int amps, String kwh);

  /// kSecondCar (18 Dec 2026): the second car's question, its days at
  /// home, what it gets, its sun window and no window ("today" or
  /// "tomorrow").
  String get auto2Vraag;
  String get auto2ThuisVraag;
  String get auto2Uitleg;
  String auto2Advies(String from, String to, int amps, String kwh);

  /// Group Q (round 4): the second car on a day nobody is home by the
  /// week schedule, as [autoNietThuis] for the first car.
  String qAuto2NietThuis(String from, String to, int amps);
  String auto2Niet({required bool today});
  String get autoNiet;

  /// Today's sun is over (late in the day), for the car.
  String get autoVoorbij;
  String get boilerVoet;
  String get autoVraag;
  String get autoGeen;
  String get auto1Fase;
  String get auto3Fasen;
  String get ampVraag;
  String get boilerVraag;
  String get boilerGeen;
  String get boilerElektrisch;
  String get boilerZonne;
  String get boilerWarmtepomp;
  String get ja;
  String get nee;
  String get meldingKnop;
  String get zonderMelding;
  String get verder;
  String get terug;
  String get klaar;

  // Settings
  String get instellingen;
  String get meldingen;
  String get ochtendmelding;
  String get tijdOchtendmelding;
  String get tijdAvondmelding;
  String get tijdAvondmeldingUitleg;
  String get avondmelding;
  String get privacyBronnen;
  /// The full privacy text behind "Alles lezen": five short paragraphs
  /// (account, weather, iPhone, housemates, prices), split by a blank
  /// line ("\n\n"); the screen shows each as its own block (P017-0).
  String get privacyTekst;
  /// One extra paragraph after [privacyTekst], shown only where linking
  /// exists ([deviceLinkOn]): what linking a meter, inverter or battery
  /// sends where (internal notes, 23 December 2026).
  String get privacyTekstKoppelen;
  String get privacyVerklaring;
  String get ossLicenties;
  String get weerdataLicentie;
  String get meldingenGeweigerd;

  // Zonwekker
  String klaarRond(String tijd);

  // Zonweek + waakhond
  String get gedaan;
  /// Home-screen widget: what a screen reader says before the "+2" of
  /// runs that did not fit ("More appliances: 2").
  String get widgetMeerApparaten;
  String mijlpaal(int n);
  /// Title of the "this week on your own sun" card.
  String zonweek(int n);
  String get huisVol;
  // free1 (owner, 23 November 2026): free on request (kFreeOnRequest).
  /// The quiet button under the buy button after the trial.
  String get gratisVragenKnop;
  /// Title of the confirm sheet for free use.
  String get gratisVragenTitel;
  /// The sheet's first paragraph: why it can be free (everyone deserves
  /// smart use of own sun or cheap hours; it helps the grid); no questions.
  String get gratisVragenUitleg;
  /// The sheet's second paragraph: buy or tip later, which helps others.
  String get gratisVragenUitleg2;
  /// The sheet's confirm button.
  String get gratisVragenJa;
  /// Settings, "SunMoment volledig", once free use was chosen (one line).
  String get gratisGekozen;
  /// The same, short: the group's summary and the message after the tap.
  String get gratisGekozenKort;
  /// Settings: the normal purchase after free use was chosen.
  String get tochKopen;
  /// Owner, 19 Dec 2026: the monthly question after "Gratis gebruiken"
  /// (ui/today/free_ask_card.dart).
  String get gratisVraagKop;
  String get gratisVraagTekst;
  String get gratisDoorgaan;
  String get nietMeerVragen;
  // end free1
  // KNMI for the Netherlands (kKnmiForecastNl, 21 November 2026).
  /// Today's foot when every hour with sun comes from KNMI: "Weer: KNMI".
  String get weerKortKnmi;
  /// Today's foot when only some of those hours come from KNMI, the
  /// rest from the German weather service.
  String get weerKortKnmiDwd;
  /// KNMI's credit (CC BY 4.0), only where KNMI data is used.
  String get knmiBron;

  /// "Bron: X, bewerkt": a source under a licence that asks for its name
  /// and to say that the data was changed.
  String bronBewerkt(String bron);
  // Finer weather (kFineWeather, 28 November 2026): the other services
  // of the v3 packs (internal notes).
  /// Today's foot when the forecast holds data of other services than
  /// DWD alone: "Weer: DWD, ECMWF". [namen]: their short names, already
  /// joined ([joinNames]).
  String weerKortVan(String namen);
  /// DMI's credit (CC BY 4.0), only where DMI data is used.
  String get dmiBron;
  /// ECMWF's credit as its Terms of Use ask: the sentence "based on data
  /// and products of the European Centre for Medium-Range Weather
  /// Forecasts (ECMWF)", the source, the licence, that it is changed and
  /// the disclaimer. In "Privacy en bronnen", and on Today where ECMWF
  /// data is used.
  String get ecmwfBron;
  /// NOAA's credit (HRRR, United States), only where NOAA data is used:
  /// changed, so never as original NOAA data.
  String get noaaBron;
  // c5pkg8 (concurrentie p10, 21 November 2026): linking in test builds
  // only, step 2 of internal notes.
  /// The heading above the brands when the screen does not search the
  /// wifi (no "Of": there is nothing before it).
  String get koppelKiesJeMerk;
  /// Under a linked device whose brand this build does not offer.
  String get koppelMerkNietInProef;
  /// K9 (advice step 5.9): on a linked device whose brand was turned off
  /// from afar (data/brand_revocations.dart); it comes back by itself.
  String get koppelMerkTijdelijkUit;
  /// Above the links when they were written by a newer app (read only).
  String get koppelNieuwereVersie;
  /// Advice §6.2: before the steps of a Modbus brand, with [nietNu] and
  /// [koppelModbusZelfAan].
  String get koppelModbusWaarschuwing;
  String get koppelModbusZelfAan;
  /// After "Ontkoppel" of a Modbus device.
  String get koppelModbusUit;
  /// Advice §6.4: once, before the first "Test", with [verder].
  String get koppelTesterMededeling;
  /// Advice §6.4: above "Stuur testverslag": what it sends and keeps.
  String get koppelVerslagUitleg;
  // end c5pkg8
  // c5pkg7 (concurrentie p6, 21 November 2026): the timer per brand in
  // "Hoe zet ik de timer?" (ui/timer_help.dart, data/timer_brands.dart).
  /// The heading and the line under it.
  String get timerMerkKop;
  String get timerMerkIntro;
  /// The name of the button or function as in the manual (shown only in
  /// the manual's language).
  String timerMerkNaam(String naam);
  /// [keuze]: the matching choice of the timer question (S.timerKlaarOver …).
  String timerMerkKies(String keuze);
  String get timerMerkStapHalf;
  String get timerMerkStapUur;
  /// [uren]: [urenKort] of the longest/shortest time the manual names.
  String timerMerkMax(String uren);
  String timerMerkMin(String uren);
  /// Under each brand: where it comes from, and that models differ.
  String get timerMerkBron;
  /// The closing line with the brands shown (replaces [timerHulpMerk]).
  String get timerHulpMerkNiet;
  // end c5pkg7
  // c5pkg6 (concurrentie p3 steps A, B and C1, 21 November 2026): at
  // home and away.
  /// Settings → Apparaten, the switch under the washing machine's and the
  /// dishwasher's timer: its title, and its subtitle off and on.
  String get thuisAlleenTitel;
  String get thuisAlleenUit;
  String get thuisAlleenAan;
  /// Under the plan ("Meer details"): the appliances ([names], joined)
  /// that wait because nobody is home in the daytime on the day shown.
  String nietThuisOpDag(String names, {required bool isToday});
  /// An appliance without a timer (or with one that does not reach the
  /// sun) on a day nobody is home: switched on as people leave, the sun
  /// covers [pct] of its run; after coming home [later].
  String voorVertrek(String name, int pct, int later);

  /// What waits for someone at home, while the sun still covers a good part
  /// of a run right after the homecoming and less every hour.
  String zodraThuis(String name);

  /// With nothing planned because everything waits for someone: the hour of
  /// the evening makes no difference.
  String get avondMaaktNietUit;

  /// With the morning message on a day nobody is home: leaving earlier than
  /// it comes.
  String get eerderWegHint;
  /// After [nietThuisOpDag]: the next day with someone home and sun in the
  /// forecast ([isTomorrow]: that day is tomorrow).
  String thuisMetZon(int weekday, {required bool isTomorrow});
  /// Where that day comes from: the week schedule ([tegel]: its title).
  String weekroosterThuisOp(String tegel, int weekday);
  /// Settings → Thuis en weg, under "Nee": the weekend points to the week
  /// schedule ([tegel]: its title); [droger]: the dryer is chosen.
  String weekendHint(String tegel, {required bool droger});
  String get weekendInstellen;
  // end c5pkg6
  // c5pkg5 (concurrentie p7, 21 November 2026): the plug-in battery's
  // size and its estimate.
  /// "Je stekkerbatterij is rond 12:30 vol. …" (Today, under the plan).
  String accuStekkerVolRond(String tijd);
  /// The why sheet's line: the app's own assumption; [kw] null when the
  /// user set the power (then only how it gives back is assumed).
  String accuStekkerAanname(String? kw);
  String get accuStekkerGrootteVraag;
  String get accuStekkerZonderGrootte;
  String get accuStekkerHint;
  /// "Je besparing" without the plug-in battery's size (no amount).
  String stekkerNietGerekend(String waar);
  String accuStekkerBesparing(String van, String tot);
  // c5pkg4 (concurrentie p5 and p1 step 1, 21 November 2026): the
  // contract of 2027 and hourly prices in the Netherlands.
  /// p1 step 1b: one sentence in the notice about hourly prices, the
  /// Netherlands only (internal notes).
  String get uurZonWintNl;
  /// p5-A: under "Teruglevering per jaar", what the kWh less are worth a
  /// year with the user's own tariff ([money]: a whole amount, rounded
  /// down), once netting has ended.
  String voorproefGeld(String money);
  /// [voorproefGeld] before the end of netting: from [year] on.
  String voorproefGeldVanaf(String money, int year);
  /// p5-A: grey line when no feed-in costs were entered (Netherlands).
  String get voorproefZonderKosten;
  // end c5pkg4
  // c5pkg3 (concurrentie p4, 21 November 2026): the margin from the
  // user's own entered days (data/yield_log.dart yieldMargin), in the
  // yield watchdog (ui/today/extras.dart marginLine). [pct]: on at least
  // 4 of 5 of the [dagen] days the yield was at most this far off what
  // the app expected; [dagen] is 10 or more.
  String margeEigenDagen(int pct, int dagen);
  // end c5pkg3
  // c5pkg2 (concurrentie p2, 21 November 2026): the car and the boilers
  // up front (today/ask_cards.dart, background/scheduler/common.dart).
  /// Today's question about the big users; [boiler]: where the boilers are
  /// asked too (else the car only, on the price). Without [panels] the
  /// boiler goes on the cheap hours, so no promise about the sun.
  String grootVraag({required bool boiler, bool panels = true});
  /// Under the boiler boxes: the time switch is set once.
  String get grootTijdschakelaar;
  /// Under a question: where Settings has it ([group]: the group's title).
  String kanAltijdBij(String group);
  /// The car's line in the morning message (times on the home's clock).
  String autoOchtend(String from, String to, int amps);
  // end c5pkg2
  // u4texts (update 4, a50 #36): what a screen reader hears while Today
  // first loads (ui/today/banners.dart LoadingView).
  String get vandaagLaden;
  // end u4texts
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read (ui/settings_unreadable.dart).
  String get trekOmlaag;

  /// Online stale-forecast note: nothing to do, the new one comes by
  /// itself, the plan is less certain until then.
  String get verouderdOnlineVervolg;
  String get instellingenOnleesbaarTitel;
  String get instellingenOnleesbaarTekst;
  String get opnieuwInstellen;
  // end u4infra
  // u4settings (update 4, a50 #25 #27): the price line by contract,
  // and Corsica in the place picker.
  String get plaatsCorsica;
  String get tariefBandUitleg;
  String get tariefBandLeeg;
  String get tariefUurUitleg;
  // u4money (update 4, a50 #23 #24): savings screen and purchase.
  /// Under "Sinds je begon" once a year that still netted is over: why
  /// its runs count little or no money ([kosten]: the feed-in costs).
  String gesaldeerdTelt(int jaar, {required bool kosten});
  /// A purchase point for a home without panels with a car.
  String get koopPuntAuto;
  /// A purchase point for a home whose balcony set or small devices get
  /// the line on Today that closes after the trial.
  String get koopPuntKlein;
  /// Settings summary on iPhone before the free trial was started.
  String get proefNietGestartKort;
  /// iOS: the free trial waits for approval (Ask to Buy); no payment.
  String get proefWachtGoedkeuring;
  // end u4money
  // u4price (update 4, a50 #19 #28).
  /// [prijsNegatief] without "cheapest of the day, run it then": another
  /// moment the plan looks at costs less (Denmark's grid tariff).
  String prijsNegatiefKaal(String van, String tot, {required bool isToday});
  /// [prijsNegatiefNu] the same way.
  String prijsNegatiefNuKaal(String tot);

  /// Product decision of 5 December 2026 (data/german_proxy.dart): the
  /// Netherlands and Belgium. "In Duitsland is de stroomprijs morgen
  /// [uren] negatief." [uren]: clock windows, joined ([joinNames]).
  String deNegatief(String uren, {required bool isToday});

  /// After [deNegatief], in the Netherlands: "meestal", never a promise.
  String get deMeestalNl;

  /// After [deNegatief], in Belgium.
  String get deMeestalBe;

  /// The advice for a dynamic contract: rather not export, the inverter
  /// off in its own app if needed, big appliances then.
  String get deAdviesDynamisch;

  /// The advice for a fixed price or net metering: nothing to do.
  String get deAdviesVast;

  /// Dynamic contract: the cheapest three hours by the German price.
  String deGoedkoopst(String uren);

  /// The source line: the German price, not the user's own.
  String get deBron;
  /// The source line in Germany itself: the German price is the user's
  /// own zone, so without "not your own price".
  String get deBronEigen;

  /// After [deNegatief], in Austria, Switzerland and Czechia: weaker than
  /// "meestal" (own backtest: about half the German hours below zero).
  String get deKanOokAt;
  String get deKanOokCh;
  String get deKanOokCz;

  /// Persona audit F1: after [deNegatief] in Germany, for a system since
  /// 25 February 2025 (EEG § 51): "may", never a promise.
  String get de51Nieuw;

  /// Persona audit F1: the same when the user has not said whether the
  /// system is from 25 February 2025 or later ([Settings.deNewSystem]).
  String get de51Mogelijk;

  /// Persona audit F1: Germany, Settings → the roof's details: the system
  /// in use since 25 February 2025 ([Settings.deNewSystem]).
  String get deNieuwVraag;

  /// Under [deNieuwVraag]: what the yes changes (EEG § 51).
  String get deNieuwUitleg;

  /// Persona audit F2: the helper under the feed-in limit in Germany for a
  /// system since 25 February 2025 (EEG § 9 Abs. 2, "often": the
  /// transitional rules were not checked).
  String de60Voorstel(String watt);

  /// Germany, shown from 1 January 2027 under [deNieuwVraag] once that is
  /// yes: the system started in 2027 or later ([Settings.deFrom2027]).
  String get deVanaf2027Vraag;

  /// Under [deVanaf2027Vraag]: what the yes changes (EEG 2027 § 9).
  String get deVanaf2027Uitleg;

  /// The helper under the feed-in limit for such a system under 20 kWp.
  String de50Voorstel(String watt);

  /// The same from 20 kWp: the limit stays with a smart meter too.
  String de50VoorstelGroot(String watt);

  /// Persona audit F3: Germany, the grid operator's cheap hours (§ 14a EnWG
  /// Modul 3) next to a fixed price ([Settings.gridCheapBlocks]).
  String get netUrenTitel;

  /// Under [netUrenTitel]: choose the grid company, or type its hours.
  String get netUrenUitleg;

  /// Under "Je netbeheerder" in Germany: the word the bill uses for it.
  String get netUrenOpRekening;

  /// Label of the search field over the German grid companies.
  String get netUrenZoek;

  /// Heading: the grid companies that work around the home.
  String get netUrenOmgeving;

  /// Heading: the other grid companies of the country.
  String get netUrenAlle;

  /// A picked grid fee that is the same all day now (another quarter, or
  /// not begun): the day ("1 apr.") from which it differs by the hour.
  String netUrenVanafDag(String datum);

  /// Under a grid company whose hours the app does not have.
  String get netUrenZelf;

  /// Persona audit F3: add a block of grid hours.
  String get netUrenToevoegen;

  /// Persona audit F3: no grid hours typed (the summary).
  String get netUrenGeen;

  /// The advice for Austria, Switzerland and Czechia (dynamic contract):
  /// look at the own price app first.
  String get deAdviesEigenApp;
  /// Under own cheap hours in Great Britain: Economy 7 meters that stay
  /// on GMT all year start an hour later on the clock in summer.
  String get gbWintertijdUren;
  /// [kMeterOnGmt]: the switch under own cheap hours in Great Britain.
  String get gbMeterOpGmt;
  // u4plan (update 4, #16 #17 #18): the home battery that charges more
  // slowly than the roof gives; a heat-pump boiler's own program; the
  // off-grid warning without a recent reading; spare off-grid sun
  // without a laundry machine.
  /// Under the battery line: the battery charges slower than the sun
  /// gives; from about [tijd] part of the sun goes to the grid.
  String accuTeTraag(String tijd);
  /// The boiler line of a heat-pump boiler in weeks with too little sun.
  String get warmtepompBoilerSeizoen;
  /// The footnote under a heat-pump boiler (not the 60 °C of an electric
  /// one).
  String get warmtepompBoilerVoet;
  /// Boiler line with only a balcony (plug-in) set and no time switch:
  /// the set is too small for the boiler all year, so no season reason.
  String get boilerBalkonDal;
  String get boilerBalkonEenPrijs;
  String get boilerBalkonNacht;
  /// The unit after an hours field, as in [duurKort] ("uur", "h").
  String get uurEenheid;
  /// The off-grid evening warning while the battery level is a guess.
  String get ogMeldingSchatting;
  /// [ogOver] for a home without a washing machine or dryer.
  String ogOverApparaten(String kwh, {required bool isToday});
  // end u4plan
  // u4msg (update 4, a50 #12): the grey-day line off-grid, and the
  // widget's flat-price title for tomorrow.
  String get bewaarDeWasOffGrid;
  String get widgetTijdMaaktNietUitMorgen;
  // u4today (update 4, a50 #7): "Je batterij krijgt morgen bijna geen zon."
  String get accuBijnaGeenZonMorgen;
  // u4onboard agent (update 4: the contract step, hourly prices).
  /// Under the contract hint where the app has hourly prices: how to
  /// recognise an hourly contract ("Elk uur een andere prijs").
  String get contractHintUur;
  /// After "Elk uur een andere prijs" where the app has the prices: what
  /// the app now does.
  String get contractUurWel;
  // end u4onboard
  // u3today agent (update 3).
  /// A calm bar on Today: the phone's clock is clearly off (more than
  /// `kPhoneClockNote` from a weather server's clock, `phoneClockSkew`),
  /// so the times the app shows do not match the real time.
  String get telefoonKlokFout;
  // u3msg agent (update 3).
  /// [meldingGemist] for someone with only the evening message on
  /// ("De avond ervoor"): it did not come [n] times lately.
  String meldingAvondGemist(int n);
  /// Under the off-grid warning switch in Settings while all messages
  /// are off: the warning is an evening message, so it waits for them.
  String get ogWaarschuwAlsMeldingenAan;
  /// D83: an end time [tijd] that lies after tonight's change of the
  /// clocks (summer/winter time): the time shown is the new time.
  /// update 4 (u4infra, a50 #30): [oud] is the time on a clock that was
  /// not changed yet ("07:30 (klok nog niet verzet? Dan 06:30)").
  String tijdNaKlokwissel(String tijd, String oud);
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  /// What a screen reader says for the (i) beside a field: that it opens
  /// an explanation of [onderwerp] (the field's own name), not the name a
  /// second time.
  String infoOver(String onderwerp);
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  /// D89: under the yearly yield in Settings: it was entered at another
  /// place (more than about 110 km away) and no longer counts.
  String get jaarOpbrengstAnderePlek;
  /// Low of dims 6/68: the quick away sheet would replace a trip planned
  /// ahead (its dates are the dialog's title).
  String get wegVervangVraag;
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  /// Today could not be planned for a reason on the phone itself (not
  /// the network: a failed fetch shows the kept forecast or a typical
  /// day): under [crashKaartTitel].
  String get planNietGemaakt;
  /// [autoNiet] on tomorrow's card (the Morgen tab).
  String get autoNietMorgen;
  /// [accuRegel] for tomorrow's evening (the Morgen tab).
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false});
  /// [accuRij] for tomorrow's evening (the Morgen tab).
  String accuRijMorgen(String name, String tijd);
  // u2price agent (update 2, D1, D52, D53; logica-audit-100-2026-11-21.md).
  /// [heleDagGoedkoop] for tomorrow (the Morgen tab): the user's own low
  /// rate holds all day.
  String get heleDagGoedkoopMorgen;
  /// D52: under own cheap hours in France: the hours can differ between
  /// summer and winter (Enedis, from 1 December 2026).
  String get frSeizoenUren;
  /// D53: Spain's country question: a price of its own per period on the
  /// bill (not only the 2.0TD access toll every bill names).
  String get landVraagPerioden;
  // u2widget agent (update 2, D11).
  /// "vandaag 23:00–01:00": tonight's cheap run, named on tomorrow's
  /// widget slot ([morgenTijd]'s twin).
  String vandaagTijd(String tijd);
  // u1taal agent (update 1, T1-T5, C49; logica-audit-30-2026-11-20.md).
  /// T1: what a fixed-hours tariff of the rule book is, in this language
  /// ([tariefNaam]): two prices (day and night), several periods, an
  /// extra-cheap night, cheap midday hours, the grid's hours (Denmark).
  String get tariefTweeTijden;
  String get tariefTijdvakken;
  String get tariefNachtLaag;
  String get tariefMiddag;
  String get tariefNetUren;
  /// T1: the plain word for net metering, where the rule book names the
  /// old scheme only "net metering" ([regelingNaam]).
  String get salderenNaam;

  /// T1 (update 1, replaces E4): a tariff of the rule book as this
  /// language says it: the description, with the official name
  /// ([officieel], "Dubbeltarief", "2.0TD") in brackets. Only the
  /// official name where the description already holds it ("Bihoraire"
  /// in French) or no description is known for [id].
  String tariefNaam(String id, String officieel) {
    final omschrijving = switch (tariefSoort(id)) {
      TariefSoort.tweeTijden => tariefTweeTijden,
      TariefSoort.tijdvakken => tariefTijdvakken,
      TariefSoort.nachtLaag => tariefNachtLaag,
      TariefSoort.middag => tariefMiddag,
      TariefSoort.netUren => tariefNetUren,
      null => null,
    };
    if (omschrijving == null || omschrijving.isEmpty) return officieel;
    final kern = officieel.split(' (').first.toLowerCase();
    final o = omschrijving.toLowerCase();
    if (o.contains(kern) || kern.contains(o)) return officieel;
    // "Bi-horária (ciclo diário, Madeira)": no brackets in brackets.
    final naam = officieel.replaceAll(' (', ', ').replaceAll(')', '');
    return '$omschrijving (${isolateOwnName(naam, rtl: this is StringsAr || this is StringsHe)})';
  }

  /// T1: the old net-metering scheme's name ([legacySchemeFor]) as shown:
  /// its own name ("scambio sul posto", "szaldó"), or this language's word
  /// where the rule book only says "net metering" or the generic
  /// "compensation" (Wallonia), so Dutch does not show the French word.
  String regelingNaam(String officieel) =>
      officieel == 'net metering' || officieel == 'compensation'
          ? salderenNaam
          : officieel;
  // u1house agent (update 1, dims 17-21, 26; logica-audit-30-2026-11-20.md).
  /// E7: Settings > the full version: redeem a promo code (Google Play) or
  /// an offer code (App Store).
  String get codeInwisselen;
  /// C45: the household screen when the server refused this phone's block
  /// as too big, even after making it smaller.
  String get huisTeGroot;
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  /// C24: the battery's "Zo schatten we" when the level was read today:
  /// at [tijd] the user gave the level, about [kwh] kWh; from then the
  /// estimate counts with it (the midnight line stays separate).
  String accuWhyStandOm(String tijd, String kwh);
  /// Ronde 8 (AF19): as [accuWhyStandOm], for the live charge of a linked
  /// battery: at [tijd] it showed about [kwh] kWh.
  String accuWhyGemetenOm(String tijd, String kwh);
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  /// E6: one calm line at the top of Today in the first week: the best
  /// moment is on the own sun ([zon]: panels) and/or in the cheap hours
  /// ([goedkoop]: more than one price). Not with neither.
  String essentieRegel({required bool zon, required bool goedkoop});
  /// C47: "Waarom?" of "Bewaar de was" when the later day was named for
  /// its better word (the 0,2 kWh rule did not decide).
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
      {required bool isToday});
  /// C47: the after-window rule without a second percentage: the run's
  /// own share stands above it ([waaromDak]).
  String get regelNaVensterZon;
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  /// The app icon's question shortcut ("vraag") in a house without a
  /// washing machine: no appliance named ([snelWanneerLang] names it).
  String get snelWanneerAlgemeen;
  /// C33: on iOS "Toevoegen aan agenda" can only hand an .ics file to the
  /// share sheet (it has no Calendar target): the menu item says so.
  String get inAgendaBestand;
  // u1price agent (update 1, S9; logica-audit-30-2026-11-20.md).
  /// "Zo rekenen we" of "Past je contract bij je?": the comparison is a
  /// little in favour of the own contract, because the runs were planned
  /// in its cheap hours.
  String get contractCheckGunstig;
  // GROUP-AA agent (cycle 3, angles 261–270: wildcards, 17 November 2026,
  // internal notes).
  /// Angle 269 (behind kShareHomeTime): one line in the text of "Deel met
  /// huisgenoot" when the phone is in another time zone than the home:
  /// the times are the home's, not the sender's.
  String get deelTijdThuis;
  // GROUP-Z agent (cycle 3, angles 251–260: operations and owner life,
  // 17 November 2026, internal notes).
  /// Angle 259 (behind kLegalChangeNotice): the first line of the card
  /// "Wat is er nieuw" in the update that brings an important change of
  /// the terms or the privacy statement, with where to read them.
  String get nieuwJuridisch;
  // GROUP-W agent (cycle 3, angles 221–230: ecosystem fit, 17 November
  // 2026, internal notes).
  /// Angle 228 (behind kCheapHoursNote): the button in "Stroom en prijs"
  /// that hands the fixed cheap hours of the coming seven days to the
  /// share sheet as plain text (to print, for the fridge).
  String get koelkastKnop;
  /// The first line of that text.
  String get koelkastTitel;
  /// Its last line: where the hours come from.
  String get koelkastVoet;
  // GROUP-T agent (cycle 3, angles 191–200: future and resilience,
  // 17 November 2026, internal notes).
  /// Angle 191: Today with hourly prices, but today's are missing (an
  /// outage or no internet; they are published the day before). Not
  /// [uurprijzenNogNiet], whose second sentence is about tomorrow's.
  String get uurprijzenVandaagNiet;
  // Group AB (round 5): network and offline.
  /// The day's hourly prices are missing because the last ask for them
  /// got no answer (no connection), not because they are not out yet;
  /// "this day" (also tomorrow's tab). Followed by [trekOmlaag].
  String get abUurprijzenGeenVerbinding;
  // GROUP-S agent (cycle 3, angles 181–190: store and launch readiness,
  // 17 November 2026, internal notes).
  /// Angle 181/189: "Verder" on the first screen without a country (the
  /// town search would miss the ten detailed countries).
  String get kiesEerstLand;
  // Round 6, group AD: the first day.
  /// AD5: the line under "Waar liggen je panelen?" off the grid: there are
  /// no power prices, so the place is for the weather only ([stap1Uitleg]
  /// without the prices).
  String get adPlaatsUitlegOffGrid;
  /// AD8: [balkonsetTelt] where the rules have no word for a balcony set
  /// (Australia): with the neutral word of [stekkerDeel].
  String get adStekkerTelt;
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  /// Angle 143: under "Deze week nog niet op eigen zon" while nothing
  /// was ever counted: how a run gets there ([timer] and [aan] are the
  /// buttons' own words).
  String zonweekLeegUitleg(String timer, String aan);
  /// Angle 141 ([kSolsticeLine]): in the winter card after the shortest
  /// day, a calm fact: the days grow longer again.
  String get dagenWeerLanger;
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  /// Angle 134: under the yearly yield when it was entered for other
  /// panels (more, or other watts) than the ones set now: it does not
  /// count until a yield for these panels is entered.
  String get jaarOpbrengstAnderePanelen;
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  /// Angle 126: under the sum of counted sun runs: earlier runs count at
  /// the prices entered now too (no price history is kept), so a new
  /// tariff moves the total.
  String get somPrijsVanNu;
  // GROUP-M end
  // GROUP-L agent (cycle 3, angles 111–120: household and social,
  // 17 November 2026, internal notes).
  /// Angle 119: [bewaarVoor] for a home without a washing machine or
  /// dryer (only a dishwasher, or own appliances): "Wacht met je
  /// apparaten tot donderdag", never "de was".
  String wachtVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  });
  /// Angle 119: [besteKans] without the laundry.
  String besteKansApparaten(String venster, {required bool isToday});
  /// Angle 119: [widgetBewaarVoor] without the laundry.
  String widgetWachtVoor(int weekday, {bool onzeker = false});
  /// Angle 119: [weekTitel] without the laundry ("Beste dag deze week").
  String weekTitelApparaten(int weekday);
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  /// Angle 98: saving to the phone failed (storage full): said, with
  /// what helps, instead of a change that is silently lost.
  String get bewarenMislukt;
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  /// A time range read aloud ("van 10:00 tot 16:00"): a screen reader
  /// gets words, not "10:00 – 16:00" with a dash (angle 71).
  String tijdVanTot(String van, String tot);

  /// Between two sentences the app joins in a message (" "; Japanese
  /// writes none after "。").
  String get zinTussen => ' ';

  /// The end of a sentence the app builds itself ("."; Japanese "。").
  String get zinPunt => '.';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  /// Angle 81: after "Klopte" (or an answer the app cannot follow any
  /// further), the question about yesterday goes with a word of thanks.
  String get bedanktKlopte;
  /// Angle 86: under the refund notice, what is not lost.
  String get terugbetaaldBewaard;
  /// Angle 90: in "Alles wissen": it cannot be undone, and how to keep a
  /// copy first ([knop]: the button "Bestand maken en delen").
  String allesWissenBewaar(String knop);
  /// Angle 90: in "Alles wissen" when this phone is linked to housemates.
  /// Review 17.17.1: "Alles wissen" with more houses; [namen] are the
  /// other houses, joined ([joinNames]).
  String allesWissenHuizen(String namen);
  String get allesWissenHuishouden;
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  /// Persona 51: the line under the last message before the app goes
  /// quiet by itself (kAutoQuietAfter messages without a tap).
  String get laatsteVoorStil;
  /// After [laatsteVoorStil], for a home that can still get "De zon is
  /// terug" in spring during the silence.
  String get laatsteVoorStilLente;
  // BACKLOG-DEVICES agent (16 November 2026,
  // internal notes): behind switches that are off
  // in 1.0: two batteries (kBatteryPair), the ongoing run (kRunOngoing),
  // the shortcut "Wanneer moet de wasmachine aan?" (kWhenShortcut).
  String liveTweeBatterijen(int a, int b);
  String get kanaalLopend;
  String get kanaalLopendUitleg;
  String lopendKlaarRond(String naam, String tijd);
  String get snelWanneerKort;
  String get snelWanneerLang;
  // GROUP-B agent (16 November 2026, internal notes):
  // Huawei steps in "Melding komt niet?" (help screen).
  List<String> get hulpHuawei;
  // Battery help per maker (4 December 2026): Motorola, realme and vivo.
  List<String> get hulpMotorola;
  List<String> get hulpRealme;
  List<String> get hulpVivo;
  // BACKLOG-UI agent (16 November 2026, internal notes):
  // behind kNewLook: what one can do on Today with no panels and one price.
  String get eenPrijsWelTitel;
  String get eenPrijsVergelijkUitleg;
  String get eenPrijsTipsUitleg;
  String get eenPrijsBalkonUitleg;
  // OPEN-POINTS agent (16 November 2026, internal notes):
  // the picked move file is too big, unreadable or not text.
  String get verhuisFoutOnleesbaar;
  // FLAGS agent (16 November 2026, internal notes):
  // behind switches that are off in 1.0: the Sunday choice (M1), yesterday
  // on Today (V1), the record day (M2), the low-price message (M8).
  String get weekKeuze;
  String get weekKeuzeUitleg;
  String get kanaalOverzicht;
  String get kanaalOverzichtUitleg;
  String gisterenVergeleken(String verwacht, String echt);
  String gisterenAlleenVerwacht(String verwacht);
  String get recordSindsBegin;
  String recordSinds(String datum);
  String get prijsMeldingSchakelaar;
  String get prijsMeldingUitleg;
  String get prijsMeldingNegatief;
  String prijsMeldingOnder(String grens);
  String get prijsMeldingEigenPrijs;
  String prijsMeldingNegTitel(String venster);
  String get prijsMeldingNegTekst;
  String prijsMeldingGrensTitel(String venster);
  String prijsMeldingGrensTekst(String grens);
  // LOGICA C2R7 (logic cycle 2, round 7): the phone's store could not
  // write a meter's new key (HomeWizard API v2).
  String get koppelSleutelNietBewaard;
  // An entered yield or a "Klopte gisteren?" answer could not be saved.
  String get nietBewaard;
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  String get accuBijnaGeenZon;
  String koppelGeluktPanelenNu(String kw);
  // APP agent (masterplan batch 10, R4): net log name of the withdrawn-rules list.
  String get onlineIngetrokkenRegels;
  /// K9: "Wat deed de app online?": the list of linking brands turned
  /// off from afar (NetService.brandList).
  String get onlineMerkenUit;
  // MASTERPLAN (batches 5, 6, 8): rules screen, trial count, measured sun.
  String get regelsTitel;
  String get regelsUitleg;
  String get regelsGeen;
  /// Review 21 (21.16.1): some rules for the place are left out because
  /// nobody checked them for too long ([RuleMeta.stale]).
  String get regelsVerouderd;
  String get regelBesparing;
  String get regelRegeling;
  String get regelOudeRegeling;
  String get regelPiek;
  String get regelSpitsuren;
  String get regelStekker;
  String get regelFeestdagen;
  /// R9 (round 4): under a holiday list of single dates (holidays by the
  /// moon, an official list per year) that has none for this year yet:
  /// a holiday counts as a working day until the list is out.
  String get rFeestdagenJaarOntbreekt;
  String regelTarief(String naam);
  String regelNagekeken(String datum);
  /// Section 3 of the research of 24 November 2026: each rule's status
  /// in a word, not only in a colour: in force now, or decided and
  /// starting later ([regelVanaf] then gives the day).
  String get regelStatusGeldt;
  String get regelStatusBesloten;
  String regelVanaf(String datum);
  String get regelKloptNiet;
  String regelFeedback(String id);
  String gemetenEigenZon(String kwh);
  String get gemetenAlleenOpen;
  // MASTERPLAN (batch 0, P2): a week of little sun, one line on Today.
  String get grijzeWeek;
  // MASTERPLAN (batch 4): a plug-in limit that is "less than" (plug-at).
  String stekkerMinderDan(int watts);
  // MASTERPLAN (batch 3, P5): the key store could not be read just now.
  String get koppelSleutelNietGelezen;
  // R16-EXTRA (review 16, plug-dk): a plug-in set may not use a plug here.
  String get stekkerAlleenVast;
  // Review area 12: no plug-in rule known here (setup).
  String get stekkerRegelsOnbekend;
  // RES-KOPPEL-2 (internal notes): steps
  // for Shelly, Huawei, Sungrow, OpenDTU, APsystems, Marstek; sign switch.
  String get koppelStapShelly;
  String get koppelStapHuawei;
  String get koppelStapSungrow;
  String get koppelStapOpenDtu;
  String get koppelStapApsystems;
  String get koppelStapMarstek;
  // P1-TELEGRAM: steps for the Homey Energy Dongle and Chargee Sparky.
  String get koppelStapHomey;
  String get koppelStapSparky;
  // SMART-GATEWAYS: the steps for the Smart Gateways gateway.
  String get koppelStapSmartGateways;
  // ECOTRACKER (25 December 2026): "Lokaler HTTP-Server" is the name of
  // the switch in the everHome app (German only), in every language.
  String get koppelStapEcoTracker;
  String get aqKoppelStapAdres;
  String get aqKoppelStapGoEController;
  String get aqKoppelStapSmartEvse;

  /// Where to turn it on, in the maker's own menu words (not translated).
  String aqKoppelMenu(String pad);
  // EVCC (18 December 2026): the step for a home battery read through evcc.
  String get koppelStapEvcc;
  // 19 December 2026: the steps for IAMMETER, IoTaWatt and ECHONET Lite.
  String get koppelStapIammeter;
  String get koppelStapIotawatt;
  String get koppelStapEchonet;

  /// AMS-READER: the steps for an amsleser.no reader.
  String get koppelStapAmsReader;
  // SAFE-PAIR (19 December 2026): linking with an invite
  // (lib/ui/invite_card.dart).
  String get uitnodigingUitleg;
  String uitnodigingGeldigTot(String tijd);
  String get uitnodigingGeldig;
  String get uitnodigingMaken;
  String get uitnodigingGeenVerbinding;
  String uitnodigingVerzoek(String naam);
  String get uitnodigingVerzoekZonderNaam;
  String get uitnodigingWeigerKnop;
  String get uitnodigingGeweigerd;
  String get uitnodigingKlaar;
  String get uitnodigingMislukt;
  String get uitnodigingFoutGetal;
  String get uitnodigingTeVeel;
  String get uitnodigingVerlopen;
  String get uitnodigingNieuw;
  String get uitnodigingGetalTitel;
  String uitnodigingGetalUitleg(String getal);
  String get uitnodigingWachten;
  String uitnodigingWachtenOp(String naam);
  String get uitnodigingAfgelopen;
  /// Group H (round 2): said after "Ontkoppelen" once the server confirmed it.
  String get hOntkoppeld;
  /// Group H (round 2): said after "Ontkoppelen" without network; the server follows at a later sync.
  String get hOntkoppeldLater;
  /// Group H (round 2): the sync server refused a new slot (HTTP 429, a brake per network address of 10 new slots an hour).
  String get hTeVaakGeprobeerd;

  /// Group H (round 2): [hTeVaakGeprobeerd] with the wait the server
  /// gave (Retry-After), in whole minutes rounded up.
  String hTeVaakOver(int m);
  /// Group H (round 2): the camera read a QR code that is no link code.
  String get hScanGeenCode;
  /// Group H (round 2): "Opnieuw" on the unreadable-settings screen did not help.
  String get hNogSteedsOnleesbaar;
  /// The message that carries an invite code.
  ///
  /// For who has the app the path in Settings; for who does not have it
  /// yet ([uitnodigingNieuweApp]) where to get it ([appSite]) and what to
  /// tap on the first screen. The code stays on a line of its own, last.
  String uitnodigingBericht(String code, {String? appSite}) => [
        '$uitnodigingGeldig ${huisBericht('')}'.trimRight(),
        appSite == null
            ? uitnodigingNieuweApp
            : '$uitnodigingNieuweApp\n$appSite',
        code,
      ].join('\n\n');

  /// In the message with an invite, for a phone without the app: install
  /// it, tap [alElders] on the first screen, paste the code.
  String get uitnodigingNieuweApp;

  /// By the invite on the linked phone: the app on the other phone first,
  /// the code lives 10 minutes.
  String get uitnodigingEerstApp;

  /// [huisUitleg] for a home whose plan is on the price: no week card of
  /// runs on solar power there.
  String get huisUitlegPrijs;

  /// [huisAlleenZon] for such a home: what the housemates see of a run in
  /// the cheap hours, and what stays on this phone.
  String get huisAlleenZonPrijs;
  /// A Shelly meter with more than one channel: add them all up.
  String get koppelShellyKanalen;
  /// When to add the channels up: only the owner knows what each clamp
  /// measures.
  String get koppelShellyKanalenHulp;
  String get koppelTekenOm;
  // INTEG (review 15, 14 November 2026): A5 a
  // purchase belongs to the account of this platform, A9 the refund on
  // iPhone through Apple, and the widget before the App Store trial starts.
  String get koopAccountApple;
  String get koopAccountGoogle;
  String get geldTerugIos;
  String get widgetProefNietGestart;
  // KOPPEL-4 (14 November 2026): device link opt-in row and test report.
  String get koppelTitelProef;
  String get koppelProefUitleg;
  String get koppelStuurVerslag;
  String get koppelVerslagVraag;
  // R12B (review 12, 14 November 2026).
  /// #10: the day's verdict when its sun was mostly estimated from cloud
  /// cover ("Wisselend (geschat)").
  String verdictGeschat(String oordeel);
  /// #13: a preset that is cheap the whole day (00:00–24:00), instead of
  /// "12:00 AM–12:00 AM" on a 12-hour clock.
  String get heleDagUren;
  // R11B (review 11, 14 November 2026).
  /// #1: no amount for a day/night contract without band prices (savings screen).
  String get geldDalprijsOnbekend;
  /// #10: two sentences in a row ("Klaar rond 13:40. Start vanzelf rond 11:10."): with a space, without one after 。 in Japanese.
  String zinnen(String a, String b);
  /// #11: "Panelen onder sneeuw" in the plan's menu, what it does, and the line after it.
  String get sneeuwKeuze;
  String get sneeuwUitleg;
  String get sneeuwGezet;
  /// #15: on the earn-back card: share the app with a neighbour (system share sheet).
  String get buurDelen;
  String get buurTekst;
  // end R11B
  // R10B (review 10, 14 November 2026).
  /// #4: the live line under a head that says to wait or to start later:
  /// only what is over now, [kw] e.g. "1,8" ("Nu 1,8 kW over.").
  String liveOverKort(String kw);
  /// #24: "Meer details" on a Monday: the runs on own sun last week
  /// (from the log; [n] > 0).
  String vorigeWeekOpZon(int n);
  // KOPPEL-3 (internal notes §10c): brand groups,
  // HomeWizard API v2 (button), KOSTAL, plainer error messages.
  /// Group headings in the brand list.
  String get koppelGroepMeter;
  String get koppelGroepOmvormer;
  String get koppelGroepBatterij;
  /// Under the list: a battery behind a hybrid inverter (BYD …).
  String get koppelBatterijViaOmvormer;
  /// After "not reachable": check the address.
  String get koppelIpNakijken;
  /// Group T (round 4): a linked device that does not answer while another
  /// linked device in the home network did just now: the phone is at home,
  /// so the question is the device itself or its address.
  String get tKoppelAnderAntwoordt;
  /// Group T (round 4): after a good test, when the device's own clock
  /// puts the reading more than two minutes back ([tijd]: that time).
  String tKoppelMetingVan(String tijd);
  /// Connection refused: the device is there, its interface is off.
  String get koppelPoortDicht;
  /// An inverter, not reachable while the sun is down.
  String get koppelNacht;
  String get koppelStapHomeWizardV2;
  /// While waiting for the button on the P1 meter.
  String get koppelDrukKnop;
  String get koppelKnopTeLaat;
  /// The certificate did not pass the check against HomeWizard's CA.
  String get koppelCertFout;
  /// The token is gone or refused (401).
  String get koppelSleutelWeg;
  String get koppelStapKostal;
  // SCEN-B begin (internal notes).
  /// SCEN #5: the fold on the buy card with what the money pays for and
  /// "one phone".
  String get meerOverKopen;
  /// SCEN #14: a linked inverter measures less than 30 % of the forecast
  /// in an hour of sun.
  String get liveMinderZon;
  /// Afgewezen-B (18 Dec 2026): the linked inverter itself reports a
  /// fault (SunSpec St = FAULT). Never explains a code: it sends the
  /// user to the inverter's app or the installer.
  String get liveOmvormerStoring;
  /// Afgewezen-A (18 Dec 2026): "Wat zou een thuisbatterij doen?" on "Je
  /// besparing", for panels without a battery (core/battery_check.dart):
  /// kWh only, no money, no advice to buy.
  String get batterijCheckVraag;
  String batterijCheckUitkomst(String size, String low, String high, int n);
  String get batterijCheckGeen;
  String get batterijCheckUitleg;
  /// Afgewezen 1352 (18 Dec 2026): "Hoeveel laad je meestal?" worked out
  /// from the kilometres and the car's own use (no assumed figure).
  String get autoKmKnop;
  String get autoKmVeld;
  String get autoVerbruikVeld;
  /// Afgewezen 1364: two cars on one charger share its hours.
  String get autoTweeAutos;
  /// Afgewezen 1485 (18 Dec 2026): an example day on the welcome screen,
  /// labelled as an example, with no amounts.
  String get voorbeeldKnop;
  String get voorbeeldLabel;
  String voorbeeldDag(String from, String to);
  String voorbeeldRegel(String name, String at);
  String get voorbeeldUitleg;
  /// Afgewezen-C (18 Dec 2026, [kSmartPlugSwitch], off): a Shelly plug
  /// per appliance, switched on only by the user's own tap.
  String get stekkerTitel;
  String get stekkerUitleg;
  String stekkerAdres(String name);
  String get stekkerKnop;
  String get stekkerFout;
  /// Stekker-simulatie (23 Dec 2026): the plug's own password (kept in
  /// the phone's secure store), what a refusing plug means, and a plug
  /// whose own timer will switch it off again after [minutes].
  String get stekkerWachtwoord;
  String get stekkerFoutWachtwoord;
  String get stekkerFoutGeweigerd;
  String stekkerTimer(int minutes);
  /// A plug that speaks only HTTPS (new Shellys) on iPhone; a pinned
  /// plug's address now answers with another certificate.
  String get stekkerFoutHttps;
  String get stekkerFoutAnder;
  // SCEN-B end
  // KOPPEL-2 (internal notes, steps 2 and 3): the
  // SunSpec, Victron and Zendure brands, and when the battery is full.
  /// Brand list: an inverter of another brand that speaks SunSpec.
  String get koppelAndereSunSpec;
  String get koppelStapSma;
  String get koppelStapSolarEdge;
  String get koppelStapSunSpec;
  String get koppelStapVictron;
  String get koppelStapZendure;
  /// Test worked on a battery: [pct] its charge.
  String koppelGeluktBatterij(int pct);
  /// Today's live line: a charging battery is full around [tijd] (a clock time).
  String liveBatterijVolOm(String tijd);
  // KOPPEL-1 (internal notes): linking a meter or
  // inverter in the home wifi, and the live line on Today.
  /// Settings row and screen title: link a meter or inverter in the home wifi (KOPPEL-1).
  String get koppelTitel;
  String get koppelIntro;
  String get koppelZoeken;
  String get koppelZoekOpnieuw;
  String get koppelNietsGevonden;
  String get koppelKiesMerk;
  String get koppelIpAdres;
  String get koppelIpHulp;
  String get koppelTest;
  String get koppelBewaar;
  String get koppelOntkoppel;
  /// [tijd] a clock time.
  String koppelLaatstGezien(String tijd);
  String get koppelNogNietGezien;
  /// [kw] e.g. "1,8".
  String koppelGeluktTerug(String kw);
  String koppelGeluktAf(String kw);
  String get koppelStapHomeAssistant;
  String get koppelStapYouless;
  String get koppelStapEsphome;
  String get koppelStapPowerfox;
  String get koppelStapWattwaechter;
  String get koppelStapSmaMeter;
  String get koppelStapFritz;
  String get koppelStapTasmota;
  String get koppelStapGoodwe;
  String get koppelStapAnker;
  String get koppelStapPeblar;
  String get koppelStapGoE;
  String get koppelStapNrgkick;
  String get koppelStapKebaP30;
  String get koppelStapKebaP40;
  String get koppelStapCfos;
  String get koppelStapWarp;
  String get koppelStapSessy;
  String get koppelStapSessyP1;
  String get koppelStapFenecon;
  String get koppelStapIndevolt;
  String get koppelStapEcoflow;
  String get koppelStapBluetti;
  String get koppelStapBluettiMeter;
  String get koppelStapHomevolt;
  String get koppelGroepLaadpaal;
  /// KOPPEL-FLOW (21 Dec 2026): the fold under a brand's steps when the
  /// installer (or an electrician) does the step.
  String get koppelWaaromInstallateur;
  /// The fold's heading for Homevolt, powerfox and Home Assistant.
  String get koppelWaaromZo;
  /// Why, per brand: only facts from internal notes
  /// (B, D, F) and internal notes; never a password or code.
  String get koppelWaaromSma;
  String get koppelWaaromKostal;
  String get koppelWaaromSolarEdge;
  /// SolarEdge: one Modbus TCP client at a time, only over a cable
  /// (technote v3.3), and what that means for the user.
  String get koppelSolarEdgeEenVerbinding;
  String get koppelWaaromSungrow;
  String get koppelWaaromGoodwe;
  String get koppelWaaromKebaP30;
  String get koppelWaaromHomevolt;
  String get koppelWaaromPowerfox;
  String get koppelWaaromHomeAssistant;
  /// One line under each group heading: what that kind of device tells
  /// the timer.
  String get koppelGroepMeterUitleg;
  String get koppelGroepOmvormerUitleg;
  String get koppelGroepBatterijUitleg;
  String get koppelGroepLaadpaalUitleg;
  /// The search above the brand list, and when nothing matches.
  String get koppelZoekMerk;
  String get koppelZoekGeen;
  String get koppelZoekViaHub;
  /// Verbeteringen G (G3): heading of the hint for a HomeWizard owner (the app does not read HomeWizard).
  String get koppelGHomeWizardVraag;
  /// G3/G19: the routes that are allowed and built: the user's own Home Assistant or evcc (each reads the meter when it has one).
  String get koppelGHomeWizardUitleg;
  /// G3: before the buttons of the P1 readers the app does read (Smart Gateways, ESPHome, Sessy P1).
  String get koppelGHomeWizardAndere;
  /// Before Test: what to have ready besides the address.
  String get koppelKlaarToken;
  String get koppelKlaarWachtwoord;
  String get koppelKlaarLogin;
  String get koppelKlaarApparaatId;
  /// After not reachable, for brands the installer turns on.
  String get koppelVraagModbusAan;
  /// After not reachable, for SolarEdge (one client at a time).
  String get koppelSolarEdgeBezet;
  /// KOPPEL-H (21 Dec 2026, internal notes
  /// H-regio-nieuw.md §2–6): the steps of five more brands.
  String get koppelStapKostalKsem;
  String get koppelStapNeurio;
  String get koppelStapSolakon;
  String get koppelStapSunEnergyXt;
  /// Verbeteringen B7: a stored password or token the device refuses.
  String get koppelLoginFout;
  /// Verbeteringen B7: the FRITZ!Box blocks logins after a wrong password.
  String get koppelFritzGeblokkeerd;
  /// Verbeteringen B4: the FSE250 sees stray light (smartmeterState).
  String get koppelFritzStrooilicht;
  /// Verbeteringen B4: the FSE250 gets no values from the meter.
  String get koppelFritzGeenWaarden;
  /// Verbeteringen B8: the switch "a Solakon meter or clamp is connected".
  String get koppelSolakonMeter;
  /// Verbeteringen B26: what is behind a Tasmota plug (Value empty).
  String get koppelStekkerVraag;
  /// Verbeteringen B26: the choice "balcony panels".
  String get koppelStekkerBalkon;
  /// Verbeteringen B26: the choice "something else" (never the grid).
  String get koppelStekkerAnders;
  /// SunEnergyXT: while its local mode is on, the maker's own app cannot
  /// control the battery ("bleiben jedoch gesperrt"), shown under the steps.
  String get koppelSunEnergyXtLokaal;
  String get koppelStapMennekes;
  /// MENNEKES: the quick guide is for the electrician only (§5).
  String get koppelWaaromMennekes;
  /// KOPPEL-H2 (21 Dec 2026, internal notes): SolarAssistant
  /// (local REST API with a token), SunStrong PVS (H-regio-nieuw.md §1:
  /// the password from the serial number, never shown) and the Bosch /
  /// Buderus / IVT K 40 RF Open Local API (G-warmte-apparaten-hems.md §1:
  /// the label's password used once for a token, not stored).
  String get koppelStapSolarAssistant;
  String get koppelStapSunStrong;
  String get koppelWaaromSunStrong;
  String get koppelStapBosch;
  String get koppelWaaromBosch;
  String get koppelKlaarSerienummer;
  String get koppelKlaarLabel;
  String get koppelSerienummer;
  String get koppelLabelLogin;
  String get koppelLabelPass;
  /// While the app waits for the gateway's two buttons (Bosch).
  String get koppelDrukKnoppen;
  String get koppelKnoppenTeLaat;
  /// A pinned certificate changed (devices/lan_tls.dart).
  String get koppelCertAnders;
  String get koppelGroepWarmtepomp;
  String get koppelGroepWarmtepompUitleg;
  String koppelGeluktWarmtepomp(String kw);
  String koppelGeluktBoiler(String graden);
  /// KOPPEL-CLOUD (21 Dec 2026, internal notes,
  /// onderzoek-2026-12-21/J-cloud-sleutels.md §2–4): Fox ESS, SENEC.Connect
  /// and Victron VRM read via the maker's server with the user's own key;
  /// "Werkt via internet", their group, steps, "Waarom?", the faults,
  /// and the lines in "Wat deed de app online?". [merk]: a brand name.
  String get koppelGroepCloud;
  String get koppelGroepCloudUitleg;
  String get koppelWerktViaInternet;
  String get koppelStapFoxEss;
  String get koppelStapSenec;
  String get koppelStapVictronVrm;
  String koppelWaaromCloud(String merk);
  String koppelKlaarCloud(String merk);
  String get koppelCloudSleutel;
  String get koppelKiesInstallatie;
  /// Verbeteringen A46: a cloud key that no longer works, with the maker
  /// [merk].
  String koppelCloudSleutelWeg(String merk);

  /// Verbeteringen A7: Bewaar replaces the linked device of that kind ([oud]: its name, [nieuw]: the new one).
  String koppelVervangt(String oud, String nieuw);

  /// Verbeteringen A9: a typed address that is not an address at all.
  String get koppelAdresKloptNiet;

  /// Verbeteringen A18: the key works, the account at [merk] has no system.
  String koppelCloudLeeg(String merk);

  /// Verbeteringen A19: a Fox ESS key that does not work: the server chip.
  String get koppelFoxServerNakijken;

  /// Verbeteringen A20: a linked cloud device instead of its server address.
  String get koppelViaInternetKort;

  /// Verbeteringen A21: after unlinking a cloud device: the key still works in the account at [merk].
  String koppelCloudSleutelIntrekken(String merk);

  /// Verbeteringen A22: the unlink dialog's title, with the language's own question mark.
  String get koppelOntkoppelVraag;

  /// Verbeteringen A23: what unlinking does (a device with a stored key or password).
  String get koppelOntkoppelUitleg;

  /// Verbeteringen A23: what unlinking does (a device without a stored key).
  String get koppelOntkoppelUitlegZonderSleutel;

  /// Verbeteringen A25: the button that shows a hidden key or password.
  String get koppelToonSleutel;

  /// Verbeteringen A25: the button that hides it again.
  String get koppelVerbergSleutel;

  /// Verbeteringen A26: leaving the screen after a good test that is not saved.
  String get koppelOpslaanVraag;

  /// Verbeteringen A27: after Bewaar ([label]: the device).
  String koppelGekoppeld(String label);

  /// Verbeteringen A24: what a screen reader says while a test runs.
  String get koppelTestBezig;

  /// Verbeteringen A32: a link (from a phone move) an iPhone does not read.
  String get koppelNietOpIphone;

  /// Verbeteringen A38: the intro when brands read via the internet are on the list.
  String get koppelIntroCloud;

  /// Verbeteringen A38: koppelProefUitleg when brands read via the internet are on the list.
  String get koppelProefUitlegCloud;

  /// Verbeteringen A39: a SunStrong serial number that is too short.
  String get koppelSerienummerKort;

  /// Verbeteringen A41: a found device that is linked already.
  String get koppelGekoppeldKort;

  /// Verbeteringen A42: a meter test under 100 W either way ([w]: watts, signed).
  String koppelGeluktWatt(String w);

  /// Verbeteringen A45: how many brands match the search.
  String koppelZoekAantal(int n);
  String get koppelCloudNietBereikbaar;
  String get onlineApparaatCloud;
  String get onlineStuurtSleutel;
  // EIGEN-PRIJS (21 Dec 2026, test builds only): "Je eigen stroomprijs"
  // with the user's own Tibber account (ui/own_price_screen.dart).
  String get eigenPrijsTitel;
  String get eigenPrijsNiet;
  String get eigenPrijsUitleg;
  String get eigenPrijsWaarom;
  String get eigenPrijsWaaromTekst;
  String get eigenPrijsInloggen;
  String get eigenPrijsPlakUitleg;
  String get eigenPrijsPlakVeld;
  String get eigenPrijsKoppel;
  String get eigenPrijsGekoppeld;
  String get eigenPrijsBron;
  String get eigenPrijsOntkoppel;
  String get eigenPrijsOpnieuw;
  String get eigenPrijsFout;
  String get eigenPrijsKiesHuis;
  String get eigenPrijsGeenHuis;
  /// EIGEN-PRIJS: [prijsNegatief] with the user's own Tibber price (all
  /// in) below zero, not the exchange price.
  String prijsEigenNegatief(String van, String tot, {required bool isToday});
  /// [prijsNegatiefNu] with the user's own Tibber price below zero.
  String prijsEigenNegatiefNu(String tot);
  /// How far ahead the kept Tibber prices go; [moment] vandaagTijd or
  /// morgenTijd of the end.
  String eigenPrijsBekendTot(String moment);
  /// Today's Tibber prices are kept, tomorrow's not yet.
  String get eigenPrijsBekendVandaag;
  /// Today's and tomorrow's Tibber prices are kept.
  String get eigenPrijsBekendMorgen;
  /// Linked, but no Tibber prices kept yet.
  String get eigenPrijsGeenPrijzen;
  /// The Tibber price is in a currency the planner cannot use yet
  /// ([munt] its ISO code): no own price.
  String eigenPrijsMuntNiet(String munt);
  /// The Tibber price is in [munt], the app counts here in [hier].
  String eigenPrijsMuntAnders(String munt, String hier);
  /// The pasted text is not the address the browser ended on.
  String get eigenPrijsVerkeerdAdres;
  /// The user said no at Tibber.
  String get eigenPrijsGeweigerd;
  /// No answer from Tibber while linking: the same address can be tried
  /// again.
  String get eigenPrijsNietBereikbaar;
  /// The paste button beside the address field (its tooltip).
  String get eigenPrijsPlakken;
  /// The unlink confirm's title, with the language's own question mark.
  String get eigenPrijsOntkoppelTitel;
  /// The unlink confirm's text.
  String get eigenPrijsOntkoppelVraag;
  // UURPRIJS THUIS (27 Dec 2026): the prices of a box in the user's own
  // home (ui/home_price_section.dart).
  /// The way to the switch while it is off; [bron] 'evcc' or 'AMS reader'.
  String thuisPrijsNiet(String bron);
  /// Whose hours the plan uses.
  String thuisPrijsBron(String bron);
  /// The switch, off until the user turns it on.
  String thuisPrijsSchakelaar(String bron);
  /// Under the switch where the app has hourly prices of its own.
  String get thuisPrijsVoor;
  /// Above the switch: where the prices come from and what is in them.
  String thuisPrijsUitleg(String bron);
  /// While the box is asked.
  String thuisPrijsLezen(String bron);
  /// The box answers without prices.
  String thuisPrijsGeen(String bron);
  /// One price all day.
  String thuisPrijsVast(String bron);
  /// An AMS reader with a login.
  String thuisPrijsWachtwoord(String bron);
  /// No answer from the box.
  String thuisPrijsBereik(String bron);
  /// An answer the app does not know.
  String thuisPrijsOnleesbaar(String bron);
  /// [munt] (ISO code) is not a currency the planner takes.
  String thuisPrijsMuntNiet(String bron, String munt);
  /// [munt] at the box, [hier] in the app.
  String thuisPrijsMuntAnders(String bron, String munt, String hier);
  /// Today without prices on this phone.
  String get thuisPrijsDagNiet;
  /// How to get the missing prices.
  String get thuisPrijsOpen;
  String get onlineEigenPrijs;
  String get onlineStuurtEigenAccount;
  String get onlineViaInternet;
  String koppelGeluktLaden(String kw);
  String get koppelSleutel;
  String get koppelSleutelHulp;
  String get koppelApparaatId;
  String get koppelWachtwoord;
  String get koppelWachtwoordAlsAan;
  String get koppelGebruiker;
  String get koppelMeetwaarde;
  String get koppelMeetwaardeHulp;
  String get koppelSleutelNodig;
  String koppelGeluktPanelen(String kw);
  String get koppelGelukt;
  String get koppelStapHomeWizard;
  String get koppelStapFronius;
  String get koppelApiUit;
  String get koppelNietBereikbaar;
  String get koppelToestemming;
  String get koppelOnbekend;
  /// Group AM (round 7): the device answered 401/403 and the app does not log in to it (IAMMETER, ESPHome, Neurio, go-e, WARP, OpenDTU).
  String get amKoppelWachtwoordGevraagd;
  /// Group AM: the device asked for a password and this brand has a password field on the link screen (empty now).
  String get amKoppelWachtwoordInvullen;
  /// Group AM: the device is busy with other readers (Homey dongle: two clients at most; WattWächter and Peblar: a request limit).
  String get amKoppelBezet;
  /// Group AM: WattWächter gives no 16.7.0 or no data point yet (the maker: the meter's PIN may need unlocking).
  String get amKoppelMeterPin;
  /// Group AM: ESPHome answered 404 for the SlimmeLezer's sensor names (names stay in English: they are entity names).
  String get amKoppelEsphomeNamen;
  /// Group AM (round 7): after "not reachable" when a .local name was typed, in place of the sentence about the IP address.
  String get amKoppelLocalNaam;
  /// Group AM: the Shelly answered 404 for both EM and EM1: no energy meter this app reads (models from shelly_em.dart).
  String get amKoppelShellyGeenEm;
  /// Group AM (round 7): the reader answers but has no data from the meter (Sessy P1 state not P1_OK, AMS reader meter link in error, a YouLess or WattWächter value minutes old).
  String get amKoppelGeenMeterData;
  /// Group AM: Home Assistant answered, but its Energy dashboard names no grid, solar or battery sensors (and none was typed).
  String get amKoppelHaGeenSensoren;
  /// Group AM: the typed Tasmota path is not in Status 10; [paden] the paths it does have (JSON keys, e.g. ENERGY.Power, SML.Power_curr).
  String amKoppelTasmotaPad(String paden);
  String get koppelGeenThuisAdres;
  /// WITGOED (21 Dec 2026, internal notes
  /// K-apparaten-cloud.md §1, §14): Home Connect, only in test versions
  /// with a client id (config.dart homeConnectOn). The card title.
  String get hcTitel;
  String get hcUitleg;
  /// Under "Waarom?": the login is Home Connect's own page; only a token
  /// stays on the phone; nothing starts without a tap.
  String get hcWaarom;
  String get hcKoppel;
  String get hcCodeUitleg;
  String get hcOpenPagina;
  String get hcKopieerCode;
  String get hcWachten;
  String get hcVerlopen;
  String get hcGeweigerd;
  String get hcGekoppeld;
  String get hcGeenMachines;
  String get hcKiesMachine;
  String get hcNietGekozen;
  String get hcOntkoppelVraag;
  /// The machine's own end time ([tijd] a clock time).
  String hcKlaarOm(String tijd);
  String hcStartOm(String tijd);
  /// [duur] (duurKort) between the machine's time and the advice.
  String hcNaAdvies(String duur);
  String hcVoorAdvies(String duur);
  String get hcZoalsAdvies;
  String get hcGeenEindtijd;
  /// The button; [tijd] the advised end (or start, dishwasher).
  String hcZetEindtijd(String tijd);
  String hcZetStarttijd(String tijd);
  String get hcBevestigTitel;
  String hcBevestigEind(String tijd);
  String hcBevestigStart(String tijd);
  String get hcInstellen;
  String get hcNietVerbonden;
  /// What stops "Zet eindtijd", in plain words (HcBlock).
  String get hcBedieningUit;
  String get hcStartUit;
  String get hcLokaalBezig;
  String get hcNietKlaar;
  String get hcGeenProgramma;
  String get hcGelukt;
  /// [tekst] Home Connect's own error text, unchanged (§1.5).
  String hcFout(String tekst);
  String get hcNietBereikbaar;
  String get hcOpnieuwKoppelen;
  String get hcVernieuw;
  /// After "Zet eindtijd": the machine says it waits (DelayedStart).
  String get hcStaatWacht;
  /// After "Zet eindtijd": the machine says it runs (Run).
  String get hcStaatDraait;
  /// After "Zet eindtijd" the machine still says Ready: the delay did
  /// not take.
  String get hcGeenStarttijd;
  /// The picked machine left the Home Connect account: nothing is sent.
  String get hcNietInAccount;
  /// The account has machines, but none the user has in the app;
  /// [machines] the app's names of them (joinNames).
  String hcVoegEerstToe(String machines);
  /// The phone's secure store cannot be read (locked after a restart).
  String get hcOpslagSlot;
  /// The unlink dialog's title, with the language's own question mark.
  String get hcOntkoppelTitel;
  /// "Wat deed de app online?": the service and what it sent.
  String get onlineHomeConnect;
  String get onlineStuurtHomeConnect;
  /// Today's live line: fed in now, [kw] e.g. "1,8".
  String liveOver(String kw);
  String liveVanNet(String kw);
  String livePanelen(String kw);
  /// Owner, 19 Dec 2026: what the car chargers draw now (through evcc).
  String liveAutoLaadt(String kw);
  /// Verbeteringen E (E29): two or more chargers charge now, together [kw] ("18,4").
  String liveAutosLaden(String kw);
  /// E23 (owner, information only): the car charges from the grid in an hour the day's prices call dear.
  String get liveAutoDuurUur;
  /// E19 (owner): under the day's act while a fault or much less sun than expected has lasted 10 minutes.
  String get liveWachtAlsHetKan;
  /// E24 (owner): after the heat-pump line, what a linked heat pump draws now, [kw] e.g. "1,2".
  String warmtepompNuGemeten(String kw);
  String liveBatterij(int pct);
  String get liveBatterijVol;
  /// Why sheet: [bron] a brand ("Fronius"), [tijd] a clock time.
  String liveGemetenDoor(String bron, String tijd);
  // Grafieken (21 Dec 2026, owner: grafieken van stroom, prijzen,
  // batterij en apparaten): the charts screen (ui/charts_screen.dart).
  /// Grafieken (21 Dec 2026): the charts screen, under "Meer" and under the live line.
  String get grafiekTitel;
  /// The chart of the day's power: sun, grid in and out, the house.
  String get grafiekStroom;
  /// The other day of the power chart (with [vandaag]).
  String get grafiekGisteren;
  /// Legend: the panels as measured (solid line).
  String get grafiekZon;
  /// Legend: the panels as the forecast expects (dashed line).
  String get grafiekZonVerwacht;
  /// Legend: taken from the grid (above the zero line).
  String get grafiekVanNet;
  /// Legend: fed into the grid (below the zero line).
  String get grafiekNaarNet;
  /// Legend: what the house uses.
  String get grafiekHuis;
  /// Under the power chart: the house is worked out, not measured.
  String get grafiekHuisUitleg;
  /// Legend: the band of the plan's best hours.
  String get grafiekBesteUren;
  /// The chart of the hourly prices.
  String get grafiekPrijzen;
  /// Under the price chart without the own price formula: no amounts.
  String get grafiekPrijsZonderBedrag;
  /// Under the price chart when an hour is below zero.
  String get grafiekPrijsOnderNul;
  /// The chart of the home battery's charge.
  String get grafiekBatterij;
  /// The charts of the car charger and the heat pump.
  String get grafiekApparaten;
  /// One appliance chart: the car chargers.
  String get grafiekAuto;
  /// One appliance chart: the heat pump.
  String get grafiekWarmtepomp;
  /// The chart of the kWh per day.
  String get grafiekPerDag;
  /// Choice above the day chart: the last 7 days.
  String get grafiek7Dagen;
  /// Choice above the day chart: the last 30 days.
  String get grafiek30Dagen;
  /// Under the measured charts: readings come only while the app is open.
  String get grafiekAlleenOpen;
  /// No device linked: when measured charts come.
  String get grafiekGeenMeting;
  /// Nothing to chart at all.
  String get grafiekNogNiets;
  /// Spoken summary: the panels' highest power [kw] ("3,2 kW") at clock time [tijd].
  String grafiekSemZon(String kw, String tijd);
  /// Spoken summary: the day's kWh from and to the grid ("4,1 kWh").
  String grafiekSemNet(String vanNet, String naarNet);
  /// Spoken summary: the battery's charge now, lowest and highest ("64 %").
  String grafiekSemBatterij(String nu, String laag, String hoog);
  /// Spoken summary of an appliance [naam]: highest power [kw], today's [kwh].
  String grafiekSemApparaat(String naam, String kw, String kwh);
  /// Spoken summary of the day chart: the kWh over the days shown.
  String grafiekSemDagen(String zon, String vanNet, String naarNet);
  /// Grafieken, new design (21 Dec 2026): above a chart, the value now
  /// (the price of this hour, the battery's charge).
  String get grafiekNu;
  /// Above the price chart: the cheapest hour still to come.
  String get grafiekGoedkoopsteUur;
  /// In a chart's tooltip: the hour was measured only in part (the app
  /// was closed for a while), so its bar is drawn faint.
  String get grafiekDeelsGemeten;
  /// Grafieken, round 3: beside the sun's kWh, the share of it used at home (not fed in), e.g. "69% zelf gebruikt".
  String grafiekZelfGebruikt(String pct);
  /// Above the day chart: the sun's mean over the whole days shown (today, not over yet, left out).
  String get grafiekGemiddeldPerDag;
  /// The dashed line of a day's mean price, and its name in the key.
  String get grafiekGemiddeld;
  /// Above the appliance chart: the kWh of all appliances shown, today.
  String get grafiekSamenVandaag;
  /// In the day chart's tooltip and table: today's column holds only the hours so far (drawn faint).
  String get grafiekTotNu;
  /// In a chart's tooltip: an hour already past without any reading (the app was closed); nothing is drawn there.
  String get grafiekNietGemeten;
  /// Under a chart: a button that lists every value of the chart as rows (the table twin of the chart).
  String get grafiekToonTabel;
  /// The same button while the table is open.
  String get grafiekVerbergTabel;
  /// Group K (round 3): the name of the first column of a chart's table, the hour ("13:00–14:00").
  String get grafiekKTijd;
  /// Group K (round 3): the name of the first column of the day chart's table, the date.
  String get grafiekKDag;
  /// Group AJ (round 7): the note under the charts when a housemate's phone measured part of them ([grafiekAlleenOpen] with the household).
  String get ajGrafiekAlleenOpenHuisgenoot;
  /// Group AJ (round 7): the battery chart's spoken line when the last reading is not fresh: [tijd] its time ("14:30", "Gisteren 23:55"), [nu] its charge.
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog);
  // R9B (review 9, 14 November 2026): the calculator while netting, the
  // day in its case, messages blocked by the phone, a payment that waits,
  // a refund.
  /// The calculator while the household nets: [kosten] the feed-in costs
  /// per kWh (null: none), [later] what a kWh is worth from [vanaf] on
  /// (both null: no amount known for later).
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf);
  /// "op maandag", "w środę", "am Montag", "hétfőn", "月曜日は": the day
  /// as a time in a sentence, lower case where the language allows
  /// (the caller puts a capital at the start of a sentence).
  String opDag(int weekday);
  /// The phone blocks SunMoment's messages, while the app's switch is on.
  String get telefoonBlokkeertMeldingen;
  /// The purchase waits for the payment (cash, a slow bank).
  String get betalingNogVerwerkt;
  /// The next step under [betalingNogVerwerkt] on the purchase card:
  /// no second payment, look again later.
  String get betalingNogVerwerktVervolg;
  /// Ask the store again (restore) while a payment waits.
  String get opnieuwKijken;
  /// Read out on a store button while the store works (its circle).
  String get winkelBezig;
  /// Once on Today after a refund.
  String get terugbetaaldTekst;
  // R8B (review 8, 14 November 2026): the rest of today one price, no
  // forecast, the time-zone note's button, off-grid "morgen", "Geregeld".
  /// "Vandaag maakt het tijdstip niet meer uit."
  String get prijsRestVlak;
  /// "Morgen goedkoop: 11:00–14:00."
  String prijsMorgenGoedkoop(String venster);
  /// The day card's title without a forecast.
  String get geenWeerbericht;
  String get geenWeerberichtTekst;
  /// The button on the time-zone note.
  String get meldTochThuistijd;
  String meldingenTijdThuis(String plaats);
  /// Off-grid: "Vanaf morgen wordt je batterij krap." [washToday]: and a
  /// sunnier today ("Doe de was liever vandaag.").
  String ogKrapMorgen({required bool washToday});
  /// The message's button for a clock-time head.
  String actieGeregeld(String apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026): one line for equal
  // days, the grey day's head, the start's one trial line and "Kies eerst
  // je plaats", the trial in the foot, the weather source, the reason
  // after a price run, one notification button, one price, one link.
  /// "Wisselend tot en met donderdag." [woord]: [dagKort], small.
  String gelijkeDagen(String woord, int weekday);
  /// Polar night on every coming day: the sun does not rise.
  String get zonKomtNietOp;
  /// After [zonKomtNietOp] when the price changes in the day.
  String get gebruikGoedkopeUren;
  /// [zonKomtNietOp], with [gebruikGoedkopeUren] after it when [goedkoop].
  String zonKomtNietOpRegel({required bool goedkoop}) =>
      goedkoop ? '$zonKomtNietOp $gebruikGoedkopeUren' : zonKomtNietOp;
  /// A grey day's head: "Wacht tot dinsdag." / "Wacht tot morgen."
  String wachtTot(int weekday, {required bool isTomorrow});
  /// "Moet het vandaag? 11:00–13:00."
  String moetHetVandaag(String venster, {required bool isToday});
  /// The start's one trial line (Android).
  String proefEenRegel(int dagen);
  String get kiesEerstPlaats;

  /// In place of [kiesEerstPlaats] when several towns match what was typed.
  String get kiesPlaatsUitLijst;

  /// The day's card once the sun hours of today are over and nothing else
  /// is left to do.
  String get zonVoorbijVandaag;

  /// As [zonVoorbijVandaag] while the sun is still up: the window is over,
  /// the daylight is not (a summer evening, the midnight sun).
  String get zonnigsteUrenVoorbij;
  /// Today's foot: "Nog 21 dagen gratis".
  String nogGratis(int days);
  /// Today's foot: "Weer: DWD" (the full credit one tap away).
  String get weerKort;
  /// After a price run outside the cheap hours.
  String get prijsRedenMinstDuur;
  String get jaMeldHetMe;
  /// One price all day, without panels: the way to change the contract
  /// (the button opens Stroom en prijs; panels live elsewhere, lux-9).
  String get eenPrijsAnders;
  /// The start: a new phone or a housemate's code, behind one link.
  String get alElders;
  // end R7B
  // KF (kernflow B7, B8, 14 November 2026): the plan's rows on the least
  // dear moment when no cheap hours are left; the country questions.
  /// Heading of the plan's rows when no cheap hours are left that day.
  String get minstDuur;
  /// Country question (app/regels/questions.json): the tariff's name and
  /// its cheap hours.
  String landVraagTarief(String naam, String uren);
  /// After "Bij mij is het anders" where everyone nets.
  String get landVraagDureUren;
  // KD (kernflow round B, last items, 14 November 2026): the steady
  // streak's close (B5), the calculator under "Meer" (B12), the free day
  // name and the battery line (B11), [Balkonset] (B3), netting first
  // (B9), a housemate (B13), the car's days at home (B10).
  String get morgenMinderZon;
  String get rekenhulpTitel;
  String get rekenhulpUitleg;
  String get zelfGebruikGeenWinst;
  String get zonVerkochtPrijsTelt;
  String get boilerOpPrijs;
  String get zonGelijkPrijsTelt;
  String get boilerOpPrijsGelijk;
  String get zonAllesVerkocht;
  String zonNettoLiever({String? rond});
  String get widgetNaZonsondergang;
  String autoMorgenZon(String kwh);
  /// 9 December 2026: the name of a small device ([SmallDevice] id).
  String kleinApparaat(String id);
  String get kleineApparatenVraag;
  String get kleineApparatenUitleg;
  /// "± 100–250 W": what a small device's charger draws, about.
  String kleinApparaatWatt(int lo, int hi);
  /// "Je panelen geven van 11:00 tot 15:00 genoeg voor: e-bike, laptop."
  String kleineApparatenMoment(String van, String tot, List<String> namen);
  String wachtTotDag(String dag, {required bool isToday});
  String batterijNietGerekend(String waar);
  String get balkonsetKnop;
  String salderenZin(String plaats);
  String get salderenKlopt;
  String get salderenAnders;
  String get salderenToch;
  String get salderenDagzinAan;
  String get huisgenootVraag;
  String get autoThuisVraag;
  String get autoAlleenWeekend;
  // end KD
  // KC (kernflow round B, rest, 14 November 2026): when the one
  // message comes (B4), the quiet app (B5), the start (B3), a grey
  // day with cheap hours (B6).
  String get wanneerVraag;
  String get wanneerOchtend;
  String get wanneerAvond;
  String get wanneerMoment;
  String get wanneerAllebei;
  String get wanneerMomentUitleg;
  String get kanaalDag;
  String get kanaalDagUitleg;
  String get stilVraag;
  String get stilTerug;
  String get stilGeen;
  String get ietsAnders;
  String get balkonsetTelt;
  String weinigZonGoedkoop(String venster, {required bool isToday});
  String get proefVoorbijGrijs;
  // end KC
  // KB (kernflow round B, 14 November 2026): one sentence (B1), the
  // timer question with "Weet ik niet" apart (B2), defaults not phrased
  // as the user's answer.
  /// Whether the act after "Wasmachine:" starts with a small letter
  /// (false where nouns keep their capital, as in German).
  bool get kleinNaDubbelePunt;
  String redenZon(String window);
  /// The reason on a mixed day (kernflow §1), without a day word: the
  /// plan may be for another day than today.
  String redenWisselend(String window);
  String meldingLaterStart(String tijd);
  String laatRondStarten(String tijd);
  String get timerWeetNietUitleg;
  String regelTimerAanname(String uren);
  // end KB

  // KA (kernflow round A, 13 November 2026): "Meer" on Today (top
  // right), the six groups of Settings (§6), the tips under "Meer".
  String get meerKnop;
  String get grpPlaatsPanelen;
  String get grpMeldingenThuis;
  String get tipsTitel;

  // RB (rule book, 13 November 2026; internal notes): the honest
  // lines per kind of rule. [terugleverenLoontMeer]: a place where a kWh
  // from the roof is paid more than a kWh from the grid costs (decision
  // 9). [maandBlokken]: the price follows the month's total (decision 8).
  // [gratisTot24Kwh]: the cap on Solar Sharer's free hours (AER offer in
  // NSW, south-east Queensland and SA; QCA tariff 12F in regional
  // Queensland; names no state) and what a kWh above it costs.
  String get terugleverenLoontMeer;
  String get maandBlokken;

  /// Research of 29 November 2026: power fed back earns nothing here
  /// (schemes.json, export_earns_nothing), and it is paid below the price
  /// without a known amount (net_billing).
  String get terugleverenLevertNiets;
  String get terugleverenMinder;

  /// Persona audit F10: where the buyback rate is in each household's own
  /// contract (schemes.json buyback_own, Texas): no amount, the own rate.
  String get terugkoopEigen;

  /// Research of 29 November 2026: the capacity forms outside the ten
  /// countries (rule-book screen): Norway's demand steps per grid company
  /// and Slovenia's agreed power per time block; and Today's note for
  /// both ([piekNotitie] is about the month's highest peak).
  String get regelPiekNetbedrijf;
  String get regelPiekBlokken;
  String get piekNotitieAlgemeen;
  String get gratisTot24Kwh;

  // R5-B (user test of 13 November 2026): netting said first, one
  // run in three numbers, a late start, a grey day, the price, the
  // trial in winter, the FAQ and the smaller findings.
  String eersteWeekSaldeert(String kop, int jaar);
  String tariefTerugSaldeert(int jaar);
  String gebruiktKwh(String kwh);
  String extraTijdstipKwh(String kwh);
  String waaromGebruikt(String kwh);
  /// Review 10 #7: a late run started now: entirely (>= 90 %), mostly
  /// (>= 50 %) or partly on sun; [pct] the share, never said as a number.
  String nuNogZon(int pct);
  String get faqTitel;
  String get faqNietErbij;
  String get faqAlleenEngels;
  String get aannameThuis;
  String kloptNietPad(String a, String b);
  String get perWeekAanname;
  String get perWeekUitleg;
  String get tijdAanpassen;
  String get anderMoment;
  String get anderMomentUitleg;
  String dagMeesteZon(String venster);
  String get dagPlanKomt;
  String get zonKaartWaarom;
  String get plaatsGeenPostcode;
  String get dakPlatUitleg;
  // R5-B, second round: messages, widget, pairing, iPhone.
  String widgetStart(String tijd);
  String get eenHuisgenoot;
  String get terugOpDieTelefoon;
  String get zelfInvullen;
  String get proefAppleVraagt;
  String proefStartIosLater(int dagen);
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  /// After [koopGeldTerug] on Android: a message to us (the feedback
  /// screen); the owner refunds in Play Console.
  String get geldTerugAndroid;
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  String get bekijkVolledig;
  String get typJePlaats;
  String get geenGpsRegel;
  String get huisgenootStart;
  String get huisgenootStartGeen;
  /// 16.19.1: welcome screen, start with a housemate's settings: no
  /// answer from the internet; with the action "Opnieuw proberen".
  String get huisgenootStartOffline;
  String herinnerMeOm(String tijd);
  String herinneringGezet(String tijd);
  String get gewoneDagLabel;
  String get verwachtingTeOud;
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  String timerOpKlaar(String uren, String tijd);
  String timerOpStart(String uren, String tijd);
  String get andersMenu;
  String geenMeldingKlopt(String? dag);
  String get exportWeetJe;
  String get invullen;
  String get welkomKlein;
  String get instellingenBewaard;
  String waaromEenvoudig({required bool bijnaAlles});
  /// A day's word on a tile of "Komende dagen": [dagKort], with a soft
  /// hyphen where a long word may break ("wechsel-haft", review 6, §3.11).
  String dagKortTegel(DayVerdict v) => dagKort(v);
  // R3-D end
  // R3-F (review 6 round 3, §11.14, §13.4, §13.5, §13.7, §22.9): the
  // template for an idea in Feedback; the household screen once linked; this phone's name
  // for housemates; what is left to do after moving to a new phone.
  String get feedbackIdeeSjabloon;
  String get huisNogEenTelefoon;
  String get huisWatGedeeld;
  String get huisTelefoonNaam;
  String get huisTelefoonNaamUitleg;
  String huisGekoppeldMet(String namen);
  String get nieuweTelefoonTitel;
  String get nieuweTelefoonUitleg;
  String get nieuweTelefoonHuis;
  /// 17.12.3: the button under [nieuweTelefoonHuis].
  String get nieuweTelefoonHuisKnop;
  // end R3-F
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  String salderingStraks(DateTime eind);
  String prijsPiek(String venster, {required bool isToday});
  String prijsVlak({required bool isToday});
  String prijsNegatiefZon(String van, String tot);
  String get uurWilIk;
  String get contractCheckAuto;
  String get contractCheckGroot;
  String get tariefStaatOp;
  String tariefResultaat(String gap);
  String get exportPerUur;
  String get exportPerUurUitleg;
  String get uurTerugGeenBedrag;
  String somUurTerug(String gap);
  String get tariefKostenHoe;
  String get tariefKostenPerKwh;
  String get tariefKostenVast;
  String get tariefKostenVastUitleg;
  String autoRest(String kwh, {String? from, String? to});
  /// The car on 3 phases takes a part from the grid: 1 phase gives it more
  /// own sun. [autoOp1Fase] with its hours follows.
  String get autoOp1FaseMeer;

  /// Too little sun left to plan the car on, at one price all day: the hours
  /// with the most sun for a car that must charge anyway.
  String autoWeinigZon(String from, String to, {required bool today});
  /// Under [ampMinVraag]: a charger or plug lead with one fixed current.
  String get ampMinUitleg;
  String get autoDeelsNet;
  String get autoZelf;
  String warmtepompProgramma(String from, String to);
  String get warmtepompTemperatuur;
  String autoNietThuis(String from, String to, int amps);
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  String accuRegel(String kwh, {String? tot, bool ochtend = false});
  String accuVolRond(String tijd);
  String get accuVangtAlles;
  String accuNietVol(String kwh);
  /// update 4 (#16): [car] and [boiler] name only what took the sun.
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true});
  String get omvormerGrens;
  String get omvormerGrensUitleg;

  /// Review-N161 (15 December 2026): under "Je omvormer levert hooguit" when
  /// the number is far above ([omvormerVeelMeer]) or below
  /// ([omvormerVeelMinder]) the panels' total; [panels] is "6,4 kWp".
  String omvormerVeelMeer(String panels);
  String omvormerVeelMinder(String panels);
  String get basisVerbruik;
  String leegIsAanname(String v);
  String get avondVerbruik;
  String get boilerVermogen;
  String get ogWegVerbruik;
  String balkonMoment(String van, String tot, String watt);
  String get balkonAllesZelf;
  String get aannamesTitel;
  String get aannameEigen;
  String get aannameZelf;
  String aannameHuis(String thuis, String weg);
  String aannameOmvormer(String? kw);
  String aannameVerlies(int pct);
  String aannameBoiler(String kw, String duur);
  /// Review 21 (21.2.1): the balcony set's inverter power; [limit]: none
  /// filled in, so the app counts with the limit for balcony sets.
  String aannameStekkerset(String watt, {bool limit = false});
  /// 24 December 2026: the balcony set's limit as a rule says it, where
  /// a set may deliver up to [watts] (not "less than": [stekkerMinderDan]).
  String stekkerHooguitHier(int watts);
  /// 24 December 2026: under every balcony-set advice, before the link to
  /// the rules of the user's place ([stekkerRegelsKnop]).
  String get stekkerRegelsVerschilt;
  /// The button to the rules screen ([regelsTitel]) under balcony advice.
  String get stekkerRegelsKnop;
  /// [aannameStekkerset] where no plug-in rule is known: the app counts
  /// with [watt], the usual size of a set ([usual]; false where an old,
  /// lower rule still caps it), and the limit differs per country.
  String aannameStekkersetOnbekend(String watt, {bool usual = true});
  /// The line above [stekkerRegelsKnop]: the place's limit where a rule
  /// is known ([watts]; [below]: the set must stay under it), then that
  /// it differs per country.
  String stekkerRegelsPerLand({int? watts, bool below = false}) =>
      watts == null
          ? stekkerRegelsVerschilt
          : '${below ? stekkerMinderDan(watts) : stekkerHooguitHier(watts)}'
              '$zinTussen$stekkerRegelsVerschilt';
  /// Review 21 (21.12.1): a number whose source the line names.
  String get aannameBron;
  /// Review 21 (21.3.1): someone home in the daytime ([overdag] null:
  /// a schedule per day), and the hour home again when known.
  String aannameOverdagThuis(bool? overdag, String? terug);
  /// Review 21 (21.11.1): the app's kWh for one dishwasher run.
  String kwhVaatwasser(String kwh);
  /// Review 21 (21.6.1): the app's kWh for one dryer run.
  String kwhDroger(String kwh);
  /// Review 21 (21.5.1): a link that did not open; its address was copied.
  String get linkNietOpen;
  String get controleTitel;
  String get controleOpbrengst;
  String get controleNet;
  String get controleBesparing;
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  String get instellingenMeteenBewaard;
  String get planVerandertVraag;
  String get doorgaanKnop;
  String gewijzigd(String wat);
  String get ongedaanGemaakt;

  String get paneelMinder;
  String get paneelMeer;
  String keerMinderPerWeek(String apparaat);
  String keerMeerPerWeek(String apparaat);
  String get anderDakVraag;
  String get anderDakJa;
  String get zelfdePanelen;
  String get vorigeInstellingenTerug;
  String get vorigeInstellingenUitleg;
  String get terugzetten;
  String get allesWissen;

  /// Review R9 (16 December 2026): after "Alles wissen", when a key in the
  /// phone's secure store could not be removed; with [opnieuw].
  String get nietAllesGewist;
  String get allesWissenUitleg;
  String get wissenKnop;
  String get nlVoorlichting;
  String get woordenlijstTitel;
  String get paarDagenWeg;

  /// The glossary in "Hulp en info": a word and what it means.
  List<(String, String)> get woordenlijst;
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  String get zonTerugTitel;
  String get meldingenUit;
  String get hulpTandwiel;
  String get hulpLaatZien;
  String get hulpAndereTelefoons;
  String get testNietGezien;
  String get watTeldeMee;
  String get weggehaald;
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  String dakKwh(String kwh, {bool balkon = false});
  String planExtraKwh(String kwh, {bool balkon = false});
  String waaromDak(String kwh, int pct, {bool balkon = false});
  String waaromTijdstip(String kwh);
  String ogPlanGebruikt(String kwh, String over);
  String balkonVerwacht(String kwh, {required bool isToday});
  String get batterijNietOplost;
  String get batterijNetLaden;
  /// 7.1.1: under [batterijNetLaden] for the home battery: what to do
  /// when it charges from the grid at night ([accuStandVraag]).
  String get batterijNetLadenStand;
  /// 7.18.1: help under [accuBruikbaar]: the reserve in the battery's own
  /// app.
  String get accuBruikbaarHulp;
  /// 7.12.1: the fold-out of the battery fields (not [meerDetails]).
  String get meerOverBatterij;
  /// 7.10.1: under [onlineUitleg] with a linked device: reading it in the
  /// home network is not in the list.
  String get onlineThuisnetwerk;
  String batterijKort(String? kwh);
  String get ogTegelLeeg;
  String ogTegelLaagst(int pct);
  String ogTegelRond(String tijd);
  String ogRendement(int pct);

  /// The off-grid round trip of a lead-acid battery, with its source.
  String ogRendementLood(int pct);
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw);
  String accuBesparing(String van, String tot);
  String get geldBatterijOnbekend;
  // R6-D2 (review 6, §3.3, §3.5, §1.9): "Niet nodig" on the night hint;
  // the head of a cheap night seen in the morning; the country changed.
  String get nietNodig;
  String timerZetVanaf(String tijd);
  String nuNietsMelding(String tijd);
  String get landGewijzigdPrijzen;
  // end R6-D2
  // R6-F (review 6, §15.1): the app's text in this language has not been
  // checked by a native speaker yet; one calm line under the language
  // field (a tap opens "Deze zin klopt niet"), and the short label in
  // the list of languages.
  String get vertalingNietNagekeken;
  String get nogNietNagekeken;
  // R6-C (review 6): the price below zero with the own all-in price
  // (§1.12), the car after the other appliances (§1.10), no amount on
  // hourly prices the app does not have (§1.11), "Waarom?" with the own
  // price (§1.17), the source of the line-dry tip (§1.22), hourly prices
  // the app does not have (§7.1), the end of netting (§7.2).
  String prijsNegatiefAllIn(String prijs);
  String prijsNegatiefGeldToe(String prijs);
  String get autoNaApparaten;
  String get uurprijsGeenBedrag;
  String allInBeurt(String prijs, String gewoon, String van, String tot);
  String get tipEigenDroger;
  String get uurGeenZon;
  String get uurGeenLeverancier;
  String get uurKiesZelf;
  String get salderenGestoptTitel;
  String get salderenGestoptTekst;
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  /// The trial counted no run or tip, but the app did have a plan on
  /// [dagen] days (§11.5).
  String proefGeenTik(int dagen);
  /// Nothing is ever paid by itself: on the trial's last-days banner and
  /// under the buy button (§11.8, §11.9).
  String get nooitVanzelf;
  /// [koopGratis] for a home without panels with fixed cheap hours (§25.1).
  String get koopGratisDal;
  /// How one pays: through [winkel] ("Google Play", "App Store") (§11.9).
  String koopVia(String winkel);
  /// The store's own name on this phone, for [koopVia].
  String get winkelNaam => _apple ? 'App Store' : 'Google Play';
  /// iOS: the App Store gives no trial product now (§11.10).
  String get proefWinkelWeg;
  /// iOS: the restore found nothing yet (§1.7).
  String get herstelNogNiets;
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  String get vraagApparatenTimer;
  String get toonMijnPlan;
  String get timerKlaarOverUitleg;
  String get timerStartOverUitleg;
  String get timerEindtijdUitleg;
  String get timerGeenUitleg;
  String get timerHulpKnop;
  String get timerHulpTitel;
  List<String> get timerHulpStappen;
  String get timerHerkenKlaarOver;
  String get timerHerkenStartOver;
  String get timerHulpMerk;
  String get zoLaten;
  String get geenMeldingen;
  String get meldingenLaterAan;
  String get meldingHerkansing;
  String get plaatsTypHint;
  String get plaatsNietGevonden;
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  /// Evening: tomorrow's start is beyond the timer's reach tonight.
  String avondHoeftNiets(String name);
  String get testMeldingKnop;
  /// The test message's title: [titel] is a morning message's own title.
  String testMeldingTitel(String titel);
  String get testMeldingUitleg;
  String get testMeldingGestuurd;
  /// Review-100 #62: the test message could not be handed to the phone.
  String get testMeldingMislukt;
  // r5-f (review 5, §7): Settings ordered: "Thuis en weg", quiet hours
  // with a stable title, short summaries.
  String get grpThuisWeg;
  String get stilleUrenTitel;
  String stilleUrenTijden(String from, String to);
  String get thuisKortIemand;
  String get thuisKortWeg;
  String thuisKortVanaf(String tijd);
  String get thuisKortPerDag;
  String get stilleUrenAanKort;
  String wegKort(String datum);
  String tariefKortKaal(String paid, String back);
  String tariefKortKaalKosten(String paid, String back, String cost);
  String warmtepompKort(String kw);
  // r5-e (review 5: 2.18 Danish all-in, 4.1 what is new in 1.0.3, 4.2
  // the overview, 4.3 hints, 4.4 "Oplossen", 4.5 the iOS trial in winter).
  String get allInNettarief;
  String get allInNettariefKies;
  String get meldingOplossen;
  // kBatteryAdviceCard: the battery card before a message is missed.
  String get batterijVooraf;
  /// [zon]: the sunniest moment stays free until then.
  String proefLaterStarten({required bool zon});
  /// After a trial in which nothing was measured (the purchase card).
  /// Since 28 November 2026 for Android too: both trials are [dagen]
  /// calendar days, grey ones included.
  String proefNietsGemeten(int dagen);
  /// 18.13.1: the same without a cause: the trial was mostly away, or
  /// netting without feed-in costs (not counted), or the home has no
  /// panels; "little sun" would not be true then.
  String proefNietsGeteld(int dagen);
  String get thuisWisselt;
  String get thuisWisseltDagen;
  String get thuisWisseltMeer;
  String get hintNacht;
  // 1.0.35 "Wat is er nieuw" (data/whats_new.dart, [whatsNewItems]).
  /// Panels: the start times are chosen more precisely, so they can differ.
  String get nieuwTijden;
  /// Panels, nobody home (every day) in the daytime.
  String get nieuwOverdagWeg;
  /// Panels and a car.
  String get nieuwAutoZon;
  /// Panels and a machine that runs for hours (a pool pump).
  String get nieuwLangApparaat;
  /// A machine with a delay timer: steps of 2 or 3 hours can be chosen.
  String get nieuwTimerStap;
  // 1.0.33 "Wat is er nieuw" (data/whats_new.dart, [whatsNewItems]).
  /// Panels: link a meter, inverter or home battery (kDeviceLinkForAll).
  String get nieuwKoppelenZon;
  /// Off-grid: link the inverter or battery.
  String get nieuwKoppelenAccu;
  /// No panels: link the smart meter.
  String get nieuwKoppelenMeter;
  /// The charts under "Meer" (kCharts): what linked devices measured.
  String get nieuwGrafieken;
  /// The same with hourly prices: today's and tomorrow's prices.
  String get nieuwGrafiekenPrijzen;
  /// Housemates with an invite of 10 minutes (kSafePairForAll); the
  /// linked devices and what they measure are shared.
  String get nieuwHuisgenoten;
  /// The device keys in the backup (kBackupSecretsForAll).
  String get nieuwSleutels;
  /// Japan: the JEPX hourly prices (kJepxPrices), with the contract
  /// choice ([contractUur]).
  String get nieuwJapan;
  // r5-d (review 5, the home battery developed further): the size
  // question, the half-hour estimate on Today, its explanation, the
  // run "uit je batterij" and the overview's "Batterij" line.
  String get accuGrootteVraag;
  String get accuWeetNiet;
  String get accuZonderGrootte;
  /// One-time hint when a home battery is chosen without its size.
  String get accuHint;
  String get accuBruikbaar;
  String get accuRendement;
  String get accuVermogen;
  /// [v]: the value the app counts with ("90 %", "2,5 kW").
  String accuStandaard(String v);
  String get accuStandVraag;
  String accuStand(int pct, String tijd);
  String get accuUitlegTitel;
  /// [rt]: round trip in percent; [avondKw], [nachtKw]: numbers.
  String accuUitleg(int rt, String avondKw, String nachtKw);
  String accuTot(String tijd);
  String get accuTotOchtend;
  /// The row of a run from the battery: "Wasdroger: vanavond uit je batterij, vanaf 19:00".
  String accuRij(String name, String tijd);
  /// For the car card: what the battery could give the car instead of the house at night.
  String accuAuto(String kwh);
  String accuWhyStartStand(String kwh);
  String accuWhyStartGisteren(String kwh);
  String get accuWhyStartLeeg;
  String accuWhySpec(String kwh, int pct, String kw);
  String accuWhyLaden(String kwh);
  String accuWhyHuis(String kwh);
  String accuWhyRun(String name, String kwh);
  /// The overview's "Batterij" line per week or month.
  String accuOverzicht(String kwh);
  // r5-b (review 5: §3.1 §3.3 §3.9 §2.10 §2.19 §3.7 §5.6)
  /// The skip menu: under "Vandaag niet", what it does.
  String get vandaagNietUitleg;
  /// The skip menu: under "Al gedaan", that it is never counted.
  String get alGedaanUitleg;
  /// Menu item on a price-plan row (no sun involved): it ran already.
  String get alGedaan;
  /// A price-plan row after "Al gedaan".
  String get alGedaanNietGeteld;
  /// Price plan (§2.10): the appliance does not fit outside the quiet hours.
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true});
  /// Price plan: nobody home to switch it on.
  String prijsNietNiemand(String naam, {bool isToday = true});
  /// Price plan: by hand / someone home only between [van] and [tot].
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true});
  /// Price plan: no moment outside the dear hours.
  String prijsNietDuur(String naam, {bool isToday = true});
  /// The car on 3 phases: too little sun; [kw] the minimum ("4,1 kW").
  String autoTeWeinig3Fasen(String kw, {bool isToday = true});
  /// The car on 1 phase would fit from [van] to [tot].
  String autoOp1Fase(String van, String tot);
  /// The widget's time column: "klaar 11:40".
  String widgetKlaar(String tijd);
  /// The first-week card's second line, [kop] "Ongeveer € 10–70 per jaar".
  String eersteWeekBedrag(String kop);
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8): the card when the
  // trial starts on its first usable day, quiet hours with the evening
  // message and the car, the heat pump's group and its line on Today.
  String get proefBegonnenTitel;
  /// [pad]: where the setting is that started the trial.
  String proefBegonnenTekst(int dagen, int proberen, String pad);
  String avondNachtStil(String van, String tot);
  String avondNachtBuitenStil(String van, String tot);
  String get stilleUrenAuto;
  String get autoBoilerWarmtepompTitel;
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true});
  // r5-c (review 5 §2.4 §2.15 §3.4 §3.5 §4.6 §7): household per house,
  // shared "Al gedaan", one pause, the houses, "Je gegevens".
  String get huisAnderHuisAan;
  String huisKoppelingHuis(String naam);
  String get huisAlleenZon;
  String huisInstellingenVanTelefoon(int n);

  /// The take-over button, named by the housemate's phone name.
  String huisInstellingenVanNaam(String name);
  String get huisgenootVeranderd;
  /// 25.15.1: on the card, what differs on this phone without the
  /// housemate having changed it; taking over replaces it too.
  String huisgenootEigenAnders(String wat);
  String get huisgenootBekijken;
  String get pauzeSamenTitel;
  String get pauzeSamenUitleg;
  String get pauzeOokPlan;
  String get huisToevoegenNog;
  String get jeGegevens;
  String titelMetHuis(String titel, String huis);
  // r4-pub (review 4 #57): the link to the public maths repository.
  String get rekenregelsOpenbaar;
  // r4-p (review 4 #54 #55): houses ("Huizen") and the home battery
  // estimate for the evening.
  String get huizenTitel;
  String get huisToevoegen;
  String get huisToevoegenUitleg;
  String get huisToevoegenKnop;
  String get huisNaamDit;
  String get huisNaamNieuw;
  String get huisNaamThuis;
  String get huisNaamVakantie;
  String get huisNieuwStart;
  /// Review 17.1.1: switching or adding a house did not work; [name] is
  /// the house still in use.
  String huisWisselMislukt(String name);
  String huisWisselVraag(String name);
  String get huisWisselen;
  String get huisInGebruik;
  String get huisHernoemen;
  String get huisVerwijderen;
  String huisVerwijderVraag(String name);
  /// 17.8.1: the label of the menu button of one house ([naam]).
  String huisOpties(String naam);
  String get huisAppBreed;
  String batterijAvond(String kwh);
  String get batterijWhyTitel;
  String get batterijWhyRendement;
  String get batterijWhyOnzeker;
  // r4-m5 (review 4 #45 #49 #50): pool pump preset, the off-grid
  // generator and the level in volt, "Toevoegen aan agenda", the runs as
  // CSV, the tip jar (behind kTipJar).
  String get voorbeeldZwembadpomp;
  String get ogGeneratorKnop;
  /// "Ik laat de generator 2 uur draaien (1,5 kW)." [duur] from [duurKort],
  /// [kw] a number.
  String ogGeneratorZin(String duur, String kw);
  String get ogGeneratorUren;
  String get ogGeneratorKw;
  /// [kwh]: hours times kW, a number.
  String ogGeneratorUitleg(String kwh);
  /// On the battery card and in "Zo rekenen we": "Generator: +3 kWh".
  String ogGenerator(String kwh);
  String get ogInProcent;
  String get ogInVolt;
  String get ogVoltUitleg;
  String get inAgenda;
  /// The calendar entry's title; [apparaat] the appliance's name.
  String agendaTitel(String apparaat);
  String get agendaMislukt;
  String get csvKnop;
  /// The tip explanation (owner, 22 December 2026): what a tip pays for
  /// (servers for weather, prices and sharing with housemates; the cost of
  /// developing, such as GitHub), and that it unlocks nothing.
  String get fooiUitleg;
  /// A tip button (the small tip, also with a quantity, and the big one);
  /// [prijs] as the store shows it, or the total of the tips.
  String fooiKnop(String prijs);
  String get fooiDank;
  /// Screen reader label of the tip stepper's minus button.
  String get fooiMinder;
  /// Screen reader label of the tip stepper's plus button.
  String get fooiMeer;
  /// Screen reader label of the tip stepper's number.
  String get fooiAantal;
  /// Android, under the tip button: Google Play's own sheet asks how many.
  String get fooiAantalInPlay;
  // r4-m3 (review 4, #44 #41 #51): own price formula for hourly prices,
  // export per year (NL), balcony trial, price map.
  String get allInTitel;
  String get allInUitleg;
  String get allInBelasting;
  String get allInOpslag;
  String get allInBtw;
  /// [beurs]: an example exchange price; [prijs]: what it becomes.
  String allInVoorbeeld(String beurs, String prijs);
  /// [bedrag]: an approximate amount ("± € 0,08").
  String beurtKost(String bedrag);
  String get vergelijkFormule;
  /// [uren]: how many hours the average is over.
  String vergelijkFormuleUitleg(int uren);
  String get voorproefTitel;
  String get voorproefVeld;
  String voorproefTekst(String kwh);
  /// [n] runs a week on the own sun, [kwh] less exported a year.
  String voorproefMinder(int n, String kwh);
  String get voorproefStaffels;
  String balkonTitel(int watt);
  String get balkonUitleg;
  String get balkonRechtop;
  String get balkonSchuin;
  String balkonJaar(String kwh);
  String balkonVandaag(String kwh);
  /// Under the yearly figure of the balcony trial: only own use saves.
  String get balkonZelfGebruik;
  String get balkonNietOpgeslagen;
  String get stroomkaartTitel;
  /// [goedkoop], [duur]: the cheap and dear stretches ("02:00–05:00").
  String stroomkaartSem(String goedkoop, String duur);
  String stroomkaartBereik(String laag, String hoog);
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  String get weekroosterTitel;
  String get weekroosterUitleg;
  String get weekroosterThuis;
  String get weekroosterWegWisselt;
  String weekroosterWegTot(String tijd);
  String get weekroosterGelijk;
  String get huisInstellingenOvernemen;
  String get huisInstellingenVraag;
  String get huisInstellingenUitleg;
  String get huisInstellingenKnop;
  String get huisInstellingenKlaar;
  String get huisInstellingenFout;
  String get huisInstellingenDelen;
  String get huisInstellingenDelenAan;
  String wegVanTot(String van, String tot);
  String wegVandaag(String tot, {required bool offGrid});
  String get wegTerug;
  String get wegWidget;
  /// The widget the evening before the first day away.
  String get wegWidgetMorgen;
  // r4-m2 (review 4, owner 9 Nov, #35, #43): roof parts with their own
  // tilt, the heat pump for heating as an estimate, the evening message
  // without panels about a cheap night.
  /// A roof type: panels lying (almost) flat.
  String get dakPlatLiggend;
  /// Button under a flat roof part: split it into an east and a west part.
  String get dakOostWest;
  String get warmtepompVraag;
  /// [kw]: a number ("1,5").
  String warmtepompKw(String kw);
  String get warmtepompInfo;
  /// The evening message without panels: "Vannacht goedkoop: 02:00–05:00".
  String prijsVannachtTitel(String venster);
  /// The evening switch without panels: a message about a cheap night.
  String get avondmeldingNacht;
  // end r4-m2
  // r4-s (review 4, #19 #26): the privacy screen in three headings
  // with bullets, "Beloftes die je kunt controleren", and "Help SunMoment
  // verbeteren" in Feedback en hulp (feedback/help_improve.dart).
  String get privacyKopVerstuurt;
  String get privacyKopWeer;
  String get privacyKopHuisgenoten;
  /// 2–3 short bullets under each heading; the full text stays in
  /// [privacyTekst] ("Alles lezen").
  List<String> get privacyPuntenVerstuurt;
  List<String> get privacyPuntenWeer;
  List<String> get privacyPuntenHuisgenoten;
  String get privacyAllesLezen;
  String get beloftesKop;
  String get belofteAccount;
  String get belofteAccountCheck;
  String get belofteTracking;
  /// [online]: the title of the request list ([onlineTitel]).
  String belofteTrackingCheck(String online);
  String get belofteData;
  /// [waar]: where the move file is made ("Instellingen › Naar een nieuwe
  /// telefoon").
  String belofteDataCheck(String waar);
  String get belofteSom;
  String get belofteSomCheck;
  String get belofteOnafhankelijk;
  String get belofteOnafhankelijkCheck;
  String get helpVerbeterenTitel;
  String get helpVerbeterenKort;
  String get helpVerbeterenUitleg;
  // end r4-s
  // r4-n (review 4, #11): one way to write numbers. Every estimate, kWh
  // amount and percentage goes through these, so each language writes
  // them its own way (internal notes, "Getallen"). Money:
  // [money]; time windows: windowText (body, "09:00–16:00") and
  // heroWindowText (the day's card, "09:00 – 16:00").
  /// What goes before an estimate: "± " (Dutch), "about " (English),
  /// "ca. " (German), "約" (Japanese). A space in it is a no-break
  /// space, so a line never ends in it.
  String get approxPrefix => '±\u00A0';
  /// An estimate: "± 22 kWh", "about 22 kWh", "約22 kWh".
  String approx(Object value) => '$approxPrefix$value';
  /// [approx] at the start of a line: "About 22 kWh", "Ca. 2× pro Woche".
  String approxStart(Object value) {
    return capitalFirst(approx(value));
  }

  /// [t] with its first letter as a capital, the way this language does
  /// it: Turkish makes "i" "İ" (dotted), not "I".
  String capitalFirst(String t) {
    if (t.isEmpty) return t;
    final first = String.fromCharCode(t.runes.first);
    return first.toUpperCase() + t.substring(first.length);
  }
  /// "22 kWh", with a no-break space.
  String withKwh(Object n) => '$n\u00A0kWh';
  /// "± 22 kWh", "about 22 kWh".
  String approxKwh(Object n) => approx(withKwh(n));
  /// A percentage the way this language writes it: "94%" (Dutch,
  /// English), "94 %" (German, French: no-break space), "%94" (Turkish).
  String percent(Object n) => '$n%';
  /// "± 94%", "about 94%", "ca. 94 %".
  String approxPercent(Object n) => approx(percent(n));
  /// [decimal] without a decimal part that is zero: "2" for 2.0,
  /// "1,6" for 1.6 ("Scheelt ± 2 kWh per keer", not "2,0").
  String decimalShort(double v, {int digits = 1}) {
    final t = decimal(v, digits: digits);
    return t.replaceFirst(RegExp(r'[.,٫]0+$'), '');
  }
  // r4-b1 (review-4 #2, #27, #30, #55): nothing to lock without panels
  // and with one price; "Past je contract bij je?" for one price and
  // hourly prices; the paywall's human line; yearly price question; rule
  // check date; home battery.
  String get gratisVoorJouTitel;
  /// [zelf]: on iPhone the trial is started by the person (update 4,
  /// u4money), never by itself.
  String gratisVoorJou(int dagen, {bool zelf = false});
  String get koopMens;
  String get vergelijkEenUitleg;
  String vergelijkJouwPrijs(String prijs);
  String get vergelijkGoedkoop;
  String get vergelijkDuur;
  String get vergelijkEigenPrijsNodig;
  String get vergelijkEenAltijd;
  String get vergelijkUrenAltijd;
  /// [procent]: whole percent (1..99).
  String vergelijkDrempel(int procent);
  String get vergelijkUurUitleg;
  String get vergelijkGemiddeld;
  String get vergelijkVast;
  String vergelijkUurGoedkoper(String verschil);
  String vergelijkVastGoedkoper(String verschil);
  String get vergelijkGelijk;
  String get vergelijkZonderPrijzen;
  String get vergelijkGrens;
  String get prijzenVeranderdTitel;
  String get prijzenVeranderdTekst;
  String get prijzenNakijken;
  String get prijzenKloppen;
  /// "Regels … nagekeken op 2 nov. 2026": [d] is the day of the check.
  String regelsNagekeken(DateTime d);
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  String get stroomEnPrijs;
  String get zonnepanelenGeen;
  String get geenAuto;
  /// "Auto: 1 fase, 16 A" ([phases] is 1 or 3).
  String autoKort(int phases, int amps);
  /// Ronde 8 (AF23): the summary of the car and boiler group with a
  /// second car: "2 auto's".
  String get tweeAutos;
  String get kwhPerBeurtVraag;
  /// [v]: the app's own figure, "0,65 kWh".
  String kwhStandaard(String v);
  String get drogerSoortVraag;
  String get drogerCondens;
  String get drogerWarmtepomp;
  /// [kwh]: "1,0 kWh", an estimate (Settings.heatPumpDryerKwh).
  String drogerWarmtepompSchatting(String kwh);
  String get stilleUrenUitleg;
  String get stilleUrenVan;
  String get stilleUrenTot;
  /// Title of the own awake hours (kOwnAwakeHours, Settings.setAwake).
  String get wakkerUrenTitel;
  /// Switch of the second quiet block (kSecondQuietBlock), a midday rest.
  String get stilleUren2Titel;
  String get resetTitel;
  /// [groep]: the Settings group of the setting put back, or null.
  String resetTekst(String? groep);
  // r4-c (review 4, nr. 3): after a crash, one calm card on Today that
  // opens the feedback screen with the error list (feedback/crash_report.dart).
  String get crashKaartTitel;
  String get crashKaartTekst;
  String get crashKaartKnop;
  // end r4-c
  // r4-a1 (review 4, items 1 and 8): "Vandaag niet" / "Al gedaan (niet
  // op zon)" per run, and the dryer tomorrow.
  /// Menu item and row text: this run is left alone today.
  String get vandaagNiet;

  /// "Vandaag niet" on a message with more than one run: one tap skips
  /// them all, and the label says so.
  String get vandaagNietAlle;
  /// Menu item: the run happened already, outside the sun (not counted).
  String get alGedaanNietOpZon;
  /// Row text after "Al gedaan (niet op zon)": says it does not count.
  String get alGedaanTeltNiet;
  /// Tooltip / screen reader label of the menu with both choices.
  String runKeuzes(String naam);
  /// The dryer does not fit in today's sun; tomorrow's plan starts it at
  /// [tijd] (a clock time).
  String drogerMorgen(String tijd);
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25): the ask cards, the winter
  // notification card, the next day with sun, missed morning messages.
  /// The notification card on a grey winter day: the Sunday message.
  String get meldingWinterSub;
  /// The notification card with "evening" chosen.
  String get meldingAvondSub;
  /// Today: the morning message did not come on [n] recent days.
  String meldingGemist(int n);
  /// The (i) by "Komende dagen" that holds the bar legend.
  String get balkUitlegKnop;
  // end r4-a2
  // Without panels and with one price all day: the sun and the
  // temperature (ui/today/sky_card.dart). Only the weather: never a
  // saving, never dry weather (the forecast has no rain).
  String get zonEnTemperatuur;
  /// "Vandaag vooral zon tussen 11:00 en 15:00." ([from], [to]: clock
  /// times on the town's clock).
  String zonVooral(String from, String to, {required bool isToday});
  String zonWeinig({required bool isToday});
  /// "Het wordt tot 8 °C." (the day's highest temperature).
  String wordtTot(int graden, {bool fahrenheit = false});
  /// "tot 8 °C": a day of the strip, read aloud.
  String tempTot(int graden, {bool fahrenheit = false});
  /// Sun and warmth help when the washing hangs outside; rain unknown.
  String get wasBuiten;
  /// "Zo rekenen we" since the start: one year's kWh at that year's
  /// value ([som] is "10 kWh × €0,12 = €1,20").
  String somInJaar(int jaar, String som);
  // top10-b: "Naar een nieuwe telefoon" (data/phone_move.dart), shade on
  // the roof (Settings → je dak), the car in the cheap hours
  // (core/ev_charge.dart).
  String get verhuisKort;
  String get verhuisUitleg;
  String get verhuisBewaren;
  String get verhuisOpenen;
  String get verhuisVervangVraag;
  /// [datum]: when the file was made, or null when it does not say.
  String verhuisVervangUitleg(String? datum);
  /// Ronde 8 (AI23): before reading a move file in on a phone linked to a
  /// household: the housemates notice, this phone's runs are replaced.
  String get verhuisHuisgenoten;
  /// 17.1.1: before "Bestand openen" on a phone with more houses: only
  /// the house in use ([naam]) is replaced.
  String verhuisAlleenHuis(String naam);
  /// 17.17.1: the file's other houses ([namen], joined) are not added on
  /// a phone with more houses.
  String verhuisHuizenNietMee(String namen);
  /// 17.17.1: the file's other houses ([namen], joined) are added next to
  /// the house of a phone with one house.
  String verhuisHuizenErbij(String namen);
  String get verhuisOverzetten;
  String get verhuisKlaar;
  String get verhuisFoutGeenBestand;
  String get verhuisFoutNieuwer;
  String get verhuisFoutKapot;
  String get verhuisGeenDeelscherm;
  /// 17.17.2: after sharing the move file, when the other houses could
  /// not be put in it.
  String get verhuisHuizenOntbreken;
  /// The share sheet's subject.
  String get verhuisOnderwerp;
  /// A line inside the file, for whoever opens it.
  String get verhuisNotitie;
  /// The link on the first screen of the introduction.
  String get verhuisStart;
  /// [balkon]: only a balcony set, no roof (the shade is the set's own).
  String schaduwVraag({bool balkon = false});
  String get schaduwUitleg;
  String get schaduwTot;
  String get schaduwVanaf;
  String get schaduwGeen;
  String get autoKlaarVraag;
  /// A current as a screen reader says it ("16 amperes", not "16 A").
  String ampSpoken(int amps);
  /// An energy as a screen reader says it ("20 kilowatt hours").
  String kwhSpoken(int kwh);
  String get autoKwhVraag;
  String get autoKwhUitleg;
  String get autoKwhWeetNiet;
  /// [kEvKwhFreeInput]: the chip that opens a free kWh field.
  String get autoKwhAnders;
  /// The window to charge in; [kwh] when the user said how much.
  String autoGoedkoop(String from, String to, {String? kwh});
  /// Every hour until the car must be full costs the same low price (a
  /// weekend that is cheap all day).
  String autoGoedkoopHeleTijd(String to);
  /// [autoGoedkoop] with fixed cheap hours too short for [kwh]: part of
  /// the window lies in the dear hours.
  String autoGoedkoopTeKort(String from, String to, String kwh);
  /// Less time until the car must be full than [kwh] needs.
  String autoTeKort(String from, String to, String kwh);
  /// After [autoTeKort]: about [fits] kWh does fit in the time left, and
  /// a later hour or a higher current gives more.
  String autoTeKortPast(String fits, String waar);
  String get autoZelfZetten;
  String get autoTijdMaaktNietUit;
  String get autoPrijzenNogNiet;
  // top10-c: "Deze zin klopt niet" in the feedback, the month card as a
  // picture, and the open ideas of ux-review-3-2026-11.md.
  String get feedbackZin;
  String get feedbackZinUitleg;
  String get feedbackZinSjabloon;
  String get maandDelenTip;
  String get deelPlaatjeUitleg;
  String get deelOpPlay;
  String get deelInAppStore;
  String get weerdataKortZonder;
  String ogKrapVanaf(int weekday);
  String ogWachtNietDag(int weekday, int dag);
  String somNietGoedkoper(String at, String normal);
  // end top10-c
  // top10-a: winter card, grid hint, "Wat is er nieuw" and the list of
  // network requests (brainstorm-2-2026-11.md §4.1-4.4).

  /// Title of the winter card (ui/top10_cards.dart).
  String get winterTitel;

  /// The winter card: little sun until about [maand] (1..12), from the
  /// app's own model (core/season.dart).
  String winterTekst(int maand, {bool balkon = false});

  /// Netherlands only, with an official source (core/grid_peak.dart):
  /// avoid switching appliances on between [van] and [tot] (clock times).
  String netTip(String van, String tot);

  /// The source under [netTip].
  String get netTipBron;
  String get opentInBrowser;

  /// The card shown once after an update (data/whats_new.dart).
  String get nieuwTitel;
  String get nieuwTekst;

  /// "Wat deed de app online?" (ui/net_log_screen.dart, data/net_log.dart).
  String get onlineTitel;
  String get onlineUitleg;
  String get onlineLeeg;
  /// Verbeteringen E (E13, owner): the action that empties the online log.
  String get onlineWissen;
  /// E10: services read every minute keep only their last 10 lines in the log.
  String get onlineVaakGelezen;

  /// Which service a request went to.
  String get onlineWeerBestanden;
  String get onlineWeerBrightSky;
  String get onlinePrijzen;
  String get onlineNettarief;
  String get onlineHuis;

  /// What a request sent about the user, in general terms.
  String get onlineStuurtGebied;
  String get onlineStuurtPlaats;
  String get onlineStuurtZone;
  String get onlineStuurtNetbedrijf;
  String get onlineStuurtNiets;
  String get onlineStuurtHuis;

  /// How a request went.
  String get onlineGelukt;
  String get onlineNietNieuw;
  String get onlineMislukt;
  // end top10-a
  // terugleverkosten: feed-in costs in "Je stroomprijs" (the Netherlands
  // only for now; internal notes §4.4).
  /// The field's label and question.
  String get tariefKostenKort;
  String get tariefKostenVraag;


  /// More than the price: probably typed in cents ("Bedoel je 0,06?").
  String tariefKostenBedoelJe(String amount);


  /// While it nets: with feed-in costs what a kWh used at home saves;
  /// without them (the Netherlands before 2027) where to enter them.
  String tariefSaldeertKosten(String cost);
  String get tariefSaldeertVraag;

  /// Under the fields: worth [now] while it nets, [later] from [fromYear].
  String besparingEigenKosten(String now, String later, int fromYear);

  /// "Zo rekenen we": the own tariff with feed-in costs, and while it
  /// nets; the source of the amount.
  String somEigenTariefKosten(
      String prijs, String terug, String kosten, String verschil);
  String somSalderenKosten(String kosten);
  String get bronTerugleverkosten;

  // "Waarom dit moment?" and "Zo rekenen we" (internal notes
  // iedereen-besparen.md §0b; ui/why_sheet.dart). Every figure comes from
  // the app's own calculation for that day.

  /// The small text button under an advice.
  String get waarom;

  /// The sheet's title for one run.
  String get waaromMoment;

  /// What a screen reader says for [waarom] on the run of [naam].
  String waaromVan(String naam);

  /// The sheet's title behind a saving, and the (i)'s tooltip.
  String get zoRekenenWe;

  /// Heading above the sources in the sheet.
  String get bronnenKop;
  /// Screen-reader hint of the weather source on Today.
  String get weerBronHint;

  /// The button to Privacy & bronnen.
  String get alleBronnen;


  /// The same run at an ordinary moment ([van]–[tot]): its share.
  String waaromGewoon(String kwh, int pct, String van, String tot);


  /// The rule for the first start: the half hour the sun covers best.
  String get regelBesteStart;

  /// The dryer waits for the washing machine.
  String get regelNaWas;

  /// Planned after the window: the sun still covers [pct]% (at least [min]%).
  String regelNaVenster(int pct, int min);

  /// Runs never heat together.
  String get regelNaElkaar;

  /// The timer reaches [uren] ahead; this moment is within.
  String regelTimerPast(String uren);

  /// The timer reaches [uren] ahead; set it from [tijd].
  String regelTimerVanaf(String uren, String tijd);

  /// What the user said about someone at home in the daytime.
  String regelThuis({required bool thuis});

  /// The run is done when the user comes home at [tijd].
  String regelThuiskomst(String tijd);

  /// Off-grid: only what battery and inverter can take.
  String get regelOffGrid;

  /// An estimate from the forecast of [tijd].
  String waaromSchatting(String tijd);

  /// Too little sun: the window would gain [kwh], below [grens].
  String waaromTeWeinig(String kwh, String grens);

  /// "Bewaar de was": [dag] gives [kwhDag], today/tomorrow [kwhNu]; at
  /// least [grens] more.
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
      {required bool isToday});

  /// The own tariff: price, export, their difference.
  String somEigenTarief(String prijs, String terug, String verschil);

  /// The country's estimate: the range, and the low end used.
  String somSchatting(String bereik, String laag);

  /// Where the country's estimate comes from.
  String get bronSchatting;

  /// What a sun saving does not count.
  String get somNietGeteld;

  /// Only marked runs count ([aan], [timer]: the buttons' words).
  String somAlleenGemarkeerd(String aan, String timer);

  /// [n] runs with [kwh] extra own sun in all.
  String somBeurten(int n, String kwh);

  /// The price of an ordinary moment ([van]–[tot]).
  String somGewoonMoment(String van, String tot, String prijs);

  /// The price over the own habit's hours.
  String somGewoonte(String uren, String prijs);

  /// What the run of [naam] pays at its planned moment.
  String somOpMoment(String naam, String prijs);

  /// The prices are the user's own.
  String get somPrijzenEigen;

  /// The prices come with the preset hours ([bron]).
  String somPrijzenVast(String bron);

  /// Hourly prices: during the run and at an ordinary moment.
  /// Our own price estimate ([kPriceEstimate]): the estimate's chance of a
  /// negative price is 50% or more ([kEstimateNegativeChance]) from [van]
  /// to [tot]. Says "kans op een negatieve prijs" and that it is an
  /// estimate, never that the price IS below zero.
  String prijsKansNegatief(String van, String tot, {required bool isToday});

  /// [prijsKansNegatief] for a stretch that is going on now, until [tot].
  String prijsKansNegatiefNu(String tot);

  /// [prijsNegatiefZon] for our own estimate: in the sun window there is a
  /// chance of a negative price, so feeding in may cost money.
  String prijsKansNegatiefZon(String van, String tot);

  /// [beursBeurt] for our own estimate: the estimated price of the run
  /// with its 80% band ([lo]..[hi], "waarschijnlijk tussen"), and that it
  /// is an estimate, not the exchange price.
  String schattingBeurt(
      String prijs, String lo, String hi, String gewoon, String van, String tot);

  String beursBeurt(String prijs, String gewoon, String van, String tot);

  /// What the exchange price leaves out ([net]: the grid tariff is in).
  String beursZonder({required bool net});

  /// Hand-started runs and the dryer only while awake.
  String regelWakker(String van, String tot);

  /// The cheapest moment that can still be made.
  String get regelGoedkoopst;

  /// How a cheap-hours run was counted.
  String get somGoedkoopBeurt;

  /// How a tip was counted.
  String get somTip;

  /// The contract check: with the own hours ([som]: the sum).
  String somMetUren(String som);

  /// The contract check: with one price.
  String somMetEenPrijs(String som);

  /// The own-sun part of a total.
  String somOpZon(String som);

  /// The cheap hours and tips part of a total.
  String somGoedkoopTips(String geld);

  /// Off-grid day: sun, fixed use, planned runs.
  String ogSom(String zon, String vast, String beurten);

  /// Off-grid day: the battery at its start and end.
  String ogSomBatterij(String begin, String eind);

  /// What "tight" means ([reserve]: the reserve in kWh).
  String ogSomKrap(String reserve);

  /// The setup's first line "Nederland · Nederlands": the button that
  /// opens the language and country fields.
  String get taalLandWijzig;

  /// Settings → Help: a security problem goes to the support mail
  /// (Cyber Resilience Act; internal notes, M6).
  String get beveiligingMail;

  /// The button of the notification question on Today.
  String get meldingAanzetten;

  /// "Goedkoper op vaste uren" without the hours yet (flow review,
  /// internal notes): the plan counts with one price.
  String get urenOntbreken;

  /// The chosen tariff [naam] no longer holds or was not reviewed in time
  /// (an old version of the app): why its cheap hours do not count.
  String urenVerlopen(String naam);

  /// The button on Today to those hours.
  String get urenKiezen;

  /// Hourly prices, none for the day shown yet (never "the time does not
  /// matter").
  String get uurprijzenNogNiet;

  /// A run planned after the sunny window (core/day_plan.dart,
  /// [DayPlan.afterSun]): "Dekt ± 70% met zon." [pct] in tens of percent.
  String dektMetZon(int pct);

  /// The same for the widget, short: "± 70% zon".
  String dektKort(int pct);

  /// A cheapest moment tomorrow (the evening plan on hourly prices):
  /// "morgen 13:00–14:50".
  String morgenTijd(String tijd);

  /// "Start morgen rond 13:00": a cheap run tomorrow, on today's card.
  String startMorgenRond(String tijd);

  /// Denmark: the grid company lies in another price zone than the town
  /// ([oost]: the grid company in East Denmark, DK2).
  String netbedrijfAndereZone({required bool oost});

  /// The widget's line on a day the panels give too little
  /// ([DayPlan.tooLittleSun]): the first sentence of [teWeinigZon],
  /// without the day (two short lines; the widget shows it the evening
  /// before and on the day).
  String get teWeinigZonKort;
  /// Housemates, above the buttons to link ([kAgeSignal]): someone under
  /// 16 asks a parent first.
  String get huisOnder16;
  /// Housemates: under the pairing code's QR code.
  String get huisQrUitleg;
  /// Read aloud for the QR code.
  String get huisQrLabel;
  /// Button: scan the other phone's QR code with the camera.
  String get huisScan;
  /// On the camera screen.
  String get huisScanUitleg;
  /// No camera, or no permission for it.
  String get huisGeenCamera;
  /// Tap target next to the first kWh on a screen.
  String get kwhWatIs;
  /// What kWh means, with the app's own kWh for one washing machine run
  /// ([kWasherRunKwh]).
  String kwhUitleg(String wasKwh);
  /// Legend for the sun bars under the coming days.
  String get zonBalkUitleg;
  /// The morning message's line in Today's own words: "Wasmachine: Zet de
  /// timer op 2 uur. Klaar rond 11:40." ([daarna] may be empty).
  String ochtendRegel(String name, String doen, String daarna);
  /// Too little sun for the appliances today ([DayPlan.tooLittleSun]):
  /// one honest line instead of a sunny window (a balcony set on a mixed
  /// day). Product decision of 6 November 2026.
  String teWeinigZon({required bool isToday});
  /// The overview: what the money of the own sun is compared with (only the
  /// extra own sun over an ordinary moment, 07:00–22:00).
  String get zonVergelijk;
  /// The notification check where the morning message is not the (only)
  /// daily one ("De avond ervoor", "Op het moment zelf", only "Nu
  /// goedkoop"): the next message waits, or none does.
  String get checkMeldingKlaar;
  String get checkMeldingGeen;
  /// The notification check without panels: why no morning message is
  /// planned (no cheap moment left, or not a day of the rhythm), instead
  /// of the sunny-days reason of [checkGepland].
  String get checkGeplandGeenPanelen;
  /// The first sentence of [proefStartUitleg] alone: without panels
  /// nothing stays free after the trial (iOS trial offer).
  String proefStartKort(int dagen);
  /// The place step's title without panels ("Waar liggen je panelen?" with).
  String get plaatsVraag;
  /// The appliances question without panels (stap3Titel speaks of the sun).
  String get apparatenVraag;
  /// The setup's notification switch without panels (morning message with
  /// the cheap hours; only where the time matters for the price).
  String get meldingGoedkoop;
  /// Settings summary of "Off-grid en batterij" for a home on the grid.
  String get ogOpHetNet;
  /// koopOok without "also": without panels nothing stays free.
  String get koopGeeftJe;
  /// Denmark: the search in the grid company list found nothing.
  String get netbedrijfGeen;
  String goedkoopUitlegGewoonte(String uren);
  String planScheeltGewoonte(String money);
  /// Denmark: the grid company in Settings (a searchable list from the
  /// DataHub mirror; "Weet ik niet" keeps 17–21 as dear).
  String get netbedrijfVraag;
  String get netbedrijfHint;
  String get netbedrijfZoek;
  String get netbedrijfNietGeladen;
  /// "Past je contract bij je?" in the overview, about last month: what the
  /// logged runs cost with the own cheap hours and with one price
  /// ([beurten] is at least 3; amounts are money texts). Only for the
  /// washer, dishwasher and dryer. The Settings field for the one price
  /// to compare with.
  String get contractCheckTitel;
  /// Round C1 (A8): where "Past je contract bij je?" cannot count by
  /// design (free hours, Danish grid tariffs, cheap hours with hourly
  /// prices): one honest line instead of nothing. No amount.
  String get contractCheckKanNiet;
  String contractCheckTekst(int beurten, String eigen, String een);

  /// As [contractCheckTekst], when the contract changed during last month:
  /// the runs since that day ([sinds], a short date).
  String contractCheckTekstSinds(
      int beurten, String sinds, String eigen, String een);

  /// Fewer runs last month than the check needs ([nodig]).
  String contractCheckNogNiet(int beurten, int nodig);
  String get contractCheckPast;
  String get contractCheckNiet;
  String get contractCheckScope;
  String get prijsEenVergelijk;
  /// "Nu goedkoop" (Settings → Notifications, off by default): the switch,
  /// what it does, and the message ([apparaten] joined names, [tot] a
  /// clock time).
  String get nuGoedkoopSchakelaar;
  String get nuGoedkoopUitleg;
  String get nuGoedkoopTitel;
  String nuGoedkoopTekst(String apparaten, String tot);
  /// iOS (internal notes, 2b): Apple wants a trial of an app without
  /// subscription as a free purchase ("21-day Trial", App Review
  /// Guidelines 3.1.1). Before it starts, the app says how long it lasts,
  /// what closes after it ([proefStartDicht] + [koopPunten]) and what the
  /// full version costs ([proefStartPrijs], the App Store's price).
  String proefStartTitel(int dagen);
  String proefStartUitleg(int dagen);
  String get proefStartDicht;
  String proefStartPrijs(String prijs);
  String proefStartKnop(int dagen);
  String proefGestart(int dagen);
  /// Settings → Volledige versie on iOS: the trial is a fixed number of
  /// days (no usable-day extension there).
  String proefUitlegVast(int dagen);
  /// iOS variants of texts that name Android, Google or the Play Store:
  /// Apple does not allow names of other platforms or stores in the app
  /// (App Review Guidelines 2.3.10). Chosen by platform below
  /// ([winkelWegHier] and the others).
  String get winkelWegIos;
  String get geenAankoopIos;
  String checkAchtergrondOudIos(String tijd);
  String meldingNietGekomenIos(String tijd);
  String get hulpIntroIos;
  List<String> get hulpStappenIos;
  /// iOS: an app cannot put its widget on the Home Screen itself; this says
  /// how (instead of the "Widget toevoegen" button).
  String get widgetPinUitlegIos;
  /// iOS: a morning message set days ahead (the app cannot plan each
  /// morning in the background there), on a forecast that will be old by
  /// then: careful words, no times.
  String get vooruitTitel;
  String get vooruitTekst;

  bool get _apple => defaultTargetPlatform == TargetPlatform.iOS;
  String get winkelWegHier => _apple ? winkelWegIos : winkelWeg;
  String get geenAankoopHier => _apple ? geenAankoopIos : geenAankoop;
  String checkAchtergrondOudHier(String tijd) =>
      _apple ? checkAchtergrondOudIos(tijd) : checkAchtergrondOud(tijd);
  String meldingDagHier(DayNote n, String tijd) =>
      _apple && n == DayNote.heldBack
          ? meldingNietGekomenIos(tijd)
          : meldingDag(n, tijd);
  String get hulpIntroHier => _apple ? hulpIntroIos : hulpIntro;
  /// "De app verdient zich terug" (internal notes §7b):
  /// the trial's own result on the purchase card (runs and tips counted,
  /// kWh, money only when known), the runs still to go to the price, or
  /// that it is earned back already.
  String proefResultaat(int beurten, int tips, String kwh, String? geld);
  String terugverdienNog(int beurten, String prijs);
  String proefAlTerug(String prijs);
  /// The one card once the measured saving since the start reaches the
  /// price paid.
  String get terugverdiendTitel;
  String terugverdiendTekst(String bespaard, String prijs);
  /// One short explanation in the first week (dismissible).
  /// [timer] false: the button says "Aangezet" (the timer is not known
  /// yet, or no appliance has one): the hint names that button (u2fix).
  /// [knop] false: that button is not on the screen now (the plan for
  /// tomorrow, every run over, a grey day): the hint leaves it out
  /// (group P, round 4).
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true});
  /// The plan on the price outside the app (widget, morning message):
  /// "Vandaag goedkoop: 13:00–15:00" ([isToday] false: "Morgen …").
  String prijsGoedkoopTitel(String venster, {required bool isToday});
  /// The widget's big line when the price is the same at every hour.
  String get widgetTijdMaaktNietUit;
  /// Off-grid, on the widget: "Batterij vanavond ±60%".
  String widgetBatterij(int pct, {required bool isToday});
  /// Settings → Notifications without panels, when the time does not
  /// matter for the price: no message is sent.
  String get meldingenGeenTijd;
  /// The rhythm chip "every day" without panels (the plan on the price
  /// has no sunny days).
  String get ritmeElkeDag;
  /// Setup, the panels step: the one question, what "Weet ik niet" does
  /// ([panelen] is [panelenAantal]), and the fold with the rest.
  String get panelenOngeveer;
  String panelenGeschat(String panelen);
  String get meerDetails;
  /// Coming days: the day with the most sun, where no day is "beste".
  String get meesteZon;
  // Everyone saves (2 November 2026): no panels, every contract
  // (internal notes).
  /// "Heb je zonnepanelen?" (setup and Settings).
  String get panelenVraag;
  /// "Hoe betaal je je stroom?" and its four answers (the fourth is
  /// [tariefWeetNiet]).
  String get contractVraag;
  String get contractEen;
  String get contractVast;
  String get contractUur;
  /// How to tell from the bill (research §6), and the name on the bill
  /// where a source gives it.
  String get contractHint;
  String contractHintLand(String naam);
  /// Denmark: the grid tariff is dearer 17–21 whatever the contract.
  String get contractDk;
  /// "Elk uur een andere prijs" where the app has no hourly prices.
  String get contractUurGeen;
  /// The same where the app had hourly prices until 24 December 2026
  /// and may no longer use them (Energinet's day-ahead prices,
  /// [kEnerginetPrices] off): says they are gone for now, and why.
  String get contractUurGestopt;
  /// Fixed hours: the presets, own hours (from, to, weekend, a second
  /// block), the Dutch proposal, where the hours come from.
  String get welkeUren;
  String get eigenUren;
  String get goedkoopVan;
  String get goedkoopTot;
  String get weekendGoedkoop;
  String get extraBlok;
  /// kWeekendBlocks: the switch for own cheap hours on weekend days (a
  /// weekend that is only partly cheap); the days are under it.
  String get weekendEigenUren;
  /// kSeasonBlocks: the switch for other own cheap hours in some months
  /// (summer or winter hours), what it does, and the question above the
  /// twelve months.
  String get seizoenEigenUren;
  String get seizoenUitleg;
  String get seizoenMaanden;
  /// Round C1 (A6): under the season's own hours: hours without a month
  /// hold nowhere; on weekend days what was chosen for the weekend comes
  /// first ([Contract.bandAt]).
  String get seizoenGeenMaand;
  String get seizoenWeekendVoorrang;
  String get nlVoorstel;
  String bron(String b);
  String urenSamenvatting(String uren,
      {required bool weekend, required bool feestdagen, bool zondag = false});
  /// The optional prices per period.
  String get prijzenVraag;
  String get bandLaag;
  String get bandDal;
  String get bandMidden;

  /// "Waarom dit moment?": a run that begins outside the cheap hours and
  /// runs into them ([tijd]: "02:00–05:00").
  String waaromDeelsGoedkoop(String tijd);
  String get bandPiek;
  String bandNaam(Band b) => switch (b) {
        Band.low => bandLaag,
        Band.offPeak => bandDal,
        Band.mid => bandMidden,
        Band.peak => bandPiek,
      };
  String get prijsPerKwh;
  /// Today without panels: nothing cheap left, a cheap day, one price.
  String get geenGoedkoopMoment;
  String get heleDagGoedkoop;
  String get eenPrijs;
  /// The one figure under that plan without money, and the invitation.
  String dalKwh(String kwh);
  String get prijsUitnodiging;
  String get prijzenInvullen;
  /// Week card and overview: runs in the cheap hours, tips done, how it
  /// counts.
  String goedkoopWeek(int n);
  String tipsAantal(int n);
  String get goedkoopTitel;
  String get goedkoopUitleg;
  /// Saving without a time advantage (core/tips.dart).
  String get tipKop;
  String get tipWas30;
  String get tipWasEco;
  String get tipWasVol;
  String get tipVaatEco;
  String get tipVaatVol;
  String get tipVoorspoelen;
  String get tipLijn;
  String get tipWarmtepomp;
  String tipTekst(TipId t) => switch (t) {
        TipId.wash30 => tipWas30,
        // P056-3 (open findings, 30 Nov 2026): an eco program runs
        // longer; with a "klaar over" timer the start moves earlier.
        TipId.washEco => '$tipWasEco$zinTussen$ecoDuurtLanger',
        TipId.washFull => tipWasVol,
        TipId.dishEco => '$tipVaatEco$zinTussen$ecoDuurtLanger',
        TipId.dishFull => tipVaatVol,
        TipId.noPrerinse => tipVoorspoelen,
        TipId.lineDry => tipLijn,
        TipId.heatPumpDryer => tipWarmtepomp,
      };
  String tipScheelt(String x);
  String get doeIk;
  String get nietVoorMij;
  String get tipGeteld;
  /// Making a new pairing code (a new key): the button, the question
  /// before, its confirm button, and the note after.
  String get huisNieuweCode;
  String get huisNieuweCodeVraag;
  String get huisNieuweCodeKnop;
  String get huisNieuweCodeGemaakt;
  /// On a phone whose housemate made a new code: ask for it, enter below.
  String get huisVerhuisd;
  /// On a phone whose key did not come back with a restored backup (iOS:
  /// the key is not in the backup): link again.
  String get huisOpnieuwKoppelen;
  // "Melding komt niet?" per day (2 November 2026)
  /// One day's line: why the morning message did (not) come. [tijd] is
  /// its time for [DayNote.planned], [DayNote.sent], [DayNote.heldBack].
  String meldingDag(DayNote n, String tijd);
  /// Heading of those lines.
  String get meldingPerDag;
  /// The check finds nothing that stops the message.
  String get checkAllesGoed;
  /// Fix buttons: Android's notification page, its battery list, and the
  /// phone maker's page on dontkillmyapp.com.
  String get fixMeldingen;
  String get fixBatterij;
  String fixUitleg(String merk);
  /// About how many kWh of the own sun runs use ("± 1,6 kWh stroom van
  /// je eigen panelen"): under the plan when no amount is known, and in
  /// the overview.
  String zonKwh(String kwh);
  /// Under the plan where the amount is known: that one figure.
  String planScheelt(String money);
  /// The savings overview (a tap on the week or month card) and its
  /// three periods.
  String get overzichtTitel;
  String get dezeWeek;
  String get dezeMaand;
  String get sindsBegin;
  /// While the household nets: what the same kWh are worth once that ends
  /// ([year]).
  String waardVanaf(String money, int year);
  /// How the overview counts, in one line; [geld]: money too.
  String overzichtUitleg({required bool geld});
  /// With housemates: week and month count everyone, "since you started"
  /// only this phone's runs.
  String get overzichtSamen;
  /// Settings → Help: the terms of use on the privacy site.
  String get voorwaarden;
  /// On the purchase card, above the buy button: money back within 14
  /// days (owner, 13 November 2026; the right of withdrawal stays). How:
  /// Followed by [geldTerugAndroid] (on iPhone [geldTerugIos] instead).
  String get koopGeldTerug;
  // Off-grid (1 November 2026, core/off_grid.dart): kWh and battery
  // percent, never money.
  String get ogVraag;
  String get ogVraagUitleg;
  String get ogTitel;
  String ogKort(String kwh, int pct);
  String get ogBatterijKwh;
  String get ogBatterijKwhHint;
  String get ogSoort;
  String get ogLithium;
  String get ogLood;
  String ogBruikbaar(int pct);
  String get ogBruikbaarUitleg;
  String get ogVerbruik;
  String get ogVerbruikUitleg;
  String get ogSchatten;
  String ogApparaat(int n);
  String get ogWatt;
  String get ogUren;
  String ogSchatting(String kwh);
  String get ogOmvormer;
  String get ogOmvormerUitleg;
  String get ogWaarschuw;
  String get ogKaartTitel;
  String ogNu(int pct);
  String ogAvond(int pct, {required bool isToday});
  String ogOver(String kwh, {required bool isToday});
  String ogGenoeg({required bool isToday});
  String ogTekort({required bool isToday});
  String ogGrijsVanaf(int weekday);
  String get ogGeschat;
  String get ogStandKnop;
  String get ogStandVraag;
  String get ogStandUitleg;
  String ogPastNiet(String names, {required bool isToday});
  String ogTeZwaar(String names);

  /// Under [ogTeZwaar] and [ogPastNiet] for a washing machine: what does
  /// work on a small inverter or battery.
  String get ogKoudeWas;
  String get ogMeldingTitel;
  String ogMeldingTekst(int pct, {required bool empty});
  // The tight-day warning when the battery runs empty at a known hour
  // ([BudgetDay.emptyHour]): ogMeldingTekst(empty: true) with the time.
  String ogMeldingLeegOm(String tijd);

  // Dynamic contract (exchange prices, core/price_advice.dart). Never an
  // amount: only which hours are cheap or expensive.

  /// The title of the price card on Today.
  String get prijsKop;

  /// The cheapest moment for [names] on a grey day, or for appliances that
  /// do not fit in the sun; [venster] "13:00–14:50". [nacht]: it starts
  /// after midnight.
  String prijsGoedkoopst(String names, String venster, {required bool nacht});

  /// An expensive stretch still to come ([venster] "18:00–22:00").
  String prijsDuur(String venster, {required bool isToday});

  /// The exchange price below zero from [van] to [tot] (clock times), or
  /// now until [tot].
  String prijsNegatief(String van, String tot, {required bool isToday});
  String prijsNegatiefNu(String tot);

  /// The source line on the privacy screen (CC BY 4.0 asks for it).
  String get prijsBron;

  /// The source line for Australia's NEM prices: "Bron: AEMO" (AEMO's
  /// condition: clearly credited, nothing that suggests AEMO endorses the
  /// app or its figures). Only where a NEM region's prices are used.
  String get prijsBronAemo;

  /// The source line for our own ESTIMATE of the hourly price (NL, BE)
  /// ([kPriceEstimate], app/tool/prijsschatting): says "estimate, not the
  /// exchange price", names the inputs with their credits (Energinet,
  /// Bundesnetzagentur | SMARD.de, CC BY 4.0, modified) and that the real
  /// price can differ. Only where the estimate is used.
  String get prijsSchattingBron;

  // kPriceEstimate (23 December 2026): the screen "Zo maken we deze
  // schatting" (ui/price_estimate_info.dart) and the badge "Schatting".
  /// The badge on every place an estimated price shows ([kPriceEstimate]): "Schatting". Short; never "beursprijs".
  String get schattingLabel;
  /// What a screen reader says for the badge, and its tooltip: an estimate, not the exchange price; tap for the explanation.
  String get schattingLabelUitleg;
  /// The title of the screen that explains our own price estimate (ui/price_estimate_info.dart).
  String get schattingUitlegTitel;
  /// Heading: it is our own calculation.
  String get schattingKopEigen;
  /// Heading: how we calculate.
  String get schattingKopHoe;
  /// Heading: how good the estimate is (measured).
  String get schattingKopGoed;
  /// Heading: the sources.
  String get schattingKopBronnen;
  /// Heading: what we do not use.
  String get schattingKopNiet;
  /// Our own calculation, not the real exchange price; the real price can differ; so no amount of what a kWh costs.
  String get schattingEigen;
  /// The method after the auction ("nu-schatting", Europe), in 2-3 plain sentences. Review of the legal review 23-12-2026 (E1, C11): exchange prices of neighbouring countries as Energinet publishes them under an open licence (not "that we may use"), adjusted with forecasts for Germany and Denmark.
  String get schattingMethodeNu;
  /// The method for days without a price yet ("vooruit"), in 2-3 plain sentences. Legal review 23-12-2026 (C1): only the area's own past prices and the day and hour; it says that NO weather forecasts are used.
  String get schattingMethodeVooruit;
  /// The forecast ahead: the measured mean error, in the past tense: [cent] is a number of cents per kWh ("0,7"). After the auction [schattingFoutVergelijkbaar].
  String schattingFout(String cent);
  /// After the auction (legal review 23-12-2026, C3): of the 3 cheapest real hours of a day the estimate got [n] out of 10 right, in the past tense. The forecast ahead: [schattingTop3Vooruit].
  String schattingTop3(int n);
  /// What the band ("waarschijnlijk tussen ... en ...") means: in [n] out of 10 cases the real price was inside it.
  String schattingBand(int n);
  /// After the auction: we cannot measure it for the user's own country (we do not have that price), so we measured it on similar areas; there it can be further off.
  String get schattingNietTeMeten;
  /// A forecast ("vooruit"): measured by comparing it with the real price afterwards.
  String get schattingAchterafGemeten;
  /// Where it was measured: [waar] is the file's text as it is, in plain words since the legal review of 23-12-2026, C8 ("West- en Oost-Denemarken (DK1, DK2), juli 2025 tot december 2026").
  String schattingGemetenOp(String waar);
  /// Certainty "hoog".
  String get schattingZekerHoog;
  /// Certainty "middel": a guide, not a promise.
  String get schattingZekerMiddel;
  /// Certainty "laag": only a rough guide.
  String get schattingZekerLaag;
  /// When the figures were last measured: [datum] as [Strings.datumMetJaar].
  String schattingBijgewerkt(String datum);
  /// Above the source lines: our own work from open data, modified by us; the data's makers did not make or approve it (CC BY 4.0 and AEMO ask for this).
  String get schattingBronnenUitleg;
  /// What we do not use (legal review 23-12-2026, C4): nothing about the user goes with the request (only the price area's file, the same for everyone), but the server sees the IP address as with every request (see the privacy statement); no paid exchange data, only open data with a licence or written permission.
  String get schattingNiet;
  /// In doubt: the supplier's app shows the real price.
  String get schattingTwijfel;
  /// The link to the method page on the website.
  String get schattingWebsite;
  /// The screen opened while the zone has no published estimate (fail closed): no estimate, so no hourly prices.
  String get schattingNietBeschikbaar;
  /// After the auction (legal review 23-12-2026, C2): the mean error measured on areas similar to the user's ([cent] cents per kWh, "0,7"), in the past tense, after [schattingNietTeMeten]; never as a fact about the user's own area.
  String schattingFoutVergelijkbaar(String cent);
  /// The forecast ahead (legal review 23-12-2026, C9): which hours are cheapest is hard to say a few days ahead; of the 3 cheapest hours the estimate got only [n] out of 10 right, about as often as last week's pattern; it mainly says whether a day is cheap or dear.
  String schattingTop3Vooruit(int n);
  /// Legal review 23-12-2026 (C10): appended to a cheapest moment on the home-screen widget when it lies on our own estimate: " (schatting)", with its leading space (none where the language writes brackets without one).
  String get schattingAchtervoegsel;
  /// New Zealand ([kNzPrices]): the hourly prices of a day only come on that day, in the morning (a forecast put online once a day). Instead of [uurprijzenNogNiet] and, in the morning, [uurprijzenVandaagNiet].
  String get uurprijzenNzOpDeDag;
  /// The source line for New Zealand's prices ([kNzPrices]; legal review 23-12-2026, section 1.9): the Electricity Authority's forecast, CC BY 4.0, ranked per day by the app (modified). As [prijsBronAemo].
  String get prijsBronNz;
  /// The source line for Poland's prices ([kPlPrices]): RCE, the market price of electricity that the grid operator PSE publishes. PSE's rule for reuse asks for the source, the date it was fetched ([dag] as [datumMetJaar]) and that the data was processed. As [prijsBronNz].
  String prijsBronPse(String dag);
  /// The source line for Ontario's prices ([kIesoPrices]; legal review 23-12-2026, section 1.7, and its review, E2): "IESO", the short copyright notice the IESO Terms of Use ask for on every reproduction, and that the app ranks them per day.
  String get prijsBronIeso;
  /// Under the contract choice in Ontario ([kIesoPrices]; legal review 23-12-2026, section 3.5): most households pay a fixed time-of-use rate; choose the dynamic contract only if the price moves with the market every hour.
  String get prijsOntarioRpp;
  /// As [prijsGoedkoopst], on our own forecast ahead (legal review 23-12-2026, C9): "Verwacht goedkoop: …", never the cheapest moment as a fact.
  String prijsVerwachtGoedkoop(String names, String venster, {required bool nacht});
  /// As [prijsNegatief] for prices that are a forecast of the wholesale price (New Zealand, [PriceZone.forecastPrices]; legal review 23-12-2026, section 3.5): "de verwachte groothandelsprijs is onder nul", and "waarschijnlijk" the cheapest.
  String prijsNegatiefVerwacht(String van, String tot, {required bool isToday});
  /// As [prijsNegatiefNu] for a forecast of the wholesale price ([prijsNegatiefVerwacht]).
  String prijsNegatiefNuVerwacht(String tot);
  /// As [beursBeurt] for a forecast of the wholesale price (New Zealand): "Verwachte groothandelsprijs tijdens de beurt …".
  String beursBeurtVerwacht(String prijs, String gewoon, String van, String tot);
  /// As [prijsMeldingNegTitel] for a forecast of the wholesale price (New Zealand): "Verwachte groothandelsprijs onder nul: [venster]".
  String prijsMeldingNegVerwachtTitel(String venster);

  /// An amount too high for 1 kWh, probably typed in cents: "Bedoel je
  /// 0,25?" with [amount] as it would be written in the field.
  String tariefBedoelJe(String amount);

  // The own tariff (Settings "Je stroomprijs", the setup's savings card).
  String get tariefTitel;
  String get tariefPrijsKort;
  String get tariefPrijsVraag;
  String get tariefTerugKort;
  String get tariefTerugVraag;

  /// The switch for net metering, and the year it ends (optional).
  String get tariefSaldeerVraag;
  String get tariefSaldeerUitleg;
  String get tariefSaldeerTot;
  String get tariefWeetNiet;
  String get tariefFout;

  /// Under the VAT field when it is no percentage from 0 to 50 (before:
  /// only a red line, which a screen reader does not announce).
  String get btwFout;

  /// Under the fields: the country's cautious range [gap] per kWh.
  String tariefSchatting(String gap);

  /// 10 December 2026 (open punten A9): under a German balcony set's own
  /// amount (gap-de-plug-in, no feed-in payment): the rare set that is
  /// paid for its export fills in its own tariff instead.
  String get balkonVergoedingEigenTarief;


  /// Where no amount is known: the invitation, and its button.
  String get tariefUitnodiging;
  String get tariefInvullen;

  /// Said with every amount from the own tariff ([eigenTarief]).
  String get metJouwTarief;


  /// No amount: the household nets, or exporting pays as much.
  String get tariefSaldeert;
  String get tariefGeenVerschil;

  /// The month card: what last month's runs saved.
  String maandBespaard(String money);
  String get tariefWissen;

  // Leuker en handiger (28 October 2026)
  /// A month's name inside a sentence ("oktober", "October").
  String maandNaam(int month);
  /// Title of the month card: "Oktober op eigen zon".
  String maandTitel(int month);
  /// "14× op eigen zon, op 9 dagen" (with housemates: "Samen …").
  String maandBeurten(int runs, int days, {required bool samen});
  /// "± 31 kWh gebruikt op een goed moment (schatting)". SLOT-LOGICA-2:
  /// the figure is what the marked runs used ([SunMonth.kwh]), not the
  /// part the sun covered: it no longer says "van je eigen dak" (nor
  /// "van je balkonset": [balkon] is no longer read).
  String maandKwh(int kwh, {bool balkon = false});
  /// The week card's title when there were more runs than days:
  /// "Deze week 4× op eigen zon, op 2 dagen".
  String zonweekDagen(int runs, int days, {required bool samen});
  String get kaartSluiten;
  /// A short date: "9 nov.", "9 Nov", "9. Nov.".
  String datumKort(DateTime d);
  /// A short date with its weekday: "zo 9 nov.".
  String datumMetDag(DateTime d);

  /// a25fix7 (l10n-2): a date with its year, in the language's order:
  /// "22 jan. 2027", "2027年1月22日", "2027. jan. 22.", "22.1.2027".
  String datumMetJaar(DateTime d);

  /// a25fix7 (l10n-1): [datum] at the end of a sentence, with the
  /// sentence's full stop, unless the date already ends in one ("22 jan."):
  /// never "sinds 22 jan..". One rule for every text that ends in a date,
  /// or in a time such as "2 Std." ([duurKort]).
  String datumEind(String datum) =>
      datum.endsWith('.') ? datum : '$datum.';
  String get pauze3Dagen;
  String get pauzeWeek;
  String get pauze2Weken;
  String get pauzeDatum;
  /// "Stil t/m zo 9 nov." ([datumMetDag]).
  String pauzeTot(String datum);
  /// Settings group summary: "stil t/m 9 nov." ([datumKort]).
  String pauzeKort(String datum);
  /// The quiet line at the foot of Today.
  String pauzeVandaag(String datum);
  /// First line of "Melding komt niet?".
  String pauzeCheck(String datum);
  String get pauzeWeerAan;
  /// App icon shortcuts (short ≤ 10, long ≤ 25 characters).
  String get snelMorgenKort;
  String get snelMorgenLang;
  String get snelDelenKort;
  String get snelDelenLang;
  /// "De zon is terug": the last day with this much sun.
  String zonTerugSinds(DateTime d, {bool balkon = false});
  /// … or no such day in the [maanden] the log goes back.
  String zonTerugMaanden(int maanden, {bool balkon = false});
  /// "Per week" before the counts under the coming days.
  String get perWeekKop;
  /// The counts were learned from the log.
  String get perWeekGeleerd;

  // Today, calmer (28 October 2026)
  String get kloptGisteren;
  String get weetJePrecies;
  String get nietPerWeek;
  String zetTimerOp(String uren);
  String klaarRondZin(String tijd);
  String startZelfRond(String tijd);
  String timersMorgen(int n, {String? vanaf});
  String planVoor({required bool isToday});
  String get kiesEerstTimer;
  String voorstelLabel(String namen);
  /// Snackbar after a day yield: [n] more usable days before the forecast
  /// learns from them; or it already does.
  String opbrengstNogDagen(int n);
  String get opbrengstLeert;
  /// Watchdog card: what the entered yields changed in the forecast.
  String leerFactor(int pct, int dagen, {required bool lager});
  String leerFactorGoed(int dagen);
  // "Leren van je omvormer" (data/device_yield.dart).
  String get ilTitel;
  String get ilUitleg;
  String get ilWacht;
  String ilControle(int n);
  String ilAnders(String paneel);
  String ilLeert(int n);
  String get ilWeg;
  String ilFactor(int pct, {required bool lager});
  String get ilFactorGoed;
  String ilMarge(int pct);
  String ilWaakhond(String titel);
  /// Day card: a good day before [n] grey ones ("pak vandaag").
  String pakDag(int n, {required bool isToday});
  /// The end of the morning or evening message on such a day.
  String get grijsNa;
  /// Under the proposal: the counts it uses ("Wasmachine 3×, …").
  String voorstelPerWeek(String lijst, {required bool geleerd});
  String get voorstelAanpassen;
  String get hoeVaakPerWeek;
  String get geenVoorstel;
  /// Today's card: runs whose timer is to be set now, and runs to switch
  /// on now.
  String heroTimerNu(String namen);
  String heroAanNu(String namen);
  /// A run's chip: set its timer now, or switch it on now.
  String get statusTimerNu;
  String get statusAanNu;
  /// The button under a run with a timer, and the line once tapped.
  String get timerGezet;
  String timerGezetRond(String tijd);
  /// Screen-reader labels for that button and its check mark.
  String markeerTimerGezet(String apparaat);
  String isTimerGezet(String apparaat);
  /// Under the chart: the day's expected yield.
  String dakVerwacht(String kwh, {required bool isToday});
  /// The purchase card: what stays free, and what buying adds.
  String get koopGratis;
  String get koopOok;
  List<String> get koopPunten;
  /// Button in the morning message: "Wasmachine aangezet" (short).
  String actieAangezet(String apparaat);
  /// The morning message after that button: the run is in the log.
  /// [timer]: the button said "Timer gezet" (review 6, §1.19).
  String meldingGenoteerd(String apparaat, {bool timer = false});
  /// A run marked "Aangezet": when it started.
  String aangezetOm(String tijd);
  /// Screen reader: the "Aangezet" button, and the state after the tap.
  String markeerAangezet(String apparaat);
  String isAangezet(String apparaat);
  /// The day-yield dialog: the text is not a number.
  String get opbrengstFout;

  /// "Klopte gisteren?" on Today: what the app expected yesterday
  /// ([verwacht] from approxKwh).
  String gisterenVerwachtte(String verwacht);

  /// The entered day's yield is more than the panels can give in a day
  /// (often Wh typed as kWh).
  String get opbrengstTeHoog;
  /// The phone is in another time zone than the roof's town.
  String andereTijdzone(String plaats);
  /// What everything since the first run saved (low end).
  String zonweekBespaard(String money);
  /// The same while self-use saves nothing yet (Dutch netting until 2027).
  String zonweekBespaardVanaf(String money, int year);
  String get waakhond;
  String get waakhondUnknown;
  String waakhondHealthy(int pct);
  String waakhondSlightlyLow(int pct);
  String waakhondCheck(int pct);
  String get voerOpbrengstIn;
  String get opbrengstVraag;
  String get opbrengstVeld;
  String get waakhondUitlegTitel;
  String get waakhondUitleg;

  String get begrepen;
  String get opslaan;
  String get annuleren;
  String get opbrengstBedankt;

  // Day explanation ("dagverslag")
  String uitleg(ExplanationKind kind, int pct,
      {required bool isToday, bool balkon = false});

  // Notifications
  String ochtendTitel({required bool sunny, required String window});
  String get tikVoorPlan;
  String avondTitel({required bool sunny, required String window});
  String avondKlaarOver(String name, String uren, String tijd);
  String avondStartOver(String name, String uren, String tijd);
  String avondEindtijd(String name, String tijd);
  String avondTeVer(String name);

  /// Beyond the timer tonight, but settable from [tijd] (this evening, or
  /// a sensible hour tomorrow).
  String avondVanaf(String name, String tijd);
  String avondStartOm(String name, String tijd);

  // Home-screen widget
  String widgetWeinigZon({required bool isToday});
  String get widgetOud;
  /// "bijgewerkt 05:15"; [tijd] is a clock time, or [gisterenOm] after
  /// midnight (which brings its own word for "at").
  String widgetBijgewerkt(String tijd);
  /// "bijgewerkt op maandag om 05:15": the weekday and the time in the
  /// language's own order (not "às segunda-feira").
  String widgetBijgewerktOp(int weekday, String tijd);
  String get widgetPinTitel;
  String get widgetPinUitleg;
  String get widgetPinKnop;
  String get nietNu;

  // Feedback & help
  String get feedbackTitel;

  /// Under the row [feedbackTitel] of the help list: what it opens.
  String get feedbackRij;
  String get feedbackUitleg;
  String feedbackNaar(String email);
  String feedbackSoort(FeedbackKind k);
  String get feedbackBericht;
  String get feedbackTechInfo;
  String get feedbackTechUitleg;
  String get feedbackVersturen;
  String get feedbackKopieer;
  String get feedbackGekopieerd;
  String get feedbackGeenApp;
  String get feedbackGeenAppVraag;
  String get techInfoKop;
  String get beoordeel;
  String get checkTitel;
  String checkToestemming(bool ok);
  String checkBatterij(bool ok);
  /// [checkBatterij] false, with a forced stop as the other cause
  /// ([kForceStopHint]).
  String get checkBatterijOfStop;
  String checkKanaal(bool ok, String naam);
  String checkGepland(bool ok);
  String checkAchtergrond(String? tijd);
  String get openAppInstellingen;

  // Info screens
  String weetjesTitel(Country c);
  List<(String, String)> weetjes(Country c);
  String get hulpMelding;
  String get hulpIntro;
  String get hulpAlleTelefoons;
  List<String> get hulpAlleStappen;
  List<String> get hulpSamsung;
  List<String> get hulpXiaomi;
  List<String> get hulpOnePlus;
  String get hulpSlot;
  // Settings groups and their one-line summaries.
  String get grpPlaats;
  String get grpDak;
  String get grpApparaten;
  String get grpHulp;
  String get gekochtKort;

  /// Google Play cannot sell on this phone, so everything is free (short,
  /// and the explanation in Settings).
  String get gratisHierKort;
  String get gratisHier;
  String get geenApparatenKort;
  /// The roof group's summary: "12 panelen, zuid" ([richting] as in
  /// [compassLong], several joined with "/").
  String dakKort(int n, String richting);
  String meldingenKort(String? ochtend, String? avond);
  // Chart legend, the 'now' mark, and one word per day in the week strip.
  String get nuLabel;
  String dagKort(DayVerdict v);
  // The timer question before the first plan.
  // Program length and timer step (TimerFields).
  String get programmaDuurVraag;
  // Under it (Review apparaatwaarden AW-01, 20 Dec 2026): EPREL eco cycles
  // of washers, dishwashers and dryers mostly run 3 to 4 hours.
  String get programmaDuurEco;

  /// Under the plan: chosen appliances that do not fit in the day's sun
  /// ([names] already joined, e.g. "Vaatwasser, Wasdroger").
  String pastNietInZon(String names, {required bool isToday});
  String get timerStapVraag;
  /// Under [timerStapVraag]; [uur]: the chip for one hour.
  String timerStapHint(String uur);
  /// A timer that goes in half hours up to [grens], then in whole hours.
  String timerMerkStapEerstHalf(String grens, String uur);
  /// A timer with steps longer than an hour.
  String timerMerkStapVan(String uren);
  String get timerMerkMaxVerschilt;
  /// Timer help: what to check when the machine does something else.
  String get timerLetOpKop;
  String get timerLetOpStart;
  String get timerLetOpMeteen;
  String get timerLetOpUit;
  String get timerLetOpSlot;
  String get timerLetOpWasmiddel;
  /// Own appliance: charging a bike or scooter battery (fire service advice).
  String get accuVeilig;
  /// Names of own-appliance examples, at most 20 characters.
  String get voorbeeldAirco;
  String get voorbeeldBroodbakmachine;
  String get voorbeeldStep;
  String get voorbeeldScooter;
  String get voorbeeldSlowcooker;
  String get voorbeeldWasDroog;
  /// How to cancel a set timer, per machine (data/timer_brands.dart).
  String get timerMerkStopUit;
  String get timerMerkStopNul;
  String get timerMerkStopPauze;
  String get timerMerkStopStart;
  String get timerMerkStopTimer;
  String get timerMerkStopProgramma;
  /// After [timerMerkStopNul]: one press more starts the programme.
  String get timerMerkStopMeteen;
  /// What a power cut does to a set timer.
  String get timerMerkStroomWeg;
  String get timerMerkStroomKlok;
  String get timerMerkStroomBlijft;
  /// The manual forbids an external switching device such as a timer.
  String get timerMerkGeenSchakelaar;
  String get timerMerkTeKort;
  /// A timer with a start and an end time on the clock (car, water heater, pool pump).
  String get timerMerkVenster;
  /// Under the plan: only the long steps of the timer ([stap]) keep [naam]
  /// out of the sun; by hand it fits at [tijd].
  String timerStapZelfAan(String naam, String stap, String tijd);
  /// Instead of [timerMerkVenster]: only a start time, or a start time
  /// and a number of hours.
  String get timerMerkVensterStart;
  String get timerMerkVensterUren;
  String get timerMerkStopKnop;
  String get timerMerkSlotOpen;
  String get timerMerkLaadklep;
  /// In the general card of the timer help, for the three big machines.
  String get timerLetOpSchakelklok;
  /// A known fault; [modellen]: the model numbers.
  String timerMerkFout(String modellen);
  String get timerMerkStap10;
  /// Car and charger both with a schedule.
  String get timerMerkEenSchema;
  /// Kinds of machine in the brand list.
  String get apparaatRijstkoker;
  String get apparaatAirco;
  /// The chip that shows every kind of machine.
  String get timerMerkAlle;

  /// A short length, rounded to the half hour: "½ uur", "1½ uur", "2 uur".
  String halveUren(int minutes);

  /// The trial ends in [days] days (1: tomorrow).
  String proefBijnaOm(int days);
  String get ongedaanMaken;
  String get apparatenKiezen;
  String get kiesMinstensEen;
  String get apparaatWeg;
  /// An own appliance without a name.
  String get naamNodig;
  String get prijzenWissen;
  String get ogBatterijPerDag;
  String get nachtMagWel;
  String get faqNietGevonden;
  String get faqZoeken;
  String get accuInvullen;
  String get feedbackEerstBericht;
  /// When the launcher does not offer to pin the widget.
  String get widgetHandmatig;
  /// The evening notification cannot be set before [tijd].
  String avondVroegst(String tijd);
  String get huisNietBijgewerkt;
  // Group AI (round 6): household sync status.
  /// The household sync could not reach the server at all: this phone has
  /// no connection (no network, a time-out, a Wi-Fi login page). It tries
  /// again by itself.
  String get aiSyncGeenVerbinding;
  /// The housemates' runs came in, but this phone's own block did not go
  /// out (the connection dropped, or the server refused it this time).
  String get aiSyncHalf;
  /// The wait the server asked for (HTTP 429, Retry-After) is over: it
  /// can be tried again now. Household screen and invite.
  String get aiWachttijdVoorbij;
  /// After "Nieuwe code maken" without a connection: the note for the
  /// other phones waits (sync.dart newPairingCode). After
  /// [huisNieuweCodeGemaakt].
  String get aiNieuweCodeLater;
  String get huisNuBijwerken;
  // backup1 (kAutoBackup): "Automatische back-up" in Settings → "Je
  // gegevens" (data/auto_backup.dart), Android only.
  String get backupTitel;
  String get backupUitleg;
  /// "Map: Documents": the folder the user picked.
  String backupMap(String map);
  /// "Laatste back-up: 23 nov." ([datumKort]).
  String backupLaatste(String datum);
  String get backupNogGeen;
  String get backupNu;
  String get backupAndereMap;
  /// The folder is gone or the app may no longer write in it.
  String get backupGeenToegang;
  /// Writing failed; the app tries again later.
  String get backupMislukt;
  /// 17.4.1: "Nu een back-up maken" made no new file (today's is kept).
  String get backupNietNodig;
  /// "Nu een back-up maken" made no file and this phone has no backup yet.
  String get backupNuNiet;
  /// How to restore: the ordinary "Bestand openen" ([verhuisOpenen]).
  String get backupTerugzetten;
  /// iOS: the device's own backup holds the app's data.
  String get backupIphone;
  /// One day off the usual rhythm: someone is home that day although "Thuis
  /// en weg" says nobody is. The words of the button and, once tapped, of
  /// the line that says so. No full stop.
  String tochThuis({required bool isToday});

  /// Under a washing machine marked as started: until when another load
  /// still runs mostly on the sun ([van], [tot]: the first and the last
  /// start; core/also_good.dart, anotherRunOnSun).
  String nogEenWas(String van, String tot);

  /// After "Vandaag verwacht: … van je dak.", during the day: the part of
  /// it that is still ahead. A sentence of its own, with a full stop.
  String nogTeKomen(String kwh);

  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  /// "Ook goed: starten om 13:30": a second good START time for the
  /// appliance the day's main advice names (core/also_good.dart gives a
  /// start, not a ready time or a timer setting); the words say "start"
  /// so it is not read as the "Klaar rond" time above it. No full stop.
  String ookGoed(String tijd);

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  /// The small link under the language field (Settings): opens
  /// "Deze zin klopt niet" with the language and the app version filled in.
  String get betereVertalingLink;

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  /// The savings rule ([bedrag]: "€0,22–0,30", [Strings.gapText]).
  String regelWaardeBesparing(String bedrag);
  /// Under every savings amount: the app's own careful sum.
  String get regelWaardeSchatting;
  /// A rule's last day ([datum]: [datumMetJaar]).
  String regelTotEnMet(String datum);
  /// A rule with only the research report behind it (D5).
  String get regelAlleenOnderzoek;
  /// National net metering (schemes.json, national_netting).
  String get regelSalderenUitleg;
  /// Every household with panels nets (everyone_nets); [tariefSaldeert] follows.
  String get regelIedereenSaldeert;
  /// A charge on the month's highest quarter-hour (capacity, measured_peak).
  String get regelPiekKwartier;
  /// Use above the reference power costs more (capacity, reference_power).
  String get regelPiekVermogen;
  /// A plug-in set up to and including [watts].
  String regelStekkerTot(int watts);
  /// The closed scheme by its local [naam] ([regelingNaam]).
  String regelOudeRegelingWaarde(String naam);
  /// facts.json netting_ends (Stb. 2025, 17): title and sentence.
  String get regelFeitSalderenTitel;
  String get regelFeitSalderen;
  /// facts.json feed_in_minimum (Energiewet art. 2.34 lid 9).
  String get regelFeitMinimumTitel;
  String get regelFeitMinimum;
  /// facts.json feed_in_costs (Stcrt. 2026, 28208).
  String get regelFeitKostenTitel;
  String get regelFeitKosten;
  /// facts.json battery_tax (Rijksoverheid, 7 December 2026).
  String get regelFeitBatterijTitel;
  String get regelFeitBatterij;
  /// facts.json time_varying_offer (Electricity Authority, NZ): title
  /// and sentence.
  String get regelFeitTijdTitel;
  String get regelFeitTijd;
  String get regelFeitOverschotTitel;
  String get regelFeitOverschot;
  /// facts.json negative_price_no_payment (EEG § 51, Germany): title
  /// and sentence.
  String get regelFeitNegatiefTitel;
  String get regelFeitNegatief;
  /// facts.json export_cap (EEG § 9 Abs. 2, Germany): title and sentence.
  String get regelFeitExportgrensTitel;
  String get regelFeitExportgrens;
  /// facts.json export_cap_half (EEG 2027 § 9 Abs. 2 and 2b, Germany):
  /// title and sentence.
  String get regelFeitExportHelftTitel;
  String get regelFeitExportHelft;
  /// facts.json time_variable_grid_fee (§ 14a EnWG, Modul 3, Germany).
  String get regelFeitNettariefTijdTitel;
  String get regelFeitNettariefTijd;
  /// facts.json export_credit_locked (CPUC Net Billing Tariff, California).
  String get regelFeitExportVastTitel;
  String get regelFeitExportVast;

  // Facts of more countries (regels/facts.json, 25 December 2026).
  /// Who helps for free with a dispute (Servizio Conciliazione, EWON, ...).
  String get regelFeitHulpTitel;
  String regelFeitHulp(String naam);
  /// Battery rebate that shrinks in steps (Australia).
  String get regelFeitAccusubsidieTitel;
  String get regelFeitAccusubsidie;
  /// Pay for power fed in is tax-free (Ireland).
  String get regelFeitBelastingvrijTitel;
  String get regelFeitBelastingvrij;
  /// Tax credit for power fed in ended (Sweden, 2026).
  String get regelFeitKortingWegTitel;
  String get regelFeitKortingWeg;
  /// Fixed feed-in price for 10 years, then a new contract (Japan).
  String get regelFeitTienJaarPrijsTitel;
  String get regelFeitTienJaarPrijs;
  /// The old netting scheme lasts 10 years per home (Hungary, Croatia).
  String get regelFeitTienJaarOudTitel;
  String get regelFeitTienJaarOud;
  /// Government subsidy for home solar (India).
  String get regelFeitSubsidiePanelenTitel;
  String get regelFeitSubsidiePanelen;
  /// No VAT on installed panels and batteries (UK).
  String get regelFeitGeenBtwTitel;
  String get regelFeitGeenBtw;
  /// Rebate for export at peak times (New Zealand).
  String get regelFeitPiekVergoedingTitel;
  String get regelFeitPiekVergoeding;
  /// Choice of hourly instead of monthly feed-in prices (Poland).
  String get regelFeitUurprijsTitel;
  String get regelFeitUurprijs;
  /// Income tax deduction for panels of 2026 (Spain).
  String get regelFeitAftrekTitel;
  String get regelFeitAftrek;
  /// Sharing surplus with other addresses (Spain, Czechia).
  String get regelFeitDelenTitel;
  String get regelFeitDelen;
  /// Credits for power fed in last [maanden] months (Brazil, Mexico).
  String get regelFeitVerlooptTitel;
  String regelFeitVerloopt(int maanden);
  /// Left-over credit for another home (Brazil, Chile, Romania).
  String get regelFeitAnderHuisTitel;
  String get regelFeitAnderHuis;
  /// Power fed in counts against the same month only (Romania).
  String get regelFeitPerMaandTitel;
  String get regelFeitPerMaand;
  /// Registering panels, free with Eskom for now (South Africa).
  String get regelFeitAanmeldenTitel;
  String get regelFeitAanmelden;
  /// No pay for power fed in without a contract (Portugal).
  String get regelFeitContractTitel;
  String get regelFeitContract;
  /// Sell up to half of the roof's power (Vietnam).
  String get regelFeitHelftTitel;
  String get regelFeitHelft;
  /// Unused US federal solar credit carries forward.
  String get regelFeitKortingOverTitel;
  String get regelFeitKortingOver;
  /// facts.json old_scheme_date: title and sentence.
  String get regelFeitOudeDatumTitel;
  String get regelFeitOudeDatum;
  /// facts.json register_after: title and sentence.
  String get regelFeitMeldNaTitel;
  String regelFeitMeldNa(String naam);
  /// The name in [regelFeitMeldNa] for Great Britain, where the rule only
  /// says "DNO": the regional network operator.
  String get regelNetbeheerderDno;
  /// facts.json register_before: title and sentence.
  String get regelFeitMeldVoorTitel;
  String regelFeitMeldVoor(String naam);
  /// facts.json no_vat_home: title and sentence.
  String get regelFeitNulBtwTitel;
  String get regelFeitNulBtw;
  /// facts.json small_solar_tax_free: title and sentence.
  String get regelFeitKleinBelastingvrijTitel;
  String get regelFeitKleinBelastingvrij;
  /// facts.json feed_in_twenty_years: title and sentence.
  String get regelFeitTwintigJaarTitel;
  String get regelFeitTwintigJaar;
  /// facts.json feed_in_market_hour: title and sentence.
  String get regelFeitUurMarktTitel;
  String get regelFeitUurMarkt;
  /// facts.json remote_turn_down: title and sentence.
  String get regelFeitOpAfstandTitel;
  String get regelFeitOpAfstand;
  /// facts.json power_cut_socket: title and sentence.
  String get regelFeitStopcontactTitel;
  String get regelFeitStopcontact;
  /// facts.json panel_support: title and sentence.
  String get regelFeitSteunTitel;
  String regelFeitSteun(String naam);

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  /// The switch in Settings → "Taal en weergave" ([kSimpleView]).
  String get eenvoudigeWeergave;
  /// Under the switch: what the simple view shows.
  String get eenvoudigeWeergaveUitleg;
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  /// The switch in Settings -> "Taal en weergave".
  String get meerContrast;
  /// Under the switch: what it does.
  String get meerContrastUitleg;
  /// Under the simple view's card: the full Today while it is open.
  /// Simple view: the link that opens the full plan, naming what it holds.
  String get planAlleTijden;
  /// The muted line under [planAlleTijden]: what the [n] plan rows show.
  String planVoorproef(int n);
  /// Owner's list 27 Nov, item 1: the date of the day shown on Today,
  /// with its weekday, the month in full: "dinsdag 24 november".
  String datumLang(DateTime d);
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without a
  // known contract, the off-grid Ah check, the night hint in the UK,
  // slow car charging with a capacity tariff, Tempo in France.
  String get contractOnbekend;
  String ogBatterijCheck(String ah, int volt, String kwh);
  String get hintNachtGb;
  String autoGoedkoopTraag(String from, String to, int amps);
  String get ampMinVraag;
  String get autoTraagVerlies;
  String get frTempoNoot;


  // Batch UI (honderd perspectieven, 2026-11).
  /// Onboarding: "Verder" before "Heb je zonnepanelen?" was answered.
  String get kiesEerstJaNee;

  /// "Waar rekent de app mee?": the panels' side, power and tilt ([dak]:
  /// [dakKort]; [hoek] null with parts of several tilts).
  String aannamePanelen(String dak, String wp, int? hoek);

  /// [warmtepompProgramma] when the advised block moved.
  String warmtepompProgrammaNu(String from, String to,
      {required bool clockChanged});

  /// Place search, said by a screen reader: how many places the list
  /// shows, and which one was chosen.
  String plaatsenGevonden(int n);
  String plaatsGekozen(String naam);

  /// Settings: a move within the same town.
  String get verhuisdZelfdePlaats;

  /// "Ook een ander dak?": what each answer keeps and empties.

  /// "Help ons verbeteren" and the feedback check: the numbers could not
  /// be read.
  String get helpGetallenFout;
  String get checkGetallenFout;

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  /// Added to the widget's line while the phone is in another
  /// zone: "Tijden op de klok van Utrecht."
  String widgetTijdThuis(String plaats);
  /// Under "Waar woon je?" without panels ([stap1Uitleg] with them).
  String get plaatsUitlegZonder;
  /// P038-0: before the message that starts a quiet sunny streak
  /// ([steadyWindow]): "Zonnige dagen: elke dag tussen 10:00 en
  /// 18:00. Je hoort het als dat verandert."
  String vasteZonOpener(String van, String tot);
  /// P045-1: on "Nog te doen op deze telefoon" after a move, above the
  /// switch of the automatic backup (it stays on the old phone).
  String get nieuweTelefoonBackup;


  // Batch l10n (honderd perspectieven, Nov 2026).
  /// P002-2: [proefEenRegel] with panels or off-grid: what stays free
  /// after the trial ([koopGratis]) and that the rest is a one-time buy.
  String proefEenRegelZon(int dagen);
  /// P007-1: [welkomAutoBoiler] without panels: the boiler is not asked
  /// then, only the car.
  String get welkomAuto;
  /// P007-3: [boilerKlokSeizoen] by contract: fixed cheap hours, or one
  /// price all day (the time does not change the bill). The night text
  /// stays for an unknown or hourly contract.
  String get boilerKlokSeizoenDal;
  String get boilerKlokSeizoenEenPrijs;
  /// P007-3: [boilerVoet] by contract, as [boilerKlokSeizoenDal].
  String get boilerVoetDal;
  String get boilerVoetEenPrijs;
  /// P029-3: what "Ja" in "Ook een ander dak?" clears (shade, inverter
  /// power, last year's yield, what the app learned) and what stays (the
  /// log, the savings); [balkon] for a balcony kit.
  String anderDakUitleg(String name, {required bool balkon});
  /// P029-3: [anderDakVraag] and [anderDakJa] for a balcony kit.
  String get anderBalkonVraag;
  String get anderBalkonJa;

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  /// P025-0: the top chip where the set must stay below the limit
  /// (Austria): "onder 800 W".
  String stekkerOnderWatt(int watts);
  /// P068-1: on "Je instellingen zijn niet te lezen".
  String get onleesbaarBackupTekst;
  String get onleesbaarBackupKnop;
  /// P033-2: in "Alles wissen" while the automatic backup is on.
  String allesWissenBackupMap(String map);
  /// P074-2: Hulp en info, the accessibility statement on the website.
  String get toegankelijkheid;
  /// P031-0: a housemate made a new pairing code, with its phone's name.
  String huisVerhuisdDoor(String naam);
  /// P031-0: the card on Today ([naam] '' when that phone has no name).
  String huisNieuweCodeKaart(String naam);
  String get huisNieuweCodeTitel;
  String get huisCodeInvullen;

  /// Native batch (honderd perspectieven, 27 Nov 2026), P047-2: the
  /// widget card's button that hides it for good.
  String get nietMeerTonen;

  /// P048-0: the Quick Settings tile's label ("Wanneer aan?"), in the app
  /// language (widget_sync.dart writes it; QuickTileService.kt reads it).
  String get tegelLabel;

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown;
  // internal notes §2a).

  /// N1: the button on a plan row and the title of the full screen with
  /// only the timer setting ("Bij de machine").
  String get bijDeMachine;

  /// N6: the ongoing notification before the start, "Wasmachine gaat aan
  /// rond 12:00, klaar rond 14:00" ([aan] and [klaar] are clock times).
  String lopendAanRond(String naam, String aan, String klaar);

  // Group "seizoen" (internal notes §2, E5 and N12 with
  // the month part of N2; core/season_normal.dart).

  /// E5: on a mixed day clearly better than an ordinary day of this month
  /// ([kSeasonGoodDay]), in the day card.
  String get seizoenGoedeDag;

  /// N12: under the month card and in the month message
  /// ([kMonthWeatherLine]): last month had clearly less sun than an
  /// ordinary one, so fewer runs were the weather's doing.
  String get maandZonMinder;

  /// N12: last month had clearly more sun than an ordinary one.
  String get maandZonMeer;

  /// N2: last month had about the sun of an ordinary one.
  String get maandZonGewoon;

  // moment group (N3, E2, E1; internal notes §2).
  /// N3 ([kTimeMattersLittle]): in the day's card under an act that names
  /// the appliance, in the place of [ookGoed], on a day on which every
  /// start between [van] and [tot] runs wholly on the sun: "Het tijdstip
  /// maakt weinig uit: start tussen 09:00 en 15:00"; no full stop.
  String tijdWeinigUit(String van, String tot);

  /// N3: the same when the advice above does not name the appliance:
  /// "Wasmachine: het tijdstip maakt weinig uit, start tussen 09:00 en
  /// 15:00"; no full stop.
  String tijdWeinigUitVoor(String apparaat, String van, String tot);

  /// E2 ([kMomentWord]): the sun covers (almost) the whole run at the
  /// act's moment: "Heel goed moment"; no full stop.
  String get heelGoedMoment;

  /// E2: the sun covers at least half of it: "Goed moment"; no full stop.
  String get goedMoment;

  /// E1 ([kTomorrowPriceFixed]): with panels and hourly prices, tomorrow's
  /// tab once tomorrow's prices are in: "De prijzen voor morgen staan
  /// vast. Hoeveel zon er komt, is nog een schatting."
  String get prijsVastZonSchatting;

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  /// vertrouwen1 N5 (kBackupReadBack): the last backup line once it was
  /// read back right; the line when a new backup did not read back;
  /// how many runs the logbook of a file to read in holds.
  String backupNagekeken(String datum);
  String get backupNietLeesbaar;
  String verhuisInhoud(int beurten);

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  /// vertrouwen1 N4 (kNotificationChecklist): the fold-out with every
  /// check in "Melding komt niet?", and its line on the forecast.
  String get checkAllesKop;
  String checkWeerbericht(String? tijd);

  // Group "advies" (N7, N10; internal notes §2).
  /// N7 (kAssumptionChips): the label before the chips under the day's
  /// card on Today ("De app neemt aan:").
  String get aannameChipsKop;
  /// N7: the chip with the panels' tilt in degrees ("35° schuin").
  String aannameChipHoek(int hoek);
  /// N7: the chip with the power per panel ([watt] from [watt], "430 W").
  String aannameChipWatt(String watt);
  /// N7: the chip that hides the row for good ("Klopt").
  String get aannameChipsKlopt;
  /// N7: what a screen reader adds to a chip: a tap opens Settings.
  String get aannameChipsHint;
  /// N10 (kQuickAnswers): the item in the run's menu "Andere tijd" and
  /// the title of its sheet ("Kan het nu, of later?").
  String get snelVragen;
  /// N10: the line under that menu item.
  String get snelVragenUitleg;
  /// N10: the planned start [tijd] and the share of the run from the
  /// sun then, [pct] percent.
  String snelGepland(String tijd, int pct);
  /// N10: the share of the run from the sun when started now.
  String snelNu(int pct);
  /// N10: the latest start that is still almost as good.
  String snelUiterlijk(String tijd);
  /// N10: the best start within [duur] ([duurKort], "3 uur") from now,
  /// and its share.
  String snelBinnen(String duur, String tijd, int pct);

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  /// "Nieuw weerbericht: de start is nu 13:00 (was 09:40)": one quiet line
  /// under today's advice (core/advice_shift.dart). [nu] and [was] are
  /// start times on the roof's clock; no full stop, as "Ook goed".
  String adviesVerschoven(String nu, String was);

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  /// N13: the day card's line on the day of a solar eclipse ([venster]:
  /// a rough window, "10:00–12:30"; [procent]: the most of the sun the
  /// moon covers at the place, rounded to ten).
  String zonsverduisteringRegel(String venster, int procent);

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  /// E3: the item in a plan row's "Anders" menu.
  String get specialMenu;
  /// E3: the title of the sheet.
  String get specialTitel;
  /// E3: what the sheet is for.
  String get specialUitleg;
  /// E3: a window to avoid (a request to use less).
  String get specialLieverNiet;
  /// E3: a window that is free or extra cheap.
  String get specialJuist;
  /// E3: the time picker of the start.
  String get specialVan;
  /// E3: the time picker of the end.
  String get specialTot;
  /// E3: the end lies at or before the start.
  String get specialFout;
  /// E3: today's window as the plan used it ([avoid]: liever niet).
  String specialWaarom(bool avoid, String from, String to);
  /// E8: the button under "Je stroomprijs" and the sheet's title.
  String get prijsVanafKnop;
  /// E8: what a new price from a date does.
  String get prijsVanafUitleg;
  /// E8: the label of the day.
  String get prijsVanafDag;
  /// E8: the planned change: "Vanaf 1 jan. 2027: € 0,30 · terug € 0,05".
  String prijsVanafRegel(String datum, String bedragen);
  /// E4: the margin at the edge of the cheap hours ([min] is 30).
  String margeRand(int min);
  /// E4: the program did not fit with the margin ([min] is 30).
  String margeRandPastNiet(int min);

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14).
  /// The shade question's explanation with the seasonal shade on
  /// (kSeasonalShade): the app remembers the day and works out the time
  /// for other months; a tree that loses its leaves does not follow it.
  String get schaduwUitlegSeizoen;
  /// The home battery's detail field: the most the inverter may feed in
  /// (kExportLimitBattery), in W.
  String get terugleverGrens;
  /// Under [terugleverGrens]: empty is no limit; only for the battery.
  String get terugleverGrensUitleg;
  /// Today's battery line with a feed-in limit: start charging only
  /// around [tijd], and not every battery app can set that.
  String accuLaadPas(String tijd);
  /// [accuLaadPas] for tomorrow (the Morgen tab).
  String accuLaadPasMorgen(String tijd);
  /// After [accuLaadPas]: what charging later keeps ([kwh]) and the
  /// feed-in limit it is about ([watt], W).
  String accuLaadPasWinst(String kwh, String watt);

  /// A move with linked devices: whether they come along; [namen]: what is
  /// linked, [plek]: the screen where one device is unlinked.
  String get verhuisKoppelVraag;
  String verhuisKoppelUitleg(String namen, String plek);
  String get verhuisKoppelHoud;
  String get verhuisKoppelWeg;

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  String get huisCameraUit;
  // fixer 18 (kritisch-270 r50, r53, r54).
  /// The formula screen in EUR (Germany, Luxembourg): the grid fee per
  /// kWh (Netzentgelt) goes in the taxes field; the formula has no grid
  /// part there.
  String get allInNetzentgelt;
  /// The formula screen in DKK: Energinet's per-kWh tariffs (nettarif,
  /// systemtarif) are not in the grid company's tariff the app adds.
  String get allInEnerginet;
  /// Norway: with Norgespris the energy price is the same every hour.
  String get contractNorgespris;
  /// Fixed hours with the same price typed for every period.
  String get tariefPrijzenGelijk;
  /// An own cheap block whose start and end are the same time.
  String get blokGelijk;
  /// Group AL (round 7): Germany's grid hours (Settings → Stroom en prijs → "Goedkope neturen"): the block typed is already in the list, so nothing was added (before: nothing happened, nothing said).
  String get alNetUrenAlEr;
  /// Group AL (round 7): the grid hours typed were rounded inward to whole quarter hours, as the plan counts them; [uren]: the block as kept ("22:15–06:00").
  String alNetUrenAfgerond(String uren);
  /// 9.19: an own cheap block with only a start or only an end time; it is not saved.
  String get blokHalf;
  /// 9.17: under the price fields when only some periods have an own price; no amount then.
  String get prijsAndereOok;
  /// 9.16: the contract end card's title after the end date ([datum]: the end date).
  String contractLiepKop(String datum);
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  /// [vergelijkUurGoedkoper] as a "would": the average was worked out
  /// by the app from the hourly prices it has, not taken from the bill.
  String vergelijkUurGoedkoperSchatting(String verschil);
  /// [vergelijkVastGoedkoper] as a "would" (see above).
  String vergelijkVastGoedkoperSchatting(String verschil);
  /// Group BL: under the first line of the morning message, when the
  /// evening message already gave a setting for the same timer.
  String get gisterenAlGezet;
  // fixer 22
  String meldingLaterKlaar(String tijd);
  /// In place of [meldingLaterKlaar] for a timer in steps of two hours or
  /// more: no setting ends at that time then.
  String get meldingLaterApp;
  String avondLaatRond(String name, String tijd);
  String get prijsVanafKosten;
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  String get widgetTijdWeinigUit;
  // fixer 33 (r80): the widget's line when the heat pump took the sun on
  // a sunny or mixed day (DayPlan.heatingTookTheSun).
  String get widgetWarmtepompZon;
  // fixer 76.
  /// In [stroomkaartSem] for no cheap (or no dear) hours left: "geen".
  String get stroomkaartGeen;
  /// The price strip: the cheap hours still to come, as text under the
  /// legend ("Goedkoop: 02:00–05:00").
  String stroomkaartGoedkoop(String tijden);
  /// The price strip: until an hour is tapped, where its line will be.
  String get stroomkaartTikHint;
  // Fixer 5 (review r13): what stays free with hourly prices: today's
  // cheap hours and, once known, tomorrow's.
  String get koopGratisDalUur;
  // Fixer 7 (r11): [waaromBewaar] and [waaromBewaarZonniger] for a home
  // without a washing machine or dryer, whose advice is [wachtVoor]: an
  // appliance's run instead of a wash, and the word of [wachtVoor].
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
      {required bool isToday});
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
      {required bool isToday});
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  String zelfdePanelenUitleg({required bool batterij});
  /// The limits that belong to the old address and go with a move.
  String verhuisOokGewist(String namen);

  /// A move: what the answer [ja] ("Yes, different roof") clears besides.
  String verhuisDakOokGewist(String ja, String namen);
  // Fixer 11 (reviews r31, r32, r36).
  /// Under a detail number field (ui/detail_number_field.dart) while the
  /// number lies outside [van]..[tot], in [eenheid] ("W", "kW").
  String detailBereik(String van, String tot, String eenheid);
  /// In "Ook een ander dak?": what "Nee, zelfde panelen" keeps and clears
  /// (ui/settings/place_group.dart, samePanelsNewPlace).
  /// On a change of country: the own prices and the contract answers go
  /// too (Settings.forgetCountryAnswers).
  String get verhuisPrijzenWeg;

  // fixer 14 (r37): under the timer reach, when the reach is not longer
  // than the programme, so the plans use no timer.
  String get timerReiktTeKort;
  // Fixer 54 (r141, r144): the automatic backup.
  /// Restore line when the app kept a good backup for good (the settings
  /// could not be read once): choose [bestand], it has the data from
  /// before the app was set up again.
  String backupGoedBestand(String bestand);
  /// Under the restore line: a folder on the phone itself is gone with a
  /// lost or broken phone; put the file somewhere else now and then too.
  String get backupTelefoonKwijt;
  // Fixer 55 (reviews 137, 142).
  /// "Bestand openen" with the automatic backup on: a copy of now is kept
  /// first, named with "voor-overzetten" (data/auto_backup.dart).
  String get verhuisKopieEerst;
  /// That copy did not work: nothing was read in.
  String get verhuisKopieMislukt;
  /// Under the backup card: how to go back to before a file was read in.
  String get backupVoorOverzetten;
  /// SnackBar after "Nu een back-up maken" wrote a backup.
  String get backupGemaakt;
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  /// Under the ⓘ and on Regels in jouw land where [watts] starts
  /// registration, not a ban (plug-be, Vlaanderen.be).
  String stekkerAanmeldenVanaf(int watts);
  // Fixer 59 (r147, r150, r152): plug-in rule lines and the off-peak check.
  /// A plug-in rule with no official limit found (plug-nl): no "may".
  String regelStekkerGeenGrens(int watts);
  /// Wallonia and Brussels: a plug-in set is reported to the grid operator.
  String get regelStekkerMelden;
  /// plug-be (Flemish source): a registration threshold, not a limit.
  String regelStekkerVlaanderen(int watts);
  /// Under the Dutch dubbeltarief proposal: off-peak is often not cheaper.
  String get nlDalNietAltijdGoedkoper;
  // Fixer 62 (finding 156): the rules screen's title for a capacity rule
  // on use above a reference power (Luxembourg), instead of [regelPiek].
  String get regelPiekReferentie;

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  String get netbedrijfVerhuisd;
  // Fixer 39: help under the car questions in Settings.
  /// Under the car question: it is about the charging, not the
  /// home's connection; when unsure, 1 phase.
  String autoFaseUitleg({bool noordAmerika = false});
  /// Under the amps question: where the number is found.
  String get ampUitleg;
  /// Verbeteringen E (E22, owner): a linked charger's steady charge power, [kw] e.g. "7,2", in Settings, Car.
  String autoGemeten(String kw);
  /// E22: takes the measured power over as phases and amps.
  String get autoGemetenOvernemen;
  /// With the charger picking its own hours: no car times on Today.
  String get autoZelfUitleg;
  // Fixer 40 (r105, r101)
  /// After [autoOp1Fase]: the charging current for 1 phase on the sun.
  String autoOp1FaseStroom(int amps);
  /// On the Today question card, the car ticked: the app assumes 1 phase
  /// and [amps] A until Settings says more.
  /// Without [phases] (the US: no three-phase answer there) it asks
  /// about the current only.
  String autoAanname(int amps, String where, {bool phases = true});
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  String get ogKoelkastJaar;
  // Fixer 43 (off-grid review r110-r117).
  /// The Ah check when the system voltage is not known: what [ah] is in
  /// kWh at 12, 24 and 48 V (never one assumed voltage).
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48);
  /// After [ogVraagUitleg]: on the road, set the place where you are
  /// (the app has no GPS), and check the panels' direction.
  String get ogOnderweg;
  /// The off-grid "Meer details" subtitle: the fixed use per day.
  String ogPerDag(String kwh);
  /// "Waar rekent de app mee?", off-grid: the fixed use per day.
  String aannameOgVerbruik(String kwh);
  /// Off-grid: below [pct] of the usable part a day is tight (the reserve).
  String aannameOgReserve(int pct);
  /// Off-grid: no level known, the usable part counts as half full.
  String get aannameOgStart;
  /// Off-grid: the use per day when away; a quarter when not filled in.
  String aannameOgWeg(String kwh);
  // fixer 45 (r123): "Past je contract bij je?" when the typed cheap-hours
  // price is above the dear-hours price (perhaps the fields swapped).
  String get vergelijkGoedkoopHoger;
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  /// The sum sheet: a tip counts as soon as [doeIk] is tapped.
  String somTipDoeIk(String doeIk);

  // fixer 50 (r131): [gratisVoorJou] once a trial has started: switching
  // settings never gives a new trial (Access, nextAccess).
  String get gratisVoorJouProefAl;

  /// [gratisVoorJou] for a home without panels on hourly prices the app
  /// cannot show: it does not pay one price all day.
  String get gratisVoorJouUurGeen;

  // Cluster delta (29 Nov 2026): A-11 H4.
  /// "Bestand openen": the picked file is larger than a SunMoment file
  /// can be (phoneMoveMaxBytes).
  String get verhuisFoutTeGroot;
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  /// Privacy & sources: GeoNames, REFIT and PVGIS named with their
  /// licence (kSourceCreditsOwnLanguage).
  String get bronnenData;
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  /// A-12 (kExportLimitPlan): under [terugleverGrens] in the roof's details: empty is no limit; the planner puts heavy runs in the hours above it.
  String get terugleverGrensUitlegPlan;
  /// A-14 (kOwnPowerLimit): the label of the own power limit field (kW).
  String get eigenGrens;
  /// A-14: under [eigenGrens]: empty is none; a fuse or contract power; the app warns, and
  /// only the car's time and current follow it (carRoomFor).
  String get eigenGrensUitleg;
  /// A-14: under the plan with an own limit [kw] ("5,8 kW"): one after another.
  String eigenGrensNotitie(String kw);
  /// A-14: the plan's loads together reach [kw] around [tijd], above the limit [grens].
  String eigenGrensBoven(String tijd, String kw, String grens);
  /// Review 2026-12: after [eigenGrensBoven], what draws at once
  /// ([lijst], joined with [joinNames]); the base load is an estimate.
  String eigenGrensTegelijk(String lijst);
  /// The car and the boiler as names in [eigenGrensTegelijk].
  String get eigenGrensDeAuto;
  String get eigenGrensDeBoiler;
  /// After [eigenGrensBoven] when the car charges then: a lower current.
  String eigenGrensAuto(String pad);
  /// A-15 (kReadyBy): "Klaar vóór" row title and time picker help.
  String get klaarVoor;
  /// A-15: under [klaarVoor] while no time is set.
  String get klaarVoorUitleg;
  /// A-15: no own end time (also the clear button's tooltip).
  String get klaarVoorGeen;
  /// A-15: appliance [naam] with end time [tijd] gets [kwh] ("0,4 kWh") less own sun.
  String klaarVoorKost(String naam, String tijd, String kwh);
  /// A-15: appliance [naam] cannot be done by [tijd] on today's sun.
  String klaarVoorPastNiet(String naam, String tijd);
  /// A-17 (kBatteryGridAdvice): tomorrow's sun leaves room; charge [lo] to [hi] kWh in tonight's cheap hours [van]-[tot]; estimated without a link.
  String accuNetLaden(String van, String tot, String lo, String hi);
  /// A-17: tomorrow's sun fills the battery; no grid charging needed tonight; estimated without a link.
  String get accuNetNiet;
  /// Verbeteringen E (E20, owner): [accuNetLaden], counted from a linked battery's level now.
  String accuNetLadenGemeten(String van, String tot, String lo, String hi);
  /// E20: [accuNetNiet], counted from a linked battery's level now.
  String get accuNetNietGemeten;
  /// 7.12.2 (Settings, no panels): a home battery then only charges from the grid.
  String get accuZonderPanelen;
  /// A-17 (kBatteryGridDynamicNote): with hourly prices there is no grid-charging advice; it needs fixed cheap hours.
  String get accuNetDynamisch;
  /// A-17, review (Dec 2026): the advised [lo] to [hi] kWh as a percent of the battery ("30", "50"), as battery apps show it.
  String accuNetPct(String lo, String hi);
  /// A-17: with a monthly peak charge (capacity tariff), charge spread over the cheap hours, not at full power.
  String get accuNetPiek;
  /// A-17 with A-14: with an own power limit (and no peak charge), charge spread over the cheap hours, not at full power.
  String get accuNetGrens;
  /// Review (Dec 2026, kItalyLimitHint): in Italy most homes have 3 kW, the meter allows 10% more (ARERA).
  String get eigenGrensIt;
  /// A-20 (kContractCheckAll): with panels the comparison is about grid power only.
  String get vergelijkMetPanelen;
  // Cluster kappa (29 Nov 2026): rule-book follow-ups.
  /// Netting per time block (schemes.json zone_netting, Kerala): solar fed in by day usually counts less against evening use; using it by day pays.
  String get salderenPerTijdvak;
  /// The rules screen for a capacity rule on each day's highest quarter-hour, summed over the bill (capacity.json daily_peaks, Southern Nevada).
  String get regelPiekPerDag;
  /// The rules screen for a contracted power above which the meter cuts the supply (capacity.json power_cut, Spain).
  String get regelPiekAfschakelen;
  /// The sentence under a plan with more than one run where the meter cuts the supply above the contracted power (power_cut).
  String get piekNotitieAfschakelen;

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  /// E19 (kContractEndCard): Settings → Stroom en prijs, the row title for the day the contract ends.
  String get contractTot;
  /// E19: under [contractTot] while no day is set: what the card does.
  String get contractTotUitleg;
  /// E19, E20, N16: an optional field that is empty.
  String get nietIngevuld;
  /// E19: the card on Today, about six weeks before [datum] ("15 jan. 2027"); the points to look over follow as a list.
  String contractEindeKop(String datum);
  /// E19: a point of the list: whether the contract has cheap hours, and which.
  String get contractKijkUren;
  /// E19: a point of the list (with panels): what exporting costs or earns.
  String get contractKijkTerug;
  /// E19: a point of the list (where hourly prices exist): fixed or per hour.
  String get contractKijkSoort;
  /// Round C2 (B1): under the card's points, a button that opens the
  /// export part of "Past je contract bij je?".
  String get contractKijkTerugOpen;
  /// B1: the export part of "Past je contract bij je?" (under the title
  /// [voorproefTitel]): what it does.
  String get terugVergelijkUitleg;
  /// B1: the own export pay per kWh now ([vergoeding], "€ 0,05").
  String terugVergelijkJouw(String vergoeding);
  /// B1: the own feed-in costs per kWh now ([kosten], "€ 0,10").
  String terugVergelijkJouwKosten(String kosten);
  /// B1: field label: the own feed-in costs a year when they are a fixed
  /// amount or bands (the unit, the currency, stands in the field).
  String get terugVergelijkJouwVast;
  /// B1: field label: the other offer's export pay per kWh.
  String get terugVergelijkVergoeding;
  /// B1: field label: the other offer's feed-in costs per kWh.
  String get terugVergelijkKosten;
  /// B1: field label: the other offer's feed-in costs a year as a fixed
  /// amount or bands.
  String get terugVergelijkVast;
  /// B1: the outcome: with as much export as last year ([kwh], a number
  /// with "kWh" added), the other offer brings [bedrag] a year more.
  String terugVergelijkAnder(String kwh, String bedrag);
  /// B1: as [terugVergelijkAnder], when the own contract brings more.
  String terugVergelijkEigen(String kwh, String bedrag);
  /// B1: no outcome yet: the other offer's export pay or last year's
  /// export is missing.
  String get terugVergelijkNodig;
  /// B1: no outcome yet: the own export pay is missing (a button to the
  /// own price follows).
  String get terugVergelijkEigenNodig;
  /// B1: grey line under the outcome: how it is counted.
  String get terugVergelijkGrens;
  /// The export part when the home is paid the hourly price for its
  /// export ([Settings.exportHourlyHere]): no comparison with a fixed
  /// export pay, this line instead (no fields, no amount).
  String get terugVergelijkUurprijs;
  /// V15 (kPlugText): the choice under the share button: copy the times for a smart plug.
  String get slimStekkerKopieer;
  /// V15: under [slimStekkerKopieer]: plain text, nothing linked or sent.
  String get slimStekkerUitleg;
  /// V15: one line of the copied text: appliance [naam], plug on at [aan], off at [uit] (clock times).
  /// V15: the car's line: charge in [venster] ("11:00–15:00").
  String slimStekkerAuto(String venster);
  /// V15: the bar after copying.
  String get slimStekkerGekopieerd;
  /// N16 (kMachineNotes): Settings → Apparaten, the title of the note lines per machine.
  String get machineNotitie;
  /// N16: under [machineNotitie]: one line shown at the machine, with an example.
  String get machineNotitieUitleg;
  /// E20 (kSystemCard): Settings → Panelen en batterij, "Jouw systeem".
  String get systeemTitel;
  /// E20: under [systeemTitel]: for later, all optional, in the backup.
  String get systeemUitleg;
  /// E20: the field for who installed the system.
  String get systeemInstallateur;
  /// E20: the day the system was installed.
  String get systeemGeplaatst;
  /// E20: the day the warranty ends.
  String get systeemGarantie;

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  /// P004-6: [accuStand] for a reading from an earlier day: [moment] is
  /// "gisteren 14:00" or "28 nov. 14:00".
  String accuStandOp(int pct, String moment);

  /// P007-5: the label of the boiler's hours under "Meer details": how
  /// long a cold boiler takes to heat up (not "Uren per dag").
  String get boilerOpwarmUren;

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  /// MeteoSwiss's credit (ICON-CH1/CH2, CC BY 4.0), only where its data
  /// is used ([kMeteoSwissWeather]). Its terms ask for "Source:
  /// MeteoSwiss" (German MeteoSchweiz, French MétéoSuisse, Italian
  /// MeteoSvizzera).
  String get meteoSwissBron;
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  /// Off-grid card: the user set a generator run for the day shown, but
  /// the sun fills the battery anyway, so it changes nothing.
  String ogGeneratorNietNodig({required bool isToday});
  /// Off-grid card, "Meer details" and the sum: the weather is for the
  /// place [plaats]; the app has no GPS, so a boat or camper sets it.
  String ogWeerVoor(String plaats);
  /// Setup, under the panel count at its top ([max]): a larger roof goes
  /// on a second roof part, in Settings at [pad] ("Instellingen → Plaats
  /// en panelen").
  String panelenMeerDan(int max, String pad);
  /// "Waar rekent de app mee?": the panel count is still the guess of the
  /// start ("Weet ik niet").
  String get aannamePanelenGeschat;
  /// "Hoe vol is hij nu?" for a home battery: read the percentage in the
  /// battery's or inverter's app (not the off-grid "batterijmonitor").
  String get accuStandHuisUitleg;
  /// Denmark, under the example of the own price formula: the grid
  /// company's tariff is not in the example, but the app counts it.
  String get allInZonderNettarief;
  /// France, own cheap hours: an HP/HC meter has 8 off-peak hours a
  /// day (CRE); the typed blocks add up to [duur] ("6 uur").
  String frAchtUren(String duur);
  /// "Sinds je begon" once the first runs left the 70-day log: the count
  /// without the days ([maandBeurten] without "op N dagen").
  String totaalBeurten(int runs);
  /// A run's "Waarom?" sheet: the title above the whole plan's figures
  /// (more than one run), so they are not read as this run's.
  String get hetHelePlan;
  /// A run's "Waarom?" sheet, after "Deze beurt gebruikt …" when the
  /// user gave no kWh per run: a usual run, the app's assumption.
  String get gebruiktAanname;
  /// "Waar rekent de app mee?": how long a program of appliance [naam]
  /// runs for the app ([duur]: "1 u 52").
  String aannameProgramma(String naam, String duur);
  /// Timer help: the title of the card for a machine that fits none of
  /// the kinds exactly.
  String get timerAndersKop;
  /// Timer help: a machine with only a start clock time chooses [geen]
  /// ("Geen timer") and sets the time itself; a timer that cannot be set
  /// as short as the app says: switch it on at the moment itself.
  String timerAndersUitleg(String geen);
  /// A plug-in battery that does not fill on the day shown ([accuNietVol]
  /// for the plug-in battery, often with a balcony set: no roof).
  String accuStekkerNietVol(String kwh);
  /// The close button of a card on Today, read aloud with the card's
  /// [titel] ([kaartSluiten] said only "Sluiten").
  String kaartSluitenVan(String titel);
  /// Under a price per kWh typed in pence without the "p" (UK): how it
  /// was counted ([bedrag]: "0.245").
  String geteldAls(String bedrag);
  /// Off-grid generator dialog: the same hours and kW work for shore
  /// power or charging while driving (boat, camper).
  String get ogGeneratorOok;
  /// After the eco tips (washing machine, dishwasher): an eco program
  /// runs longer.
  String get ecoDuurtLanger;

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  /// A-15 ([readyByEnabled]), price plan: appliance [naam] with end time
  /// [tijd] runs at a dearer moment than the cheapest one.
  String klaarVoorPrijsDuurder(String naam, String tijd);
  /// A-15, price plan: appliance [naam] has no moment before [tijd]; without
  /// the end time it would have one.
  String klaarVoorPrijsPastNiet(String naam, String tijd);

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  /// The household screen: the link's house was removed, so the
  /// link waits (sync.dart, [SyncStatus.otherHouse]); what to do.
  String get huisKoppelingHuisWeg;
  /// Household screen: what a screen reader says for the pairing code,
  /// instead of reading its 60-odd signs.
  String get huisCodeLabel;
  // Back-up koppelsleutels (kBackupSecrets, test versions only): the
  // device keys encrypted in the move file (data/backup_secrets.dart,
  // ui/settings/backup_secrets_tile.dart).
  /// The switch in Settings → "Je gegevens".
  String get backupSleutelsTitel;
  String get backupSleutelsUitleg;
  /// The window for a new passphrase: title, the plain warning, the two
  /// fields, what is wrong, the button.
  String get backupSleutelsKies;
  String get backupSleutelsWaarschuwing;
  String get backupSleutelsVeld;
  String get backupSleutelsNogEens;
  String get backupSleutelsTeKort;
  String get backupSleutelsNietGelijk;
  String get backupSleutelsAan;
  /// After a file with the keys was read in: the question for the
  /// passphrase, a wrong one, skip, and how it went.
  String get backupSleutelsTerugVraag;
  String get backupSleutelsTerugUitleg;
  String get backupSleutelsFout;
  String get backupSleutelsOverslaan;
  String get backupSleutelsKlaar;
  String get backupSleutelsMislukt;
  /// After a move: the links whose sign-in did not come along, [namen]
  /// joined ([joinNames]).
  String backupSleutelsOpnieuw(String namen);
  // Verbeteringen C (21 December 2026): backup of device keys, phone move,
  // household sharing and SAFE-PAIR.
  /// "Bestand maken en delen": the switch is on but the device keys could not go into this file.
  String get backupSleutelsNietMee;
  /// Under "Laatste back-up": that backup holds the device keys.
  String get backupMetSleutels;
  /// Under "Laatste back-up": the switch is on, that backup has no keys.
  String get backupZonderSleutels;
  /// A new passphrase with too few different characters.
  String get backupSleutelsTeEenvoudig;
  /// The eye in a passphrase field: show / hide what was typed.
  String get backupSleutelsToon;
  String get backupSleutelsVerberg;
  /// The restore window: turn the switch on here with the same passphrase.
  String get backupSleutelsOokHier;
  /// The restore window: the file's date [datum], for which passphrase.
  String backupSleutelsDatum(String datum);
  /// The restore window: some links may still ask to sign in again.
  String get backupSleutelsInloggen;
  /// The switch turned off: older files still hold the keys.
  String get backupSleutelsUitMelding;
  /// The title of [backupSleutelsOpnieuw].
  String get backupSleutelsOpnieuwTitel;
  // Security review of 23 December 2026 (§2.1): the suggested passphrase.
  /// The new-passphrase window: the fields hold a suggested passphrase of
  /// five random English words; write it down or type your own.
  String get backupSleutelsVoorstel;
  /// The button that draws another suggested passphrase.
  String get backupSleutelsAndere;
  /// Said after the suggested passphrase was copied.
  String get backupSleutelsGekopieerd;
  /// A passphrase of one's own that is too easy to guess (estimate).
  String get backupSleutelsTeZwak;
  /// "Wat deed de app online?": the list of withdrawn rules in use expired
  /// on [datum] (a date); it still counts (review 23 Dec 2026, §3.1).
  String onlineRegelsVerlopen(String datum);
  /// The move confirm: the file holds the encrypted device keys.
  String get verhuisSleutelsInBestand;
  /// "Nog te doen op deze telefoon": put the moved device keys back.
  String get nieuweTelefoonSleutels;
  /// The household screen: this phone sends its measurements to the housemates.
  String get huisMetingenDelenAan;
  /// SAFE-PAIR, new phone: the household came but could not be stored.
  String get uitnodigingGastMislukt;
  /// SAFE-PAIR, linked phone: sent, waiting until the new phone took it.
  String get uitnodigingWachtOvername;
  /// SAFE-PAIR, linked phone: the new phone did not take it in time.
  String get uitnodigingNietOvergenomen;
  /// SAFE-PAIR, linked phone: under the question, refuse when no number shows.
  String get uitnodigingGeenGetal;
  /// SAFE-PAIR: the server cannot be reached for a while; still trying.
  String get uitnodigingBlijvenProberen;
  /// Group J (v2): on "Je instellingen zijn niet te lezen", after "Opnieuw"
  /// when the settings still cannot be read.
  // Verbeteringen I (22 December 2026): onboarding, prices and setup.
  /// The setup's panel count: the panels together, about [kwp] kWp (the
  /// number written as the language writes decimals), with [wp] the
  /// power per panel ([wp] as [Strings.wp] writes it), so the count can
  /// be checked against the quote or the inverter.
  String iKwpSamen(String totaal, String wp);
  /// "Je eigen stroomprijs": disconnecting failed (the phone's secure
  /// storage could not be changed); the link stays.
  String get iOntkoppelenMislukt;
  /// The setup's roof direction: panels on two sides, east and west
  /// (a gable roof or a flat roof with low frames).
  String get iOostEnWest;
  /// The setup's roof direction after "Weet ik niet": the app uses the
  /// side facing the equator, [richting] ([Strings.compassLong]).
  String iRichtingGeschat(String richting);
  /// The setup's panel step: the total power instead of a count.
  String get iKwpWeetIk;
  String get iKwpVeld;
  String get iKwpUitleg;
  /// The unit of the total power as the language writes it ("kWc" in
  /// French).
  String get iKwpEenheid;

  /// Group L (round 3, L5): on a grey day, the best start for one
  /// appliance that must run anyway ([DayPlan.greyRuns]); "Dekt ± 40% met
  /// zon." follows. Never promises a sunny run: "Wasmachine: moet het
  /// toch? Dan het best om 11:30".
  String lGrijsBeste(String apparaat, String tijd);

  /// Group L (round 3, L6): under the washing machine planned before the
  /// sunny window ([DayPlan.beforeSun]): why so early.
  String get lVoorDeZon;
  /// Group BW: under a machine whose start the price chose together with
  /// the own sun ([DayPlan.cheapest]).
  String get bwZonEnPrijs;
  /// Group S (round 4): an amount a year that is no number (savings card).
  String get sJaarBedragFout;
  /// Group S (round 4): a field that needs a number above zero (the car's km and use).
  String get sGetalGroterDanNul;
  /// Group Z (round 5): [accuAannames] when the user filled in the evening
  /// use ([BatteryHouse.eveningKw]): the evening is theirs, the night the
  /// app's ("Gekozen door de app" was wrong for the evening).
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw);
  /// Group Z (round 5): the home battery's own round trip
  /// ([Settings.homeBatteryRoundTripPct]), instead of one maker's 89 %.
  String zAccuRendementEigen(int pct);
  /// Group AK (round 7): a marked run on Today whose start has passed and
  /// that still runs: when it was started ([aangezetOm]) and when it is done.
  String akAanKlaarRond(String aan, String klaar);
  /// Group AK (round 7): a marked run on Today whose program is over:
  /// when it was started, and that it is done.
  String akAanKlaar(String aan);
  /// Group AK (round 7): the day's card once every run of the plan was
  /// marked and every program is over (instead of [heroAllesAan]).
  String get akAllesKlaar;
  // K9 (koppelen openbaar, step 5 of the advice).
  /// K9 (advice §6.2, step 5.2): under the list of brands.
  String get koppelOnafhankelijk;
  /// K9 (advice step 5.3): before the first Test in the public form, with "Verder".
  String get koppelAlleenEigen;
  /// K9 (advice step 5.4): the folded group of Modbus brands and other interfaces without a password.
  String get koppelGevorderden;
  /// K9: the line under that group.
  String get koppelGevorderdenUitleg;
  /// K9 (advice §6.2 for an interface that is not Modbus): before its steps, with "Niet nu" and "Ik zet het zelf aan".
  String get koppelOpenWaarschuwing;
  /// K9: after unlinking such an interface.
  String get koppelOpenUit;
  /// K9: said once above the brand list while a brand in it has no passed
  /// test report; never "bèta".
  String get koppelNieuwLabel;
  /// K9: the same for the chosen brand, one sentence at its test.
  String get koppelNieuwUitleg;
  /// K9 (advice step 5.7): the guarantee line of a brand whose maker states nothing of its own.
  String get koppelGarantieAlgemeen;
  /// K9: after a maker's own line (koppelGarantieKostal …).
  String get koppelGarantieMaker;
  /// K9: the Bosch K 40 RF, which gets one token on its gateway.
  String get koppelGarantieBosch;
  /// K9: what KOSTAL writes (sources: ui/devices_screen.dart deviceWarrantyText).
  String get koppelGarantieKostal;
  /// K9: what Anker writes.
  String get koppelGarantieAnker;
  /// K9: what Victron writes.
  String get koppelGarantieVictron;
  /// K9: what AVM writes.
  String get koppelGarantieFritz;
  /// K9: what SunStrong writes.
  String get koppelGarantieSunStrong;
  /// K9: what Tibber writes about Homevolt.
  String get koppelGarantieHomevolt;
  /// K9: what OpenDTU writes.
  String get koppelGarantieOpenDtu;
  /// Group V: The device answers "busy" or an error of its own for now.
  String get vKoppelDruk;
  /// Group V: The brand's server asks to wait (too many requests).
  String vKoppelCloudDruk(String merk);
  /// Group V: The brand's server has an error of its own.
  String vKoppelCloudStoring(String merk);
  /// Group V: On the card of a linked device: tapping it tests again.
  String get vKoppelKaartOnbekend;
  /// Group V: The address of a unit that is not the main one was entered.
  String get vKoppelEcoflowHoofd;
  /// Group V: The router answers but knows no meter reader, or not now.
  String get vKoppelFritzGeenMeter;
  /// Group V: The device answers, its own value is old or its meter is offline.
  String get vKoppelGeenVerseMeting;
  /// Group V: The days entered that count so far, of those needed.
  String vWaakhondTeller(int n, int van);
  /// Group V: The entered yields are far above the expected ones.
  String vWaakhondHoog(int pct);
  /// Group V: Under a low yield, with a feed-in limit filled in.
  String get vWaakhondGrens;
  /// Group V: The spreadsheet export was asked with an empty log.
  String get vCsvLeeg;
  /// Why sheet, after [timerMerkStapVan]: the timer's steps make the machine start around [echt], not at the planned time [best].
  String aiStapGevolg(String echt, String best);
  /// Then: setting the timer at the clock time [tijd] gives the planned start.
  String aiStapPrecies(String tijd);
  /// Row of a run tomorrow that the timer cannot reach today and that starts as people get up: switch it on at [tijd], tomorrow.
  String aiMorgenAan(String tijd);
  /// Price plan: two or more appliances ([namen]) without a moment for the same reason, the user's own quiet hours from [van] to [tot].
  String aiStilSamen(String namen, String van, String tot,
      {required bool isToday});
  /// [accuRij] and [accuRijMorgen] for a start before 17:00: "today", not "this evening".
  String aiAccuRijDag(String name, String tijd, {required bool isToday});
  /// K9 (advice step 5.10): power to spare and the user's own appliances whose heating draw it covers.
  String liveOverGenoeg(String kw, String namen);
  /// Boiler card, in the weeks before summer or winter time: the time may move ([datum] as datumKort).
  String klokVerzetOp(String datum);
  /// Settings, under the time of the morning message: when the user usually starts something ([tijd] as a clock time).
  String meldTijdTip(String tijd);
  /// The button of that tip: puts the message at [tijd].
  String meldTijdZet(String tijd);
  /// Under "Je huis gebruikt altijd ongeveer": opens the help that works it out from two meter readings.
  String get nachtMeten;
  /// In that help: what to do.
  String get nachtMetenUitleg;
  /// Its first field: the reading at bedtime.
  String get nachtStandAvond;
  /// Its second field: the reading in the morning.
  String get nachtStandOchtend;
  /// Its third field: the hours between the two.
  String get nachtUren;
  /// The answer of that help ([watt] as S.watt).
  String nachtUitkomst(String watt);
  /// That help: the numbers give no possible answer.
  String get nachtKanNiet;
  /// The balcony trial: takes the set over as the household's own panels.
  String get balkonOvernemen;
  /// Under that button: what it does.
  String get balkonOvernemenUitleg;
  /// A month with its year ("november 2026"), in the case it has in a sentence.
  String maandMetJaar(int month, int year);
  /// The button and the title of the screen with the runs of each month.
  String get perMaand;
  /// On that screen: whose runs these are.
  String get perMaandTelefoon;
  /// On that screen, when older runs have no month: where they are.
  String perMaandEerder(String sinds);
  /// Under "since you started": the month of the first run ([maand] from maandMetJaar).
  String eersteBeurt(String maand);
  /// Under the hourly price card where the prices are a forecast that is
  /// remade during the day, and the last one is more than a day old.
  /// [tijd]: when it was made ("gisteren 07:00").
  String prijsVerwachtingOud(String tijd);

  /// At the automatic backup: the file from before a log was damaged.
  String backupLogBestand(String bestand);

  /// In the overview, once: a log was damaged, so older entries may be
  /// missing.
  String get logBeschadigd;

  /// The yield dialog for a day the user picked: its title and question.
  String get opbrengstTitelDag;
  String get opbrengstVraagDag;

  /// An entered yield far from what the app expected ([verwacht]): asked
  /// once before it is kept; [knop] is the save button's own label.
  String opbrengstKlopt(String verwacht, String knop);

  /// What the answers to [vraag] changed in the forecast, in percent.
  String antwoordFactor(int pct, String vraag, {required bool lager});

  /// The line instead of the dryer in the list of all tips (any season).
  String get tipLijnLijst;

  /// The sun the app expected in the measured hours only.
  String grafiekVerwachtGemeten(String kwh);

  /// Under the runs file's button: how far back it goes.
  String csvBereik(int dagen);

  /// The money of the runs with a known price, where others had none.
  String bespaardBekend(String bedrag);
}

/// The active language. A plain variable rather than an InheritedWidget,
/// because the background isolate builds notification texts without a
/// widget tree.
// ignore: non_constant_identifier_names
Strings S = const StringsNl();

/// The names of the user's own appliances by id, so every plan text can
/// name them ([Strings.applianceName]). The one registry left of the five
/// process globals `Settings.toAppliances()` used to set (review 5, §8.2):
/// it is seeded only from the ACTIVE settings ([useApplianceNames], called
/// by `Settings.load`, `Settings.save` and Today's load), never by another
/// Settings object (a housemate's settings, a phone-move file). Kept as a
/// registry because ~40 texts across the app, the background and the
/// widget name a run; passing names to each was judged too noisy.
final customApplianceNames = <String, String>{};

/// Group J (94): an own appliance's name written in the other direction
/// than the language (a Hebrew name in Dutch, a Latin one in Arabic) in
/// a first-strong isolate (FSI … PDI), so the words and numbers around it
/// keep their order ("מייבש 2: zet de timer op 3 uur"). A name in the
/// language's own direction stays exactly as typed.
String isolateOwnName(String name, {required bool rtl}) {
  final other = rtl
      ? RegExp(r'[A-Za-z\u00C0-\u024F\u0370-\u03FF\u0400-\u04FF'
          r'\u3040-\u30FF\u4E00-\u9FFF]')
      : RegExp(r'[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');
  return other.hasMatch(name) ? '\u2068$name\u2069' : name;
}

/// Seeds [customApplianceNames] from the active settings' own appliances
/// ([names]: id → name).
void useApplianceNames(Map<String, String> names) {
  customApplianceNames
    ..clear()
    ..addAll(names);
}

/// Rebuild trigger for the MaterialApp locale.

final appLanguage = ValueNotifier<AppLanguage>(AppLanguage.nl);

/// P024-0, P024-1: whether the active settings' country writes the Swiss
/// way (Switzerland, Liechtenstein); set by [useRegion].
bool get swissRegion => _swissRegion;
var _swissRegion = false;

/// P024-0, P024-1: the active settings' country ([Settings.load],
/// [Settings.save], Today's load, as [useApplianceNames]): in
/// Switzerland and Liechtenstein German loses its "ß" and German and
/// Italian write a decimal point. Applies to the language in use.
/// [iso]: the place's own country code (a place in the world); Latin
/// America has its own Spanish words ([StringsEsLatam]) and part of it a
/// decimal point ([StringsEsMx]).
void useRegion(Country country, {String? iso}) {
  final swiss = country == Country.ch || country == Country.li;
  final austria = country == Country.at;
  final mexico = _pointCountries.contains(iso);
  final american = iso == 'US' || iso == 'PR';
  final latin = mexico || _latinCommaCountries.contains(iso);
  if (swiss == _swissRegion &&
      austria == _austrianRegion &&
      mexico == _mexicanRegion &&
      latin == _latinRegion &&
      american == _americanRegion) {
    return;
  }
  _swissRegion = swiss;
  _austrianRegion = austria;
  _mexicanRegion = mexico;
  _latinRegion = latin;
  _americanRegion = american;
  S = _regional(appLanguage.value);
}

/// P025-3: whether the active settings' country is Austria; set by
/// [useRegion]. German then says "Jänner" ([StringsDeAt]).
bool get austrianRegion => _austrianRegion;
var _austrianRegion = false;

/// Whether the active settings' place is where Spanish has a decimal point
/// ([StringsEsMx]); set by [useRegion].
bool get mexicanRegion => _mexicanRegion;
var _mexicanRegion = false;
var _latinRegion = false;
var _americanRegion = false;

/// Whether [regionWords] changes words of [language] here.
bool hasRegionWords(AppLanguage language) => switch (language) {
      AppLanguage.es => _latinRegion,
      AppLanguage.en => _americanRegion,
      AppLanguage.de => _swissRegion,
      _ => false,
    };

/// [text] of a list outside [Strings] (the help page), with the words of the
/// active settings' country: the page then names the buttons as the app does.
String regionWords(AppLanguage language, String text) => switch (language) {
      AppLanguage.es when _latinRegion => latinSpanish(text),
      AppLanguage.en when _americanRegion => american(text),
      // P024-0: Swiss German writes "ss" for every "ß".
      AppLanguage.de when _swissRegion => text.replaceAll('ß', 'ss'),
      _ => text,
    };

/// Unicode CLDR, es-XX numbers (see mexican_es.dart).
const _pointCountries = {
  'MX', 'US', 'PR', 'GT', 'HN', 'SV', 'NI', 'PA', 'CU', 'DO', 'PE', //
};
const _latinCommaCountries = {
  'AR', 'BO', 'CL', 'CO', 'CR', 'EC', 'PY', 'UY', 'VE', //
};

/// The texts of [language] as the active settings' country writes them.
Strings _regional(AppLanguage language) =>
    Strings.of(language,
        swiss: _swissRegion,
        austrian: _austrianRegion,
        mexican: _mexicanRegion,
        latin: _latinRegion,
        american: _americanRegion);

void useLanguage(AppLanguage language) {
  S = _regional(language);
  // u2a11y (D55): a window on its own is isolated in Arabic and Hebrew.
  useRtlText(language.isRtl);
  // u2a11y (dim 64): the week as the date pickers start it.
  useWeekStart(switch (language) {
    AppLanguage.he => DateTime.sunday,
    AppLanguage.ar => DateTime.saturday,
    _ => DateTime.monday,
  });
  appLanguage.value = language;
}

/// GROUP-AA (angle 266): the app language for a phone that has not chosen
/// one: the first of the phone's languages the app is translated into
/// ([AppLanguage.fromLocales]), not just the first language. [d.locale]
/// goes first: it is the head of [d.locales] on a phone, and the one a
/// test sets.
AppLanguage deviceLanguage(PlatformDispatcher d) => AppLanguage.fromLocales([
      (d.locale.languageCode, d.locale.countryCode),
      for (final l in d.locales) (l.languageCode, l.countryCode),
    ]);

/// Update 1 (u1money, dim 28): [v] with [digits] decimals, without the
/// minus sign of a value that rounds to zero ("-0,000" for an exchange
/// price of −0,00002): what every language's [Strings.decimal] starts from.
String fixedDigits(double v, int digits) {
  final t = v.toStringAsFixed(digits);
  return RegExp(r'^-0(\.0*)?$').hasMatch(t) ? t.substring(1) : t;
}

/// T1 (u1taal): the kinds of fixed-hours tariff the rule book has, each
/// with one description per language ([Strings.tariefNaam]).
enum TariefSoort { tweeTijden, tijdvakken, nachtLaag, middag, netUren }

/// The kind of the rule book's tariff [id] (app/regels/tariffs.json), or
/// null for one not described yet (its official name is shown alone).
TariefSoort? tariefSoort(String id) => switch (id) {
      'nl_dubbel' || 'nl_dubbel_zuid' || 'be_wal_bi' || 'be_bru_bi' ||
      'it_f1f23' ||
      'uy_trd' || 'il_taoz' =>
        TariefSoort.tweeTijden,
      'uy_trt' || 'li_flex' => TariefSoort.tijdvakken,
      final p when p.startsWith('pt_bi') => TariefSoort.tweeTijden,
      final p when p.startsWith('es_20td') => TariefSoort.tijdvakken,
      'it_f123' || 'on_tou' || 'us_pge_etouc' || 'ie_smart' =>
        TariefSoort.tijdvakken,
      // Rule book import of 29 November 2026 (regels-alle-landen-2026-12).
      'hu_a2' || 'md_zi_noapte' || 'mk_nt' || 'mn_2rate' || 'hr_bijeli' ||
      'kh_solar_night' || 'fr_tempo' =>
        TariefSoort.tweeTijden,
      'th_tou' || 'th_tou_pea' || 'my_tou' || 'lk_tou' || 'mn_3rate' ||
      'za_eskom_homeflex' || 'bc_tod' || 'us_xcel_co_tou' ||
      'us_sce_tou_d_4_9pm' || 'us_aps_tou_4_7' =>
        TariefSoort.tijdvakken,
      // Taiwan (27 December 2026).
      'tw_tou2' => TariefSoort.tweeTijden,
      'tw_tou3' => TariefSoort.tijdvakken,
      // Rule book of 25 December 2026: more grid companies and utilities.
      'se_vattenfall_tid' || 'fi_yosiirto' || 'fi_kausisiirto' ||
      'no_bkk' || 'no_glitre_arva' =>
        TariefSoort.netUren,
      'ch_winterthur' || 'bg_dn' || 'ua_2zone' || 'us_pse_tou' || 'us_ga_nights' ||
      'us_oge_smarthours' || 'us_coned_tou' || 'us_pnm_tod' =>
        TariefSoort.tweeTijden,
      'be_wal_impact' || 'ua_3zone' || 'us_seattle_tou' ||
      'us_pse_tou_super' || 'us_srp_e28' || 'us_ga_overnight' ||
      'us_oge_overnight' || 'us_evergy_default' || 'us_evergy_nights' ||
      'us_dominion_1g' =>
        TariefSoort.tijdvakken,
      final b when b.startsWith('br_') => TariefSoort.tijdvakken,
      // Rule book of 29 November 2026 (India, sub-regions, re-check):
      // cheap day hours for smart meters, no dear block.
      'in_msedcl_tod' || 'in_mp_smart_tod' || 'in_gj_smart_tou' =>
        TariefSoort.middag,
      'in_bihar_tod' || 'in_kseb_tod' || 'za_cpt_rtou' || 'cr_cnfl_trh' ||
      'cr_esph_trh' || 'cr_ice_trh' || 'tr_uc_zaman' =>
        TariefSoort.tijdvakken,
      // Slovenia's blocks are the grid tariff's time blocks.
      'si_bloki_2027' => TariefSoort.netUren,
      'on_ulo' => TariefSoort.nachtLaag,
      // Persona audit F7/F11 (6 December 2026): opt-in presets, hours only.
      'gb_octopus_go' || 'gb_octopus_intelligent_go' =>
        TariefSoort.tweeTijden,
      'gb_octopus_cosy' || 'nz_contact_good_nights' => TariefSoort.tijdvakken,
      // 25 December 2026: Poland, Greece, Pakistan, Japan, more US plans
      // and more suppliers in Great Britain and New Zealand.
      'us_dte_tod_3_7' || 'us_consumers_summer' || 'gb_eon_next_drive' ||
      'gb_edf_ev' || 'nz_genesis_evhome' || 'nz_mercury_flex' =>
        TariefSoort.tweeTijden,
      final p when p.startsWith('pl_') => TariefSoort.tweeTijden,
      'gr_g1n' => TariefSoort.tweeTijden,
      'pk_tou' || 'us_smud_tod' || 'us_sdge_tou_dr1' || 'us_pge_or_tod' ||
      'jp_chubu_smart' || 'jp_kyuden_ohisama' ||
      'nz_electrickiwi_movemaster' =>
        TariefSoort.tijdvakken,
      // 25 December 2026: Switzerland, Japan, India and Australia, more
      // suppliers and grid companies.
      'ch_primeo_aktiv' || 'jp_hepco_etime3' || 'jp_hokuriku_night12' ||
      'jp_kyuden_night' || 'in_od_tod' || 'au_endeavour_tou' ||
      'au_sapn_tou' || 'au_sapn_electrify' =>
        TariefSoort.tijdvakken,
      'jp_yonden_hirutoku' || 'in_cg_tod' => TariefSoort.middag,
      'au_essential_tou' => TariefSoort.tweeTijden,
      final p when p.startsWith('jp_tohoku_') => TariefSoort.tweeTijden,
      'jp_chugoku_denka' || 'jp_yonden_denka_e' || 'jp_kyuden_jikantai' =>
        TariefSoort.tweeTijden,
      // 25 December 2026: more utilities and regions, by their number of
      // price levels; Austria's is the network charge.
      'us_tep_tou' || 'us_li_tod' || 'us_fpl_rtr' || 'us_bge_rd' ||
      'us_potomac_tou' || 'us_ppl_tou' || 'us_ct_rate7' || 'us_gmp_r11' ||
      'us_ftcollins_tod' || 'us_csu_energywise' || 'us_bhe_co_tou' ||
      'us_nve_south_tou' || 'us_ameren_eve' || 'us_ameren_overnight' ||
      'us_liberty_mo_tc' || 'us_rmp_ut_tou' || 'us_al_rta' || 'us_pso_tod' ||
      'us_epe_tx_tod' || 'us_ku_rtod' || 'us_santee_rt' || 'us_aep_ohio_tou' ||
      'us_pacific_or_tou' || 'us_pacific_wa_tou' || 'ca_ns_tou' ||
      'us_nj_jcpl_rt' || 'ch_geneve_double' || 'ch_lausanne_double' ||
      'ba_fbih_2tar' || 'ba_rs_2tar' =>
        TariefSoort.tweeTijden,
      'us_oru_tou' || 'us_natgrid_ny_vtou' || 'us_li_super' ||
      'us_duke_fl_rst' || 'us_teco_rsvp' || 'us_peco_tou' || 'us_fe_pa_tou' ||
      'us_nj_pseg_tou' || 'us_unitil_tou' || 'us_mnpower_tod' ||
      'us_sce_tou_d_5_8pm' || 'us_pge_eelec' || 'us_ladwp_r1b' ||
      'us_ameren_smart' || 'us_idaho_s5' || 'us_pec_tou' || 'us_epe_nm_tod' ||
      'us_mge_tou_2027' || 'us_wps_rg5' || 'us_alliant_wi_tod' ||
      'us_desc_tou' || 'us_midamerican_tou' || 'us_apco_va_stou' ||
      'us_consumers_night' || 'us_dte_overnight' || 'za_citypower_tou' ||
      'ca_ns_tod' || 'us_hi_shift' || 'us_versant_eco' || 'us_comed_tod' =>
        TariefSoort.tijdvakken,
      // More utilities of 25 December 2026, the same way.
      'us_lansing_res1' || 'us_mlgw_tou' || 'us_kub_tou' ||
      'us_epb_time_shift' || 'us_epb_night_shift' || 'us_mte_niteflex' ||
      'us_cleco_touch' || 'us_duke_oh_td' || 'us_kypower_rstod' ||
      'us_fleming_mason_tod' || 'us_lpea_tou' || 'us_mpei_tou' ||
      'us_holycross_tou' || 'us_pvrea_atou' || 'us_unitedpower_rtd1' ||
      'us_xcel_mn_tod' || 'us_dakota_tod' || 'us_swlp_tod' ||
      'us_waunakee_rg2' || 'us_mdu_tod' || 'us_novec_ev' || 'us_rmp_wy_tou' ||
      'us_pepco_md_tou' || 'us_delmarva_de_tou' || 'us_eversource_nh_otod2' ||
      'us_roanoke_tod' || 'us_dominion_nc_1t' || 'us_nve_north_tou' ||
      'us_sps_nm_tou' || 'us_losalamos_tou' || 'us_uns_tou' || 'us_vec_11' ||
      'us_burlington_rt' || 'us_truckee_tou' || 'us_alameda_ev' ||
      'us_healdsburg_e7' || 'us_entergy_tx_tod' || 'us_tx_reliant_nights' ||
      'us_tx_txu_ev_nights' || 'us_tx_constellation' =>
        TariefSoort.tweeTijden,
      'us_austin_tou' || 'us_madison_nj_tou' || 'us_riverside_dtou' ||
      'us_demco_tou' || 'us_evergy_ks_tou' || 'us_evergy_ks_two' ||
      'us_dakota_tod3' || 'us_austinmn_tou' || 'us_rpu_tou' ||
      'us_nppd_ratewise' || 'us_chec_tou' || 'us_concord_tod' ||
      'us_jcremc_tou' || 'us_boone_tou' || 'us_coweta_tou' ||
      'us_cobb_niteflex' || 'us_vec_12' || 'us_paloalto_e1tou' ||
      'za_ekurhuleni_h' || 'za_twk_tou' || 'us_unitil_ma' =>
        TariefSoort.tijdvakken,
      'at_snap' || 'li_net' => TariefSoort.netUren,
      // Germany, § 14a EnWG Modul 3: the grid fee per time of day.
      final p when p.startsWith('de_m3_') => TariefSoort.netUren,
      // R3 (round 4): Tasmania's Tariff 93 is peak and off-peak (cheap at
      // midday and at night, au_tou_tas), not cheap midday hours only.
      // So are Western Australia's Midday Saver and Queensland's 12E.
      'au_tou_tas' || 'au_wa_midday' || 'au_qld_tou' =>
        TariefSoort.tijdvakken,
      final p when p.startsWith('au_') => TariefSoort.middag,
      final p when p.startsWith('ch_') => TariefSoort.tweeTijden,
      'dk_net' || 'ee_vork2' || 'no_elvia' => TariefSoort.netUren,
      _ => null,
    };

/// "3,1–7,4", or "3,2" when both ends read the same (never "3,2–3,2").
String oneOrRange(String low, String high, [String dash = '–']) =>
    low == high ? low : '$low$dash$high';
