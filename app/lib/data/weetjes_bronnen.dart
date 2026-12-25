import '../core/regelboek.dart' show RuleMeta, allRuleMetas, shelfLifeCounts;
import 'countries.dart';
import 'places.dart';

/// GROUP-N (angle 140): the weetjes were researched in October and
/// November 2026 (internal notes, the rule checks
/// of 2 and 3 November). As the rule book does for an amount or an hour
/// (core/regelboek.dart: shown until six months after its review day), a
/// weetje with a number is shown until six months after a review one
/// year on (1 November 2027). An app not updated by then shows only the
/// weetjes without a number: more careful, never an old amount as now.
/// Move this date with each review of the weetjes.
const kWeetjesHideAfter = '2028-05-01';

/// Whether a weetje with a number is past its shelf life on [day]
/// ('yyyy-mm-dd'). Off in the tests unless a test switches the shelf
/// life on ([shelfLifeCounts]).
bool weetjesStale(String day) =>
    shelfLifeCounts && day.compareTo(kWeetjesHideAfter) > 0;

/// A source behind a "weetje": the publisher's name and a link.
class Bron {
  final String naam;
  final String url;
  const Bron(this.naam, this.url);
}

/// What the app knows about one weetje besides its text.
class WeetjeInfo {
  final List<Bron> bronnen;

  /// Only shown in these regions; null: everywhere in the country.
  final Set<Region>? regions;

  /// About buying a home battery: not shown off-grid (the battery is
  /// there already).
  final bool homeBattery;

  /// R12 #17: a text about something that ends on a date: from this day
  /// ('yyyy-mm-dd', on the town's clock) it is no longer shown; it would
  /// be wrong then. Null: no end date.
  final String? until;

  /// Decision D4 (15 November 2026): a change that no official source
  /// confirms as in force stays hidden. The text stays in the strings so
  /// it can come back once a source is found.
  final bool pending;

  /// a25fix7 (rules-1): the rule of the rule book whose amount or limit
  /// the weetje repeats ('gap-nl', 'plug-be', …), or null. Such a weetje
  /// is shown only while the app shows that rule's number elsewhere:
  /// not withdrawn, within its shelf life and not ended ([ruleAllows]).
  /// A rule that starts later does not hide it: the weetje may announce it
  /// (Austria's quarter-hour peak).
  final String? ruleId;

  /// Research of 24 November 2026 (Switzerland's 2027 prices): the first
  /// day the text holds ('yyyy-mm-dd', on the town's clock); before it,
  /// it is not shown. Null: from now on.
  final String? from;
  const WeetjeInfo(this.bronnen,
      [this.regions, this.homeBattery = false, this.until, this.pending = false])
      : ruleId = null,
        from = null;

  /// A weetje that repeats the number of the rule [ruleId].
  const WeetjeInfo.ofRule(String this.ruleId, this.bronnen,
      [this.regions, this.homeBattery = false, this.until, this.pending = false])
      : from = null;

  /// A weetje with the number of the rule [ruleId] that holds only from
  /// [from] (a price a source fixed for next year) until [until].
  const WeetjeInfo.ofRuleFrom(String this.from, String this.ruleId,
      this.bronnen, this.until)
      : regions = null,
        homeBattery = false,
        pending = false;

  /// Whether the text is true on [day] ('yyyy-mm-dd').
  bool shownOn(String day) =>
      !pending &&
      (from == null || day.compareTo(from!) >= 0) &&
      (until == null || day.compareTo(until!) < 0);

  /// Whether the rule behind the weetje still allows its number on [day]
  /// (always without a [ruleId]).
  bool ruleAllows(String day) {
    final id = ruleId;
    if (id == null) return true;
    final m = _metaById[id];
    if (m == null) return false;
    final until = m.validUntil;
    return !m.withdrawn &&
        !m.stale(day) &&
        (until == null || day.compareTo(until) <= 0);
  }
}

final Map<String, RuleMeta> _metaById = {
  for (final m in allRuleMetas) m.id: m,
};

/// The sources (and regions) of each weetje of [c], in the same order as
/// `S.weetjes(c)`. The same in every language. Researched on 18 October
/// 2026 (internal notes).
List<WeetjeInfo> weetjesInfo(Country c) => switch (c) {
      Country.nl => const [
          // LAUNCH-FLAGS (kFacts on): "Salderen stopt … op 1 januari 2027"
          // is about the future; from that day it would read wrong.
          WeetjeInfo([Bron('Rijksoverheid', 'https://www.rijksoverheid.nl/themas/klimaat-milieu-en-natuur/energie-thuis/salderingsregeling')], null, false, '2027-01-01'),
          WeetjeInfo([Bron('Consumentenbond', 'https://www.consumentenbond.nl/energie-vergelijken/blijft-de-salderingsregeling-toch-bestaan')]),
          WeetjeInfo.ofRule('gap-nl', [Bron('Consumentenbond', 'https://www.consumentenbond.nl/zonnepanelen/terugleverkosten'), Bron('Keuze.nl', 'https://www.keuze.nl/nieuws/terugleververgoeding-2027-budget-energie-stijgt')]),
          WeetjeInfo([Bron('ANWB', 'https://www.anwb.nl/energie/zonnepanelen/zonnepanelen-uitzetten-bij-negatieve-stroomprijs'), Bron('Energievergelijk', 'https://www.energievergelijk.nl/nieuws/ik-haal-ze-van-mijn-dak-dit-kost-het-uitzetten-van-je-zonnepanelen-in-2027')]),
          WeetjeInfo([Bron('Milieu Centraal', 'https://www.milieucentraal.nl/energie-besparen/zonnepanelen/thuisbatterij-zonne-energie-opslaan/'), Bron('Consumentenbond', 'https://www.consumentenbond.nl/zonnepanelen/thuisbatterij')], null, true),
          WeetjeInfo([Bron('Milieu Centraal', 'https://www.milieucentraal.nl/energie-besparen/zonnepanelen/verbruik-zelf-meer-zonnestroom/'), Bron('Kassa', 'https://www.bnnvara.nl/kassa/artikelen/voorkom-woningbrand-zo-gebruik-je-elektrische-apparaten-veilig')]),
          // Weetjes editor (Netherlands), research of 27 November 2026:
          // each quote checked on the page that day. A weetje with a
          // number ends on 1 January 2028 (review a year on), unless it
          // repeats a rule of the rule book.
          // The peak hours repeat grid-peak-nl (app/regels/grid_peak.json).
          WeetjeInfo.ofRule('grid-peak-nl', [Bron('Rijksoverheid', 'https://www.rijksoverheid.nl/actueel/nieuws/2025/12/15/overheid-herhaalt-campagne-om-stroomverbruik-tijdens-piekuren-te-verminderen')]),
          WeetjeInfo([Bron('Rijksoverheid', 'https://www.rijksoverheid.nl/documenten/vraag-en-antwoord/energie-thuis/heb-ik-een-vergunning-nodig-om-zonnepanelen-op-mijn-dak-te-plaatsen')]),
          // "Consumenten zijn wettelijk verplicht te melden dat ze stroom
          // gaan opwekken en terugleveren" (Netbeheer Nederland factsheet).
          WeetjeInfo([Bron('Netbeheer Nederland (Stedin)', 'https://www.stedin.net/-/media/project/online/files/aansluiting/tips-voor-installateurs.pdf')]),
          WeetjeInfo([Bron('RVO', 'https://www.rvo.nl/onderwerpen/netcongestie/registreer-uw-batterijsysteem')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Belastingdienst', 'https://www.belastingdienst.nl/wps/wcm/connect/nl/btw/content/zonnepanelen-nultarief')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Belastingdienst', 'https://www.belastingdienst.nl/wps/wcm/connect/nl/btw/content/zonnepanelen-nultarief')], null, false, '2028-01-01'),
          // Climate normal 1991-2020.
          WeetjeInfo([Bron('KNMI', 'https://www.knmi.nl/kennis-en-datacentrum/uitleg/zonnig')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('KNMI', 'https://www.knmi.nl/over-het-knmi/nieuws/zonnestraling-in-december-vergeleken-met-juni')]),
          WeetjeInfo([Bron('KNMI', 'https://www.knmi.nl/kennis-en-datacentrum/uitleg/zonneschijn')]),
          // "In Nederland is dat 's-zomers rond half twee."
          WeetjeInfo([Bron('KNMI', 'https://www.knmi.nl/over-het-knmi/nieuws/variaties-in-zonkracht')]),
          WeetjeInfo([Bron('RVO', 'https://www.rvo.nl/nieuws/minder-groei-zonne-energie-2025')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Milieu Centraal', 'https://www.milieucentraal.nl/energie-besparen/apparaten-in-huis/vaatwasser/')], null, false, '2028-01-01'),
        ],
      Country.be => const [
          WeetjeInfo([Bron('Homegrade', 'https://homegrade.brussels/wp-content/uploads/2025/07/Homegrade_ficheinfo_energies_panneaux-solaires-photovoltaiques-rentabilite_FR.pdf'), Bron('Test-Aankoop', 'https://www.test-aankoop.be/woning-energie/hernieuwbare-energie/dossier/einde-terugdraaiende-teller')], {Region.flanders, Region.brussels}),
          WeetjeInfo.ofRule('capacity-be-vlg', [Bron('VREG', 'https://www.vlaamsenutsregulator.be/elektriciteit-en-aardgas/nettarieven/capaciteitstarief/tips-om-je-verbruik-te-spreiden-met-een-digitale-meter'), Bron('callmepower', 'https://callmepower.be/nl/energie/gids/tarief/capaciteitstarief')], {Region.flanders}),
          WeetjeInfo.ofRule('be_wal_bi', [Bron('CWaPE', 'https://www.cwape.be/sites/default/files/cwape-documents/2025.11.03-Tarifs%20distribution%202026_CP.pdf'), Bron('Test-Achats', 'https://www.test-achats.be/maison-energie/gaz-electricite-mazout-pellets/dossier/tarification-incitative-electricite')], {Region.wallonia}),
          // Fixer 57: tied to old-be-wal (only installations up to 10 kW).
          WeetjeInfo.ofRule('old-be-wal', [Bron('Test-Achats', 'https://www.test-achats.be/maison-energie/panneaux-solaires/news/fin-compteur-qui-tourne-a-l-envers-wallonie'), Bron('Wallonie.be', 'https://www.wallonie.be/fr/actualites/panneaux-photovoltaiques-fin-du-compteur-qui-tourne-lenvers')], {Region.wallonia}),
          WeetjeInfo.ofRule('plug-be', [Bron('Vlaanderen.be', 'https://www.vlaanderen.be/bouwen-wonen-en-energie/groene-energie/zonnepanelen/stekkerzonnepanelen-en-stekkerbatterijen-in-vlaanderen')], {Region.flanders}),
          WeetjeInfo([Bron('Mijn Fluvius', 'https://mijn.fluvius.be/verbruik')], {Region.flanders}),
          // Research of 24 November 2026 (landenregels-wereld-2026-11,
          // 01-correcties-app.json): Brugel decision 390. The capacity
          // part is on the power made available, not the measured peak,
          // so no capacity rule (no "one after another" advice).
          WeetjeInfo([Bron('Brugel', 'https://brugel.brussels/publication/document/decisions/2026/fr/DECISION-390-TARIFICATION-EVOLUEE.pdf')], {Region.brussels}, false, '2030-01-01'),
          // The same research: Vlaanderen.be on the end of the exclusive
          // night tariff and its switching signal.
          WeetjeInfo([Bron('Vlaanderen.be', 'https://www.vlaanderen.be/bouwen-wonen-en-energie/elektriciteit-en-aardgas/factuur-voor-elektriciteit-en-aardgas/energiefactuur-voor-elektriciteit-of-aardgas/afbouw-van-exclusief-nachttarief-en-steunmaatregelen')], {Region.flanders}, false, '2028-01-01'),
          WeetjeInfo([Bron('Selectra', 'https://selectra.be/nl/energie/nieuws/thuisbatterijen-vlaanderen-2026')], null, true),
          WeetjeInfo([Bron('Test-Aankoop', 'https://www.test-aankoop.be/huishoudelektro/droogkasten/dossier/brandveiligheid'), Bron('VRT NWS', 'https://www.vrt.be/vrtnws/nl/2020/03/09/droogkast-in-brand-eigenaar-gelukkig-thuis/')]),
          // Belgium editor, research of 27 November 2026 (quotes checked
          // on each page that day). Texts with a number end on a date.
          WeetjeInfo([Bron('KMI', 'https://www.meteo.be/nl/klimaat/klimaat-van-belgie/het-belgische-klimaat-maand-na-maand/juli')]),
          WeetjeInfo([Bron('CREG', 'https://www.creg.be/nl/consumenten/energiemarkt/soorten-energiecontracten-voor-elektriciteit-en-aardgas')]),
          WeetjeInfo([Bron('Vlaanderen.be', 'https://www.vlaanderen.be/bouwen-wonen-en-energie/groene-energie/warmtepompboiler')]),
          WeetjeInfo([Bron('VREG', 'https://www.vlaamsenutsregulator.be/elektriciteit-en-aardgas/nettarieven/capaciteitstarief')], {Region.flanders}),
          // The grid fees of 2027 (VNR press release PERS-2026-02).
          WeetjeInfo([Bron('Vlaamse Nutsregulator', 'https://www.vlaamsenutsregulator.be/nieuws-en-persoverzicht/pers-2026-02')], {Region.flanders}, false, '2028-01-01'),
          WeetjeInfo([Bron('Vlaanderen.be', 'https://www.vlaanderen.be/bouwen-wonen-en-energie/elektriciteit-en-aardgas/digitale-meter')], {Region.flanders}, false, '2029-07-01'),
          WeetjeInfo([Bron('Vlaanderen.be', 'https://www.vlaanderen.be/bouwen-wonen-en-energie/groene-energie/stroomvoorspeller')], {Region.flanders}),
          // Tarif Impact and the bihoraire hours: CWaPE's tariff method
          // runs 2025 to 2029.
          WeetjeInfo([Bron('CWaPE', 'https://tarifimpact.be/faq/'), Bron('CWaPE', 'https://www.cwape.be/sites/default/files/cwape-documents/2025.11.03-Tarifs%20distribution%202026_CP.pdf')], {Region.wallonia}, false, '2030-01-01'),
          WeetjeInfo([Bron('CWaPE', 'https://www.cwape.be/sites/default/files/cwape-documents/2025.11.03-Tarifs%20distribution%202026_CP.pdf')], {Region.wallonia}, false, '2030-01-01'),
          WeetjeInfo([Bron('CWaPE', 'https://www.cwape.be/node/146')], {Region.wallonia}, false, '2030-01-01'),
          WeetjeInfo([Bron('Brugel', 'https://brugel.brussels/publication/document/decisions/2026/fr/DECISION-390-TARIFICATION-EVOLUEE.pdf')], {Region.brussels}),
          // From 1 January 2030 the weekend is no longer all off-peak
          // (Brugel decision 390).
          WeetjeInfo([Bron('Sibelga', 'https://www.sibelga.be/fr/raccordements-compteurs/tarifs/tarif-jour-et-nuit-bihoraire')], {Region.brussels}, false, '2030-01-01'),
        ],
      Country.de => const [
          WeetjeInfo.ofRule('gap-de', [Bron('BDEW', 'https://www.bdew.de/service/daten-und-grafiken/bdew-strompreisanalyse/'), Bron('ADAC', 'https://www.adac.de/rund-ums-haus/energie/spartipps/einspeiseverguetung-pv-anlagen')]),
          WeetjeInfo([Bron('Verbraucherzentrale Hamburg', 'https://www.vzhh.de/print/pdf/node/5630'), Bron('Landratsamt Mühldorf', 'https://www.lra-mue.de/fileadmin/user_upload/aktuelles/pressemitteilungen/pressemitteilungen_2025/25-09-03_Solarspitzengesetz.pdf')]),
          WeetjeInfo([Bron('Verbraucherzentrale', 'https://www.verbraucherzentrale.de/wissen/energie/erneuerbare-energien/gesetze-und-normen-fuer-steckersolar-was-gilt-was-gilt-noch-nicht-90740')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('Verbraucherzentrale', 'https://www.verbraucherzentrale.de/wissen/energie/erneuerbare-energien/lohnen-sich-batteriespeicher-fuer-photovoltaikanlagen-24589')], null, true),
          WeetjeInfo([Bron('Stiftung Warentest', 'https://www.test.de/Waeschetrockner-Nicht-ohne-Aufsicht-5530166-0/')]),
          // Research of 24 November 2026: § 14a EnWG (dimmable wallbox,
          // heat pump, battery; Modul 3 only with such a device). The same
          // page, re-read 27 November 2026: "Das zeitvariable Netzentgelt
          // gilt für den gesamten Netzbezug, der über die Marktlokation
          // abgerechnet wird" (fixer 62).
          WeetjeInfo([Bron('Bundesnetzagentur', 'https://www.bundesnetzagentur.de/DE/Vportal/Energie/SteuerbareVBE/Netzentgelt_table.html')]),
          // Weetjes editor for Germany, research of 27 November 2026; each
          // quote re-read on the source that day. A text with a number has
          // no end date in its source: it ends with the general shelf life
          // (kWeetjesHideAfter), review by 1 November 2027.
          // § 12 (3) UStG, 0% since 1 January 2023, "nicht zeitlich befristet".
          WeetjeInfo([Bron('Bundesfinanzministerium', 'https://www.bundesfinanzministerium.de/Content/DE/FAQ/foerderung-photovoltaikanlagen.html')]),
          // § 554 BGB (BGH VIII ZR 248/25, 25 November 2026) and § 20 (2)
          // no. 5 WEG (BGBl. 2024 I Nr. 306, in force 17 October 2024).
          WeetjeInfo([Bron('Bundesgerichtshof', 'https://www.bundesgerichtshof.de/SharedDocs/Pressemitteilungen/DE/2026/2026226.html'), Bron('Bundesgesetzblatt', 'https://www.recht.bund.de/bgbl/1/2024/306/regelungstext.pdf?__blob=publicationFile&v=2')]),
          // § 3 Nr. 72 EStG: 30 kW (peak) on a family home (BMF letter of
          // 17 July 2023), feed-in pay included.
          WeetjeInfo([Bron('Bundesfinanzministerium', 'https://www.bundesfinanzministerium.de/Content/DE/Downloads/BMF_Schreiben/Steuerarten/Einkommensteuer/2023-07-17-Photovoltaikanlagen-Steuerbefreiung.pdf?__blob=publicationFile&v=4')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Bundesnetzagentur', 'https://www.bundesnetzagentur.de/DE/Vportal/Energie/Metering/artikel.html')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('SMARD (Bundesnetzagentur)', 'https://www.smard.de/en/15-minute-wholesale-prices-available-218078'), Bron('Bundesnetzagentur', 'https://www.bundesnetzagentur.de/DE/Allgemeines/DieBundesnetzagentur/Insight/Texte/Energiewende/Strompreis.html')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Bundesnetzagentur', 'https://www.bundesnetzagentur.de/SharedDocs/Pressemitteilungen/DE/2026/20260105_Smard.html')], null, false, kWeetjesHideAfter),
          // DWD means 1991-2020.
          WeetjeInfo([Bron('Deutscher Wetterdienst', 'https://www.dwd.de/DE/wetter/thema_des_tages/2023/10/16.html')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Deutscher Wetterdienst', 'https://www.dwd.de/DE/presse/pressekonferenzen/DE/2026/PK_2026_03_31/energiewetter_2025.pdf?__blob=publicationFile&v=2')]),
          WeetjeInfo([Bron('Umweltbundesamt', 'https://www.umweltbundesamt.de/umwelttipps-fuer-den-alltag/waschmaschine-bei-kauf-nutzung-auf-energieeffizienz')]),
          WeetjeInfo([Bron('Umweltbundesamt', 'https://www.umweltbundesamt.de/umwelttipps-fuer-den-alltag/geschirrspueler-im-eco-programm-wasser-strom-sparen')]),
          WeetjeInfo([Bron('Destatis', 'https://www.destatis.de/DE/Presse/Pressemitteilungen/2026/03/PD26_073_43312.html')], null, false, kWeetjesHideAfter),
          // Review round 3 (5 December 2026): § 42c (4) EnWG, "ab dem
          // 1. Juni 2026 innerhalb des Bilanzierungsgebietes eines
          // Elektrizitätsverteilernetzbetreibers"; (6): the consumer still
          // needs a supplier for the rest ("ergänzender Strombezug").
          WeetjeInfo([Bron('Gesetze im Internet (§ 42c EnWG)', 'https://www.gesetze-im-internet.de/enwg_2005/__42c.html')], null, false, kWeetjesHideAfter),
        ],
      Country.at => const [
          WeetjeInfo.ofRule('gap-at', [Bron('OeMAG', 'https://www.oem-ag.at/marktpreis/'), Bron('Salzburg AG', 'https://www.salzburg-ag.at/content/dam/web18/dokumente/pv/Preisblatt%20Solar_Einspeisetarif_2026.pdf'), Bron('Energie Klagenfurt', 'https://www.stw.at/wp-content/uploads/2026/08/260716_preisblatt_einspeisetarif-oeko-kraftwerk-ab-01082026.pdf')]),
          WeetjeInfo([Bron('BMWET', 'https://www.bmwet.gv.at/Services/Infos-FAQ/elwg-infos/spitzenkappung.html'), Bron('pv magazine', 'https://www.pv-magazine.de/2025/12/12/pv-austria-begruesst-elwg-kompromiss-keine-netzentgelte-fuer-photovoltaik-anlagen-bis-20-kilowatt/')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('Land Burgenland', 'https://www.burgenland.at/fileadmin/user_upload/Downloads/Wohnbaufoerderung/2026/Richtlinie_2026_Stromspeicher_final.pdf')], null, true),
          WeetjeInfo([Bron('Stiftung Warentest', 'https://www.test.de/Waeschetrockner-Nicht-ohne-Aufsicht-5530166-0/')]),
          // Research of 24 November 2026: SNAP, 1 April to 30 September,
          // 10:00 to 16:00, also in 2027 (E-Control). The source names no
          // year after 2027: hidden after the 2027 summer window. The 20%
          // is the 2026 cut; the 2027 cut waits for the final SNT-V 2027,
          // so the text names 2026 only (fixer 62).
          WeetjeInfo([Bron('E-Control', 'https://www.e-control.at/documents/d/guest/2026-10-12-presseunterlage_sne-g-v-pdf')], null, false, '2027-10-01'),
          // Austria weetjes editor, 27 November 2026 (sources re-read that
          // day). P2P sharing under the ElWG, in force on 1 October 2026.
          WeetjeInfo([Bron('BMWET', 'https://www.bmwet.gv.at/Services/Infos-FAQ/elwg-infos/elwg-buergerenergie.html'), Bron('Koordinationsstelle Energiegemeinschaften', 'https://energiegemeinschaften.gv.at/peer-to-peer-vertraege/')]),
          // EEG: no Erneuerbaren-Förderbeitrag, no Elektrizitätsabgabe,
          // reduced Netzentgelt in the local or regional zone.
          WeetjeInfo([Bron('Koordinationsstelle Energiegemeinschaften', 'https://energiegemeinschaften.gv.at/energiegemeinschaften-eeg-beg/')]),
          // "kurzzeitige Leistungsspitzen ... beim Einschalten von Geräten"
          // do not by themselves raise the billed quarter-hour value.
          WeetjeInfo([Bron('E-Control', 'https://www.e-control.at/documents/d/guest/2026-10-12-presseunterlage_sne-g-v-pdf')]),
          // WiNAP: 1 October to 31 March, 23:00 to 05:00, first in October
          // 2027; the size of the cut is not fixed yet, so no percentage.
          // The source names only the first winter: hidden after it.
          WeetjeInfo([Bron('E-Control', 'https://www.e-control.at/documents/d/guest/2026-10-12-presseunterlage_sne-g-v-pdf')], null, false, '2028-04-01'),
          // "Meist kann man die Viertelstundenmessung auch einfach selbst
          // im Kundenportal aktivieren."
          WeetjeInfo([Bron('E-Control', 'https://www.e-control.at/sommer-nieder-arbeitspreis')]),
          WeetjeInfo([Bron('BMWET', 'https://www.bmwet.gv.at/Services/Infos-FAQ/elwg-infos/elwg-dynamische-tarife.html')]),
          // Sozialtarif since 1 April 2026; the 6 ct is indexed every year,
          // so the text ends before the next indexation.
          WeetjeInfo([Bron('BMWET', 'https://www.bmwet.gv.at/Services/Infos-FAQ/sozialtarif.html'), Bron('E-Control', 'https://www.e-control.at/kosten-senken/sozialtarif')], null, false, '2027-04-01'),
          // Kesseltausch 2027: heat pump max. 5,000 euro, applications from
          // 4 January to 31 December 2027, before any order.
          WeetjeInfo([Bron('Sanierungsoffensive', 'https://www.sanierungsoffensive.gv.at/fileadmin/user_upload/2027/Infoblatt_Kesseltausch_2027_EFH.pdf')], null, false, '2028-01-01'),
          // Climate normals 1991-2020 (Excel on the page, sheet Strahlung,
          // am_y of s): Neusiedl am See 2107.3 h, Krimml 1358.9 h. Until
          // the next normal period (2001-2030).
          WeetjeInfo([Bron('GeoSphere Austria', 'https://klimaportal.geosphere.at/klimamittelwerte_1991_2020.html')], null, false, '2031-01-01'),
          // IEA PVPS Country Update Austria 2025; the 2026 update is
          // expected mid 2027.
          WeetjeInfo([Bron('nachhaltigwirtschaften.at', 'https://nachhaltigwirtschaften.at/de/iea/publikationen/2026/iea-pvps-country-updates-austria-2025.php')], null, false, '2027-07-01'),
          WeetjeInfo([Bron('Statistik Austria', 'https://www.statistik.at/fileadmin/announcement/2026/11/20261110KfzNeuzulassungenOktober2026.pdf')], null, false, '2027-11-01'),
          // Fixer 62: the rule book (plug_in.json, plug-at): less than
          // 800 W needs no Netzzugangsvertrag; notify the grid operator two
          // weeks before start (E-Control FAQ, the rule's own source).
          WeetjeInfo.ofRule('plug-at', [Bron('E-Control', 'https://www.e-control.at/documents/1785851/1811582/faq-mini-pv-anlagen.pdf/4ae8d201-921c-70f5-86e8-99bc4c68c240?t=1662024790027')]),
          // The rule book (app/regels/capacity.json, capacity-at; owner
          // decision 6 of 13 November 2026).
          WeetjeInfo.ofRule('capacity-at', [Bron('E-Control', 'https://www.e-control.at/documents/d/guest/2026-10-12-presseunterlage_sne-g-v-pdf')]),
        ],
      Country.ch => const [
          // Research of 24 November 2026: the 2026 median (27.7 Rp) holds
          // until 31 December 2026; from 1 January 2027 the 2027 median
          // (26.5 Rp, Federal Council / ElCom) in the next weetje.
          WeetjeInfo.ofRule('gap-ch', [Bron('ElCom', 'https://www.admin.ch/de/newnsb/8nuE_fvwnfqCu8OHNOwKu'), Bron('ewz', 'https://www.ewz.ch/de/ueber-ewz/newsroom/medienmitteilungen/2025/solar_rueckliefer_tarife_ab_2026.html')], null, false, '2027-01-01'),
          WeetjeInfo.ofRuleFrom('2027-01-01', 'gap-ch', [Bron('Bundesrat / ElCom', 'https://www.admin.ch/de/newnsb/1miE201yRzoA')], '2028-01-01'),
          // Legal basis: StromVV art. 19c para. 4 (AS 2025 139, in force
          // 1 January 2026): at most 3% of the yearly energy may be
          // curtailed. The 70% cap is how the utilities apply it.
          WeetjeInfo([Bron('CKW', 'https://www.ckw.ch/_Resources/Persistent/a/9/6/7/a9673a2508d4424b828a68609318f2fb34c60018/CKW%20Merkblatt%20Solarstromeinspeisung%202026.pdf'), Bron('WWZ', 'https://www.wwz.ch/-/media/ueber-wwz/medienmitteilungen/2025/2025_gemeinsame-mm-solarstromeinspeisung.pdf'), Bron('Fedlex (StromVV)', 'https://www.fedlex.admin.ch/filestore/fedlex.data.admin.ch/eli/oc/2025/139/de/html/fedlex-data-admin-ch-eli-oc-2025-139-de-html.html')]),
          // D4: shown again on 16 Nov 2026. The Federal Council decided it
          // on 27 May 2026 (admin.ch press release): the market price at
          // the moment of feed-in applies from 1 January 2027, minimum
          // compensation for < 150 kW unchanged
          // (internal notes).
          WeetjeInfo([Bron('Bundesrat', 'https://www.admin.ch/de/newnsb/dG_O0Uyp3C3luCjhuCUpR'), Bron('pv magazine', 'https://www.pv-magazine.de/2026/05/27/schweizer-verteilnetzbetreiber-duerfen-solarstrom-kuenftig-nach-marktpreis-vergueten/')]),
          WeetjeInfo([Bron('SRF', 'https://www.srf.ch/news/schweiz/strompreise-veraendern-sich-nach-ueber-60-jahren-heisst-es-immer-mehr-adieu-niedertarif')]),
          WeetjeInfo.ofRule('plug-ch', [Bron('ESTI', 'https://www.esti.admin.ch/inhalte/pdf/MUB/Deutsch/Mitteilungen/2014_2013/2014-07_plug-play_d.pdf')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('Kanton Aargau', 'https://www.ag.ch/media/kanton-aargau/bvu/energie/energieberatungaargau/informationsveranstaltungen/bvu-1922-faktenblatt-rz-einzelseiten-web.pdf')], null, true),
          WeetjeInfo([Bron('Stiftung Warentest', 'https://www.test.de/Waeschetrockner-Nicht-ohne-Aufsicht-5530166-0/')]),
          // Switzerland weetjes editor, research of 27 November 2026; each
          // quote re-read at the source that day. Review by 1 November
          // 2027 unless noted. §4.3.2: each one with a number ends on a date
          // (until): laws and prices from 2028, statistics with the next one.
          // StromVV art. 19e para. 3, art. 19h paras. 1 and 3 (in force
          // 1 January 2026): LEG discount 40%, 20% with a transformation.
          WeetjeInfo([Bron('Fedlex (StromVV)', 'https://www.fedlex.admin.ch/filestore/fedlex.data.admin.ch/eli/oc/2025/139/de/html/fedlex-data-admin-ch-eli-oc-2025-139-de-html.html')], null, false, '2028-01-01'),
          // EnV art. 12 para. 1bis let. a (6 Rp./kWh below 30 kW, in force
          // 1 January 2026); Federal Council 27 May 2026: minimum below
          // 150 kW unchanged, the difference paid out each quarter.
          WeetjeInfo([Bron('Fedlex (EnV)', 'https://www.fedlex.admin.ch/filestore/fedlex.data.admin.ch/eli/oc/2025/138/de/html/fedlex-data-admin-ch-eli-oc-2025-138-de-html.html'), Bron('Bundesrat', 'https://www.admin.ch/de/newnsb/dG_O0Uyp3C3luCjhuCUpR')], null, false, '2028-01-01'),
          // Pronovo FAQ: Neigungswinkelbonus (at least 75 degrees; 400
          // CHF/kW integrated from 1 January 2025, 200 CHF/kW attached).
          // Review by 1 June 2027.
          WeetjeInfo([Bron('Pronovo', 'https://pronovo.ch/de/foerderung/photovoltaik/haeufige-fragen/')], null, false, '2027-07-01'),
          // Pronovo FAQ: at least 2 kW and a fixed location.
          WeetjeInfo([Bron('Pronovo', 'https://pronovo.ch/de/foerderung/photovoltaik/haeufige-fragen/')], null, false, '2028-01-01'),
          // Federal Council / ElCom, 8 September 2026: 2027 median energy
          // 11.35 and grid 10.94 Rp./kWh (profile H4). Ends with 2027.
          WeetjeInfo([Bron('Bundesrat / ElCom', 'https://www.admin.ch/de/newnsb/1miE201yRzoA')], null, false, '2028-01-01'),
          // StromVV art. 18 paras. 5 and 6 (in force 1 January 2026).
          WeetjeInfo([Bron('Fedlex (StromVV)', 'https://www.fedlex.admin.ch/filestore/fedlex.data.admin.ch/eli/oc/2025/139/de/html/fedlex-data-admin-ch-eli-oc-2025-139-de-html.html')], null, false, '2028-01-01'),
          // EnergieSchweiz: washing machine about 10%; eco programme,
          // 20-30 degrees, the quick programme uses more.
          WeetjeInfo([Bron('EnergieSchweiz', 'https://www.energieschweiz.ch/stories/stromverbrauch-optimieren/'), Bron('EnergieSchweiz', 'https://www.energieschweiz.ch/wohnen/haushaltsgeraete/waschmaschine/')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://www.energieschweiz.ch/wohnen/haushaltsgeraete/geschirrspueler/')]),
          // BFE / Swissolar, Statistik Sonnenenergie 2025 (9 July 2026):
          // 7948 GWh, 13.71% of final consumption. A 2025 figure; the
          // 2026 figure is due in July 2027.
          WeetjeInfo([Bron('BFE / Swissolar', 'https://pubdb.bfe.admin.ch/de/publication/download/12679')], null, false, '2027-08-01'),
          // BFE, reference market prices (art. 15 EnFV): PV, April 2026,
          // 23.01 CHF/MWh without VAT. A past month: stays true.
          WeetjeInfo([Bron('BFE', 'https://pubdb.bfe.admin.ch/de/publication/download/11515')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('BFE / MeteoSchweiz / swisstopo', 'https://www.uvek-gis.admin.ch/BFE/sonnendach/?lang=de')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://www.energieschweiz.ch/mobilitaet/elektromobilitaet/')], null, false, '2028-01-01'),
        ],
      Country.li => const [
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('Verbraucherzentrale', 'https://www.verbraucherzentrale.de/wissen/energie/erneuerbare-energien/lohnen-sich-batteriespeicher-fuer-photovoltaikanlagen-24589')], null, true),
          WeetjeInfo([Bron('Stiftung Warentest', 'https://www.test.de/Waeschetrockner-Nicht-ohne-Aufsicht-5530166-0/')]),
          // The rule book (capacity.json, capacity-li): LKW's grid fee
          // with a monthly peak and a 17–22 surcharge from 1 January 2027.
          WeetjeInfo.ofRule('capacity-li', [Bron('LKW', 'https://www.lkw.li/aktuelles/lkw-senken-netzkosten-um-7,5-prozent-und-schaffen-einheitliche-tarife.html')]),
          // Liechtenstein weetjes editor, 27 November 2026: each source
          // re-opened that day. An amount or a count of 2025 ends with the
          // next annual report (mid 2027); a 2027 price, subsidy or LKW
          // condition with the end of 2027, to be reviewed then. (Its
          // plug-in weetje, 600 W and registering with LKW, was the same
          // fact as fixer 62's: merged into the one kept last.)
          // Market model: quarter-hour spot price, at least zero (EEV of
          // 1 January 2025); many PV hours with negative prices.
          WeetjeInfo([Bron('LKW', 'https://www.lkw.li/angebot-und-leistungen/photovoltaik/solarstromverguetung.html'), Bron('LKW, Jahresbericht 2025', 'https://www.lkw.li/userdata/uploads/lkw-jahresbericht-2025-web.pdf')]),
          // Jahresbericht 2025: 303 hours with negative prices, lowest on
          // 11 May 2025, 13:00–14:00.
          WeetjeInfo([Bron('LKW, Jahresbericht 2025', 'https://www.lkw.li/userdata/uploads/lkw-jahresbericht-2025-web.pdf')], null, false, '2027-07-01'),
          // Netznutzungspreise 2027, NE7: 6.70 Rp (1 April–30 September),
          // 8.80 Rp (winter half), without VAT.
          WeetjeInfo([Bron('LKW', 'https://www.lkw.li/userdata/PDF/netznutzungspreise-2027-gesamtdokument.pdf')], null, false, '2028-01-01'),
          // Preisblatt LKWfree from 1 January 2027: EPEX Spot CH per
          // quarter hour plus 1.40 Rp handling fee.
          WeetjeInfo([Bron('LKW', 'https://www.lkw.li/userdata/PDF/preisblatt-lkwfree-ab-2027.pdf'), Bron('LKW', 'https://www.lkw.li/angebot-und-leistungen/strom-und-waerme/stromtarife.html')], null, false, '2028-01-01'),
          // Switching tariff on 1.1. or 1.7. with two calendar months'
          // notice.
          WeetjeInfo([Bron('LKW', 'https://www.lkw.li/angebot-und-leistungen/strom-und-waerme/stromtarife.html')], null, false, '2028-01-01'),
          // 650 CHF/kWp on an existing roof (EEV art. 11b); the
          // municipalities mostly add up to 100% of it.
          WeetjeInfo([Bron('Energiefachstelle Liechtenstein', 'https://www.energiebuendel.li/foerderungen-und-antraege/photovoltaik'), Bron('Energiefachstelle Liechtenstein', 'https://www.energiebuendel.li/foerderungen-und-antraege/wie-werde-ich-unterstuetzt')], null, false, '2028-01-01'),
          // EEG art. 4(5): the claim lapses when work starts before the
          // approval (exceptions: Minergie, art. 17 payments).
          WeetjeInfo([Bron('gesetze.li, Energieeffizienzgesetz', 'https://www.gesetze.li/konso/pdf/2008116000')]),
          // EEV art. 11a: 750 CHF, one per dwelling.
          WeetjeInfo([Bron('gesetze.li, Energieeffizienzverordnung', 'https://www.gesetze.li/konso/pdf/2008118000')], null, false, '2028-01-01'),
          // Jahresbericht 2025: 3852 systems, 87.1 MWp, about a third of
          // all buildings.
          WeetjeInfo([Bron('LKW, Jahresbericht 2025', 'https://www.lkw.li/userdata/uploads/lkw-jahresbericht-2025-web.pdf')], null, false, '2027-07-01'),
          // LKW energy advice: 20 degrees, up to 70% less than 60 degrees.
          WeetjeInfo([Bron('LKW', 'https://lkw.li/angebot-und-leistungen/strom-und-waerme/energieberatung.html')], null, false, '2028-01-01'),
          // Fixer 62: the rule book (plug_in.json, plug-li): at most 600 W;
          // register with LKW, which adapts the meter free of charge.
          WeetjeInfo.ofRule('plug-li', [Bron('LKW', 'https://www.lkw.li/angebot-und-leistungen/photovoltaik/plug-und-play-photovoltaikanlagen.html')]),
        ],
      Country.lu => const [
          WeetjeInfo([Bron('Klima-Agence', 'https://www.klima-agence.lu/sites/default/files/2025-12/fiche_pratique_pv_3_volets_web.pdf')]),
          WeetjeInfo([Bron('EnergieSchweiz', 'https://pubdb.bfe.admin.ch/de/publication/download/9323')]),
          WeetjeInfo([Bron('Verbraucherzentrale', 'https://www.verbraucherzentrale.de/wissen/energie/erneuerbare-energien/lohnen-sich-batteriespeicher-fuer-photovoltaikanlagen-24589')], null, true),
          WeetjeInfo([Bron('Stiftung Warentest', 'https://www.test.de/Waeschetrockner-Nicht-ohne-Aufsicht-5530166-0/')]),
          // Weetjes editor Luxembourg, 27 November 2026 (sources re-read
          // that day). The 2027 feed-in tariffs (0.1293 / 0.1215 €/kWh)
          // are for systems that start injecting in 2027.
          WeetjeInfo([Bron('Klima-Agence', 'https://www.klima-agence.lu/fr/programmes-aides')], null, false, '2028-01-01'),
          // Klimabonus 2026: "renoncer au bénéfice d'une rémunération pour
          // l'électricité injectée … revendre au tarif du marché".
          WeetjeInfo([Bron('Guichet.lu', 'https://guichet.public.lu/fr/citoyens/logement/aides/klimabonus-2026/aide-installations-techniques.html')]),
          // Pre-financing from 1 January 2027; the Klimabonus for PV and
          // storage runs for invoices up to 31 December 2029.
          WeetjeInfo([Bron('Guichet.lu', 'https://guichet.public.lu/fr/citoyens/logement/aides/klimabonus-2026/aide-installations-techniques.html')], null, false, '2030-01-01'),
          WeetjeInfo([Bron('Guichet.lu', 'https://guichet.public.lu/fr/citoyens/logement/aides/klimabonus-2026/aide-installations-techniques.html')], null, true, '2030-01-01'),
          // The higher heat pump amount: ordered 1 January 2026 to 30 June
          // 2027 inclusive, invoiced by 31 December 2028.
          WeetjeInfo([Bron('Guichet.lu', 'https://guichet.public.lu/fr/citoyens/logement/aides/klimabonus-2026/aide-installations-techniques.html')], null, false, '2027-07-01'),
          WeetjeInfo([Bron('Creos', 'https://www.creos-net.lu/particuliers/infos-pratiques/smarty')]),
          // Normals 1991-2020, station 06590: July 257.6 h, December 41.9 h.
          WeetjeInfo([Bron('MeteoLux', 'https://meteolux.public.lu/fr/climat/normales-extremes.html')]),
          // ILR activity report on 2025 (p. 44): solar 34% of national
          // production. Still true later, but replace it with the report on
          // 2026 (expected late 2027): hidden from 1 December 2027.
          WeetjeInfo([Bron('ILR', 'https://www.ilr.lu/wp-content/uploads/publication/ilr_elec_pub_2026_11_09_Benchmark-Report-sur-lannee-2025_final.pdf')], null, false, '2027-12-01'),
          // The same report (p. 46): existing systems may switch to
          // self-consumption "sans frais additionnels".
          WeetjeInfo([Bron('ILR', 'https://www.ilr.lu/wp-content/uploads/publication/ilr_elec_pub_2026_11_09_Benchmark-Report-sur-lannee-2025_final.pdf')]),
          WeetjeInfo([Bron('Klima-Agence', 'https://www.klima-agence.lu/fr/m-informer/mes-gestes-quotidien/astuces-pour-faire-des-economies-denergie-en-ete-et-hiver')]),
          // D4: the 2027 subsidy of 4 ct/kWh is in the tripartite addendum
          // of 29 October 2026, an agreement, not yet a law in force:
          // hidden until a law text confirms it (the 2026 subsidy: MECO).
          // 24 December 2026: parliament adopted the law on 16 December
          // 2026 (government communiqué of 17 December) and MECO's page
          // says "from 1 August 2026 to 31 December 2027"; the law text
          // in the Journal officiel was not found yet, so it stays hidden.
          WeetjeInfo([Bron('Gouvernement du Luxembourg', 'https://gouvernement.lu/dam-assets/images-documents/actualites/2026/10-octobre/29-suivi-tripartite/docs/avenant-accord-tripartite-29-oct-2026.pdf')], null, false, '2028-01-01', true),
          // The rule book (capacity.json, capacity-lu). Kept last, as
          // capacity-at is for Austria (the rule's weetje closes the list).
          WeetjeInfo.ofRule('capacity-lu', [Bron('ILR', 'https://gouvernement.lu/dam-assets/documents/actualites/2024/10/17-ilr-structure-tarifaire/ilr-structuretarifaireequitable-a4-en.pdf')]),
        ],
      Country.gb => const [
          // Research of 24 November 2026: the 26p is the October–December
          // 2026 price cap; it ends on 31 December 2026.
          WeetjeInfo([Bron('Ofgem', 'https://www.ofgem.gov.uk/news/changes-energy-price-cap-between-1-january-and-31-march-2027'), Bron('Which?', 'https://which.co.uk/news/article/smart-export-guarantee-rates-the-best-and-worst-seg-tariffs-for-solar-panel-owners-azICP0i78MD8')], {Region.greatBritain}, false, '2027-04-01'),
          WeetjeInfo([Bron('GOV.UK', 'https://www.gov.uk/government/publications/smart-export-guarantee-seg-earn-money-for-exporting-the-renewable-electricity-you-have-generated'), Bron('Ofgem', 'https://www.ofgem.gov.uk/environmental-and-social-schemes/smart-export-guarantee-seg/electricity-suppliers')], {Region.greatBritain}),
          // Deemed export: the Energy Saving Trust page refuses every
          // check (403). Primary sources, read 24 December 2026: the FIT
          // determinations for year 17 (1 April 2026 to 31 March 2027),
          // "50% of the generation meter reading" for solar PV without an
          // export meter; Ofgem's guidance for generators, 6.10: "calculated
          // as a percentage of the electricity the installation generates".
          WeetjeInfo([Bron('GOV.UK (DESNZ)', 'https://www.gov.uk/government/publications/feed-in-tariffs-fits-determinations'), Bron('Ofgem', 'https://www.ofgem.gov.uk/sites/default/files/2024-09/Guidance_for_FIT_Generators_V18.pdf')], {Region.greatBritain}),
          WeetjeInfo.ofRule('plug-gb', [Bron('pv magazine', 'https://www.pv-magazine.com/2026/08/27/plug-in-solar-panels-now-legal-in-the-uk/'), Bron('Homebuilding & Renovating', 'https://www.homebuilding.co.uk/eco-homes/solar-panels/plug-in-solar-panels-legalised-in-the-uk')], {Region.greatBritain}),
          WeetjeInfo([Bron('GOV.UK', 'https://www.gov.uk/government/publications/temporary-zero-rate-of-vat-for-domestic-electricity-in-great-britain/temporary-zero-rate-of-vat-in-great-britain-for-domestic-electricity'), Bron('HMRC', 'https://gov.uk/hmrc-internal-manuals/vat-energy-saving-materials-and-grant-funded-heating-supplies/vensav3210')], {Region.greatBritain}, false, '2027-04-01'),
          // Research of 24 November 2026: Power NI's export price 11.88p
          // holds from 1 October 2026 to 30 September 2027.
          WeetjeInfo([Bron('Power NI', 'https://powerni.co.uk/renewables/microgeneration/tariff-rates/'), Bron('Utility Regulator', 'https://www.uregni.gov.uk/files/uregni/documents/2026-05/Power%20NI%20Tariff%20Review%20Paper%20-%20July%202026.pdf'), Bron('Power NI', 'https://powerni.co.uk/renewables/help/microgen-tariff/')], {Region.northernIreland}, false, '2027-10-01'),
          // The same research: SI 2021/1467 (smart charge points), Great
          // Britain only.
          WeetjeInfo([Bron('legislation.gov.uk', 'https://legislation.gov.uk/uksi/2021/1467/part/2/made?view=plain')], {Region.greatBritain}),
          WeetjeInfo([Bron('London Fire Brigade', 'https://london-fire.gov.uk/safety/the-home/electrical-items/whitegoods'), Bron('Cornwall Fire and Rescue', 'https://www.cornwall.gov.uk/fire-and-rescue-service/keeping-safe/fire-safety/fire-safety-at-home/washing-machines-and-tumble-dryers/')]),
          // The same research: the heat pump dryer recall (London Fire
          // Brigade, 22 October 2025).
          WeetjeInfo([Bron('London Fire Brigade', 'https://www.london-fire.gov.uk/news/2025-news/october/london-fire-brigade-urges-public-to-stop-using-certain-heat-pump-tumble-dryers-amid-fire-risk')]),
          // GB weetjes editor (27 November 2026): ten facts, each quote
          // re-read at its source that day. A text with a number ends on
          // its review day (until), as §4.3.2 asks.
          // Economy 7 hours (Northern Ireland's differ, below).
          WeetjeInfo([Bron('Smart Energy GB', 'https://www.smartenergygb.org/using-your-smart-meter/understanding-energy/what-is-economy-7'), Bron('Ofgem', 'https://www.ofgem.gov.uk/sites/default/files/2026-10/Updating-the-time-of-use-price-cap-methodology-call-for-input.pdf')], {Region.greatBritain}, false, '2027-11-01'),
          // Ofgem call for input of 8 October 2026, par. 2.2 and 3.3: the
          // 16:00-19:00 band is Ofgem's example; review after its decision.
          WeetjeInfo([Bron('Ofgem', 'https://www.ofgem.gov.uk/sites/default/files/2026-10/Updating-the-time-of-use-price-cap-methodology-call-for-input.pdf')], {Region.greatBritain}, false, '2027-10-01'),
          WeetjeInfo([Bron('NESO', 'https://www.neso.energy/electricity-explained/electricity-and-me/esos-demand-flexibility-service')], {Region.greatBritain}),
          WeetjeInfo([Bron('Carbon Intensity API (NESO)', 'https://carbonintensity.org.uk/')], {Region.greatBritain}),
          // SI 2021/745, Schedule 6 para. 12(6) (dishwashers) and Schedule
          // 9 para. 17(7) (washing machines, washer-dryers); Great Britain.
          WeetjeInfo([Bron('legislation.gov.uk', 'https://www.legislation.gov.uk/uksi/2021/745/schedule/9/made'), Bron('legislation.gov.uk', 'https://www.legislation.gov.uk/uksi/2021/745/schedule/6/made')], {Region.greatBritain}),
          // SI 2026/896 (England), in force 27 August 2026.
          WeetjeInfo([Bron('legislation.gov.uk', 'https://www.legislation.gov.uk/uksi/2026/896/made')], {Region.greatBritain}),
          // ITTOIA 2005 s. 782A, extent: the whole UK.
          WeetjeInfo([Bron('legislation.gov.uk', 'https://www.legislation.gov.uk/ukpga/2005/5/section/782A')]),
          // Met Office averages 1991-2020, Lerwick; they hold until the
          // 2001-2030 averages replace them.
          WeetjeInfo([Bron('Met Office', 'https://www.metoffice.gov.uk/research/climate/maps-and-data/location-specific-long-term-averages/gfxnj5fx4')], {Region.greatBritain}, false, '2031-12-31'),
          WeetjeInfo([Bron('Power NI', 'https://powerni.co.uk/help/tariffs-rates/economy-7/')], {Region.northernIreland}, false, '2027-11-01'),
          WeetjeInfo([Bron('Met Office', 'https://www.metoffice.gov.uk/api/assets/file/northern-ireland_-climate-met-officepdf?prefix=assets')], {Region.northernIreland}),
        ],
      Country.fr => const [
          WeetjeInfo.ofRule('gap-fr', [Bron('Kelwatt', 'https://www.kelwatt.fr/prix/tarif-bleu-edf'), Bron('Les Énergies Renouvelables', 'https://www.les-energies-renouvelables.eu/conseils/photovoltaique/tarif-rachat-electricite-photovoltaique/')]),
          WeetjeInfo([Bron('Banque des Territoires', 'https://localtis.banquedesterritoires.fr/bibliotheque-des-actualites/soutien-au-petit-photovoltaique-sur-batiment-le-gouvernement-donne-un-coup-de-frein'), Bron('Photovoltaique.info', 'https://www.photovoltaique.info/fr/tarifs-dachat-et-autoconsommation/tarifs-dachat/arrete-tarifaire-en-vigueur/tarifs-de-vente-et-primes-autoconsommation-100kwc/')]),
          WeetjeInfo([Bron('CRE', 'https://www.cre.fr/fileadmin/Documents/Communiques_de_presse/2025/250206_FAQ_HP-HC.pdf'), Bron('EDF', 'https://www.edf.fr/entreprises/decryptages/normes-et-reglementations/le-deplacement-des-heures-creuses-en-2025-tout-ce-qu-il-faut-savoir')]),
          WeetjeInfo([Bron('Photovoltaique.info', 'https://www.photovoltaique.info/fr/realiser-une-installation/raccordement/raccordement-inf-36-kva/sans-injection/'), Bron('Ekwateur', 'https://ekwateur.fr/blog/autoconsommation/cacsi/')]),
          WeetjeInfo([Bron('JeChange', 'https://www.jechange.fr/energie/electricite/news/nouveaux-tarifs-tempo-aout-2026-facture'), Bron('Selectra', 'https://selectra.info/energie/actualites/marche/nouvelle-grille-tempo-jours-rouges-aout-2026')]),
          WeetjeInfo([Bron('Journal du Net', 'https://www.journaldunet.com/economie/immobilier/1533391-ip1-incendie-domicile')]),
          // French weetjes editor (research of 27 November 2026; each quote
          // re-read on the source that day). A text with a number ends on
          // 1 January 2028: after the review of November 2027 and the
          // finance law for 2028 (VAT, tax rules), so an unchecked number
          // is not shown for long.
          WeetjeInfo([Bron('Service-Public.fr', 'https://www.service-public.gouv.fr/particuliers/vosdroits/F36798')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Service Public Entreprendre', 'https://entreprendre.service-public.gouv.fr/vosdroits/F23568'), Bron('Photovoltaique.info', 'https://www.photovoltaique.info/fr/preparer-un-projet/qui-suis-je/proprietaire-particulier/taux-de-tva-taxe-sur-la-valeur-ajoutee/')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Photovoltaique.info', 'https://www.photovoltaique.info/fr/preparer-un-projet/qui-suis-je/proprietaire-particulier/regime-pour-les-installations-3-kwc/')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('RTE', 'https://www.services-rte.com/fr/visualisez-les-donnees-publiees-par-rte/calendrier-des-offres-de-fourniture-de-type-tempo.html'), Bron('Énergie-Info', 'https://www.energie-info.fr/fiche_pratique/les-offres-de-fourniture-de-type-tempo-comment-ca-marche/')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Énergie-Info', 'https://www.energie-info.fr/fiche_pratique/les-offres-de-fourniture-de-type-tempo-comment-ca-marche/')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Énergie-Info', 'https://www.energie-info.fr/fiche_pratique/bien-utiliser-les-heures-creuses/'), Bron('CRE', 'https://www.cre.fr/fileadmin/Documents/Communiques_de_presse/2025/250206_FAQ_HP-HC.pdf')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('CRE', 'https://www.cre.fr/fileadmin/Documents/Communiques_de_presse/2025/250206_FAQ_HP-HC.pdf')]),
          WeetjeInfo([Bron('CRE', 'https://www.cre.fr/consommateurs/comprendre-les-tarifs-reglementes-de-vente-delectricite-trve.html')]),
          WeetjeInfo([Bron('RTE', 'https://analysesetdonnees.rte-france.com/bilan-electrique-2025/prix')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Météo-France', 'https://meteofrance.com/changement-climatique/le-climat-en-france-hexagonale-et-corse')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Mon EcoWatt (RTE, ADEME)', 'https://www.monecowatt.fr/')]),
          WeetjeInfo([Bron('Photovoltaique.info', 'https://www.photovoltaique.info/fr/realiser-une-installation/choix-du-materiel/batteries-stockage-virtuel-et-autres-accesoires/les-batteries/')], null, true),
        ],
      Country.dk => const [
          WeetjeInfo([Bron('DI Energi', 'https://www.danskindustri.dk/brancher/di-energi/nyhedsarkiv/nyheder/2026/05/status-pa-energipriserne-uge-14-172/'), Bron('Forbrugerrådet Tænk', 'https://taenk.dk/forbrugerliv/bolig/saelge-af-overskudsstroem-fra-solcelleanlaeg')]),
          // 24 December 2026: Radius' "Nettarif C" in the DataHub price list
          // (Energinet), without VAT: 17:00-21:00 0.955573 kr. per kWh from
          // 1 October 2026 and 1.043399 from 1 January 2027; at night
          // 0.106175 and 0.115933. The text names about 100 and about 11
          // øre, which fits both halves of the winter. It names the winter
          // of 2026-27: hidden from 1 October 2027, when the next winter
          // tariff starts.
          WeetjeInfo([Bron('Energinet', 'https://www.energidataservice.dk/tso-electricity/DatahubPricelist'), Bron('Bolius', 'https://www.bolius.dk/elpriser-saa-meget-dyrere-er-de-om-vinteren-98479'), Bron('Cerius/Radius', 'https://via.ritzau.dk/pressemeddelelse/15188238/den-1-oktober-traeder-elnettets-vinterpriser-igen-i-kraft')], null, false, '2027-10-01'),
          // Research of 24 November 2026: the law text first.
          WeetjeInfo([Bron('Retsinformation', 'https://www.retsinformation.dk/eli/lta/2025/1775/pdf'), Bron('Skattestyrelsen', 'https://skat.dk/erhverv/afgifter-paa-varer-og-ydelser-punktafgifter/nyhedsbrev-afgifter/midlertidig-nedsaettelse-af-elafgiften-i-2026-og-2027'), Bron('Bolius', 'https://www.bolius.dk/elafgiften-saenkes-til-et-minimum-i-2026-og-2027-saa-meget-betyder-det-for-din-elregning-100110')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Folketinget', 'https://www.ft.dk/samling/20241/spoergsmaal/s1065/svar/2137587/3018414.pdf'), Bron('Ingeniøren', 'https://ing.dk/artikel/ikeas-nye-altansolceller-rives-vaek-bare-ikke-i-danmark')]),
          // Research of 24 November 2026: the text named Sikkerhedsstyrelsen,
          // but both sources are Bolius; the text now says what Bolius says.
          // 24 December 2026: the Bolius answer about washing at night is
          // gone (404). The smoke alarm sentence now follows Bolius's page
          // on smoke alarms ("Det kan redde liv at have en røgalarm", "tjek
          // jævnligt om de virker"); the filter sentence the dryer page
          // ("Hver gang du har tumblet tøj, skal du rense fnugfiltret").
          WeetjeInfo([Bron('Bolius', 'https://www.bolius.dk/roegalarmer-18404'), Bron('Bolius', 'https://www.bolius.dk/saadan-faar-du-din-toerretumbler-til-at-holde-laengere-97408')]),
          // The text names the winter grid peak 17:00–21:00 (added on 27
          // November 2026): the hours of the rule book's dk_net
          // (tariffs.json), so it is shown while that rule's hours are.
          // 24 December 2026: the old Tænk address now leads to its article
          // of 22 September 2026, which no longer says moving use saves only
          // a few øre; it says the grid tariff changes during the day "uanset,
          // om du har en elaftale med fast pris eller en variabel". The text
          // now says only that (the 17:00-21:00 hours are the rule's).
          WeetjeInfo.ofRule('dk_net', [Bron('Forbrugerrådet Tænk', 'https://taenk.dk/test/elselskaber/variabel-eller-fast-elpris')]),
          // Denmark weetjes editor, 27 November 2026: each quote re-read
          // on the source that day. Facts with a number that do not run
          // out by themselves (sun normals, Vindeby, a safety limit) end
          // with the general shelf life (kWeetjesHideAfter); counts dated
          // 2026 a few months after their next release; the 2026/2027
          // tax amounts with 2027.
          WeetjeInfo([Bron('Energistyrelsen (Sparenergi)', 'https://sparenergi.dk/privat/spar-energi-i-hverdagen/spar-energi-paa-koel-og-frys')]),
          WeetjeInfo([Bron('Energistyrelsen (Sparenergi)', 'https://sparenergi.dk/privat/spar-energi-i-hverdagen/spar-energi-paa-opvasken')]),
          WeetjeInfo([Bron('Energistyrelsen (Sparenergi)', 'https://sparenergi.dk/privat/spar-energi-i-hverdagen/spar-energi-naar-du-vasker-toej')]),
          WeetjeInfo([Bron('DMI', 'https://www.dmi.dk/klima/temaforside-klimaet-frem-til-i-dag/nedbor-og-sol-i-danmark')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('DMI', 'https://www.dmi.dk/fileadmin/user_upload/Afrapportering/Maanedssammendrag/Sammendrag_2026_juni.pdf'), Bron('DMI', 'https://www.dmi.dk/fileadmin/user_upload/Afrapportering/Maanedssammendrag/Sammendrag_2025_december.pdf')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Energistyrelsen', 'https://ens.dk/energikilder/solenergi')]),
          WeetjeInfo([Bron('Energistyrelsen', 'https://ens.dk/energikilder/havvindmoeller')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Energistyrelsen', 'https://ens.dk/media/8490/download')], null, false, '2027-07-01'),
          WeetjeInfo([Bron('Danmarks Statistik', 'https://www.dst.dk/nyt/53443')], null, false, '2027-07-01'),
          // 24 December 2026: sik.dk closed on 18 December 2026; its
          // guidance on electrical installations is not yet on
          // erhvervsstyrelsen.dk. Sources read that day: Sikkerhedsstyrelsen's
          // press release (now under Erhvervsstyrelsen) "almindelige
          // stikkontakter kun kan tåle gentagne varige belastninger på 6
          // ampere", and Bolius: "et separat system med egen HPFI-afbryder"
          // after advice from "en autoriseret elinstallatør". The extension
          // cord line had no source left and is gone.
          WeetjeInfo([Bron('Sikkerhedsstyrelsen', 'https://via.ritzau.dk/pressemeddelelse/13655004/sikkerhedsstyrelsen-advarer-kraftige-mormor-ladere-udgor-brandfare'), Bron('Bolius', 'https://www.bolius.dk/goer-din-bolig-klar-til-en-elbil-87529')], null, false, kWeetjesHideAfter),
          WeetjeInfo([Bron('Skattestyrelsen', 'https://skat.dk/borger/fradrag/servicefradrag/haandvaerkerfradrag')], null, false, '2028-01-01'),
          WeetjeInfo([Bron('Skattestyrelsen', 'https://skat.dk/borger/bolig-og-ejendomme/solceller-og-andre-vedvarende-energianlaeg/skat-af-solceller-og-andre-vedvarende-energianlaeg')], null, false, '2028-01-01'),
        ],
      // The first five: general tips without amounts or claims that need
      // a source.
      Country.world => const [
          WeetjeInfo([]),
          WeetjeInfo([]),
          WeetjeInfo([]),
          WeetjeInfo([]),
          WeetjeInfo([]),
          // World weetjes of 27 November 2026: each quote re-read on the
          // official or primary page that day.
          WeetjeInfo([Bron('NASA Space Place', 'https://spaceplace.nasa.gov/seasons/en/')]),
          WeetjeInfo([Bron('NASA Space Place', 'https://spaceplace.nasa.gov/seasons/en/')]),
          WeetjeInfo([Bron('NOAA', 'https://gml.noaa.gov/grad/solcalc/glossary.html')]),
          WeetjeInfo([Bron('U.S. Department of Energy', 'https://www.energy.gov/cmei/systems/solar-photovoltaic-performance-and-efficiency-basics')]),
          WeetjeInfo([Bron('ENERGY STAR', 'https://www.energystar.gov/products/clothes_washers')]),
          WeetjeInfo([Bron('ENERGY STAR', 'https://www.energystar.gov/products/dishwashers')]),
          WeetjeInfo([Bron('ENERGY STAR', 'https://www.energystar.gov/products/clothes_dryers')]),
          WeetjeInfo([Bron('U.S. EIA', 'https://www.eia.gov/energyexplained/solar/photovoltaics-and-electricity.php')]),
          WeetjeInfo([Bron('Ember', 'https://ember-energy.org/latest-insights/global-electricity-review-2026/')]),
          WeetjeInfo([Bron('World Bank', 'https://www.worldbank.org/en/topic/energy/publication/solar-photovoltaic-power-potential-by-country')]),
          // Repeats the hours of the rule es_20td: goes with that rule.
          WeetjeInfo.ofRule('es_20td', [Bron('BOE', 'https://www.boe.es/buscar/act.php?id=BOE-A-2020-1066')]),
          // OEB prices of 1 November 2026; the rule on_ulo holds them
          // until 30 April 2027 (the OEB sets prices again on 1 May).
          WeetjeInfo.ofRule('on_ulo', [Bron('Ontario Energy Board', 'https://www.oeb.ca/consumer-information-and-protection/electricity-rates')], null, false, '2027-05-01'),
          WeetjeInfo([Bron('IRS', 'https://www.irs.gov/credits-deductions/residential-clean-energy-credit')]),
          // Gone the day after the eclipse.
          WeetjeInfo([Bron('NASA Eclipse Web Site', 'https://eclipse.gsfc.nasa.gov/SEdecade/SEdecade2021.html')], null, false, '2027-08-03'),
        ],
    };
