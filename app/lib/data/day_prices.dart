import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/tariff.dart' show ContractKind;
import '../core/place_clock.dart'
    show ensureTzLoaded, placeDateUtc, placeMoment, placeTime, isoDay, utcNow;
import 'countries.dart';
import 'world_savings.dart' show worldRegionOf;
import 'settings.dart';
import 'net_log.dart';
import 'price_quality.dart' show estimatePublished;
import 'os_http.dart';
import 'home_prices.dart' show homeDayPrices;
import 'own_price.dart';
import 'tibber_prices.dart' show kTibberTomorrowFromHour, tibberDayPrices;
import '../feedback/error_log.dart';

/// Day-ahead prices for the option "Ik heb een dynamisch contract".
///
/// Source: Energi Data Service (Energinet), dataset DayAheadPrices, CC BY
/// 4.0: "Source: Energinet (www.energidataservice.dk)". SunMoment mirrors
/// one file per zone per day to its own Bunny storage
/// (app/tool/prijzen.py, .github/workflows/prijzen.yml); the phone asks
/// only Bunny for the file of its zone, the same file for everyone there.
/// No location is sent, only the zone in the file name.
///
/// The exchange price itself is never shown: the app ranks the hours of a
/// day (core/price_advice.dart), and only with the user's own price
/// formula ([AllInFormula]) does it show what a kWh costs.

/// The bidding zones the app offers: all six of Energi Data Service's
/// DayAheadPrices. NO2, SE3 and SE4 only by town ([nordicTownZones]): which
/// zone a Swedish or Norwegian place lies in cannot be told reliably from
/// its coordinates. The other Nordic zones (NO1, NO3–5, SE1, SE2, FI) are
/// not in that dataset.
enum PriceZone {
  dk1('DK1'),
  dk2('DK2'),
  de('DE'),
  no2('NO2'),
  se3('SE3'),
  se4('SE4'),
  // Australia's NEM regions (AEMO NEMWEB, app/tool/prijzen_nem.py),
  // behind [kNemPrices]: prices in AUD per MWh, per half hour, the day
  // counted on NEM time (AEST, UTC+10 all year).
  nsw1('NSW1'),
  qld1('QLD1'),
  vic1('VIC1'),
  sa1('SA1'),
  tas1('TAS1'),
  // The Netherlands, behind [kNlPrices] (OFF: no written licence yet):
  // EUR per MWh, the day counted on Central European time like the other
  // European zones (app/tool/prijzen_nl.py).
  nl('NL'),
  // Our own ESTIMATE of the Dutch price, behind [kPriceEstimate] (off):
  // app/tool/prijsschatting writes prijs/v1/schatting/NL/<day>.json with
  // "schatting": true. Never the exchange price; always labelled so.
  nlEstimate('NL', estimate: true),
  // The same for Belgium (weaker: Belgium follows France more than
  // Germany; the method doc says so, the file says "zeker": "laag").
  beEstimate('BE', estimate: true),
  // New Zealand, behind [kNzPrices]: the Electricity Authority's
  // forecast (EMI, PRSL) at the reference node of the island, Otahuhu
  // (North) and Benmore (South), in NZD per MWh per half hour, the day on
  // New Zealand's clock (app/tool/prijzen_nz.py).
  nzni('NZNI'),
  nzsi('NZSI'),
  // Japan, behind [kJepxPrices] (off): JEPX's day-ahead area prices, in
  // JPY per MWh per half hour, the day on JST (UTC+9 all year)
  // (app/tool/prijzen_jepx.py). JEPX's area numbers: 1 Hokkaido,
  // 2 Tohoku, 3 Tokyo, 4 Chubu, 5 Hokuriku, 6 Kansai, 7 Chugoku,
  // 8 Shikoku, 9 Kyushu.
  jp1('JP1'),
  jp2('JP2'),
  jp3('JP3'),
  jp4('JP4'),
  jp5('JP5'),
  jp6('JP6'),
  jp7('JP7'),
  jp8('JP8'),
  jp9('JP9'),
  // Ontario, behind [kIesoPrices] (off): IESO's day-ahead Ontario Zonal
  // Price, in CAD per MWh per hour, the day on Eastern Standard Time
  // (UTC-5 all year) (app/tool/prijzen_ieso.py).
  ontario('ON'),
  // Poland, behind [kPlPrices] (off): RCE, the market price of
  // electricity that PSE publishes, in PLN per MWh per quarter hour, the
  // day on Central European time (app/tool/prijzen_pl.py). Also what a
  // home on hourly net-billing gets for a kWh fed in, with zero for a
  // price below zero (Act on renewable energy sources, art. 4b(2)), so
  // [Settings.exportHourly] fits it as it is.
  pl('PL');

  const PriceZone(this.code, {this.estimate = false});
  final String code;

  /// An estimate of ours, not an exchange price ([kPriceEstimate]).
  final bool estimate;

  /// The key the price history keeps a mean under: an estimate never
  /// mixes with the real prices of the same zone later.
  String get historyKey => estimate ? '$code-schatting' : code;

  /// The file of [day] below the price folder: estimates in their own
  /// folder, so no mirror of exchange prices can ever overwrite them or
  /// be taken for them.
  String filePath(String day) =>
      estimate ? 'prijs/v1/schatting/$code/$day.json' : 'prijs/v1/$code/$day.json';

  /// An Australian NEM region: source AEMO ("Bron: AEMO").
  bool get isNem => nemZoneCodes.contains(code);

  /// A zone whose prices came from Energinet's day-ahead prices
  /// ([kEnerginetZones]), or our own estimate made from them (NL, BE):
  /// none of them while [kEnerginetPrices] is off (24 December 2026).
  bool get energinetBased => estimate || kEnerginetZones.contains(code);

  /// The market of the zone, by its code ([marketOfZone]).
  PriceMarket get market => marketOfZone(code);

  /// Whether the zone's day is the European one (Central European time):
  /// a file's day is then the town's day. Every other zone's day is cut
  /// from its files on the town's clock ([fetchPlaceDayPrices]).
  bool get europeanDay =>
      market == PriceMarket.europe || market == PriceMarket.pse;

  /// The currency of the zone's file (EUR, AUD, NZD, JPY, CAD or PLN).
  String get currency => market.currency;

  /// The name in the line "Bron: …" ([Strings.bron]) for a zone whose
  /// operator asks for it by name: "Electricity Authority", "JEPX",
  /// "IESO", "PSE S.A.". Null for the others (Energinet's line, AEMO's own line, the
  /// Dutch source in [kNlPriceSource]).
  String? get creditName => market.creditName;

  /// Legal review 23-12-2026, section 3.5: the zone's prices are a
  /// FORECAST of the wholesale price, not a settled exchange price: New
  /// Zealand's PRSL forecasts ([kNzPrices]). Their lines then say
  /// "verwachte groothandelsprijs", never "beursprijs is onder nul".
  bool get forecastPrices => market == PriceMarket.nz;
}

/// Where a zone's prices come from: the market decides the unit, the
/// market day's clock and the credit.
enum PriceMarket {
  europe('EUR', null),
  nem('AUD', null),
  nz('NZD', 'Electricity Authority'),
  jepx('JPY', 'JEPX'),
  ieso('CAD', 'IESO'),
  pse('PLN', 'PSE S.A.');

  const PriceMarket(this.currency, this.creditName);

  /// The currency of the files (per MWh).
  final String currency;

  /// The name in "Bron: …", or null (see [PriceZone.creditName]).
  final String? creditName;

  /// The unit a file of this market names: 'EUR/MWh', 'AUD/MWh', ...
  String get unit => '$currency/MWh';

  /// OWN CHOICE (22 December 2026), not an exchange rate: the limits of
  /// core/price_advice.dart (kFlatDaySpread, kNoticeableSpread,
  /// kSpikeSpread) and [kMaxPlausiblePrice] are round numbers per MWh of
  /// the zone's own currency. For EUR, AUD, NZD and CAD they are left as
  /// they are (one unit is worth roughly the same there). A yen is about a
  /// hundredth of those, so for JPY they are taken 100 times larger: 0.5,
  /// 5 and 20 yen per kWh where Europe has 0.5, 5 and 20 cent. A zloty is
  /// about a quarter of a euro, so for PLN 4 times larger: 2, 20 and 80
  /// grosz (27 December 2026).
  double get spreadScale => switch (this) {
        PriceMarket.jepx => 100.0,
        PriceMarket.pse => 4.0,
        _ => 1.0,
      };

  /// Whether a fetched file of this market may change later the same day
  /// (it is remade from a forecast): then a copy is used without asking
  /// only for [kNemCopyFresh]. The NEM (pre-dispatch) and New Zealand
  /// (the newest PRSL zip); JEPX and IESO day-ahead prices are final once
  /// published, as in Europe.
  bool get remade => this == PriceMarket.nem || this == PriceMarket.nz;
}

/// The market of a zone code (the "zone" of a file).
PriceMarket marketOfZone(String code) {
  if (nemZoneCodes.contains(code)) return PriceMarket.nem;
  if (code == 'NZNI' || code == 'NZSI') return PriceMarket.nz;
  if (code == 'ON') return PriceMarket.ieso;
  if (code == 'PL') return PriceMarket.pse;
  if (RegExp(r'^JP[1-9]$').hasMatch(code)) return PriceMarket.jepx;
  return PriceMarket.europe;
}

/// [PriceMarket.spreadScale] of the zone [code]: 1 except for the yen and
/// the zloty. For the user's own price that of its currency
/// ([kOwnPriceScale]).
double spreadScaleOfZone(String code) =>
    ownPriceZoneScale(code) ?? marketOfZone(code).spreadScale;

/// The name of the licensed source of the Dutch prices, for the line
/// "Bron: …" ([Strings.bron]) wherever they are used ([usesNlPrices]).
/// The one place to set it: decided when a written licence arrives
/// (internal notes, item 14). The placeholder must never ship; a test
/// fails while [kNlPrices] is on and this still holds it.
const kNlPriceSource = kNlPriceSourcePending;

/// The placeholder in [kNlPriceSource] until the licence is there.
const kNlPriceSourcePending = '[NL-BRON NOG NIET BEKEND]';

/// The NEM regions' codes, as AEMO writes them (REGIONID).
const nemZoneCodes = {'NSW1', 'QLD1', 'VIC1', 'SA1', 'TAS1'};

/// Australia's states and territories (placeAdm, data/world_regions.dart)
/// by NEM region. The ACT lies inside New South Wales and is priced in
/// NSW1. Western Australia and the Northern Territory are not connected
/// to the NEM: no entry, so no prices.
const nemStateZones = <String, PriceZone>{
  'AU-NSW': PriceZone.nsw1,
  'AU-ACT': PriceZone.nsw1,
  'AU-QLD': PriceZone.qld1,
  'AU-VIC': PriceZone.vic1,
  'AU-SA': PriceZone.sa1,
  'AU-TAS': PriceZone.tas1,
};

/// The NEM region of an Australian roof, or null (another country, WA,
/// NT, an unknown state, or [kNemPrices] off).
PriceZone? nemZoneFor(Settings s) {
  if (!nemPricesEnabled ||
      s.country != Country.world ||
      s.placeCc != 'AU') {
    return null;
  }
  final adm =
      s.placeAdm ?? worldRegionOf(s.placeCc, s.placeName, s.placeArea);
  return nemStateZones[adm];
}

/// New Zealand (behind [kNzPrices]): the island of the roof. The North
/// Island is everything north of about 40.4° S and, below that, east of
/// 174.5° E (Wellington and the Kāpiti Coast); the South Island lies
/// wholly west of 174.3° E (Cape Campbell) and south of 40.4° S. The
/// Chatham Islands (east of 180°, negative longitude) are not on the
/// grid: no zone, as anything outside the two main islands' box.
PriceZone? nzZoneFor(Settings s) {
  if (!nzPricesEnabled || s.country != Country.world || s.placeCc != 'NZ') {
    return null;
  }
  if (s.lon < 165 || s.lon > 179 || s.lat > -34 || s.lat < -48) return null;
  if (s.lat > -40.4 || s.lon >= 174.5) return PriceZone.nzni;
  return PriceZone.nzsi;
}

/// Japan's prefectures (GeoNames admin-1 names, as [Settings.placeArea] of a
/// world village holds them) wholly in one JEPX area: the service area of
/// the prefecture's general transmission and distribution company.
/// Shizuoka, Gifu, Mie and Fukui are split between two areas and go by
/// longitude or latitude in [jepxZoneFor]; Okinawa is not in the JEPX
/// market (no entry, no prices).
const jpPrefectureZones = <String, PriceZone>{
  'Hokkaido': PriceZone.jp1,
  'Aomori': PriceZone.jp2,
  'Iwate': PriceZone.jp2,
  'Miyagi': PriceZone.jp2,
  'Akita': PriceZone.jp2,
  'Yamagata': PriceZone.jp2,
  'Fukushima': PriceZone.jp2,
  'Niigata': PriceZone.jp2,
  'Ibaraki': PriceZone.jp3,
  'Tochigi': PriceZone.jp3,
  'Gunma': PriceZone.jp3,
  'Saitama': PriceZone.jp3,
  'Chiba': PriceZone.jp3,
  'Tokyo': PriceZone.jp3,
  'Kanagawa': PriceZone.jp3,
  'Yamanashi': PriceZone.jp3,
  'Aichi': PriceZone.jp4,
  'Nagano': PriceZone.jp4,
  'Toyama': PriceZone.jp5,
  'Ishikawa': PriceZone.jp5,
  'Shiga': PriceZone.jp6,
  'Kyoto': PriceZone.jp6,
  'Osaka': PriceZone.jp6,
  'Hyōgo': PriceZone.jp6,
  'Hyogo': PriceZone.jp6,
  'Nara': PriceZone.jp6,
  'Wakayama': PriceZone.jp6,
  'Tottori': PriceZone.jp7,
  'Shimane': PriceZone.jp7,
  'Okayama': PriceZone.jp7,
  'Hiroshima': PriceZone.jp7,
  'Yamaguchi': PriceZone.jp7,
  'Tokushima': PriceZone.jp8,
  'Kagawa': PriceZone.jp8,
  'Ehime': PriceZone.jp8,
  'Kōchi': PriceZone.jp8,
  'Kochi': PriceZone.jp8,
  'Fukuoka': PriceZone.jp9,
  'Saga': PriceZone.jp9,
  'Nagasaki': PriceZone.jp9,
  'Kumamoto': PriceZone.jp9,
  'Ōita': PriceZone.jp9,
  'Oita': PriceZone.jp9,
  'Miyazaki': PriceZone.jp9,
  'Kagoshima': PriceZone.jp9,
};

/// The large Japanese towns of the world list (assets/places_world.tsv,
/// which has no prefecture) by JEPX area, keyed by name. Naha (Okinawa):
/// none.
const jpTownZones = <String, PriceZone>{
  'Sapporo': PriceZone.jp1,
  'Asahikawa': PriceZone.jp1,
  'Hakodate': PriceZone.jp1,
  'Kushiro': PriceZone.jp1,
  'Tomakomai': PriceZone.jp1,
  'Obihiro': PriceZone.jp1,
  'Muroran': PriceZone.jp1,
  'Otaru': PriceZone.jp1,
  'Kitami': PriceZone.jp1,
  'Sendai': PriceZone.jp2,
  'Niigata': PriceZone.jp2,
  'Iwaki': PriceZone.jp2,
  'Kōriyama': PriceZone.jp2,
  'Akita': PriceZone.jp2,
  'Aomori': PriceZone.jp2,
  'Morioka': PriceZone.jp2,
  'Fukushima': PriceZone.jp2,
  'Yamagata': PriceZone.jp2,
  'Hachinohe': PriceZone.jp2,
  'Nagaoka': PriceZone.jp2,
  'Hirosaki': PriceZone.jp2,
  'Sakata': PriceZone.jp2,
  'Tsuruoka': PriceZone.jp2,
  'Tokyo': PriceZone.jp3,
  'Yokohama': PriceZone.jp3,
  'Kawasaki': PriceZone.jp3,
  'Utsunomiya': PriceZone.jp3,
  'Hachiōji': PriceZone.jp3,
  'Mito': PriceZone.jp3,
  'Maebashi': PriceZone.jp3,
  'Kawagoe': PriceZone.jp3,
  'Kōfu': PriceZone.jp3,
  'Nagoya': PriceZone.jp4,
  'Hamamatsu': PriceZone.jp4,
  'Shizuoka': PriceZone.jp4,
  'Nagano': PriceZone.jp4,
  'Tsu': PriceZone.jp4,
  'Gifu': PriceZone.jp4,
  'Matsumoto': PriceZone.jp4,
  'Kanazawa': PriceZone.jp5,
  'Toyama': PriceZone.jp5,
  'Fukui': PriceZone.jp5,
  'Takaoka': PriceZone.jp5,
  'Ōsaka': PriceZone.jp6,
  'Kyoto': PriceZone.jp6,
  'Kōbe': PriceZone.jp6,
  'Ōtsu': PriceZone.jp6,
  'Wakayama': PriceZone.jp6,
  'Maizuru': PriceZone.jp6,
  'Hiroshima': PriceZone.jp7,
  'Okayama': PriceZone.jp7,
  'Shimonoseki': PriceZone.jp7,
  'Kure': PriceZone.jp7,
  'Matsue': PriceZone.jp7,
  'Tottori': PriceZone.jp7,
  'Matsuyama': PriceZone.jp8,
  'Tokushima': PriceZone.jp8,
  'Kōchi': PriceZone.jp8,
  'Takamatsu': PriceZone.jp8,
  'Fukuoka': PriceZone.jp9,
  'Kitakyūshū': PriceZone.jp9,
  'Kumamoto': PriceZone.jp9,
  'Kagoshima': PriceZone.jp9,
  'Ōita': PriceZone.jp9,
  'Nagasaki': PriceZone.jp9,
  'Miyazaki': PriceZone.jp9,
  'Sasebo': PriceZone.jp9,
  'Kanoya': PriceZone.jp9,
};

/// Japan (behind [kJepxPrices]): the JEPX area of the roof, by town name
/// ([jpTownZones]) or prefecture ([jpPrefectureZones]). The split
/// prefectures only where the side is clear, else none: Shizuoka east of
/// the Fuji River (about 138.72° E) Tokyo, west of about 138.55° E Chubu;
/// Fukui east of 136.1° E Hokuriku, west of 135.9° E (Wakasa) Kansai; Gifu
/// south of 35.6° N (Mino) Chubu; Mie north of 34.3° N Chubu.
PriceZone? jepxZoneFor(Settings s) {
  if (!jepxPricesEnabled || s.country != Country.world || s.placeCc != 'JP') {
    return null;
  }
  final town = jpTownZones[s.placeName];
  if (town != null) return town;
  final area = s.placeArea;
  final known = jpPrefectureZones[area];
  if (known != null) return known;
  switch (area) {
    case 'Shizuoka':
      if (s.lon >= 138.72) return PriceZone.jp3;
      if (s.lon <= 138.55) return PriceZone.jp4;
      return null;
    case 'Fukui':
      if (s.lon >= 136.1) return PriceZone.jp5;
      if (s.lon <= 135.9) return PriceZone.jp6;
      return null;
    case 'Gifu':
      return s.lat < 35.6 ? PriceZone.jp4 : null;
    case 'Mie':
      return s.lat > 34.3 ? PriceZone.jp4 : null;
  }
  return null;
}

/// Ontario (behind [kIesoPrices]): one zone, ON, for the whole province
/// (placeAdm CA-ON, as Australia's states).
PriceZone? iesoZoneFor(Settings s) {
  if (!iesoPricesEnabled ||
      s.country != Country.world ||
      s.placeCc != 'CA') {
    return null;
  }
  final adm =
      s.placeAdm ?? worldRegionOf(s.placeCc, s.placeName, s.placeArea);
  return adm == 'CA-ON' ? PriceZone.ontario : null;
}

/// Poland (behind [kPlPrices]): one zone, PL, for the whole country.
PriceZone? plZoneFor(Settings s) =>
    plPricesEnabled && s.country == Country.world && s.placeCc == 'PL'
        ? PriceZone.pl
        : null;

/// Denmark's towns by bidding zone. "DK1 is west of the Great Belt and DK2
/// is east of the Great Belt" (Energi Data Service, column PriceArea of
/// DayAheadPrices). West: Jutland and Funen (with Langeland); east:
/// Zealand, Lolland-Falster and Bornholm. One entry per town of
/// data/places.dart (placesDk), by the island it lies on.
const dkTownZones = <String, PriceZone>{
  // Jutland
  'Aabenraa': PriceZone.dk1,
  'Aalborg': PriceZone.dk1,
  'Aarhus': PriceZone.dk1,
  'Esbjerg': PriceZone.dk1,
  'Fredericia': PriceZone.dk1,
  'Frederikshavn': PriceZone.dk1,
  'Grenaa': PriceZone.dk1,
  'Haderslev': PriceZone.dk1,
  'Herning': PriceZone.dk1,
  'Hjørring': PriceZone.dk1,
  'Holstebro': PriceZone.dk1,
  'Horsens': PriceZone.dk1,
  'Kolding': PriceZone.dk1,
  'Randers': PriceZone.dk1,
  'Silkeborg': PriceZone.dk1,
  'Skagen': PriceZone.dk1,
  'Skive': PriceZone.dk1,
  'Sønderborg': PriceZone.dk1, // Als, west of the Great Belt
  'Thisted': PriceZone.dk1,
  'Tønder': PriceZone.dk1,
  'Varde': PriceZone.dk1,
  'Vejle': PriceZone.dk1,
  'Viborg': PriceZone.dk1,
  // Funen
  'Nyborg': PriceZone.dk1,
  'Odense': PriceZone.dk1,
  'Svendborg': PriceZone.dk1,
  // Zealand
  'Helsingør': PriceZone.dk2,
  'Hillerød': PriceZone.dk2,
  'Holbæk': PriceZone.dk2,
  'Kalundborg': PriceZone.dk2,
  'København': PriceZone.dk2,
  'Køge': PriceZone.dk2,
  'Næstved': PriceZone.dk2,
  'Roskilde': PriceZone.dk2,
  'Slagelse': PriceZone.dk2,
  // Falster, Bornholm
  'Nykøbing Falster': PriceZone.dk2,
  'Rønne': PriceZone.dk2,
};

/// Swedish and Norwegian towns of the world list (assets/places_world.tsv)
/// with a zone Energi Data Service covers, keyed 'cc|name'. Only towns
/// whose zone is clear (checked 14 November 2026): Sweden by county as
/// sv.wikipedia.org/wiki/Elområde gives it (SE3: Stockholm, Uppsala,
/// Västmanland, Örebro, Östergötland, Södermanland, Värmland, Gotland and
/// the larger parts of Västra Götaland and Jönköping; SE4: Skåne,
/// Blekinge, Kronoberg); a town in a county split between zones (Halland,
/// Kalmar, Gävleborg, Dalarna) is left out. Norway: the towns
/// hvakosterstrommen.no lists under NO2. Any other town: no prices.
const nordicTownZones = <String, PriceZone>{
  'SE|Stockholm': PriceZone.se3,
  'SE|Uppsala': PriceZone.se3,
  'SE|Västerås': PriceZone.se3,
  'SE|Örebro': PriceZone.se3,
  'SE|Linköping': PriceZone.se3,
  'SE|Norrköping': PriceZone.se3,
  'SE|Nyköping': PriceZone.se3,
  'SE|Karlstad': PriceZone.se3,
  'SE|Visby': PriceZone.se3,
  'SE|Göteborg': PriceZone.se3,
  'SE|Borås': PriceZone.se3,
  'SE|Trollhättan': PriceZone.se3,
  'SE|Vänersborg': PriceZone.se3,
  'SE|Mariestad': PriceZone.se3,
  'SE|Jönköping': PriceZone.se3, // north of Jönköping county
  'SE|Malmö': PriceZone.se4,
  'SE|Helsingborg': PriceZone.se4,
  'SE|Kristianstad': PriceZone.se4,
  'SE|Karlskrona': PriceZone.se4,
  'SE|Växjö': PriceZone.se4,
  'NO|Kristiansand': PriceZone.no2,
  'NO|Arendal': PriceZone.no2,
  'NO|Stavanger': PriceZone.no2,
  'NO|Sandnes': PriceZone.no2, // next to Stavanger
  'NO|Haugesund': PriceZone.no2,
  // Vestfold is in NO2 (Store norske leksikon, "NO2 - norsk prisområde
  // for strøm", read 4 December 2026).
  'NO|Tønsberg': PriceZone.no2,
};

/// The bidding zone of the roof, or null where the app has no prices:
/// Germany (one zone, "DE" at Energi Data Service), Luxembourg (the same
/// bidding zone as Germany, DE-LU: the same file; product decision 10 of
/// 13 November 2026, internal notes), Denmark by town
/// ([dkTownZones]). A Danish place not in that list gets a zone only well
/// away from the Great Belt (longitude about 10.9 to 11.1 E): there a
/// wrong zone is likelier than a right one, so none.
///
/// 24 December 2026: no zone built on Energinet's day-ahead prices while
/// [kEnerginetPrices] is off ([PriceZone.energinetBased]): then the place
/// has no hourly prices, as in a country without them, and
/// [energinetPricesStopped] says why.
PriceZone? priceZoneFor(Settings s) {
  final zone = _zoneOfPlace(s);
  if (zone != null && zone.energinetBased && !energinetPricesEnabled) {
    return null;
  }
  return zone;
}

/// Whether this roof would have hourly prices from Energinet (or our
/// estimate made from them) but has none because [kEnerginetPrices] is
/// off: the contract question and Today then say that the app no longer
/// shows them ([Strings.contractUurGestopt]) instead of "not for your
/// place".
bool energinetPricesStopped(Settings s) =>
    !energinetPricesEnabled &&
    !ownPriceActive(s) &&
    (_zoneOfPlace(s)?.energinetBased ?? false);

/// [priceZoneFor] before the Energinet switch.
PriceZone? _zoneOfPlace(Settings s) {
  switch (s.country) {
    case Country.de:
    case Country.lu:
      return PriceZone.de;
    // Behind [kNlPrices] (off): without it no zone, as before.
    // Without that, our own estimate behind [kPriceEstimate] (off), and
    // only while the quality file publishes the zone (fail closed,
    // data/price_quality.dart [estimatePublished]).
    case Country.nl:
      if (nlPricesEnabled) return PriceZone.nl;
      return estimatePublished(PriceZone.nlEstimate.code)
          ? PriceZone.nlEstimate
          : null;
    case Country.be:
      return estimatePublished(PriceZone.beEstimate.code)
          ? PriceZone.beEstimate
          : null;
    case Country.dk:
      // The grid company is where the meter is: its zone wins
      // ([Settings.dkGridZone]; simulation of 6 November 2026: Radius,
      // in DK2, could be picked with a town in DK1).
      if (s.dkGridId != null) {
        switch (s.dkGridZone) {
          case 'DK1':
            return PriceZone.dk1;
          case 'DK2':
            return PriceZone.dk2;
        }
      }
      return townZoneFor(s);
    case Country.world:
      return nemZoneFor(s) ??
          nzZoneFor(s) ??
          jepxZoneFor(s) ??
          iesoZoneFor(s) ??
          plZoneFor(s) ??
          nordicTownZones['${s.placeCc}|${s.placeName}'];
    default:
      return null;
  }
}

/// Whether the app uses a NEM region's prices (AEMO) for this roof: a
/// dynamic contract, not off-grid, in a NEM state. Then "Bron: AEMO".
bool usesNemPrices(Settings s) =>
    s.dynamicContract &&
    s.offGrid == null &&
    offersDynamicPrices(s) &&
    (priceZoneFor(s)?.isNem ?? false);

/// Whether the app uses the Dutch prices for this roof ([kNlPrices]): a
/// dynamic contract, not off-grid, in the Netherlands. Then
/// "Bron: [kNlPriceSource]".
bool usesNlPrices(Settings s) =>
    s.dynamicContract &&
    s.offGrid == null &&
    offersDynamicPrices(s) &&
    priceZoneFor(s) == PriceZone.nl;

/// The zone whose operator asks for a credit by name ("Bron: Electricity
/// Authority", "Bron: JEPX", "Bron: IESO"; [PriceZone.creditName]) when
/// the app uses its prices for this roof: a dynamic contract, not
/// off-grid. Null otherwise.
PriceZone? creditedPriceZone(Settings s) {
  if (!s.dynamicContract || s.offGrid != null || !offersDynamicPrices(s)) {
    return null;
  }
  final z = priceZoneFor(s);
  return z?.creditName == null ? null : z;
}

/// Whether the app uses our own price ESTIMATE for this roof
/// ([kPriceEstimate]): a dynamic contract, not off-grid, in a zone we
/// estimate. Then every source line says "geschatte prijs"
/// ([Strings.prijsSchattingBron]), never "beursprijs".
bool usesPriceEstimate(Settings s) =>
    s.dynamicContract &&
    s.offGrid == null &&
    offersDynamicPrices(s) &&
    (priceZoneFor(s)?.estimate ?? false);

/// The estimate zone this roof would get if the quality file publishes
/// it ([priceZoneFor] without asking the file): the Netherlands (unless
/// [kNlPrices] gives the real prices) and Belgium. Null elsewhere.
PriceZone? estimateZoneCandidate(Settings s) => switch (s.country) {
      Country.nl => nlPricesEnabled ? null : PriceZone.nlEstimate,
      Country.be => PriceZone.beEstimate,
      _ => null,
    };

/// Legal review 23-12-2026, section 4 (data minimisation, AVG art. 5(1)(c)):
/// whether the app may ask the CDN for the quality file of our own price
/// estimate ([refreshPriceQuality]) for these settings: only with the
/// switch on and for a roof that could use an estimate: a dynamic contract
/// (chosen, also while the zone has no estimate yet and so
/// [Settings.dynamicContract] is still off), not off-grid, in an estimate
/// area ([estimateZoneCandidate]). Deliberately NOT [usesPriceEstimate]:
/// that asks whether the file publishes the zone, so the file would never
/// be asked. Without the file no estimate (fail closed), so nothing else
/// changes. Never for everyone.
bool needsPriceQuality(Settings? s) =>
    priceEstimateEnabled &&
    s != null &&
    s.offGrid == null &&
    priceFilesUrl.isNotEmpty &&
    (s.dynamicContract || s.contract?.kind == ContractKind.dynamic) &&
    estimateZoneCandidate(s) != null;

/// The bidding zone of a Danish town alone ([dkTownZones], else by
/// longitude), without the grid company; null where unsure.
PriceZone? townZoneFor(Settings s) {
  switch (s.country) {
    case Country.dk:
      // DORP: a village knows its region (GeoNames admin1): Jutland and
      // Funen (with Langeland and Ærø) are DK1, Zealand, Lolland-Falster
      // and Bornholm DK2. Exact, where the longitude below is not. Update 2
      // (audit D80): before the town table, which goes by name alone: the
      // village Holbæk in Central Jutland is DK1, the town Holbæk DK2.
      switch (s.placeArea) {
        case 'North Denmark' || 'Central Jutland' || 'South Denmark':
          return PriceZone.dk1;
        case 'Zealand' || 'Capital Region':
          return PriceZone.dk2;
      }
      final known = dkTownZones[s.placeName];
      if (known != null) return known;
      if (s.lon <= 10.7) return PriceZone.dk1;
      if (s.lon >= 11.3) return PriceZone.dk2;
      return null;
    default:
      return null;
  }
}

/// The app asks for tomorrow's file from this hour on the town's clock
/// (Today, the morning task and the own price formula alike) and keeps
/// trying. Decision F1 (16 Nov 2026): in practice the file arrives later
/// (the mirror's scheduled run is often hours late), so no text promises
/// 15:00: the privacy statement, help and "not in yet" lines say "usually
/// in the course of the afternoon or evening".
const kTomorrowPricesFromHour = 15;

/// Where the price files are: the same Bunny pull zone as the world
/// weather. Empty: no prices, and the option is not offered. Tests set it.
String priceFilesUrl = weatherTilesUrl;

/// Makes the HTTP client for [fetchDayPrices] when none is passed (tests
/// set a fake one).
http.Client Function() priceHttpClient = osHttpClient;

/// Whether the option "Ik heb een dynamisch contract" can be offered for
/// this roof: the zone's price files, or (EIGEN-PRIJS) the user's own
/// price ([ownPriceActive]).
bool offersDynamicPrices(Settings s) =>
    (priceFilesUrl.isNotEmpty && priceZoneFor(s) != null) || ownPriceActive(s);

/// Whether the app has hourly prices for this roof at all: a price zone,
/// or the user's own price.
bool hasHourlyPriceSource(Settings s) =>
    priceZoneFor(s) != null || ownPriceActive(s);

/// What the hourly prices of this roof are known under (the price history
/// keeps a mean per source): the zone's code, or [ownPriceZone] for the
/// user's own price. Null: none.
String? hourlySourceCode(Settings s) => switch (ownPriceSourceOf(s)) {
      null => priceZoneFor(s)?.historyKey,
      final o => ownPriceZone(o, s.currency),
    };

/// From this hour on the town's clock tomorrow's prices are asked for:
/// the zone files from [kTomorrowPricesFromHour], Tibber's own prices from
/// [kTibberTomorrowFromHour] ("from about 13:00 Central European time").
/// 24, so never, in New Zealand: its forecast for a day only comes on that
/// day (app/tool/prijzen_nz.py), so an ask would find nothing.
/// A box at home: at any hour, as that only looks at what this phone keeps
/// (and evcc knows fixed cheap hours days ahead).
int tomorrowPricesFromHour(Settings s) => switch (ownPriceSourceOf(s)) {
      null => pricesOnTheDayOnly(s) ? 24 : kTomorrowPricesFromHour,
      OwnPriceSource.tibber => kTibberTomorrowFromHour,
      _ => 0,
    };

/// Whether the hourly prices of a day only come on that day, in the
/// morning: New Zealand's forecast ([Strings.uurprijzenNzOpDeDag]).
bool pricesOnTheDayOnly(Settings s) =>
    !ownPriceActive(s) && priceZoneFor(s)?.market == PriceMarket.nz;

/// The hourly prices of [day] ('yyyy-mm-dd', the town's day) for this
/// roof: the user's own price when chosen (EIGEN-PRIJS: Tibber's,
/// data/tibber_prices.dart, or the kept one of a box at home, without
/// asking it, data/home_prices.dart), else the zone's file
/// ([fetchPlaceDayPrices]). Null: none. Never throws.
///
/// [timeout]: per price file (group AB, round 5): the background run
/// passes what is left of its time, so the request itself is stopped
/// then ([getWithTimeout]), not only no longer waited for.
Future<DayPrices?> fetchHourlyDayPrices(Settings s, String day,
    {Duration? timeout}) async {
  if (ownPriceSourceOf(s) case final own?) {
    try {
      return own == OwnPriceSource.tibber
          ? await tibberDayPrices(s, day)
          : await homeDayPrices(s, day);
    } catch (_) {
      return null;
    }
  }
  final zone = priceZoneFor(s);
  if (zone == null) return null;
  return fetchPlaceDayPrices(zone, day, timeout: timeout);
}

/// Group A, angle 3: the largest price (EUR per MWh, either sign) a price
/// file may hold: 100 EUR per kWh, far beyond any real day-ahead price.
/// Also for the NEM files (AUD per MWh): far beyond the NEM's market
/// price cap and floor; NZD and CAD the same. In yen times
/// [PriceMarket.spreadScale] (JEPX's highest price was about 250 yen per
/// kWh, 250,000 per MWh).
const kMaxPlausiblePrice = 100000.0;

/// One zone's prices for one delivery day, per quarter hour (or per hour
/// for an older file), in EUR per MWh; a NEM region ([PriceZone.isNem])
/// per half hour in AUD per MWh; New Zealand per half hour in NZD, Japan
/// per half hour in JPY, Ontario per hour in CAD, each per MWh
/// ([PriceZone.currency]). Never shown as an amount.
class DayPrices {
  final String zone;

  /// The delivery day, 'yyyy-mm-dd' (CET/CEST, as the market counts).
  final String day;
  final DateTime startUtc;
  final Duration step;
  final List<double> prices;

  /// The file says "schatting": true: our own estimate
  /// (app/tool/prijsschatting), not an exchange price.
  final bool estimate;

  /// Only for an [estimate]: the file's "methode" is the forecast ahead
  /// ("vooruit ..."; app/tool/prijsschatting/vooruit.py) for days that
  /// have no price yet, not the estimate after the auction. Legal review
  /// 23-12-2026 (C9): its cheapest hours are hardly better than a rule of
  /// thumb, so the card says "Verwacht goedkoop", not "Goedkoopste
  /// moment".
  final bool ahead;

  /// Only for an [estimate]: the 80% band per step ("lo", "hi", EUR per
  /// MWh) and the chance (0..1) per step that the price is below zero
  /// ("kans_neg"). Null when the file has none or they do not fit (then
  /// no band and no "kans op een negatieve prijs" is shown).
  final List<double>? lo;
  final List<double>? hi;
  final List<double>? chanceNegative;

  /// When a file that is remade was made ("made"); null when it does not
  /// say, or not readably.
  final DateTime? madeUtc;

  const DayPrices({
    required this.zone,
    required this.day,
    required this.startUtc,
    required this.step,
    required this.prices,
    this.estimate = false,
    this.ahead = false,
    this.lo,
    this.hi,
    this.chanceNegative,
    this.madeUtc,
  });

  /// Whether this file may be used for [z]: an estimate only for an
  /// estimate zone, an exchange price only for a real zone. An estimate
  /// is never taken for the exchange price, nor the other way round.
  bool fits(PriceZone z, String d) =>
      zone == z.code && day == d && estimate == z.estimate;

  DateTime get endUtc => startUtc.add(step * prices.length);

  /// The step starting at [i].
  DateTime startOf(int i) => startUtc.add(step * i);

  /// A file of app/tool/prijzen.py. Throws [FormatException] for anything
  /// else, also a file that does not cover a whole day (23 to 25 hours).
  static DayPrices parse(String body) {
    final j = jsonDecode(body);
    if (j is! Map || j['v'] != 1) {
      throw const FormatException('Onbekend prijsformaat');
    }
    final zone = j['zone'], day = j['day'], start = j['start'];
    final step = j['step'], p = j['p'];
    if (zone is! String ||
        day is! String ||
        start is! String ||
        step is! int ||
        // R12 #8: a step that does not divide the hour (45) shifts the
        // hours; one above it (120) gives none at all.
        !const {15, 30, 60}.contains(step) ||
        p is! List ||
        p.isEmpty) {
      throw const FormatException('Onvolledig prijsbestand');
    }
    final startUtc = DateTime.parse(start).toUtc();
    // Cycle 3, group A, angle 3: the file must be about its own day. The
    // zones (DK, DE/LU, SE, NO) count the day from midnight in Central
    // European time: 23:00 or 22:00 UTC the evening before. A start a day
    // or a week off (a broken or replayed file with the right name) would
    // put every cheap hour at the wrong time.
    final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
    if (dm == null) throw const FormatException('Geen dag');
    final midnight = DateTime.utc(int.parse(dm[1]!), int.parse(dm[2]!),
        int.parse(dm[3]!));
    // u1price (audit dim 9): exactly the day's midnight on the zones'
    // clock (Central European time), not anywhere between 4 hours before
    // and 2 after: a file shifted by an hour put every hour at the wrong
    // clock time.
    final market = marketOfZone(zone);
    final from = marketMidnightUtc(market, midnight);
    if (startUtc != from) {
      throw const FormatException('Begin hoort niet bij de dag');
    }
    // Review-037: the unit, when the file names one, must be the zone's
    // (app/tool/prijzen.py and prijzen_nem.py write it): AUD/MWh for the
    // NEM, EUR/MWh for the rest. An older copy without it still reads.
    // New Zealand, Japan and Ontario (22 December 2026): NZD, JPY and
    // CAD per MWh, and the unit must be there.
    final unit = j['unit'];
    if ((unit != null || market.creditName != null) && unit != market.unit) {
      throw const FormatException('Andere eenheid');
    }
    final maxPrice = kMaxPlausiblePrice * market.spreadScale;
    final prices = [
      for (final v in p)
        // Group A, angle 3: a number no market can have (far beyond any
        // price cap, in EUR per MWh) is a broken file, not a price.
        if (v is num && v.isFinite && v.abs() <= maxPrice)
          v.toDouble()
        else
          throw const FormatException('Prijs zonder getal'),
    ];
    // u1price (audit dim 9): the whole day, to the next midnight: 23,
    // 24 or 25 hours as the clock goes that night, not a missing last hour.
    final length = Duration(minutes: step * prices.length);
    final next = midnight.add(const Duration(days: 1));
    final to = marketMidnightUtc(market, next);
    if (startUtc.add(length) != to) {
      throw const FormatException('Geen hele dag');
    }
    final estimate = j['schatting'] == true;
    // Our own estimate's extras: one finite number per step, or none.
    List<double>? extra(Object? v, double min, double max) {
      if (!estimate || v is! List || v.length != prices.length) return null;
      final out = <double>[];
      for (final x in v) {
        if (x is! num || !x.isFinite || x < min || x > max) return null;
        out.add(x.toDouble());
      }
      return List.unmodifiable(out);
    }

    return DayPrices(
        zone: zone,
        day: day,
        startUtc: startUtc,
        step: Duration(minutes: step),
        prices: prices,
        estimate: estimate,
        ahead: estimate &&
            j['methode'] is String &&
            (j['methode'] as String).startsWith('vooruit'),
        lo: extra(j['lo'], -maxPrice, maxPrice),
        hi: extra(j['hi'], -maxPrice, maxPrice),
        chanceNegative: extra(j['kans_neg'], 0, 1),
        madeUtc: switch (j['made']) {
          final String t => DateTime.tryParse(t)?.toUtc(),
          _ => null,
        });
  }
}

/// The UTC moment of midnight at the start of [date] (its year, month
/// and day) on the clock of [market]'s day: Central European time
/// ([cetMidnightUtc]), NEM time ([nemMidnightUtc]), New Zealand's own
/// clock (Pacific/Auckland, with summer time), JST (UTC+9 all year) or
/// Eastern Standard Time (UTC-5 all year: IESO keeps no daylight saving
/// in its market day).
DateTime marketMidnightUtc(PriceMarket market, DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  switch (market) {
    case PriceMarket.europe:
    case PriceMarket.pse:
      return cetMidnightUtc(d);
    case PriceMarket.nem:
      return nemMidnightUtc(d);
    case PriceMarket.jepx:
      return d.subtract(const Duration(hours: 9));
    case PriceMarket.ieso:
      return d.add(const Duration(hours: 5));
    case PriceMarket.nz:
      ensureTzLoaded();
      final t = placeMoment(tz.getLocation('Pacific/Auckland'), d.year,
          d.month, d.day);
      return DateTime.fromMicrosecondsSinceEpoch(t.microsecondsSinceEpoch,
          isUtc: true);
  }
}

/// The market day ('yyyy-mm-dd') of [market] that holds the moment [utc].
String marketDayOf(PriceMarket market, DateTime utc) {
  final u = utc.toUtc();
  switch (market) {
    case PriceMarket.nem:
      return nemDayOf(u);
    case PriceMarket.jepx:
      return isoDay(u.add(const Duration(hours: 9)));
    case PriceMarket.ieso:
      return isoDay(u.subtract(const Duration(hours: 5)));
    case PriceMarket.nz:
    case PriceMarket.europe:
    case PriceMarket.pse:
      // The day whose midnight is the last one at or before [utc].
      var d = DateTime.utc(u.year, u.month, u.day + 1);
      while (marketMidnightUtc(market, d).isAfter(u)) {
        d = DateTime.utc(d.year, d.month, d.day - 1);
      }
      return isoDay(d);
  }
}

/// The UTC moment of midnight at the start of [date] on NEM time: AEST,
/// UTC+10 all year (the market keeps no daylight saving), so 14:00 UTC
/// the evening before.
DateTime nemMidnightUtc(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day)
        .subtract(const Duration(hours: 10));

/// u1price (audit dim 9): the UTC moment of midnight at the start of
/// [date] (its year, month and day) on the price zones' clock: Central
/// European time, summer time from the last Sunday of March up to and
/// including the last Sunday of October (the switch is in the night, after
/// midnight). 23:00 UTC the evening before in winter, 22:00 in summer.
DateTime cetMidnightUtc(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  DateTime lastSunday(int month) {
    final last = DateTime.utc(date.year, month + 1, 0);
    return last.subtract(Duration(days: last.weekday % 7));
  }

  final summer = d.isAfter(lastSunday(3)) && !d.isAfter(lastSunday(10));
  return d.subtract(Duration(hours: summer ? 2 : 1));
}

/// The last price files with their validators (ETag, Last-Modified), so a
/// next open works offline for the same day. The validators are kept but
/// not sent: a whole copy of the day is used without asking while it is
/// fresh ([kPriceCopyFresh]), and an older or broken one is asked again in
/// full ([fetchDayPrices]). A file the server no longer has (404, 410) is
/// removed ([remove]).
/// Keeps at most [_keep] files (today and tomorrow, with room for a zone
/// change).
class PriceFileStore {
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  const PriceFileStore(this._read, this._write);

  static const _key = 'price_files_v1';
  static const _keep = 4;

  static final prefs = PriceFileStore(
      () => SharedPreferencesAsync().getString(_key),
      (v) => SharedPreferencesAsync().setString(_key, v));

  /// Kept in memory only (tests).
  factory PriceFileStore.memory() {
    String? value;
    return PriceFileStore(() async => value, (v) async => value = v);
  }

  Future<List<Map<String, dynamic>>> _all() async {
    try {
      final raw = await _read();
      if (raw == null) return [];
      return [
        for (final e in jsonDecode(raw) as List)
          if (e is Map && e['url'] is String && e['body'] is String)
            e.cast<String, dynamic>(),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>?> read(String url) async {
    for (final e in await _all()) {
      if (e['url'] == url) return e;
    }
    return null;
  }

  /// Update 2 (audit dim 20, low): one write at a time. Today's and
  /// tomorrow's files are fetched together; two read-modify-writes of the
  /// one key at once kept only the second file.
  /// Null when no write runs (so nothing waits on a future of an
  /// earlier zone, e.g. a finished test).
  static Future<void>? _busy;

  Future<void> write(String url, String body,
          {String? etag, String? lastModified}) =>
      _oneAtATime(
          () => _writeNow(url, body, etag: etag, lastModified: lastModified));

  /// STOPPEN (23 December 2026): forgets the copy of [url]. A zone whose
  /// source was stopped is taken off the mirror (404/410); its copy must
  /// not keep showing the file. Never throws.
  Future<void> remove(String url) => _oneAtATime(() async {
        try {
          final all = await _all();
          final rest = [
            for (final e in all)
              if (e['url'] != url) e
          ];
          if (rest.length != all.length) await _write(jsonEncode(rest));
        } catch (e) {
          await logError('keep.prices', e, typeOnly: true);
        }
      });

  Future<void> _oneAtATime(Future<void> Function() job) async {
    for (var running = _busy; running != null; running = _busy) {
      await running;
    }
    final done = Completer<void>();
    _busy = done.future;
    try {
      await job();
    } finally {
      _busy = null;
      done.complete();
    }
  }

  Future<void> _writeNow(String url, String body,
      {String? etag, String? lastModified}) async {
    try {
      final rest = [
        for (final e in await _all())
          if (e['url'] != url) e
      ];
      final all = [
        {
          'url': url,
          'body': body,
          'etag': ?etag,
          'lm': ?lastModified,
          // Review 8.8.1: when it was fetched (a NEM file is remade).
          // Group AB (round 5): on the app's clock ([utcNow]), as the
          // age it is compared with in [fetchDayPrices].
          'at': utcNow().toIso8601String(),
        },
        ...rest,
      ].take(_keep).toList();
      await _write(jsonEncode(all));
    } catch (e) {
      await logError('keep.prices', e, typeOnly: true);
    }
  }
}

/// How long one price file may take ([fetchDayPrices]).
const kPriceFileTimeout = Duration(seconds: 8);

/// How long an ask for a day's file may keep the plan waiting while a copy
/// of that same day is on the phone ([_copyWhenSlow]).
const kPriceCopyWait = Duration(milliseconds: 800);

/// How long a fetched NEM file is used without asking again: the files
/// are remade from the pre-dispatch forecast (review 8.8.1).
const kNemCopyFresh = Duration(minutes: 60);

/// STOPPEN (23 December 2026): how long a fetched file of any other market
/// is used without asking again. A day's prices do not change, but a file
/// can be taken off the mirror when a data owner asks us to stop using a
/// source (within 24 hours, promised in writing). After this the file is
/// asked again (about 1 kB); a 404 or 410 then removes the copy.
const kPriceCopyFresh = Duration(hours: 6);

/// Fetches the prices of [zone] for [day] ('yyyy-mm-dd') from the mirror.
/// Null when there are none: not published yet or taken off (404, 410;
/// then a stored copy is removed too), offline without a copy of that same
/// day, or a broken file. A copy of the same day is used without asking
/// for [kPriceCopyFresh] after the fetch: a day's day-ahead prices do not
/// change once published, but a stopped source's file is taken off the
/// mirror. A NEM file does change (it is remade from the pre-dispatch
/// forecast on every run): its copy is used without asking only for
/// [kNemCopyFresh]. A copy stays the fallback offline, on a time-out and
/// on a server error (5xx).
/// Never throws.
Future<DayPrices?> fetchDayPrices(PriceZone zone, String day,
    {http.Client? client,
    PriceFileStore? store,
    String? baseUrl,
    Duration timeout = kPriceFileTimeout,
    DateTime? nowUtc}) {
  final base = (baseUrl ?? priceFilesUrl).replaceAll(RegExp(r'/+$'), '');
  if (base.isEmpty) return Future.value(null);
  // 24 December 2026 ([kEnerginetPrices] off): never asked, also not from
  // a copy kept from before.
  if (zone.energinetBased && !energinetPricesEnabled) {
    return Future.value(null);
  }
  final url = '$base/${zone.filePath(day)}';
  // Group AG (round 6): one ask per file at a time. Today, the startup
  // pipeline and the export price asked for the same file at once at
  // every start; without a copy yet (the first ask of the day, tomorrow's
  // file before it is out) each went to the network. A caller with its
  // own client or store (tests) asks by itself.
  if (client != null || store != null || nowUtc != null) {
    return _copyWhenSlow(
        zone,
        day,
        url,
        store ?? PriceFileStore.prefs,
        _fetchDayPrices(zone, day, url,
            client: client, store: store, timeout: timeout, nowUtc: nowUtc));
  }
  final running = _priceFlights[url];
  if (running != null) {
    return _copyWhenSlow(zone, day, url, PriceFileStore.prefs, running);
  }
  late final Future<DayPrices?> f;
  f = _fetchDayPrices(zone, day, url, timeout: timeout).whenComplete(() {
    if (identical(_priceFlights[url], f)) _priceFlights.remove(url);
  });
  _priceFlights[url] = f;
  return _copyWhenSlow(zone, day, url, PriceFileStore.prefs, f);
}

/// [ask], or the copy of the same day when the answer takes longer than
/// [kPriceCopyWait]: a published day does not change, so a slow network
/// need not hold up the plan. The ask goes on by itself and renews or
/// removes the copy. Not for a market whose files are remade.
Future<DayPrices?> _copyWhenSlow(PriceZone zone, String day, String url,
    PriceFileStore store, Future<DayPrices?> ask) async {
  if (zone.market.remade) return ask;
  try {
    return await ask.timeout(kPriceCopyWait);
  } on TimeoutException {
    try {
      final known = await store.read(url);
      if (known != null) {
        final p = DayPrices.parse(known['body'] as String);
        if (p.fits(zone, day)) return p;
      }
    } catch (_) {
      // No usable copy: wait for the answer.
    }
    return ask;
  }
}

/// Group AG: the price files being fetched now, by address.
final _priceFlights = <String, Future<DayPrices?>>{};

Future<DayPrices?> _fetchDayPrices(PriceZone zone, String day, String url,
    {http.Client? client,
    PriceFileStore? store,
    required Duration timeout,
    DateTime? nowUtc}) async {
  final st = store ?? PriceFileStore.prefs;
  // "Never throws": a store that cannot be read is no copy.
  Map<String, dynamic>? known;
  try {
    known = await st.read(url);
  } catch (_) {
    known = null;
  }
  DayPrices? fromCopy() {
    try {
      final p = DayPrices.parse(known!['body'] as String);
      return p.fits(zone, day) ? p : null;
    } catch (_) {
      return null;
    }
  }

  // A day's day-ahead prices do not change once published: a whole copy
  // of that day is used without asking again (every open and every
  // return to the app asked, and got "not modified"), but only while it
  // is fresh: [kPriceCopyFresh], so a file taken off the mirror (a stopped
  // source) is let go within hours. A NEM copy for [kNemCopyFresh]
  // (review 8.8.1). A copy without a (sensible) fetch time is asked again.
  if (known != null) {
    final copy = fromCopy();
    if (copy != null) {
      final fresh = zone.market.remade ? kNemCopyFresh : kPriceCopyFresh;
      final at = DateTime.tryParse('${known['at']}');
      final now = (nowUtc ?? utcNow()).toUtc();
      if (at != null && !at.isAfter(now) && now.difference(at) < fresh) {
        return copy;
      }
    }
  }
  final c = netLogged(
      client ?? priceHttpClient(), NetService.prices, NetSent.priceZone);
  try {
    // u1price (audit dim 9): here a stored copy is not used as is (else
    // it was returned above: an old copy, or a later version reads
    // files more strictly, or it broke). Then no "only if changed": the server would answer 304
    // for the same file, and the day would stay without prices on every
    // open. The whole file is asked again.
    // getWithTimeout aborts the request itself on a time-out (A-46 O1).
    final res = await getWithTimeout(c, Uri.parse(url),
        headers: {'User-Agent': appUserAgent}, timeout: timeout);
    _unreached.remove(zone.filePath(day));
    // STOPPEN: the server no longer has the file (a stopped source, or
    // not published yet): no copy may stand in for it.
    if (res.statusCode == 404 || res.statusCode == 410) {
      if (known != null) {
        try {
          await st.remove(url);
        } catch (e) {
          await logError('prices.store', e, typeOnly: true);
        }
      }
      return null;
    }
    if (res.statusCode != 200) return known == null ? null : fromCopy();
    final DayPrices p;
    try {
      p = DayPrices.parse(res.body);
      if (!p.fits(zone, day)) {
        throw const FormatException('Andere zone of dag');
      }
    } catch (e) {
      // Update 2 (audit dim 46, low): a file the app refuses (not a whole
      // day, a price out of range, another zone) was dropped without a
      // trace; now the error log says so (the type only).
      await logError('prices.parse', e, typeOnly: true);
      return known == null ? null : fromCopy();
    }
    // The prices are in: a failing store (full disk) must not throw them
    // away. The write is logged and the fetched day is still returned.
    try {
      await st.write(url, res.body,
          etag: res.headers['etag'],
          lastModified: res.headers['last-modified']);
    } catch (e) {
      await logError('prices.store', e, typeOnly: true);
    }
    return p;
  } catch (e) {
    // Group AB: no answer at all (offline, a login page, a time-out).
    if (isNetworkFailure(e)) _unreached.add(zone.filePath(day));
    return known == null ? null : fromCopy();
  } finally {
    if (client == null) c.close();
  }
}

/// Group AB (round 5): the price files ([PriceZone.filePath]) whose last
/// ask in this process got no answer for want of a connection
/// ([isNetworkFailure]); an answer of the server (also "not there yet",
/// 404) takes the file off again.
final _unreached = <String>{};

/// Tests: forget the files asked without an answer.
void debugResetUnreachedPrices() => _unreached.clear();

/// Group AB (round 5): whether [day]'s ('yyyy-mm-dd', the town's day)
/// zone prices for [s] are missing because the last ask for (one of) its
/// file(s) got no answer: no connection, rather than "not published yet".
/// False for the user's own price (it keeps its own tries).
bool hourlyPricesUnreached(Settings s, String day) {
  if (ownPriceActive(s)) return false;
  final zone = priceZoneFor(s);
  if (zone == null) return false;
  return _marketDays(zone, day)
      .any((d) => _unreached.contains(zone.filePath(d)));
}

/// The market days whose files make the town's [day] ([fetchPlaceDayPrices]):
/// the day itself for a European zone.
List<String> _marketDays(PriceZone zone, String day) {
  if (zone.europeanDay) return [day];
  final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
  if (dm == null) return const [];
  final y = int.parse(dm[1]!), m = int.parse(dm[2]!), d = int.parse(dm[3]!);
  final from = placeDateUtc(y, m, d), to = placeDateUtc(y, m, d + 1);
  final market = zone.market;
  // Group AO (round 7): every market day the town's day touches, not only
  // its first and last. South Australia's 25-hour day (the first Sunday
  // of April, UTC+10:30 to +9:30) runs from 23:30 NEM time the day before
  // to 00:30 the day after: three files. With only the outer two, the
  // middle file was missing and the day's prices failed with an error.
  final days = <String>{};
  for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
    days.add(marketDayOf(market, t));
  }
  days.add(marketDayOf(market, to.subtract(const Duration(minutes: 1))));
  return days.toList();
}

/// The NEM day ('yyyy-mm-dd' on NEM time, UTC+10) of the moment [utc].
String nemDayOf(DateTime utc) =>
    isoDay(utc.toUtc().add(const Duration(hours: 10)));

/// [day] ('yyyy-mm-dd') on the town's clock, from the NEM files in
/// [files] (any order, nulls skipped): only the steps that start between
/// the town's midnight and the next. A NEM file runs from midnight NEM
/// time (UTC+10 all year); in New South Wales, the ACT, Victoria and
/// Tasmania with daylight saving (UTC+11) that is 01:00 on the town's
/// clock, in South Australia 00:30 (UTC+10:30) or 23:30 the evening
/// before (UTC+9:30). Every hour the app names ("13:00–15:00", the plan,
/// the price strip, the cheapest hours) is then a whole hour on the
/// town's own clock. The result starts at the first step on a whole hour
/// of the town's clock; a missing file leaves its part of the day out
/// (null when nothing is left).
DayPrices? placeDaySlice(List<DayPrices?> files, String day) {
  final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
  if (dm == null) return null;
  final y = int.parse(dm[1]!), m = int.parse(dm[2]!), d = int.parse(dm[3]!);
  final from = placeDateUtc(y, m, d), to = placeDateUtc(y, m, d + 1);
  final have = files.whereType<DayPrices>().toList()
    ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
  if (have.isEmpty) return null;
  final step = have.first.step;
  final zone = have.first.zone;
  DateTime? start;
  final prices = <double>[];
  for (final f in have) {
    if (f.step != step || f.zone != zone) continue;
    for (var i = 0; i < f.prices.length; i++) {
      final at = f.startOf(i);
      if (at.isBefore(from) || !at.isBefore(to)) continue;
      if (start == null) {
        // The first step on a whole hour of the town's clock.
        if (placeTime(at).minute != 0) continue;
        start = at;
      } else if (at != start.add(step * prices.length)) {
        // A gap (a missing file in between): keep the first stretch.
        break;
      }
      prices.add(f.prices[i]);
    }
  }
  if (start == null || prices.isEmpty) return null;
  return DayPrices(
      zone: zone, day: day, startUtc: start, step: step, prices: prices);
}

/// [fetchDayPrices] for [day] on the town's clock: a European zone's file
/// as it is (its day is the town's day), any other zone's day made from
/// the market's files that cover it ([placeDaySlice]): the NEM (UTC+10),
/// Ontario (EST all year, so in summer the town's day starts at 01:00 on
/// the market's), and New Zealand and Japan, whose market day is the
/// town's own (then one file, used whole). Never throws.
Future<DayPrices?> fetchPlaceDayPrices(PriceZone zone, String day,
    {http.Client? client,
    PriceFileStore? store,
    String? baseUrl,
    Duration? timeout}) =>
    _placeDayPrices(
        zone,
        day,
        (file) => fetchDayPrices(zone, file,
            client: client,
            store: store,
            baseUrl: baseUrl,
            timeout: timeout ?? kPriceFileTimeout));

/// [fetchHourlyDayPrices] from the files this phone already has, however
/// old, without asking the network; the kept ones of a box at home too.
/// Null: none of that day, or the user's own Tibber price. Never throws.
Future<DayPrices?> storedHourlyDayPrices(Settings s, String day) async {
  if (homePriceActive(s)) return homeDayPrices(s, day);
  final zone = ownPriceActive(s) ? null : priceZoneFor(s);
  final base = priceFilesUrl.replaceAll(RegExp(r'/+$'), '');
  if (zone == null ||
      base.isEmpty ||
      zone.energinetBased && !energinetPricesEnabled) {
    return null;
  }
  return _placeDayPrices(zone, day, (file) async {
    try {
      final kept =
          await PriceFileStore.prefs.read('$base/${zone.filePath(file)}');
      if (kept == null) return null;
      final p = DayPrices.parse(kept['body'] as String);
      return p.fits(zone, file) ? p : null;
    } catch (_) {
      return null;
    }
  });
}

Future<DayPrices?> _placeDayPrices(PriceZone zone, String day,
    Future<DayPrices?> Function(String day) file) async {
  if (zone.europeanDay) {
    final p = await file(day);
    final made = p?.madeUtc;
    if (made != null && !(_fetchedAt[zone.code]?.isAfter(made) ?? false)) {
      _fetchedAt[zone.code] = made;
    }
    return p;
  }
  final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(day);
  if (dm == null) return null;
  final y = int.parse(dm[1]!), m = int.parse(dm[2]!), d = int.parse(dm[3]!);
  final from = placeDateUtc(y, m, d), to = placeDateUtc(y, m, d + 1);
  final market = zone.market;
  final days = _marketDays(zone, day);
  final files = await Future.wait([
    for (final n in days) file(n),
  ]);
  // Review 8.5.1: without the file of the larger part of the day, what
  // is left is an hour or so: no day of one hour, whose hour would be
  // "the cheapest". The larger part holds the day's middle: in the east
  // the later file, in South Australia's winter (UTC+9:30) the earlier.
  final main = marketDayOf(market, from.add(to.difference(from) ~/ 2));
  final at = days.indexOf(main);
  if (at < 0 || files[at] == null) return null;
  if (market.remade) _remadeAt['${zone.code}|$day'] = files[at]!.madeUtc;
  return placeDaySlice(files, day);
}

/// From how old a remade file's prices are said to be old. A whole one is
/// at most a day old when the mirror runs as it should.
const kRemadePricesOld = Duration(hours: 24);

/// When the file behind the prices last handed out was made, by
/// 'zone|day' ([fetchPlaceDayPrices]); only for a market whose files are
/// remade.
final _remadeAt = <String, DateTime?>{};

/// When our mirror fetched the newest prices of [zone] handed out in this
/// process, for a source line that must name the date ([Strings.prijsBronPse]);
/// null: none yet. Only for a zone with a European day.
DateTime? pricesFetchedAt(PriceZone zone) => _fetchedAt[zone.code];
final _fetchedAt = <String, DateTime>{};

/// The moment [day]'s zone prices for [s] were forecast, when that is more
/// than [kRemadePricesOld] ago (the mirror stood still, or the phone has
/// been offline since); null: recent enough, fixed prices, or not known.
DateTime? hourlyPricesOldSince(Settings s, String day) {
  if (ownPriceActive(s)) return null;
  final zone = priceZoneFor(s);
  if (zone == null || !zone.market.remade) return null;
  final made = _remadeAt['${zone.code}|$day'];
  return made != null && utcNow().difference(made) > kRemadePricesOld
      ? made
      : null;
}
