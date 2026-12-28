import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/age_signal.dart';
import 'billing/shop.dart';
import 'devices/smart_plug.dart' show SmartPlugs, smartPlugAvailable;
import 'config.dart'
    show
        backupSecretsOn,
        energinetPricesEnabled,
        fineWeatherEnabled,
        iesoPricesEnabled,
        jepxPricesEnabled,
        knmiForecastNlEnabled,
        meteoSwissWeatherEnabled,
        nzPricesEnabled,
        plPricesEnabled,
        priceEstimateEnabled,
        wideTextSpacingEnabled;
import 'feedback/start_time.dart';
import 'core/place_clock.dart';
import 'data/migrations.dart';
import 'data/brand_revocations.dart';
import 'data/rule_revocations.dart';
import 'data/price_quality.dart';
import 'data/day_prices.dart' show needsPriceQuality, priceFilesUrl;
import 'data/access.dart';
import 'data/auto_backup.dart';
import 'data/licences.dart';
import 'data/phone_move.dart' show finishPhoneMove;
import 'background/notifications.dart';
import 'background/scheduler.dart';
import 'data/settings.dart';
import 'data/high_contrast.dart';
import 'data/simple_view.dart';
import 'data/start_over.dart';
import 'data/typical_year_store.dart';
import 'feedback/crash_report.dart';
import 'feedback/error_log.dart';
import 'feedback/quick_tile.dart';
import 'l10n/strings.dart';
import 'ui/focus_ring.dart';
import 'ui/keyboard_close.dart';
import 'ui/clock_format.dart';
import 'ui/icon_scale.dart';
import 'feedback/screen_trail.dart';
import 'ui/theme.dart';
import 'ui/whole_words.dart' show RoomyDialogs;
import 'ui/hands_free.dart' show watchInput;
import 'ui/home.dart';
import 'ui/settings_unreadable.dart';
import 'ui/system_bars.dart';
import 'ui/modal_motion.dart' show stillFoldsWhenAsked;

Future<void> main() async {
  markAppStart();
  WidgetsFlutterBinding.ensureInitialized();
  // Android 15 edge to edge, also on older Android (ui/system_bars.dart).
  unawaited(enableEdgeToEdge());
  // Errors nothing else catches go into the error log, and Today offers a
  // report once (feedback/crash_report.dart; nothing is sent by itself).
  installCrashHandlers();
  // A finger, or a keyboard, a switch, a voice (ui/hands_free.dart).
  watchInput();
  // The time zone database (about 140 ms of work) on another core, while
  // the settings below come from storage (core/place_clock.dart).
  final tzReady = loadTzInBackground();
  // Shown on the licence page next to the open-source licences.
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Weather data: Deutscher Wetterdienst (DWD)'],
        'Weather data: Deutscher Wetterdienst (DWD), via Bright Sky '
        '(https://brightsky.dev) and the DWD ICON models (ICON global, '
        'ICON-EU and ICON-D2) '
        '(https://opendata.dwd.de). Licensed under Creative Commons '
        'Attribution 4.0 International (CC BY 4.0), '
        'https://creativecommons.org/licenses/by/4.0/. Modified: SunMoment '
        'converts the forecast into expected solar power and time windows, '
        'and cuts the ICON model into its own files.',
      )));
  // kKnmiForecastNl: KNMI's HARMONIE-AROME hours for the Netherlands (via
  // our own weather files; the phone never asks KNMI).
  if (knmiForecastNlEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Weather data: KNMI'],
          'Bron: KNMI (Royal Netherlands Meteorological Institute), '
          'HARMONIE-AROME Cy43 P1, KNMI Data Platform '
          '(https://dataplatform.knmi.nl/dataset/harmonie-arome-cy43-p1-1-0). '
          'Licensed under Creative Commons Attribution 4.0 International '
          '(CC BY 4.0), https://creativecommons.org/licenses/by/4.0/. '
          'Modified: SunMoment averages it per cell, turns it into hourly '
          'sunlight and expected solar power. KNMI does not endorse this app.',
        )));
  }
  // Finer weather (v3, kFineWeather): the packs can hold the first 48
  // hours of DMI HARMONIE DINI (weer/dmi_dini.py, workflow switch
  // DMI_DINI); outside ICON-EU ECMWF IFS hours (weer/ecmwf_ifs.py,
  // ECMWF_IFS); in the United States NOAA HRRR (weer/noaa_hrrr.py,
  // NOAA_HRRR). DMI: CC BY 4.0, credit "DMI", the licence and that it is
  // changed (internal notes). ECMWF:
  // wording as its Terms of Use ask
  // (internal notes).
  if (fineWeatherEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Weather data: DMI'],
          'Weather data: DMI (Danish Meteorological Institute), HARMONIE '
          'DINI, from DMI Open Data (terms of use: '
          'https://www.dmi.dk/friedata/dokumentation/terms-of-use). '
          'Licensed under Creative Commons Attribution 4.0 International '
          '(CC BY 4.0), https://creativecommons.org/licenses/by/4.0/. '
          'Changed: averaged per point and split into direct and diffuse '
          'light; SunMoment turns it into expected solar power. DMI does not '
          'endorse this app.',
        )));
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Weather data: ECMWF'],
          'This service is based on data and products of the European Centre '
          'for Medium-Range Weather Forecasts (ECMWF). Source: www.ecmwf.int '
          '(IFS open data). This ECMWF data is published under a Creative '
          'Commons Attribution 4.0 International (CC BY 4.0), '
          'https://creativecommons.org/licenses/by/4.0/. ECMWF does not '
          'accept any liability whatsoever for any error or omission in the '
          'data, their availability, or for any loss or damage arising from '
          'their use. Modified: SunMoment takes one grid point per place, '
          'turns it into hourly direct and diffuse sunlight and expected '
          'solar power.',
        )));
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Weather data: NOAA HRRR'],
          'In the United States the finer weather files can hold hours of '
          'the HRRR model of the US National Oceanic and Atmospheric '
          'Administration (NOAA), via the NOAA Open Data Dissemination '
          'program (https://registry.opendata.aws/noaa-hrrr-pds/). Modified: '
          'SunMoment averages it per place and turns it into hourly direct '
          'and diffuse sunlight and expected solar power; this is not '
          'original NOAA data. NOAA does not endorse this app.',
        )));
  }
  // kMeteoSwissWeather (30 November 2026): in the Alps the finer weather
  // files can hold MeteoSwiss's ICON-CH1/CH2 hours (weer/icon_ch.py,
  // workflow switch ICON_CH). CC BY 4.0; the terms ask for "Source:
  // MeteoSwiss" and that it does not look as if MeteoSwiss supports the
  // app (internal notes).
  if (fineWeatherEnabled && meteoSwissWeatherEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Weather data: MeteoSwiss'],
          'Source: MeteoSwiss (Quelle: MeteoSchweiz; Source: MétéoSuisse; '
          'Fonte: MeteoSvizzera), numerical weather models ICON-CH1-EPS and '
          'ICON-CH2-EPS, MeteoSwiss Open Data '
          '(https://opendatadocs.meteoswiss.ch/general/terms-of-use). '
          'Licensed under Creative Commons Attribution 4.0 International '
          '(CC BY 4.0), https://creativecommons.org/licenses/by/4.0/. '
          'Changed: averaged per point and turned into hourly direct and '
          'diffuse sunlight; SunMoment turns it into expected solar power. '
          'MeteoSwiss does not support or endorse this app.',
        )));
  }
  // The suggested passphrase of the backup of device keys
  // (data/passphrase_strength.dart): words of the EFF Large Wordlist.
  if (backupSecretsOn) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Passphrase words: EFF Large Wordlist'],
          'The suggested passphrase uses words of the EFF Large Wordlist by '
          'the Electronic Frontier Foundation (Joseph Bonneau, 2016), '
          'https://www.eff.org/deeplinks/2016/07/new-wordlists-random-passphrases. '
          'Licensed under Creative Commons Attribution (CC BY), '
          'https://creativecommons.org/licenses/by/4.0/ '
          '(https://www.eff.org/copyright). Changed: the dice numbers are '
          'left out, and SunMoment does not use the four words with a hyphen '
          'and a few very common ones. EFF does not endorse this app.',
        )));
  }
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Typical solar year: PVGIS'],
        'Typical solar year per place: PVGIS, © European Union, '
        'https://joint-research-centre.ec.europa.eu/photovoltaic-geographical-information-system-pvgis_en. '
        'PVGIS 5.3 typical meteorological years and long-term monthly '
        'irradiation (2005-2023; radiation from PVGIS-SARAH3 or '
        'PVGIS-ERA5), fetched November 2026. Modified: SunMoment fits a mix '
        'of clear and cloudy hours per town to them. '
        'Reused under Commission Decision 2011/833/EU. The European '
        'Commission is not liable for any consequence of this reuse.',
      )));
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Country, currency and region names: Unicode CLDR'],
        'Country names, currency codes and region names from the Unicode '
        'Common Locale Data Repository (CLDR), '
        'https://cldr.unicode.org/.\n\n$cldrLicence',
      )));
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Towns: Natural Earth'],
        'Town names and locations from Natural Earth '
        '(https://www.naturalearthdata.com/), public domain. Thank you.\n\n'
        'The time zone of each town contains information from '
        'timezone-boundary-builder '
        '(https://github.com/evansiroky/timezone-boundary-builder), which is '
        'made available under the Open Database License (ODbL), '
        'https://opendatacommons.org/licenses/odbl/1-0/.',
      )));
  // DORP: the villages and Dutch postcodes (tool/places_build.py).
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Villages and postcodes: GeoNames'],
        'Village names and locations, provinces and the Dutch 4-digit '
        'postcodes: GeoNames (https://www.geonames.org/), licensed under '
        'Creative Commons Attribution 4.0 International (CC BY 4.0), '
        'https://creativecommons.org/licenses/by/4.0/. Modified: SunMoment '
        'keeps only places of the countries with their own list, rounds the '
        'locations and adds the region. Villages of the other countries '
        '(GeoNames cities500, same licence): filtered, rounded, and in the '
        'US, Canada and Australia named with their state.',
      )));
  // The grid companies per place (tool/grid_areas_gen.py).
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Grid companies per place'],
        'Germany: Marktstammdatenregister, Bundesnetzagentur '
        '(https://www.marktstammdatenregister.de/MaStR/Datendownload), '
        'export of 25 December 2026, and municipal areas © BKG (2026) '
        '(https://www.bkg.bund.de), Datenquellen: '
        'https://sgx.geodatenzentrum.de/web_public/gdz/datenquellen/datenquellen_vg_nuts.pdf. '
        'Both under the Datenlizenz Deutschland – Namensnennung – Version '
        '2.0, https://www.govdata.de/dl-de/by-2-0. Switzerland: electricity '
        'tariffs 2027, ElCom (https://www.strompreis.elcom.admin.ch), and '
        'swissBOUNDARIES3D, Bundesamt für Landestopografie swisstopo. '
        'Modified: SunMoment counted which grid companies work in a '
        'municipality and keeps only their names on a coarse grid; nothing '
        'about an installation or its owner.',
      )));
  // 24 December 2026: Energinet's day-ahead prices are not under its open
  // licence ([kEnerginetPrices] off); the Danish grid tariffs are.
  if (!energinetPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Grid tariffs: Energinet'],
          'Danish grid tariffs (dataset DatahubPricelist): Source: Energinet '
          '(www.energidataservice.dk). Licensed under Creative Commons '
          'Attribution 4.0 International (CC BY 4.0), '
          'https://creativecommons.org/licenses/by/4.0/. Modified: SunMoment '
          'keeps one file per grid company. The price zone (DK1 or DK2) of '
          'each grid company comes from the dataset ConsumptionGridAreaHour '
          'of the same source and licence; SunMoment keeps only the company '
          'names and their zone.',
        )));
  } else {
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Electricity prices and grid tariffs: Energinet'],
        'Day-ahead prices (dataset DayAheadPrices) and Danish grid tariffs '
        '(dataset DatahubPricelist): Source: Energinet '
        '(www.energidataservice.dk). Licensed under Creative Commons '
        'Attribution 4.0 International (CC BY 4.0), '
        'https://creativecommons.org/licenses/by/4.0/. Modified: SunMoment '
        'keeps one file per zone and day and one per grid company, ranks '
        'the hours of a day and adds the grid tariff to the price. The price '
        'zone (DK1 or DK2) of each grid company comes from the dataset '
        'ConsumptionGridAreaHour of the same source and licence; SunMoment '
        'keeps only the company names and their zone.',
      )));
  }
  // kPriceEstimate (off): the inputs of our own price estimate (legal
  // review internal notes,
  // section 1.9, lines 1 and 2): Energinet's datasets and SMARD, both
  // CC BY 4.0, modified, no endorsement. Not while Energinet's prices are
  // off (24 December 2026, [kEnerginetPrices]): no estimate is made then.
  if (priceEstimateEnabled && energinetPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Price estimate inputs: Energinet'],
          "SunMoment's own price estimate (not an exchange price) is also "
          'made from the datasets Elspotprices, DayAheadPrices and '
          'Forecasts_Hour of Energinet: Source: Energinet '
          '(www.energidataservice.dk). Licensed under Creative Commons '
          'Attribution 4.0 International (CC BY 4.0), '
          'https://creativecommons.org/licenses/by/4.0/. Modified: used as '
          'input of a statistical model; the published figures are '
          "SunMoment's estimate. Energinet does not endorse SunMoment or the "
          'estimate.',
        )));
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Price estimate inputs: Bundesnetzagentur | SMARD.de'],
          'Forecasts and actual values of electricity consumption, wind and '
          'solar power for Germany and the German transmission system areas '
          '(SMARD market data; no prices): Bundesnetzagentur | SMARD.de, '
          'https://www.smard.de/. Licensed under Creative Commons '
          'Attribution 4.0 International (CC BY 4.0), '
          "https://creativecommons.org/licenses/by/4.0/. Modified: used as "
          "input of SunMoment's own price estimate. The Bundesnetzagentur "
          'does not endorse SunMoment or the estimate.',
        )));
  }
  // kNzPrices, section 1.9 line 3: CC BY 4.0 with the licence link
  // and that the data is modified.
  if (nzPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Electricity prices New Zealand: Electricity Authority'],
          'Wholesale price forecasts (PRSL) at Otahuhu (OTA2201) and '
          'Benmore (BEN2201): Electricity Authority, https://www.ea.govt.nz/'
          'data-and-insights/datasets/wholesale/forecast-prices/prsl/. '
          'Licensed under Creative Commons Attribution 4.0 International '
          '(CC BY 4.0), https://creativecommons.org/licenses/by/4.0/. '
          'Modified: SunMoment keeps one file per island and day and ranks '
          'the hours. The Electricity Authority does not endorse SunMoment.',
        )));
  }
  // kIesoPrices (off), section 1.9 line 4.
  if (iesoPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Electricity prices Ontario: IESO'],
          'Day-ahead Ontario Zonal Price: Independent Electricity System '
          'Operator (IESO), https://reports-public.ieso.ca/. Used with the '
          "IESO's written confirmation that its public data may be used "
          'without limitation. Modified: SunMoment keeps one file per day '
          "and ranks the hours; SunMoment's own forecast for later days is "
          'made from these prices. The IESO does not endorse SunMoment. '
          // Review of the legal review (E2): the notice the IESO Terms of
          // Use ask for on all reproductions; update the year per release.
          'Copyright © 2004-2026 Independent Electricity System Operator, '
          'all rights reserved. This information is subject to the Terms of '
          "Use set out in the IESO's website (www.ieso.ca).",
        )));
  }
  // kPlPrices (off): PSE's rule for reuse asks for the source, the date
  // (in the app's own source line) and that the data was processed.
  if (plPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Electricity prices Poland: PSE'],
          'Market price of electricity (Rynkowa cena energii elektrycznej, '
          'RCE): PSE S.A., https://raporty.pse.pl/. Reused under PSE\'s rule '
          'for reuse of public information, '
          'https://www.pse.pl/bip/ponowne-wykorzystanie-informacji-publicznej. '
          'The information was processed: SunMoment keeps one file per day '
          'and ranks the hours. PSE does not endorse SunMoment.',
        )));
  }
  // kJepxPrices, section 1.9 line 5: "Source: JEPX", no suggestion of a
  // tie with JEPX, and a link only to its home page (JEPX's terms allow
  // no deep links).
  if (jepxPricesEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Electricity prices Japan: JEPX'],
          'Source: JEPX (Japan Electric Power Exchange), https://www.jepx.jp/. '
          "Spot prices of the nine areas, shown with JEPX's written "
          'permission; not offered as a data feed. SunMoment keeps one file '
          'per area and day and ranks the hours. JEPX is not affiliated with '
          'SunMoment.',
        )));
  }
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Electricity prices Australia: AEMO'],
        'Prices of the NEM regions NSW1, QLD1, VIC1, SA1 and TAS1: Source: '
        'Australian Energy Market Operator (AEMO), NEMWEB reports '
        'PREDISPATCHIS (REGION_PRICES) and TRADINGIS (PRICE), '
        'https://nemweb.com.au/. Modified: SunMoment turns the half-hourly '
        'regional reference prices into one file per region and day and '
        'ranks the hours. AEMO does not endorse SunMoment or any figure '
        'derived from its data.',
      )));
  // kPriceEstimate (off), section 1.9 line 6: the forecast ahead from
  // AEMO's prices (NSW1, SA1), once the app reads those files.
  if (priceEstimateEnabled) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Price forecast Australia: AEMO'],
          "SunMoment's own forecast for later days (not a market price) is "
          "made from AEMO's aggregated price and demand data (Source: "
          'Australian Energy Market Operator (AEMO), https://nemweb.com.au/). '
          'AEMO does not endorse SunMoment or this forecast.',
        )));
  }
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Solar eclipses: NASA'],
        'Eclipse predictions courtesy of Fred Espenak, NASA/Goddard Space '
        'Flight Center, from eclipse.gsfc.nasa.gov. SunMoment computes the '
        'local times and how much of the sun is covered from the Besselian '
        'elements published there. NASA is not connected with and does not '
        'endorse SunMoment.',
      )));
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Appliance load shapes: REFIT'],
        'How a washing machine, dishwasher and tumble dryer run spreads its '
        'energy over the run is derived from REFIT: Electrical Load '
        'Measurements (Cleaned), D. Murray and L. Stankovic, University of '
        'Strathclyde, https://doi.org/10.5281/zenodo.5063428. Licensed under '
        'Creative Commons Attribution 4.0 International (CC BY 4.0), '
        'https://creativecommons.org/licenses/by/4.0/. Modified: SunMoment '
        'averaged runs of two houses into one coarse shape per appliance.',
      )));
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Figures in the tips: Milieu Centraal, ENERGY STAR'],
        'The percentages in the tips are quoted from Milieu Centraal '
        '(https://www.milieucentraal.nl, washing machine and dishwasher '
        'pages) and ENERGY STAR® (https://www.energystar.gov, clothes '
        'dryers; a programme of the U.S. Environmental Protection Agency), '
        'with the source shown next to each tip. Neither organisation is '
        'connected with or endorses SunMoment.',
      )));
  // The packages' own licences (qr, zxing2, camera) are on the page by
  // themselves; this says what they do here and where zxing2 comes from.
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
        ['Pairing by QR code: qr, zxing2'],
        'The pairing code is drawn as a QR code with the Dart package qr '
        '(https://pub.dev/packages/qr, BSD-3-Clause) and read from the '
        'camera on the phone itself with zxing2 '
        '(https://pub.dev/packages/zxing2), a Dart port of ZXing '
        '(https://github.com/zxing/zxing, Apache License 2.0). No picture '
        'leaves the phone.',
      )));
  // Android only: the Java and Kotlin libraries in the app (L14).
  if (defaultTargetPlatform == TargetPlatform.android) {
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Android libraries: AndroidX, CameraX, Kotlin and others'],
          '$androidLibraries\n\n$apache2Licence',
        )));
    LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(
          ['Android libraries: Protocol Buffers (in AndroidX DataStore)'],
          protobufLicence,
        )));
  }
  // Only the settings before the first frame (a chosen light or dark look
  // never flashes, and Today opens without a second read). Settings that
  // cannot be read at all: the introduction, as for a first start
  // (Settings.load already kept a copy of broken ones).
  Settings? settings;
  // Next to it, the kept typical years: the first plan of a roof with a
  // yearly yield then needs no 80 ms computation.
  final typicalYears = loadTypicalYears();
  // 12 or 24 hours as last seen (the first frame then sets it from the
  // phone, ui/clock_format.dart). Read next to the settings.
  final clockStyle = loadClockStyle();
  // V7 simple1: the simple view as last chosen, before the first frame.
  final simpleView = loadSimpleView();
  // contrast1: the own high-contrast choice, before the first frame.
  final highContrast = loadHighContrast();
  // R13B (review 13 #3): a new install (empty preferences) first drops
  // tokens and household keys an earlier install left in the iOS Keychain.
  try {
    await wipeSecretsOnFreshInstall();
  } catch (e) {
    unawaited(logError('secrets.wipe', e, typeOnly: true));
  }
  // A-11 H3 (cluster delta, 29 Nov 2026): a file read in that was stopped
  // half-way is finished first (data/phone_move.dart); one quick read
  // otherwise. Never throws.
  await finishPhoneMove();
  try {
    settings = await Settings.load();
  } catch (e) {
    unawaited(logError('home.load', e));
  }
  // update 4 (u4infra, a50 #43): stored but unreadable: say so first.
  if (settings == null) settingsUnreadable = await storedSettingsUnreadable();
  // Update 2 (u2house, D100): the one-time steps for an install that
  // updates (data/migrations.dart), before any screen reads what they fix.
  // a25fix7 (settings-2): not while stored settings cannot be read: that
  // is no new install, and marking every step done would skip them for
  // good. They run once the settings load again (ui/home.dart, retry).
  await runAppMigrationsAtStart(settings, unreadable: settingsUnreadable);
  await typicalYears;
  // A first start (no town yet) does not wait for the time zones: they
  // are ready long before a town is picked.
  if (settings != null) await tzReady;
  usePlaceZone(settings?.tzName);
  await clockStyle;
  await simpleView;
  await highContrast;
  // Users from before the trial existed get their trial from now on. One
  // read of a stored value: before Today reads it.
  if (settings != null) {
    try {
      await Access.startTrialIfNeeded(settings: settings);
    } catch (e) {
      unawaited(logError('trial', e));
    }
  }
  // The language and look before the first frame (as SunMomentHome did
  // after it).
  // GROUP-AA (angle 266): the first of the phone's languages we have.
  useLanguage(settings?.language ??
      deviceLanguage(WidgetsBinding.instance.platformDispatcher));
  useTheme(settings?.appTheme ?? AppTheme.system);
  final services = Completer<void>();
  runApp(SunMomentApp(
      settings: settings, settingsLoaded: true, services: services.future));
  // Review 6, §21.10: the start time, for the technical info. Batch UI
  // (P067-3): stopped once the first frame is on the screen (rasterized),
  // not when it was only built.
  unawaited(WidgetsBinding.instance.waitUntilFirstFrameRasterized
      .then((_) => markFirstFrame()));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    services.complete(_startServices(settings));
  });
}

/// Notifications, the tap that opened the app and the background tasks:
/// side by side, after the first frame is on its way. None of this may keep
/// the app from opening (a broken store, a notification plugin that
/// fails): the screens cope without it. A late tap on a message still
/// reaches Today ([notificationTab] is listened to).
Future<void> _startServices(Settings? settings) async {
  await Future.wait([
    () async {
      try {
        await Notifications.init();
        // Opened by a tap on a message: the day it is about.
        await Notifications.readLaunchTap();
      } catch (e) {
        await logError('notifications', e);
      }
    }(),
    () async {
      try {
        await initBackground();
      } catch (e) {
        await logError('background', e);
      }
    }(),
  ]);
  // A crash of the Android side since the last start (CrashMarker.kt).
  unawaited(foldNativeCrash());
  // V3 (kQuickTile): the Quick Settings tile offered, or not.
  unawaited(applyQuickTile());
  // Afgewezen-C ([kSmartPlugSwitch], off): the plugs of this phone.
  if (smartPlugAvailable) unawaited(SmartPlugs.load());
  // backup1 (kAutoBackup): the automatic backup into the user's own
  // folder, when it is on and due; again each time the app comes back.
  AutoBackup.settingsUnreadable = () => settingsUnreadable;
  AutoBackup.start();
  // The store's age signal (kAgeSignal, off); nothing waits for it.
  AgeSignal.start();
  // Masterplan R4 (off: kRuleRevocations): the signed list of withdrawn
  // rules; offline the last verified list stays.
  unawaited(ruleRevocationsReady().then((_) => refreshRuleRevocations()));
  // K9 (advice step 5.9): linking brands turned off from afar; only in a
  // build with linking (data/brand_revocations.dart). Fail-open.
  unawaited(brandOffReady().then((_) => refreshBrandOff()));
  // kPriceEstimate (off): the quality file of our own price estimate; a
  // zone it does not publish gets no estimate (data/price_quality.dart).
  // Legal review 23-12-2026, section 4 (data minimisation): only asked
  // for a roof that can use an estimate ([needsPriceQuality]), never for
  // everyone; the plan asks again after a change of contract
  // (pipeline.dart).
  unawaited(priceQualityReady().then((_) => needsPriceQuality(settings)
      ? refreshPriceQuality(baseUrl: priceFilesUrl)
      : null));
  // Purchases: listen and refresh (no store: nothing happens).
  final store = shop;
  if (store is PlayShop) {
    unawaited(store.start());
    store.followApp();
  }
  // After a purchase the notifications and the widget open up at once, not
  // only at the next morning run (review of 25 October 2026).
  store.changes.listen((e) {
    // iOS: a started trial opens them up the same way.
    // A refund closes them again.
    if (e == ShopEvent.bought ||
        e == ShopEvent.trialStarted ||
        e == ShopEvent.refunded) {
      unawaited(runMorningPipeline()
          .catchError((Object e) => logError('fg.pipeline', e)));
    }
  });
}

/// Builds everything below [context] again. A new language must reach every
/// text on the screen, also in the parts Flutter skips because they did not
/// change (`const` widgets).
void _rebuildBelow(BuildContext context) {
  void again(Element e) {
    e.markNeedsBuild();
    e.visitChildren(again);
  }

  context.visitChildElements(again);
}

class SunMomentApp extends StatefulWidget {
  /// From main(): the settings read before the first frame, and the start
  /// of the other services ([SunMomentHome]).
  final Settings? settings;
  final bool settingsLoaded;
  final Future<void>? services;
  const SunMomentApp(
      {super.key, this.settings, this.settingsLoaded = false, this.services});

  @override
  State<SunMomentApp> createState() => _SunMomentAppState();
}

class _SunMomentAppState extends State<SunMomentApp> {
  @override
  void initState() {
    super.initState();
    appLanguage.addListener(_onLanguage);
  }

  @override
  void dispose() {
    appLanguage.removeListener(_onLanguage);
    super.dispose();
  }

  void _onLanguage() {
    if (mounted) _rebuildBelow(context);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable:
          Listenable.merge([appLanguage, appTheme, highContrastChosen]),
      builder: (context, _) => MaterialApp(
        title: 'SunMoment',
        debugShowCheckedModeBanner: false,
        // 14 Dec 2026: a scroll bar while scrolling, as the phone's own
        // apps show one (long screens: Instellingen, Veelgestelde vragen).
        scrollBehavior: const AppScrollBehavior(),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values)
            Locale(l.languageCode, l.countryCode),
        ],
        locale: Locale(
            appLanguage.value.languageCode, appLanguage.value.countryCode),
        // contrast1 (config.dart, kOwnHighContrast): the own switch gives
        // the high-contrast theme also when the phone does not ask for it.
        theme: appThemeData(Brightness.light, highContrast: highContrastShown),
        darkTheme:
            appThemeData(Brightness.dark, highContrast: highContrastShown),
        // Group J (100): when the phone asks for more contrast.
        highContrastTheme: appThemeData(Brightness.light, highContrast: true),
        highContrastDarkTheme:
            appThemeData(Brightness.dark, highContrast: true),
        themeMode: themeModeOf(appTheme.value),
        // Animation pass 2026-11 (implementer 1): light and dark cross-fade
        // with the app's own soft curve instead of a linear 200 ms. With
        // less motion asked Flutter shortens it to a single frame.
        themeAnimationStyle: const AnimationStyle(
            duration: Duration(milliseconds: 250), curve: SunMotion.move),
        // Clock times follow the phone's 24-hour setting where the
        // language writes 12 hours (en-US …). Icons grow with large text
        // (ui/icon_scale.dart).
        // GROUP-Y (angle 243): on iOS a touch next to a field closes the
        // keyboard (ui/keyboard_close.dart).
        // The status and navigation bar icons in the app's light or dark
        // (ui/system_bars.dart).
        // Animation round (implementer 4): no moving ripple when the
        // phone asks for no animations; the pressed colour still shows
        // the tap.
        builder: (context, child) => stillFoldsWhenAsked(
            context,
            Theme(
                data: Theme.of(context).copyWith(
                    splashFactory:
                        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                            ? NoSplash.splashFactory
                            : InkRipple.splashFactory),
                child: SystemBars(
            child: KeyboardCloser(
                child: ClockStyleScope(
                    child: TextScaledIcons(
                        // GROUP-AP: a ring around the keyboard's focus.
                        child: KeyboardFocusRing(
                            child: RoomyDialogs(
                                child:
                                    child ?? const SizedBox.shrink())))))))),
        // The screens opened, for "Deze zin klopt niet" in the feedback.
        navigatorObservers: [ScreenTrail.app],
        home: SunMomentHome(
            settings: widget.settings,
            settingsLoaded: widget.settingsLoaded,
            services: widget.services),
      ),
    );
  }
}

/// Group J, round 2 (startup): the app's four looks, each built once.
/// MaterialApp is built again for every change of language, look or
/// contrast, and each build made all four anew (a colour scheme from the
/// seed each: about 33 ms together on a debug VM, also on the first
/// frame). They depend on nothing else, so they are kept.
final _themes = <(Brightness, bool), ThemeData>{};

/// The [buildTheme] of [brightness] and [highContrast], kept ([_themes]).
@visibleForTesting
ThemeData appThemeData(Brightness brightness, {required bool highContrast}) =>
    _themes.putIfAbsent(
        (brightness, highContrast),
        () => buildTheme(brightness,
            highContrast: highContrast, wideSpacing: wideTextSpacingEnabled));

/// The app's scrolling: Flutter's own, plus a scroll bar on every
/// vertical list while it scrolls (on a phone Flutter shows none; the
/// phone's own apps do). Sideways strips (the week, the chips) keep none.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildScrollbar(
      BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) {
      return super.buildScrollbar(context, child, details);
    }
    return Scrollbar(controller: details.controller, child: child);
  }
}
