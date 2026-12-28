/// Release-time settings, passed with --dart-define by tool/release.sh.
/// Both are empty in tests and debug builds.
library;

// Batch UI (P042-3): only for [kFreeOnRequestIos] below.
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

/// Whether this is a release build (the same as Flutter's kReleaseMode;
/// here without Flutter, for the switches below). Also true in a build
/// with [kStoreParity].
const kReleaseBuild = bool.fromEnvironment('dart.vm.product') || kStoreParity;

/// Demo video (.github/workflows/demovideo.yml, 23 December 2026): Flutter
/// runs on the iOS simulator in debug only, where [kReleaseBuild] would be
/// false and test features would show (brands a release never offers,
/// test switches). `--dart-define=STORE_PARITY=true` makes every switch in
/// this app read as in the store build: [kReleaseBuild] is the one place
/// the app asks whether it is a release (test/store_parity_test.dart
/// checks that, and the values with this define). Only for that
/// recording; tool/release.sh and the store workflows never set it.
const kStoreParity = bool.fromEnvironment('STORE_PARITY');

/// Where feedback goes. Without it the share sheet opens without a
/// recipient (fine for testers who message the developer directly).
const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');

/// The hosted privacy policy (internal notes). Google Play wants a
/// link or the text in the app; without it the settings show the summary.
const privacyUrl = String.fromEnvironment('PRIVACY_URL');

/// The start page of the privacy site, as [privacyUrl]; tests set it.
/// Empty: no links to the site.
String privacySiteUrl = privacyUrl;

/// The terms of use on the privacy site (tool/privacy_site.py: terms.md in
/// English, binding; voorwaarden.md the Dutch translation), next to the
/// start page, as GitHub Pages serves them (terms.md → terms.html). Empty
/// without a privacy site. In French only when [kFrenchLegalOnline].
String termsUrl({required bool dutch, bool french = false}) => _sitePage(dutch
    ? 'voorwaarden.html'
    : french && kFrenchLegalOnline
        ? 'conditions.html'
        : 'terms.html');

/// The French terms (conditions.html) and "delete your data"
/// (supprimer.html) are on the site. Off until they really are: the pages
/// are a draft (internal notes), and an app
/// with this on would open a page that does not exist.
const kFrenchLegalOnline = false;

/// The privacy statement in the app's language on the privacy site
/// (tool/privacy_site.py writes one page per language: nl.html,
/// pt-BR.html …), so the link opens the statement itself, not the list of
/// languages. Empty without a privacy site.
String privacyPageUrl(String siteCode) => _sitePage('$siteCode.html');

/// P074-2: the accessibility statement on the website (app/tool/
/// website_build.py, A11Y; it also covers the app): Dutch on sunmoment.nl,
/// every other language the English page. Empty without a privacy site,
/// as the other links of "Hulp en info" (tests, debug builds).
String accessibilityUrl({required bool dutch}) => privacySiteUrl.isEmpty
    ? ''
    : dutch
        ? 'https://sunmoment.nl/toegankelijkheid/'
        : 'https://sunmoment.earth/en/accessibility/';

/// The website's front page in the language [siteCode] ("nl", "de", …),
/// with the buttons of both stores: in the message with an invite, which
/// may go from an iPhone to an Android phone or the other way round.
String siteHomeUrl(String siteCode) => switch (siteCode) {
      'nl' => 'https://sunmoment.nl/',
      'de' || 'da' || 'fr' => 'https://sunmoment.earth/$siteCode/',
      _ => 'https://sunmoment.earth/',
    };

/// A page on the privacy site by its file name (delete.html), as the
/// help page links it (faq_data.dart faqLinks). Empty without a site.
String sitePage(String page) => _sitePage(page);

String _sitePage(String page) {
  if (privacySiteUrl.isEmpty) return '';
  var site = Uri.parse(privacySiteUrl);
  // ".../sunmoment-privacy" is the folder too; ".../index.html" a page in it.
  final last = site.pathSegments.isEmpty ? '' : site.pathSegments.last;
  if (!site.path.endsWith('/') && !last.contains('.')) {
    site = site.replace(path: '${site.path}/');
  }
  return site.resolve(page).toString();
}

/// The licence of the weather data (DWD via Bright Sky).
const ccByUrl = 'https://creativecommons.org/licenses/by/4.0/deed.';

/// The app's maths in the public repository of the app itself. Until
/// 25 December 2026 this was a separate copy (sunmoment-rekenregels).
const rekenregelsUrl = 'https://github.com/Tjalleee/sunmoment/tree/main/app/lib/core';

/// The world weather files (weer/icon_tiles.py): the Bunny.net pull zone,
/// e.g. `https://<name>.b-cdn.net`. Empty: only Bright Sky.
const weatherTilesUrl = String.fromEnvironment('WEATHER_TILES_URL');

/// Review 4, #38 (r4-m5): the ten detailed countries ask our own weather
/// files first (weer/icon_tiles.py and weer/fine_tiles.py, the packs at
/// [weatherTilesUrl]) and Bright Sky only when those fail or are older
/// than 30 hours (packStaleAfter in data/world_weather.dart), as the rest
/// of the world already does.
/// ON since 10 December 2026, from version 1.0.26 (product decision after
/// the weather comparison, internal notes;
/// internal notes). The privacy texts in the app (23 languages) and
/// the privacy statement say so since that day
/// (internal notes).
const kOwnWeatherFirst = true;

/// KNMI for the Netherlands (21 November 2026): with a place in the
/// Netherlands, the hours for which our own weather pack carries KNMI
/// HARMONIE-AROME data (the cell's "k" field, weer/knmi_harmonie.py, only
/// there when the workflow's switch KNMI_HARMONIE is on) replace those
/// hours of the forecast (MOSMIX via Bright Sky on Android, ICON on
/// iPhone), and Today says "Weer: KNMI" (or "KNMI en DWD" when mixed).
/// The phone never asks KNMI itself: it only reads our own pack at
/// Bunny.net. Off until the comparison (weer/weer_log.py) shows HARMONIE
/// is at least as good, and until the privacy texts say that Android in
/// the Netherlands then also fetches the pack (internal notes, "KNMI").
/// v3 ([kFineWeather]; 29 November 2026, cluster zeta): a v3 point with
/// KNMI hours has flag 8 (`FineSource.knmi`); its hours are in a file of
/// their own next to the pack (`v3/k_<pack>.bin`, weer/fine_tiles.py), which
/// the app asks only with this switch on. The pack itself keeps its
/// format, so older app versions read it as before.
const kKnmiForecastNl = false;

/// What the app reads for [kKnmiForecastNl]; tests set it to true. In a
/// release build the constant itself.
bool get knmiForecastNlEnabled =>
    kReleaseBuild ? kKnmiForecastNl : _knmiForecastNlEnabled;
set knmiForecastNlEnabled(bool on) => _knmiForecastNlEnabled = on;
bool _knmiForecastNlEnabled = kKnmiForecastNl;

/// Finer weather, phase 1 (23 November 2026): the world source first asks
/// the v3 pack (weer/fine_tiles.py: one series per 0.1 degree point, the
/// best model per point and hour: ICON-D2 > DMI HARMONIE DINI > ICON-EU >
/// ECMWF IFS > ICON global, NOAA HRRR in the United States), in the same
/// packs of 10 x 10 degrees as v1 and v2, so the phone still says no more
/// than a 1000 km area and picks its own point on the phone. A missing
/// (404), unknown, broken or too old v3 pack, or a pack without a point
/// near the place, falls back to v2, then v1, as before; a v3 pack that
/// missed an upload gives way to a fresh v2 or v1 (data/world_weather.dart).
///
/// ON since 28 November 2026 (the forecast is the core of the app, so the best
/// one for everyone). The weather and privacy texts say "about 10 km" and name
/// DMI, ECMWF and NOAA; Today names the services whose data the forecast really
/// holds (weatherServicesOf, data/world_weather.dart). On Android the ten
/// detailed countries asked Bright Sky first until [kOwnWeatherFirst] (10
/// December 2026; internal notes).
const kFineWeather = true;

/// What the app reads for [kFineWeather]; tests set it to true. In a
/// release build the constant itself.
bool get fineWeatherEnabled =>
    kReleaseBuild ? kFineWeather : _fineWeatherEnabled;
set fineWeatherEnabled(bool on) => _fineWeatherEnabled = on;
bool _fineWeatherEnabled = kFineWeather;

// LAUNCH-FLAGS (16 November 2026: every flag feature tested and improved so it
// can be on at the official launch): every switch was tested on in the whole
// suite, the year simulation and the goldens; the ones that are ON at the
// launch say so below, with the reasons (and why the others stay off) in
// internal notes.

// Review 14 #8 (14 November 2026): a decision per switch that is off
// for the release. Gone, with their code, texts and tests: the wash habit
// (kWashHabit), the week bars (kWeekBars) and the balcony hint
// (kBalconyHint). Kept off for 1.0, to be switched on after 1.0 once
// tested with users: kHouses (on since 30 November 2026, tester), kTipCard,
// kSkyCardNoPanels. (kDayShare,
// kBatteryAsk, kFacts and kWeekMessage were on that list on 14 November;
// the LAUNCH-FLAGS decision of 16 November above switched them on.) Kept
// as a test harness only (the
// part lives elsewhere in the release): kWeekProposalOnToday (Settings →
// Apparaten), kPriceCardWithPanels (the price rows in the plan) and
// kYesterdayOnToday (Settings → Panelen → Meer details). Nothing changes
// in a release build.

/// Review 5, §6.1 (r5-c): more than one house ("Thuis", "Vakantiehuis",
/// data/profiles.dart) is off for version 1.0 (product decision, 9
/// November 2026): the group "Huizen" and the row "Een tweede huis
/// toevoegen" stay hidden. The data layer keeps working (a switch that
/// was started stays finished, the copies stay), and the tests still
/// render the houses UI through [housesEnabled]. On in 1.1, once §2.4
/// and §2.5 of review 5 have proven themselves.
/// Tester (30 November 2026, test/houses_stress_test.dart): stays off. The
/// leaks found are mended (ids never given twice, no take-over in another
/// house, backlog L12), but the privacy text still says a move file holds
/// the house in use only (internal notes, 30 November 2026).
/// On since 30 November 2026: tested (test/houses_stress_test.dart, round
/// 2). The privacy text says the file holds every house (23 languages);
/// a removed house's link says what to do; the widget and the ongoing
/// line name the house; a switch clears the old house's messages and
/// widget, whose buttons acted on the new house.
const kHouses = true;

/// Finding 25 (household sync): a switch in "Huishouden" to stop sending
/// this phone's settings to the housemates (the runs still go). Off until
/// tested and the privacy text names the choice.
const kShareSettingsChoice = false;

/// What the app reads for [kShareSettingsChoice]; tests set it to true.
bool get shareSettingsChoiceEnabled =>
    kReleaseBuild ? kShareSettingsChoice : _shareSettingsChoiceEnabled;
set shareSettingsChoiceEnabled(bool on) => _shareSettingsChoiceEnabled = on;
bool _shareSettingsChoiceEnabled = kShareSettingsChoice;

/// Review batch 58 (car charging): "Hoe laat moet de auto vol zijn?" also
/// on the quarter (07:30), as the rest of the car's advice counts in
/// quarters. Off until tested: Settings offers whole hours only, and a
/// stored quarter ([Settings.evReadyMinute]) is not used.
/// Aan sinds 5 december 2026 (productbesluit).
const kEvReadyQuarter = true;

/// What the app reads for [kEvReadyQuarter]; tests set it to true. In a
/// release build the constant itself.
bool get evReadyQuarterEnabled =>
    kReleaseBuild ? kEvReadyQuarter : _evReadyQuarterEnabled;
set evReadyQuarterEnabled(bool on) => _evReadyQuarterEnabled = on;
bool _evReadyQuarterEnabled = kEvReadyQuarter;

/// What the UI reads for the houses; tests set it to true to render the
/// group and the row with [kHouses] off. In a release build it is the
/// constant itself (review 6, §21.7), so the compiler leaves the houses
/// screens out and nothing can switch them on.
bool get housesEnabled => kReleaseBuild ? kHouses : _housesEnabled;
set housesEnabled(bool on) => _housesEnabled = on;
bool _housesEnabled = kHouses;

// Kernflow round A (internal notes §7.1, 13 November
// 2026): out for version 1.0, each behind a switch. The code and its
// tests stay; the tests render each part through its `…Enabled`
// variant, as [housesEnabled]. In a release build the constant itself.

/// Kernflow §7.1: the share button in the day's card ("Deel met huisgenoot",
/// today/day_cards.dart). LAUNCH-FLAGS: on at the launch.
const kDayShare = true;

/// What the UI reads for [kDayShare]; tests set it to true.
bool get dayShareEnabled => kReleaseBuild ? kDayShare : _dayShareEnabled;
set dayShareEnabled(bool on) => _dayShareEnabled = on;
bool _dayShareEnabled = kDayShare;

/// Kernflow §7.1: the tip card on Today (today/tariff_day.dart). The tips
/// stay under "Meer" (ui/more_menu.dart). Off for 1.0.
const kTipCard = false;

/// What the UI reads for [kTipCard]; tests set it to true.
bool get tipCardEnabled => kReleaseBuild ? kTipCard : _tipCardEnabled;
set tipCardEnabled(bool on) => _tipCardEnabled = on;
bool _tipCardEnabled = kTipCard;

/// Kernflow §7.1: the weather card "Zon en temperatuur" on Today without
/// panels (today/sky_card.dart). Off for 1.0.
const kSkyCardNoPanels = false;

/// What the UI reads for [kSkyCardNoPanels]; tests set it to true.
bool get skyCardNoPanelsEnabled => kReleaseBuild ? kSkyCardNoPanels : _skyCardNoPanelsEnabled;
set skyCardNoPanelsEnabled(bool on) => _skyCardNoPanelsEnabled = on;
bool _skyCardNoPanelsEnabled = kSkyCardNoPanels;

/// Kernflow §7.1: the question card "Heb je een thuisbatterij?" on Today
/// ([Settings.askBattery], today/ask_cards.dart); Settings keeps the
/// question. LAUNCH-FLAGS: on at the launch.
const kBatteryAsk = true;

/// What the UI reads for [kBatteryAsk]; tests set it to true.
bool get batteryAskEnabled => kReleaseBuild ? kBatteryAsk : _batteryAskEnabled;
set batteryAskEnabled(bool on) => _batteryAskEnabled = on;
bool _batteryAskEnabled = kBatteryAsk;

/// Kernflow §7.1: the facts ("Weetjes", ui/info_screens.dart): the row in
/// Settings and the links to them. LAUNCH-FLAGS: on at the launch (the
/// first Dutch fact ends on 1 January 2027, data/weetjes_bronnen.dart).
const kFacts = true;

/// What the UI reads for [kFacts]; tests set it to true.
bool get factsEnabled => kReleaseBuild ? kFacts : _factsEnabled;
set factsEnabled(bool on) => _factsEnabled = on;
bool _factsEnabled = kFacts;

/// Kernflow §7.1 and B5: the winter Sunday message ("Beste wasdag deze
/// week: donderdag"). It was off since the safety net (after seven days
/// without a message, the first day with something to say gets one,
/// core/nudge_budget.dart, [worthNudge]). On since the LAUNCH-FLAGS
/// decision of 16 November 2026 (backlog M1): the switch only shows a
/// choice of its own in Settings ([Settings.weekMessage], off by
/// default), every Sunday of the year; nobody gets the message unasked.
const kWeekMessage = true;

/// What the scheduler reads for [kWeekMessage]; tests set it to true.
bool get weekMessageEnabled => kReleaseBuild ? kWeekMessage : _weekMessage;
set weekMessageEnabled(bool on) => _weekMessage = on;
bool _weekMessage = kWeekMessage;

// Kernflow round A, A3 (§7.1, "van Vandaag naar hun groep"): two parts
// that moved off Today. Their old place stays in the code for the tests
// that were written there, behind a test variant; in a release build the
// constant itself (never on Today).

/// "Per week" on Today: the appliances' icons under the coming days and
/// the counts per week under them (today/week_strip.dart). It lives in
/// Settings → Apparaten ("Hoe vaak per week?").
const kWeekProposalOnToday = false;

/// What Today reads for [kWeekProposalOnToday]; tests set it to true.
bool get weekProposalOnTodayEnabled =>
    kReleaseBuild ? kWeekProposalOnToday : _weekProposalOnTodayEnabled;
set weekProposalOnTodayEnabled(bool on) => _weekProposalOnTodayEnabled = on;
bool _weekProposalOnTodayEnabled = kWeekProposalOnToday;

/// Kernflow B7 (§3, KE): with panels, sun and price are one plan: the
/// runs that do not fit in the sun stand as rows under the sun's rows on
/// the cheap hours (today/tariff_day.dart, `inPlan`), with no second card
/// beside the day. The old price card beside the day stays in the code
/// for the tests written there, behind a test variant.
const kPriceCardWithPanels = false;

/// What Today reads for [kPriceCardWithPanels]; tests set it to true.
bool get priceCardWithPanelsEnabled =>
    kReleaseBuild ? kPriceCardWithPanels : _priceCardWithPanelsEnabled;
set priceCardWithPanelsEnabled(bool on) => _priceCardWithPanelsEnabled = on;
bool _priceCardWithPanelsEnabled = kPriceCardWithPanels;

/// "Klopte gisteren?" and the yield watchdog on Today
/// (today/extras.dart, YesterdayCard). They live in Settings → Panelen →
/// "Meer details". FLAGS agent (backlog V1, for 1.1): on Today the card
/// opens with "Gisteren: verwacht …, echt …" ([yesterdayCompareLine]).
/// c5pkg3 (concurrentie p4, coordinator choice of 21 November): stays
/// off until the figure the user saw ([YieldLog.shown]) has been stored
/// for at least 7 days. Ready for it: on Today the line comes only with a
/// real yield entered for yesterday, and the card gives way to the week
/// and month cards in the box (today/card_budget.dart pickBox).
/// On since 24 November 2026 (owner, on advice: the most asked-for
/// feature in solar apps, internal notes).
const kYesterdayOnToday = true;

/// What Today reads for [kYesterdayOnToday]; tests set it to true.
bool get yesterdayOnTodayEnabled =>
    kReleaseBuild ? kYesterdayOnToday : _yesterdayOnTodayEnabled;
set yesterdayOnTodayEnabled(bool on) => _yesterdayOnTodayEnabled = on;
bool _yesterdayOnTodayEnabled = kYesterdayOnToday;

/// The household key on Android in the Android Keystore
/// (KeystoreVault.kt) instead of in the preferences record, as on iOS in
/// the Keychain (lib/sync/household.dart). Off: the key stays in the
/// record (backup is off on Android). An existing record moves its key on
/// the next start. Note: a background engine without the channel then
/// counts as not linked for that run.
const kAndroidKeystoreVault = false;

/// What lib/sync/household.dart reads for [kAndroidKeystoreVault]; tests
/// set it.
bool get androidKeystoreVaultEnabled =>
    kReleaseBuild ? kAndroidKeystoreVault : _androidKeystoreVaultEnabled;
set androidKeystoreVaultEnabled(bool on) => _androidKeystoreVaultEnabled = on;
bool _androidKeystoreVaultEnabled = kAndroidKeystoreVault;

/// The store's age signal (data/age_signal.dart): where Google Play or the
/// App Store says that a law makes it mandatory, the app asks in which age
/// range the user falls. Nowhere else, and never with a question of its
/// own. The answer is kept in memory only, never stored or sent; under 13
/// hides linking housemates and feedback by mail. The planner never waits
/// for it.
///
/// Off: no channel, no library and no entitlement in the app. This line is
/// the one switch: android/app/build.gradle.kts reads it, and
/// tool/age_signal.py --apply puts the iOS side in step (--check guards
/// it). First the capability "Declared Age Range" in the Apple developer
/// account, or signing the iOS app fails.
const kAgeSignal = false;

/// What the app reads for [kAgeSignal]; tests set it.
bool get ageSignalEnabled => kReleaseBuild ? kAgeSignal : _ageSignalEnabled;
set ageSignalEnabled(bool on) => _ageSignalEnabled = on;
bool _ageSignalEnabled = kAgeSignal;

/// The household sync (lib/sync, server: sync/edge.ts): the Bunny Edge
/// Script, e.g. `https://sunmoment-sync.b-cdn.net`. Empty: no sync, and the
/// "housemates" part of Settings is hidden.
const syncUrl = String.fromEnvironment('SYNC_URL');

/// This app's page on Google Play: the address SystemChannel.kt opens for
/// "Beoordeel SunMoment" (play.google.com, the package name
/// app.sunmoment). In the text that goes with a shared month picture on
/// Android (ui/month_share.dart).
const playStoreUrl =
    'https://play.google.com/store/apps/details?id=app.sunmoment';

/// KOPPEL-4 (internal notes): linking a meter, inverter or
/// battery in the home wifi.
///
/// Decision of 18 November 2026 (owner, after
/// internal notes; it replaces the
/// instruction of 14 November that a release build still offered one
/// opt-in row "(proef)"): linking is NOT in the first public version, and
/// "hidden" is not enough. With the switch off there is no row in
/// Settings AND a device that was linked in an earlier test version is no
/// longer read ([LiveService.start]). The stored settings stay, so a later
/// build with the switch on can unlink properly (a HomeWizard key in the
/// secure storage needs the unlink button to go).
///
/// On in debug, and in a build made with `--dart-define=DEVICE_LINK=true`
/// (tool/release.sh: DEVICE_LINK=1; the iOS workflow: the input
/// `device_link`, c5pkg8, step 2a of the advice). That build
/// switch is its own: it used to ride on TEST_TRIAL_DAYS, which also
/// shortened the trial and was never set for iOS. No build that goes to
/// testers or a shop sets it until the owner has called step 2 of the
/// advice done (in code since c5pkg8: only the green brands
/// [kDeviceLinkBrands], the warnings and the testers' notice
/// [kDeviceLinkWarnings]).
/// [kDeviceLinkForAll]: for the day linking becomes a public feature
/// (step 4 and 5 of the advice); not before.
///
/// K9 (23 December 2026): this line is the ONE source of truth for the
/// store build. Turning it on (only in the release commit) also turns on,
/// without a second switch:
/// - Android: android/app/build.gradle.kts reads this exact line and then
///   builds the release with src/link (plain HTTP in the home wifi, the
///   multicast permission), as `-P deviceLink=true` does for a test build;
///   no line found stops the build.
/// - iOS: tool/ios_koppelen.py --check then requires the local-network
///   keys in ios/Runner (put there once with --apply, in the same commit);
///   with the switch off it requires that they are absent.
/// tool/koppelen_platform.py --check (tests.yml) checks that the three
/// agree. Keep the line exactly `const kDeviceLinkForAll = false;` or
/// `... = true;` (the build and the check read it as text).
const kDeviceLinkForAll = true;

/// The build switch for a test version with linking.
const kDeviceLinkBuild = bool.fromEnvironment('DEVICE_LINK');

/// SAFE-PAIR (19 December 2026; all relevant data shared between housemates): a
/// housemate links with a code that lives 10 minutes, works once and holds no
/// key, and the linked phone approves it (sync/invite.dart); the linked devices
/// (addresses, never a token) and "Jouw systeem" travel with the house's
/// settings (sync/shared_settings.dart).
///
/// On in test versions; in a store version only with [kSafePairForAll],
/// once the privacy statement says it in all 23 languages (it now says
/// that the key is in the pairing code and that a device's address does
/// not go to housemates). internal notes.
const kSafePairForAll = true;

/// The build switch for a test version with [kSafePair].
const kSafePairBuild = bool.fromEnvironment('SAFE_PAIR');

const kSafePair = !kReleaseBuild || kSafePairBuild || kSafePairForAll;

/// Back-up koppelsleutels (21 December 2026; as much as can go safely into the
/// automatic backup): the switch "Koppelsleutels ook meenemen (versleuteld)" in
/// Settings → "Je gegevens" (ui/settings/backup_secrets_tile.dart). On, the
/// move file (and so the automatic backup) gets the device keys, encrypted with
/// a key made from a passphrase only the user knows (data/backup_secrets.dart).
///
/// Only in test versions, as linking itself ([kDeviceLink]): on in debug
/// and in a build with DEVICE_LINK; off in a store version until
/// [kBackupSecretsForAll].
const kBackupSecretsForAll = true;

const kBackupSecrets =
    !kReleaseBuild || kDeviceLinkBuild || kBackupSecretsForAll;

/// What the app reads ([kBackupSecrets]). Tests set it.
bool backupSecretsOn = kBackupSecrets;

/// The switch for this build.
const kDeviceLink = !kReleaseBuild || kDeviceLinkBuild || kDeviceLinkForAll;

/// What the app reads: whether linking exists at all in this build (the
/// row in Settings, reading a linked device). Tests set it to false.
bool deviceLinkOn = kDeviceLink;

/// Whether the row says "(proef)" with the sentence that it is new and
/// read-only: every release build until [kDeviceLinkForAll]. Tests set it.
bool deviceLinkTrialRow = kReleaseBuild && !kDeviceLinkForAll;

/// WITGOED (21 December 2026, internal notes
/// K-apparaten-cloud.md §1 and §14): Home Connect (Bosch, Siemens, Neff,
/// Gaggenau, Constructa). The app reads when the washer, dryer or
/// dishwasher is done, and sets an end time (or a start time for the
/// dishwasher) only after a tap and a confirm (devices/home_connect.dart).
///
/// The client id of the owner's Home Connect client (Device Flow, no
/// client secret: none is ever put in the app). Empty: the feature does
/// not exist in the build at all. The owner still has to make a business
/// developer account and the client (internal notes).
const String kHomeConnectClientId = '';

/// true: Home Connect's simulator (its own client id, the same paths);
/// false: the real service. Set together with [kHomeConnectClientId].
const kHomeConnectSimulator = true;

/// The service the app talks to ([kHomeConnectSimulator]).
String get homeConnectBaseUrl => kHomeConnectSimulator
    ? 'https://simulator.home-connect.com'
    : 'https://api.home-connect.com';

/// Only in test versions, as linking ([kDeviceLinkBuild]); never in a
/// store build until the owner decides otherwise (publication request
/// approved by Home Connect).
///
/// K9 (23 December 2026): on purpose this does NOT look at
/// [kDeviceLinkForAll]. Public linking leaves Home Connect out of the
/// store build: it also needs the owner's client id
/// ([kHomeConnectClientId], empty) and Home Connect's approval of the
/// publication request. When both are there, add `|| kDeviceLinkForAll`
/// here in the same commit that sets the client id.
const kHomeConnectTestBuild = !kReleaseBuild || kDeviceLinkBuild;

/// What the app reads for [kHomeConnectClientId]; tests set it.
String get homeConnectClientId =>
    kReleaseBuild ? kHomeConnectClientId : _homeConnectClientId;
set homeConnectClientId(String id) => _homeConnectClientId = id;
String _homeConnectClientId = kHomeConnectClientId;

/// Whether Home Connect is in this build: a client id AND a test build
/// (with linking on). Hidden otherwise: no row, no request, no text.
bool get homeConnectOn =>
    homeConnectClientId.isNotEmpty && kHomeConnectTestBuild && deviceLinkOn;

/// KOPPEL-4: the brands (DeviceBrand.key in ui/devices_screen.dart) that
/// passed the real-device protocol in internal notes. Only these
/// lose the note "new, little tested" (the line above the list goes once
/// every brand on it passed). Add a key only with a passed test report.
const kDeviceLinkTested = <String>{};

/// Whether [brandKey] has no passed test report yet.
bool deviceBrandTrial(String brandKey, {Set<String> tested = kDeviceLinkTested}) =>
    !tested.contains(brandKey);

/// K9 (step 5 of internal notes): the
/// devices screen in its public form, for the day linking is a public
/// feature ([kDeviceLinkForAll]). Then the hint "Koppel alleen een apparaat
/// dat van jou is …" comes before the first Test instead of the testers'
/// notice, and the Modbus brands and the other interfaces without a
/// password sit in a folded group "Voor gevorderden" (step 5.4). Test
/// versions keep the testers' notice and the one list. Tests set it.
bool deviceLinkPublic = kDeviceLinkForAll;

// MASTERPLAN (15 November 2026, batches 5, 6 and 8): three features for
// version 1.1, OFF in 1.0 (freeze 20 November). Each is tested with the
// switch on (tests set the setter); the release reads the constant.

/// Batch 5 (R3): "Regels in jouw land" (ui/rules_screen.dart), a row in
/// Privacy & bronnen: the rules the app uses for the user's place, each
/// with its source, check date and "Klopt dit niet?" (feedback screen).
/// Off until the rules' sources are filled in (masterplan R1: most rules
/// still name only the research report).
/// V6 (internal notes, 23 November
/// 2026): on. Every rule the screen shows for the ten countries has its
/// official page, except the three plug-in rules without one (NL, FR, LI;
/// internal notes D5), which say so; plus what each rule says and the
/// Dutch facts of app/regels/facts.json (test/regels_in_jouw_land_test).
const kRulesScreen = true;

/// What Privacy & bronnen reads for [kRulesScreen]; tests set it to true.
bool get rulesScreenEnabled => kReleaseBuild ? kRulesScreen : _rulesScreen;
set rulesScreenEnabled(bool on) => _rulesScreen = on;
bool _rulesScreen = kRulesScreen;

/// Batch 7 (P11): the phone's region from native code
/// (core/country_guess.dart) as a hint for the country in onboarding.
/// LAUNCH-FLAGS: on at the launch, the SIM before the network (Android)
/// and never a far-away region on a European clock (onboarding).
const kPhoneRegion = true;

/// What onboarding reads for [kPhoneRegion]; tests set it to true.
bool get phoneRegionEnabled => kReleaseBuild ? kPhoneRegion : _phoneRegion;
set phoneRegionEnabled(bool on) => _phoneRegion = on;
bool _phoneRegion = kPhoneRegion;

/// Batch 10 (R4, "noodrem"): a signed list on the CDN can withdraw rule
/// ids (data/rule_revocations.dart). Off until the owner made the key pair,
/// hosted the file and the privacy text names it.
/// a25fix7 (privacy-3): before this goes on, internal notes,
/// internal notes<code>.md (all languages, then tool/privacy_site.py) and
/// the in-app privacy text must name the request: a public list of
/// withdrawn rules from the CDN (Bunny.net); nothing about the user is
/// sent (NetSent.nothing, only the IP address any server sees).
const kRuleRevocations = false;

/// What the app reads for [kRuleRevocations]; tests set it to true.
bool get ruleRevocationsEnabled =>
    kReleaseBuild ? kRuleRevocations : _ruleRevocations;
set ruleRevocationsEnabled(bool on) => _ruleRevocations = on;
bool _ruleRevocations = kRuleRevocations;

/// Review (PV model): panels on a two-axis sun tracker
/// ([RoofPlane.dualAxis]): the model turns them to the sun each hour
/// instead of a fixed plane. Core model only; there is no setup screen
/// for it yet, so no user can pick it. Off until that screen exists.
const kTrackers = false;

/// What the PV model reads for [kTrackers]; tests set it to true.
bool get trackersEnabled => kReleaseBuild ? kTrackers : _trackers;
set trackersEnabled(bool on) => _trackers = on;
bool _trackers = kTrackers;

/// Batch 8 (P3): the own sun a linked meter measured in the suggested
/// window (core/measured_sun.dart, data/measured_log.dart), one line in
/// "Je besparing". NOT robust yet: devices are read only while Today is on
/// screen (devices/live_service.dart), so it measures minutes, not days.
/// Stays off until the readings run without the app open (and linking is
/// public, kDeviceLinkForAll: per brand green and one passed test report,
/// internal notes step 3f).
const kMeasuredSavings = false;

/// What the app reads for [kMeasuredSavings]; tests set it to true.
bool get measuredSavingsEnabled =>
    kReleaseBuild ? kMeasuredSavings : _measuredSavings;
set measuredSavingsEnabled(bool on) => _measuredSavings = on;
bool _measuredSavings = kMeasuredSavings;

/// "Leren van je omvormer" (data/device_yield.dart): a switch on the devices
/// screen, off until the user turns it on, only with a linked device that
/// has a lifetime counter of the panels. Whole days from that counter then
/// teach the forecast as typed days do. Read only in the rounds Today does
/// anyway; nothing in the background.
const kDeviceYield = true;

/// What the app reads for [kDeviceYield]; tests may turn it off.
bool get deviceYieldEnabled => kReleaseBuild ? kDeviceYield : _deviceYield;
set deviceYieldEnabled(bool on) => _deviceYield = on;
bool _deviceYield = kDeviceYield;

// FLAGS agent (16 November 2026, internal notes):
// three after-launch items from the backlog (internal notes
// M2, M3, M8). LAUNCH-FLAGS: M1, M2, M3 and M8 on at the launch; V1
// off. Each is tested with the switch on (tests set the setter); a release build reads the constant.
// Together with [kWeekMessage] (M1, now a choice in Settings) and
// [kYesterdayOnToday] (V1, now with "Gisteren: verwacht …, echt …").

/// Backlog M2: one calm line in the day's card, "Naar verwachting de
/// zonnigste dag sinds je begon", on a day the model's own expectation
/// (the frozen yardstick of the yield log) beats every stored day. Once
/// per record, never two within [kRecordQuietDays] days; no streaks, no
/// message (core/record_day.dart).
const kRecordDay = true;

/// What Today reads for [kRecordDay]; tests set it to true.
bool get recordDayEnabled => kReleaseBuild ? kRecordDay : _recordDay;
set recordDayEnabled(bool on) => _recordDay = on;
bool _recordDay = kRecordDay;

/// Backlog M8: "Melding bij een lage prijs" for hourly prices, off by
/// default: the exchange price under 0, or (with the own price formula)
/// the own price under a limit the user picks. At most one a day, only
/// in waking hours and outside "Niet 's nachts plannen"
/// (background/scheduler/price_alert.dart).
const kPriceAlert = true;

/// What Settings and the scheduler read for [kPriceAlert]; tests set it.
bool get priceAlertEnabled => kReleaseBuild ? kPriceAlert : _priceAlert;
set priceAlertEnabled(bool on) => _priceAlert = on;
bool _priceAlert = kPriceAlert;

/// Backlog M3: on the 1st of a month, one quiet message about last month
/// on the own sun ("Oktober op eigen zon · 9 keer op 6 dagen"), only when
/// the month card would show (at least three runs). No money in the
/// message: the card on Today has the sum behind it.
const kMonthMessage = true;

/// What the scheduler reads for [kMonthMessage]; tests set it to true.
bool get monthMessageEnabled => kReleaseBuild ? kMonthMessage : _monthMessage;
set monthMessageEnabled(bool on) => _monthMessage = on;
bool _monthMessage = kMonthMessage;

// AESTHETIC agent (16 November 2026, internal notes):
// the larger visual changes of the aesthetic round. LAUNCH-FLAGS: on at
// the launch. Goldens: every test/goldens png shows it; the switch off in
// nl_today_sunny_oldlook and nl_today_no_panels_one_price_oldlook.

/// The new look: the brand's horizon mark (the app icon's sun over the
/// field, drawn small) beside the name on Today, every appliance of the
/// plan in a soft sun-tinted circle like the settings' group icons, and
/// the notification's small icon as that same horizon instead of the
/// generic Material sun.
const kNewLook = true;

/// What the screens and the notifications read for [kNewLook]; tests set
/// it to true.
bool get newLookEnabled => kReleaseBuild ? kNewLook : _newLook;
set newLookEnabled(bool on) => _newLook = on;
bool _newLook = kNewLook;

// BACKLOG-DEVICES agent (16 November 2026,
// internal notes): after-launch items of the
// backlog around linked devices, the home battery and the phone's own
// surfaces. LAUNCH-FLAGS: all six on at the launch. Each is tested with the
// switch on and off (tests set the setter); a release build reads the
// constant.

/// Backlog K3 (open-punten-2026-11-16.md, "Besluiten" 4): a linked device
/// whose address no longer answers is looked for again by its own id
/// (HomeWizard and Shelly over mDNS, Marstek over a UDP question in the
/// home network), at most once per 10 minutes per device, only while
/// Today reads; the new address is stored by Today (devices/refind.dart).
/// The HomeWizard API v2 key and certificate stay tied to the serial.
const kDeviceRefind = true;

/// What the live reading reads for [kDeviceRefind]; tests set it.
bool get deviceRefindEnabled => kReleaseBuild ? kDeviceRefind : _deviceRefind;
set deviceRefindEnabled(bool on) => _deviceRefind = on;
bool _deviceRefind = kDeviceRefind;

/// Backlog B6 (logic cycle 2, round 7, open 4): two linked batteries (a
/// hybrid inverter's own battery and a separate one) as one: the power is
/// their sum; the charge is weighted by their size when both devices say
/// it, else both percentages are named ("Je batterijen: 64% en 80%").
const kBatteryPair = true;

/// What the live reading reads for [kBatteryPair]; tests set it.
bool get batteryPairEnabled => kReleaseBuild ? kBatteryPair : _batteryPair;
set batteryPairEnabled(bool on) => _batteryPair = on;
bool _batteryPair = kBatteryPair;

/// Backlog L21 (logic cycle 2, round 7, open 3): a Huawei inverter without
/// LUNA2000 battery shows no battery: the storage product model registers
/// (47000, 47089: 0 = none) are asked before the charge; the rated
/// capacity (37758) gives the battery's size (readers/huawei_modbus.dart).
const kHuaweiBatteryCheck = true;

/// What the Huawei reader reads for [kHuaweiBatteryCheck]; tests set it.
bool get huaweiBatteryCheckEnabled =>
    kReleaseBuild ? kHuaweiBatteryCheck : _huaweiBatteryCheck;
set huaweiBatteryCheckEnabled(bool on) => _huaweiBatteryCheck = on;
bool _huaweiBatteryCheck = kHuaweiBatteryCheck;

/// Backlog B3: one quiet line in the evening message when tonight's plan
/// runs an appliance from the home battery ("Wasdroger: vanavond uit je
/// batterij, vanaf 21:00"), only when the battery's size is filled in and
/// the plan's own estimate has enough for the evening. Never a message
/// of its own.
const kEveningBattery = true;

/// What the scheduler reads for [kEveningBattery]; tests set it.
bool get eveningBatteryEnabled =>
    kReleaseBuild ? kEveningBattery : _eveningBattery;
set eveningBatteryEnabled(bool on) => _eveningBattery = on;
bool _eveningBattery = kEveningBattery;

/// Backlog M7 (competitor research #7): after "Aangezet" or "Timer gezet"
/// a quiet ongoing notification on Android, "Wasmachine klaar rond
/// 15:00", that goes away by itself at the ready time (and at
/// "Ongedaan maken"). iOS: the Dart side asks a Live Activity over a
/// channel that 1.0 does not have yet (nothing happens there).
const kRunOngoing = true;

/// What the run log reads for [kRunOngoing]; tests set it.
bool get runOngoingEnabled => kReleaseBuild ? kRunOngoing : _runOngoing;
set runOngoingEnabled(bool on) => _runOngoing = on;
bool _runOngoing = kRunOngoing;

/// Review r3: iOS has no Live Activity in 1.0, so [kRunOngoing] shows
/// nothing there. On: a quiet ordinary notification "Wasmachine klaar
/// rond 15:00" instead (no sound, in the list only), taken away at
/// "Ongedaan maken"; unlike Android it does not go by itself at the
/// ready time. Off until tested on an iPhone.
const kIosRunOngoingFallback = false;

/// What the notifications read for [kIosRunOngoingFallback]; tests set it.
bool get iosRunOngoingFallbackEnabled =>
    kReleaseBuild ? kIosRunOngoingFallback : _iosRunOngoingFallback;
set iosRunOngoingFallbackEnabled(bool on) => _iosRunOngoingFallback = on;
bool _iosRunOngoingFallback = kIosRunOngoingFallback;

/// Backlog M10 (competitor research #8): a shortcut on the app icon
/// "Wanneer moet de wasmachine aan?" that opens Today. Also what a voice
/// assistant can open by name (Android: the shortcut's label).
const kWhenShortcut = true;

/// What the shortcuts read for [kWhenShortcut]; tests set it.
bool get whenShortcutEnabled => kReleaseBuild ? kWhenShortcut : _whenShortcut;
set whenShortcutEnabled(bool on) => _whenShortcut = on;
bool _whenShortcut = kWhenShortcut;

/// Cycle 3, group G (angle 62, a rest day): "Vandaag niet" also in the
/// message at the start moment ("Wasmachine: zet hem nu aan", an
/// appliance without a timer). The morning message has no buttons for
/// such an appliance, so on a rest day (Sabbath, Sunday, Friday prayers)
/// the only way to say "not today" was opening the app. On since the
/// launch-flags decision (internal notes).
const kStartNudgeSkip = true;

/// What the start-moment message reads for [kStartNudgeSkip]; tests set it.
bool get startNudgeSkipEnabled =>
    kReleaseBuild ? kStartNudgeSkip : _startNudgeSkip;
set startNudgeSkipEnabled(bool on) => _startNudgeSkip = on;
bool _startNudgeSkip = kStartNudgeSkip;

/// Cycle 3, group K (angle 106, the app at 23:00): the app's own theme
/// choice also reaches the splash. With "Donker" chosen in the app on a
/// phone set to light (or the other way round), the start showed the
/// phone's page colour first: a white flash in the dark. On: Android 12+
/// keeps the app's night mode for its splash (UiModeManager
/// .setApplicationNightMode, AppNightMode.kt); older Android gets the
/// window in the chosen colour until the first frame. iOS cannot (the
/// launch screen follows the phone). On since 17 November 2026: checked on
/// an Android 12 (API 31) emulator image: "dark" on a light phone and
/// "light" on a dark phone give the chosen splash from the next start,
/// "system" and a removed key follow the phone again, and the phone's own
/// night mode never changes.
const kSplashTheme = true;

/// What the theme choice reads for [kSplashTheme]; tests set it.
bool get splashThemeEnabled => kReleaseBuild ? kSplashTheme : _splashTheme;
set splashThemeEnabled(bool on) => _splashTheme = on;
bool _splashTheme = kSplashTheme;

/// GROUP-L (angle 120, 17 November 2026,
/// internal notes): a condenser or vented
/// dryer counted as the EU energy label counts it
/// ([kCondenserDryerLabelKwh], 3.0 kWh a run) instead of the app's own
/// 0.8 kW for its whole program (2.0 kWh for 150 minutes, too low for a
/// dryer without a heat pump). On at the launch (coordinator decision H1,
/// 17 November; GROUP-N checked the goldens and the year simulation,
/// internal notes). A number the user entered
/// still comes first.
const kDryerLabelKwh = true;

/// What the planner and the settings read for [kDryerLabelKwh]; tests set
/// it.
bool get dryerLabelKwhEnabled => kReleaseBuild ? kDryerLabelKwh : _dryerLabelKwh;
set dryerLabelKwhEnabled(bool on) => _dryerLabelKwh = on;
bool _dryerLabelKwh = kDryerLabelKwh;

/// GROUP-O (angle 141, 17 November 2026,
/// internal notes): one calm seasonal fact
/// in the winter card after the shortest day, "De dagen worden alweer
/// langer." (the hemisphere from the place's latitude). No new card, no
/// message. On at the launch (coordinator decision H2, 17 November: the
/// launch falls before 21 December, an update would come too late;
/// GROUP-P switched it, internal notes).
const kSolsticeLine = true;

/// What the winter card reads for [kSolsticeLine]; tests set it.
bool get solsticeLineEnabled => kReleaseBuild ? kSolsticeLine : _solsticeLine;
set solsticeLineEnabled(bool on) => _solsticeLine = on;
bool _solsticeLine = kSolsticeLine;

/// GROUP-X (angle 231, 17 November 2026,
/// internal notes): what the answers to
/// "Klopte gisteren?" taught the forecast fades once nobody has answered
/// for 60 days (half of what is left every 30 days after that), as the
/// entered day yields already do. Before, a few answers in a grey autumn
/// kept every forecast up to 40 % lower for ever, unseen and with no way
/// back but answering the other way a dozen times. A repair, so on; the
/// first effect is 60 days after an answer. Nothing new on a screen.
const kAnswerFade = true;

/// What the forecast reads for [kAnswerFade]; tests set it.
bool get answerFadeEnabled => kReleaseBuild ? kAnswerFade : _answerFade;
set answerFadeEnabled(bool on) => _answerFade = on;
bool _answerFade = kAnswerFade;

/// GROUP-W (angle 228, 17 November 2026,
/// internal notes): "Deel je goedkope uren"
/// in Settings → Stroom en prijs, for a contract with fixed cheap hours:
/// the cheap hours of the coming seven days as plain text for the share
/// sheet (to mail to yourself and print, for the fridge). Only the fixed
/// hours: a sun plan changes with the weather every day, so a printed one
/// would be wrong tomorrow. No PDF and no print code of the app's own. Off
/// until the launch-flags decision.
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kCheapHoursNote = true;

/// What Settings reads for [kCheapHoursNote]; tests set it.
bool get cheapHoursNoteEnabled =>
    kReleaseBuild ? kCheapHoursNote : _cheapHoursNote;
set cheapHoursNoteEnabled(bool on) => _cheapHoursNote = on;
bool _cheapHoursNote = kCheapHoursNote;

/// GROUP-Z (angle 259, 17 November 2026,
/// internal notes): the terms promise "Bij
/// een belangrijke wijziging laten we het je weten in de app" (section
/// 12), and nothing in the app could. With this on, the card "Wat is er
/// nieuw" (data/whats_new.dart) of the build named by kWhatsNewVersion
/// starts with one line: the terms or the privacy statement changed, and
/// where to read them. No new card and no new screen. Off: switch it on
/// only in the update that brings a change recorded as important in
/// internal notes (internal notes, "Een juridische tekst
/// verandert"), and off again in the update after that.
const kLegalChangeNotice = true;

/// What the card reads for [kLegalChangeNotice]; tests set it.
bool get legalChangeNoticeEnabled =>
    kReleaseBuild ? kLegalChangeNotice : _legalChangeNotice;
set legalChangeNoticeEnabled(bool on) => _legalChangeNotice = on;
bool _legalChangeNotice = kLegalChangeNotice;

/// GROUP-AA (angle 269, 17 November 2026,
/// internal notes): "Deel met huisgenoot"
/// gives the times on the home's clock (ui/share_text.dart), also when
/// the sender's phone is in another time zone. The housemate at home
/// reads them right, but cannot know it: "13:00" from someone in New York
/// could be either clock. With this on, the shared text then gets one
/// line, "De tijden zijn die van de klok thuis." Only while the phone is
/// in another zone than the home; at home nothing changes. No place name
/// (the text never names the place). Off until the launch-flags decision.
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kShareHomeTime = true;

/// What the share text reads for [kShareHomeTime]; tests set it.
bool get shareHomeTimeEnabled =>
    kReleaseBuild ? kShareHomeTime : _shareHomeTime;
set shareHomeTimeEnabled(bool on) => _shareHomeTime = on;
bool _shareHomeTime = kShareHomeTime;

// c5pkg2 (concurrentie build round, 21 November 2026; design p2 parts A
// and B in the product-lead plan, coordinator choices of 21 November):
// the car and the boilers up front. Both on (coordinator choice).

/// p2-A: the question card "Heb je een elektrische auto of een boiler?"
/// on Today ([Settings.askBigUsers], today/ask_cards.dart): from day 8
/// of use, after the timer question, one ask card a day, not on a grey
/// day, only while no car or boiler is set. Settings keeps the question
/// ("Auto, boiler en warmtepomp").
const kBigUsersAsk = true;

/// What Today reads for [kBigUsersAsk]; tests set it.
bool get bigUsersAskEnabled =>
    kReleaseBuild ? kBigUsersAsk : _bigUsersAskEnabled;
set bigUsersAskEnabled(bool on) => _bigUsersAskEnabled = on;
bool _bigUsersAskEnabled = kBigUsersAsk;

/// p2-B: one car line in the morning message ("Auto: laden kan van 11:00
/// tot 15:00."), in the place of "Tik voor je hele plan", from the same
/// sum as Today's car card ([evAdvice]). Only with panels on the grid, a
/// car set (not a charger that picks its own hours) and the car at home
/// that day. Never a message of its own; no boiler line.
const kMorningCarLine = true;

/// What the messages read for [kMorningCarLine]; tests set it.
bool get morningCarLineEnabled =>
    kReleaseBuild ? kMorningCarLine : _morningCarLineEnabled;
set morningCarLineEnabled(bool on) => _morningCarLineEnabled = on;
bool _morningCarLineEnabled = kMorningCarLine;

// c5pkg3 (concurrentie build round, 21 November 2026; design p4 in the
// product-lead plan, coordinator choices of 21 November): trust in the
// forecast, verwacht next to echt. The figure the user saw is stored
// each morning (data/yield_log.dart YieldLog.shown, no switch: data
// only). Settings line and margin on (coordinator choice);
// [kYesterdayOnToday] stays off until 'shown' has been stored for at
// least 7 days; the box change it needs (yesterday gives way to the week
// and month cards, today/card_budget.dart pickBox) is built.

/// p4 step 2a: "Gisteren: verwacht …, echt …" in Settings → Panelen →
/// Meer details (settings/roof_group.dart, YesterdayCard.compare), from
/// what the app really expected ([YieldLog.shown]); without an entered
/// yield "… weet de app niet", right above the way to enter it.
const kYesterdayInSettings = true;

/// What Settings reads for [kYesterdayInSettings]; tests set it.
bool get yesterdayInSettingsEnabled =>
    kReleaseBuild ? kYesterdayInSettings : _yesterdayInSettingsEnabled;
set yesterdayInSettingsEnabled(bool on) => _yesterdayInSettingsEnabled = on;
bool _yesterdayInSettingsEnabled = kYesterdayInSettings;

/// p4 step 3: "Op 4 van de 5 dagen gaven je panelen hooguit 15% meer of
/// minder dan verwacht …" in the yield watchdog where the card compares
/// (Settings; on Today only with [kYesterdayOnToday]), only from at least
/// 10 of the user's own entered days ([yieldMargin]). Never a general
/// margin: no source gives one for a home roof's daily kWh.
const kYieldMargin = true;

/// What the card reads for [kYieldMargin]; tests set it.
bool get yieldMarginEnabled =>
    kReleaseBuild ? kYieldMargin : _yieldMarginEnabled;
set yieldMarginEnabled(bool on) => _yieldMarginEnabled = on;
bool _yieldMarginEnabled = kYieldMargin;

// c5pkg4 (concurrentie build round, 21 November 2026; design p5 and p1
// step 1 in the product-lead plan, coordinator choices of 21 November):
// the contract of 2027 and hourly prices in the Netherlands. The
// feed-in costs field in the calculator ("Wat is je eigen stroom
// waard?", ui/more_menu.dart) has no switch: it is the same field and
// the same stored tariff as Settings. No sentence "staan per kWh op je
// factuur" (it waits for the check against the Staatscourant).

/// p5-A: an amount on "Teruglevering per jaar" in "Je besparing"
/// (ui/savings_screen.dart): "Met jouw tarief is dat vanaf 2027
/// ongeveer € 31 per jaar." Only with the user's own tariff, the year
/// from the last 28 days weighted by this roof's sun per month
/// ([exportPreview] with a window share, core/season.dart
/// [windowSunShare]), capped and rounded down. On since 21 November 2026: the legal check
/// (Energiewet art. 2.34, Stcrt. 2026, 28208; internal notes
/// teruglevering-wet-2027-2026-11-21.md) allows it with the user's own
/// contract figures and the gap price − compensation + feed-in costs.
const kExportYearMoney = true;

/// What "Je besparing" reads for [kExportYearMoney]; tests set it.
bool get exportYearMoneyEnabled =>
    kReleaseBuild ? kExportYearMoney : _exportYearMoneyEnabled;
set exportYearMoneyEnabled(bool on) => _exportYearMoneyEnabled = on;
bool _exportYearMoneyEnabled = kExportYearMoney;

/// p1 step 1a: "Laat weten dat je dit wilt" (ui/contract_fields.dart,
/// key uur_wil_ik) also in the Netherlands, where hourly prices wait for
/// a written licence (internal notes §3). It only
/// opens the feedback screen: the user sends it, nothing goes by
/// itself. p1 step 1b rides on the same switch: in the Netherlands the
/// existing notice about hourly prices (Today's HourlyNoPricesCard and
/// Settings) gets one sentence, [S.uurZonWintNl] ("Op zonnige dagen
/// wijzen je zon en de goedkope uren meestal naar dezelfde middag …"),
/// grounded in internal notes (advice 2
/// and §2). On (coordinator choice).
const kNlUurWens = true;

/// What the contract fields read for [kNlUurWens]; tests set it.
bool get nlUurWensEnabled => kReleaseBuild ? kNlUurWens : _nlUurWensEnabled;
set nlUurWensEnabled(bool on) => _nlUurWensEnabled = on;
bool _nlUurWensEnabled = kNlUurWens;

// c5pkg5 (concurrentie build round, 21 November 2026; design p7, the
// plug-in battery).

/// p7: the plug-in battery's size ([Settings.plugBatteryKwh]) feeds the
/// same battery reckoning as the home battery
/// ([Settings.estimateBattery] = home ?? plug, core/day_inputs.dart):
/// Today says when it is full ("Je stekkerbatterij is rond 12:30 vol.
/// …") in place of the fixed note, and the runs move to after "vol" when
/// that saves more. Without its size there is no amount in "Je
/// besparing" (as for the home battery, R6-B) and one grey line says it
/// is counted without the plug-in battery. Nothing is read from the
/// battery (decision of 18 November). On (coordinator choice).
const kPlugBatteryEstimate = true;

/// What the settings read for [kPlugBatteryEstimate]; tests set it.
bool get plugBatteryEstimateEnabled =>
    kReleaseBuild ? kPlugBatteryEstimate : _plugBatteryEstimateEnabled;
set plugBatteryEstimateEnabled(bool on) => _plugBatteryEstimateEnabled = on;
bool _plugBatteryEstimateEnabled = kPlugBatteryEstimate;

// c5pkg6 (concurrentie build round, 21 November 2026; design p3 steps A,
// B and C1 in the product-lead plan, coordinator choices of 21 November):
// at home and away. No new question in the start or on Today: the
// switch and the hint live in Settings only (decision of 8 November).

/// p3-A: "Alleen als er iemand thuis is" for the washing machine and the
/// dishwasher (Settings → Apparaten, under each one's timer;
/// [Settings.attendedOnly]). Off per appliance by default: the timer
/// keeps its promise. Switched on, the appliance gets
/// [Appliance.needsSomeoneHome], as the dryer has: every planner, the
/// messages and "Waarom?" follow from that one field. On (coordinator
/// choice).
const kAttendedRuns = true;

/// What the settings read for [kAttendedRuns]; tests set it.
bool get attendedRunsEnabled =>
    kReleaseBuild ? kAttendedRuns : _attendedRunsEnabled;
set attendedRunsEnabled(bool on) => _attendedRunsEnabled = on;
bool _attendedRunsEnabled = kAttendedRuns;

/// Review round 3 (dryer at home): the dryer waits for someone at home
/// ([Appliance.dryer] has [Appliance.needsSomeoneHome]); with a timer the
/// user can load it before leaving, so a day out need not skip it. On,
/// Settings → Apparaten shows the dryer the same "Alleen als er iemand
/// thuis is" switch as the washing machine, but on by default
/// ([Settings.dryerMayRunAway] false), and only with a timer. Off until
/// checked on a device.
/// Aan sinds 5 december 2026 (productbesluit).
const kDryerAwayChoice = true;

/// What the settings read for [kDryerAwayChoice]; tests set it.
bool get dryerAwayChoiceEnabled =>
    kReleaseBuild ? kDryerAwayChoice : _dryerAwayChoice;
set dryerAwayChoiceEnabled(bool on) => _dryerAwayChoice = on;
bool _dryerAwayChoice = kDryerAwayChoice;

/// p3-B: an appliance left out because nobody is home
/// ([SkipReason.notHome]) never drops out silently: one grey line
/// ("Wasdroger: vandaag is er overdag niemand thuis. Zaterdag is er wel
/// iemand thuis en er is zon voorspeld."), with the other no-room lines, never a card. The day
/// is named only from days the forecast covers ([nextHomeSunDay]). On
/// (coordinator choice).
const kNotHomeLine = true;

/// What Today reads for [kNotHomeLine]; tests set it.
bool get notHomeLineEnabled =>
    kReleaseBuild ? kNotHomeLine : _notHomeLineEnabled;
set notHomeLineEnabled(bool on) => _notHomeLineEnabled = on;
bool _notHomeLineEnabled = kNotHomeLine;

/// p3-C1: under "Nee" (nobody home in the daytime) in Settings → Thuis en
/// weg, one line with "Weekend instellen", which opens "Thuis per
/// weekdag" and fills in nothing by itself. Only while there is no week
/// schedule. Not in the plan's flag list; on as part of package 6
/// (c5pkg6's choice: it asks nothing new and changes no setting). C2,
/// the follow-up question "En in het weekend?", is not built (owner
/// decision for 1.1).
const kWeekendHint = true;

/// What Settings reads for [kWeekendHint]; tests set it.
bool get weekendHintEnabled =>
    kReleaseBuild ? kWeekendHint : _weekendHintEnabled;
set weekendHintEnabled(bool on) => _weekendHintEnabled = on;
bool _weekendHintEnabled = kWeekendHint;

// c5pkg7 (concurrentie build round, 21 November 2026; design p6 in the
// product-lead plan, coordinator choices of 21 November): the timer per
// brand, as help text only.

/// p6: "Wat zegt jouw merk?" in the help screen "Hoe zet ik de timer?"
/// (ui/timer_help.dart): per brand, per appliance and model, what its
/// manual calls the timer and which choice in the app matches
/// (data/timer_brands.dart; the manuals read, with their pages, in
/// internal notes). Only brands whose manual was
/// read; the name of the button only in the manual's language. Text
/// only: it never picks or pre-selects the timer kind, and nothing about
/// the brand is stored. On (coordinator choice).
const kTimerBrands = true;

/// What the help screen reads for [kTimerBrands]; tests set it.
bool get timerBrandsEnabled =>
    kReleaseBuild ? kTimerBrands : _timerBrandsEnabled;
set timerBrandsEnabled(bool on) => _timerBrandsEnabled = on;
bool _timerBrandsEnabled = kTimerBrands;

// c5pkg8 (concurrentie build round, 21 November 2026; design p10 in the
// product-lead plan, package 8): step 2 of
// internal notes §4 in code, so that a
// later DEVICE_LINK=1 test build is the "safe state". Only where linking
// exists at all ([deviceLinkOn]: debug and a DEVICE_LINK=1 build); the
// store build has no linking, so nothing here changes it.

/// Step 2b: the brands (DeviceBrand.key in ui/devices_screen.dart) a
/// build with linking offers and reads: the green ones of the advice
/// (§3: Fronius, the Shelly meter, Victron, OpenDTU). HomeWizard and the
/// orange brands are not offered, not looked for and not read; a device
/// linked earlier with one of them can only be unlinked. Add a key only
/// after a new check of that brand (advice §3) and the owner's yes.
const kDeviceLinkBrands = <String>{
  'fronius_solar_api',
  'shelly',
  'victron',
  'openDtu',
  // P1-TELEGRAM (18 December 2026): both documented by their makers, no
  // account, read only (internal notes).
  'homey',
  'sparky',
  // SMART-GATEWAYS (18 December 2026): the maker wrote that the gateway
  // is meant for this; local JSON, no account, read only.
  'smartGateways',
  // ECOTRACKER (25 December 2026): everHome wrote on 23 December 2026 that
  // the app may read the EcoTracker's local API, also commercially; no
  // account, read only.
  'ecoTracker',
  // EVCC (18 December 2026; open-source batteries): evcc documents its state
  // API, it needs no login to read and is MIT licensed.
  'evcc',
  // 19 December 2026 (all connectors with a documented local interface):
  // IoTaWatt (open hardware, documented Query API, no login by default) and
  // ECHONET Lite (the Consortium's notice: anyone may develop products in line
  // with the published specifications).
  'iotawatt',
  'echonet',
  // AMS-READER (19 December 2026): amsleser.no wrote that reading the
  // local JSON of the owner's own reader is fine, no separate terms.
  'amsReader',
  // IAMMETER (20 December 2026): the maker wrote that a commercial app may
  // read the meter locally, without terms or fees; tested against the
  // maker's simulators (test/iammeter_simulator_test.dart).
  'iammeter',
  // KOPPEL-WERELD (20 December 2026; every device with a documented local
  // interface that adds value; internal notes, research in
  // internal notes). Each maker documents a local,
  // read-only interface for third parties; no account, no cloud.
  'homeAssistant',
  'youless',
  'esphome',
  'powerfox',
  'wattwaechter',
  'smaMeter',
  'fritz',
  'tasmota',
  'goodwe',
  'anker',
  'peblar',
  'goE',
  'nrgkick',
  'kebaP30',
  'kebaP40',
  'cfos',
  'warp',
  'sessy',
  'sessyP1',
  'fenecon',
  'indevolt',
  'ecoflow',
  'bluetti',
  'bluettiMeter',
  'homevolt',
  // Installer route (same day; devices an installer has to switch on count
  // too): the maker documents Modbus for third parties but only the installer
  // can turn it on. The app asks the user to ask their installer; it never asks
  // for installer credentials.
  'sma',
  'solarEdge',
  'kostal',
  'sungrow',
  // KOPPEL-H (21 December 2026, internal notes
  // H-regio-nieuw.md §2–6, internal notes): each maker
  // documents its local interface for third parties; read only. MENNEKES
  // is turned on by the electrician (the app asks the user to ask their
  // installer, never for a password); SunEnergyXT's local mode locks the
  // maker's own app out of control, which the steps say.
  'kostalKsem',
  'neurio',
  'solakon',
  'sunEnergyXt',
  'mennekes',
  // KOPPEL-H2 (21 December 2026, internal notes): SolarAssistant
  // wrote on 21 December 2026 that its local REST API is meant for apps
  // that read a user's own system with permission (a token, not the
  // password); SunStrong documents its PVS API for "system owners and the
  // open source development community" (H-regio-nieuw.md §1; owner
  // decision: the app derives the password from the serial number and
  // never shows it); Bosch's Open Local API is "developed for end users
  // and smart home providers" (G-warmte-apparaten-hems.md §1; owner
  // decision: the label password is used once for a token, not stored).
  // Read only. SunStrong and Bosch are not offered on iOS (lan_tls.dart).
  'solarAssistant',
  'sunStrong',
  'boschK40',
  // 25 December 2026 (sources in each reader):
  // the maker or the open project documents a local interface that anyone in
  // the home network may read, no account; read only.
  'iometer',
  'stromleser',
  'smartstuff',
  'dsmrLogger',
  'cozifyHan',
  'goEController',
  'openEvse',
  'smartEvse',
  // KOPPEL-CLOUD (21 December 2026, internal notes,
  // onderzoek-2026-12-21/J-cloud-sleutels.md §2–4, "Bouwen nu"): the first
  // INTERNET routes. The user makes a key in their own account at the
  // maker (Fox ESS: "api management of the cloud platform personal
  // center"; SENEC: a subscription key on developer.senec.com, "können in
  // Portalen und Tools von Drittanbietern verwendet werden"; Victron: a VRM
  // access token, "commonly used for third party applications"); the phone
  // reads the maker's API with it, at most once a minute; no server of
  // ours. Only the hosts of devices/cloud_http.dart kCloudHosts, HTTPS with
  // the system's TLS. Read only. Test builds only, like every brand here
  // (kDeviceLinkForAll stays false). SENEC: endpoint from evcc, not yet
  // confirmed with a real key.
  'foxEssCloud',
  'senecConnect',
  'victronVrm',
};

/// Verbeteringen G (G1): brands whose maker refused permission in writing
/// (internal notes: HomeWizard, 21 December 2026, "route
/// dicht"). Their readers stay in the code (a link from an earlier test
/// version can still be unlinked and its key wiped), but a release build,
/// the store version and every DEVICE_LINK test version alike, never
/// offers, looks for or reads them, even when a key lands in
/// [kDeviceLinkBrands] by mistake. Remove a key only with the maker's
/// written yes in the register.
const kDeviceLinkRefused = <String>{'homewizard_v1', 'homewizardV2'};

/// G1: the brands a release build offers and reads: [kDeviceLinkBrands]
/// without [kDeviceLinkRefused].
final Set<String> releaseDeviceLinkBrands =
    Set.unmodifiable(kDeviceLinkBrands.difference(kDeviceLinkRefused));

/// What the devices screen and the live reading read for
/// [kDeviceLinkBrands]; tests set it (a release build reads the constant,
/// G1: without the refused brands).
///
/// K9 (advice step 5.9): without the brands turned off from afar
/// ([deviceBrandsOffRemote]), in every build.
Set<String> get deviceLinkBrands {
  final base = kReleaseBuild ? releaseDeviceLinkBrands : _deviceLinkBrands;
  final off = deviceBrandsOffRemote;
  if (off.isEmpty) return base;
  if (!identical(_offFor, off) || !identical(_offBase, base)) {
    _offFor = off;
    _offBase = base;
    _offResult = Set.unmodifiable(base.difference(off));
  }
  return _offResult;
}

set deviceLinkBrands(Set<String> keys) => _deviceLinkBrands = keys;
Set<String> _deviceLinkBrands = kDeviceLinkBrands;
Set<String>? _offFor, _offBase;
Set<String> _offResult = const {};

/// K9 (advice step 5.9, "een merk kunnen uitzetten zonder
/// winkelbeoordeling"): brand keys ([kDeviceLinkBrands]) on the small list
/// on our own CDN (data/brand_revocations.dart). A brand on it is not
/// offered and not read; a device linked with it says why on the devices
/// screen. Empty (no list, offline without a stored list, a broken file):
/// nothing is off (fail-open). Set only by data/brand_revocations.dart
/// and tests.
Set<String> deviceBrandsOffRemote = const {};

/// K9: whether [key] is a brand this build would offer that the list
/// turned off (a key of a brand the build does not offer anyway is not
/// "turned off").
bool deviceBrandTurnedOff(String key) =>
    deviceBrandsOffRemote.contains(key) &&
    (kReleaseBuild ? releaseDeviceLinkBrands : _deviceLinkBrands)
        .contains(key);

/// Steps 2d and 2e: the Modbus warning before the steps of a Modbus brand
/// (advice §6.2, buttons "Niet nu" and "Ik zet het zelf aan"), the
/// testers' notice once before the first "Test" (§6.4, a button "Verder",
/// no tick box) and what "Stuur testverslag" sends (§6.4). On.
const kDeviceLinkWarnings = true;

/// What the devices screen reads for [kDeviceLinkWarnings]; tests of the
/// older screen behaviour set it to false.
bool get deviceLinkWarningsEnabled =>
    kReleaseBuild ? kDeviceLinkWarnings : _deviceLinkWarnings;
set deviceLinkWarningsEnabled(bool on) => _deviceLinkWarnings = on;
bool _deviceLinkWarnings = kDeviceLinkWarnings;
// end c5pkg8

// free1 (owner, 23 November 2026; internal notes "gratis op verzoek en
// fooienpot"): "free on request", as Down Dog does, on trust. After the
// trial the purchase card has a quiet second button "Kun je het nu niet
// betalen? Gebruik SunMoment gratis." One tap and a short confirm: the
// full version on this phone, stored only here (Access.freeOnRequestKey),
// never sent. On.
const kFreeOnRequest = true;

/// Batch UI (P042-3): the fallback the decision names should App Review
/// reject the button (guideline 3.1.1): off on iPhone and iPad only,
/// without touching Android. On.
const kFreeOnRequestIos = true;

/// What the purchase card reads for [kFreeOnRequest]; tests set it (a
/// release build reads the constants). Off only hides the offer: a phone
/// that chose it keeps the full version (the promise was "for good").
bool get freeOnRequestEnabled => kReleaseBuild
    ? kFreeOnRequest &&
        (kFreeOnRequestIos || defaultTargetPlatform != TargetPlatform.iOS)
    : _freeOnRequestEnabled;
set freeOnRequestEnabled(bool on) => _freeOnRequestEnabled = on;
bool _freeOnRequestEnabled = kFreeOnRequest;
// end free1

// backup1 (owner, 23 November 2026; internal notes "automatische
// back-up"): an optional automatic backup without an account, on Android
// only. Settings → "Je gegevens" gets a switch "Automatische back-up",
// off by default; on, the user picks a folder once and the app writes the
// move file (data/phone_move.dart) there by itself, the newest two kept
// (data/auto_backup.dart, FolderBackup.kt). Nothing goes to us or to a
// cloud; Android's own cloud backup stays off. iOS shows one line about
// the device's own backup instead. On.
const kAutoBackup = true;

/// What Settings and the app start read for [kAutoBackup]; tests set it
/// (a release build reads the constant). Off hides the switch and stops
/// the writes; files already written stay in the user's folder.
bool get autoBackupEnabled =>
    kReleaseBuild ? kAutoBackup : _autoBackupEnabled;
set autoBackupEnabled(bool on) => _autoBackupEnabled = on;
bool _autoBackupEnabled = kAutoBackup;
// end backup1

// Cluster delta (29 November 2026; A-10, internal notes
// "Back-up ook in de achtergrond"; besluit backup1 of 23 November): the
// automatic backup also from the morning and evening background task on
// Android, not only when the app opens. The task's own isolate has no
// folder channel; it hands each step to Android through the
// shared_preferences file (data/auto_backup.dart PrefsBackupFolder,
// FolderBackup.kt onRequest), with the folder the user picked. Same file,
// same rules (once a week, after a change at most once a day, newest 2
// kept). Off: new native code that only a device or a CI build has run.
// Tester (30 November 2026, test/background_backup_stress_test.dart): the
// Kotlin read line by line against FolderBackup, no fault found; no
// Android SDK here, so still off until a CI build and a real device run.
const kBackgroundBackup = false;

/// What the background task reads for [kBackgroundBackup]; tests set it
/// (a release build reads the constant).
bool get backgroundBackupEnabled =>
    kReleaseBuild ? kBackgroundBackup : _backgroundBackupEnabled;
set backgroundBackupEnabled(bool on) => _backgroundBackupEnabled = on;
bool _backgroundBackupEnabled = kBackgroundBackup;
// end cluster delta A-10

// v1first (owner, 23 November 2026; internal notes "geen bevriezing
// meer", V1 of internal notes; the
// measurement: internal notes): without
// panels the town and "Hoe betaal je je stroom?" share one screen, as the
// town and the panels do with panels. The question appears under the
// town once it is picked. One screen and one "Verder" less to the first
// advice; the questions asked stay the same. On.
const kQuickFirstAdvice = true;

/// What the start reads for [kQuickFirstAdvice]; tests set it (a release
/// build reads the constant).
bool get quickFirstAdviceEnabled =>
    kReleaseBuild ? kQuickFirstAdvice : _quickFirstAdvice;
set quickFirstAdviceEnabled(bool on) => _quickFirstAdvice = on;
bool _quickFirstAdvice = kQuickFirstAdvice;
// end v1first

// V3 (internal notes, "Snelmenu-tegel
// op Android"; product decision of 23 November 2026, internal notes): a
// tile "Wanneer aan?" in Android's Quick Settings. It shows the moment the
// home-screen widget shows ("Wasmachine · klaar 11:30", or the sun window)
// and a tap opens the app (QuickTileService.kt). Only there when the user
// adds it to the panel; no message, nothing extra in the background. The
// component is off in the manifest and switched at each start
// (feedback/quick_tile.dart). On.
const kQuickTile = true;

/// What the app start reads for [kQuickTile]; tests set it (a release
/// build reads the constant). Off takes the tile out of the panel.
bool get quickTileEnabled => kReleaseBuild ? kQuickTile : _quickTileEnabled;
set quickTileEnabled(bool on) => _quickTileEnabled = on;
bool _quickTileEnabled = kQuickTile;
// end V3 quick tile

// alsogood1 (V4 in internal notes;
// internal notes: new features welcome after the freeze): under the
// day's main advice one calm line with a second good start time for the
// main appliance, "Ook goed: starten om 13:30", on the same day, only when that
// moment is almost as good on the sun or the hourly prices
// (core/also_good.dart). Nothing when there is no such moment. On
// (tested).
const kAlsoGood = true;

/// What Today reads for [kAlsoGood]; tests set it (a release build reads
/// the constant).
bool get alsoGoodEnabled => kReleaseBuild ? kAlsoGood : _alsoGoodEnabled;
set alsoGoodEnabled(bool on) => _alsoGoodEnabled = on;
bool _alsoGoodEnabled = kAlsoGood;
// end alsogood1

// wijziging (N8 in internal notes,
// "Wijzigingen met tijd en reden, alleen in de app"; werklijst-later
// §2): when a new forecast moves today's advised start by an hour or
// more, one quiet line under the day's advice on Today: "Nieuw
// weerbericht: de start is nu 13:00 (was 09:40)" (core/advice_shift.dart).
// Only in the app, never a message (V19 stays "niet"). The advice itself
// does not change. On (small, calm, tested).
const kAdviceShiftLine = true;

/// What Today reads for [kAdviceShiftLine]; tests set it (a release build
/// reads the constant).
bool get adviceShiftLineEnabled =>
    kReleaseBuild ? kAdviceShiftLine : _adviceShiftLineEnabled;
set adviceShiftLineEnabled(bool on) => _adviceShiftLineEnabled = on;
bool _adviceShiftLineEnabled = kAdviceShiftLine;
// end wijziging

// Ronde 6, groep AC (V13): a "sticky" plan. A new forecast moved the
// advised start by an hour or more on about 15% of the updates on mere
// noise. The planner now keeps the window and the starts it advised
// before (core/day_plan.dart [PlanAnchor]) unless the new ones are
// clearly better ([kStickyMinKwh], [kStickyShare], [kStickyWindowSlack]),
// so Today, the messages and the widget stop flip-flopping. Measured
// over a made-up year (test/extra_v6ac_plakvenster_test.dart). On.
const kStickyPlan = true;

/// What the planner reads for [kStickyPlan]; tests set it (a release
/// build reads the constant).
bool get stickyPlanEnabled => kReleaseBuild ? kStickyPlan : _stickyPlanEnabled;
set stickyPlanEnabled(bool on) => _stickyPlanEnabled = on;
bool _stickyPlanEnabled = kStickyPlan;
// end AC

// translate1 (V5 in internal notes,
// "Betere vertaling?"; internal notes, 23 November 2026): under the
// language field in Settings a small link "Betere vertaling? Laat het ons
// weten" for the five checked languages (the eighteen others already have
// the line "Deze vertaling is nog niet nagekeken", which now does the
// same). Both open the ordinary feedback screen at "Deze zin klopt niet",
// with the language code and the app version written in the message; the
// user reads, changes and sends it with their own mail or chat app.
// Nothing is sent by itself. Not on the first start. On.
const kBetterTranslationLink = true;

/// What the language field reads for [kBetterTranslationLink]; tests set
/// it (a release build reads the constant). Off hides the new link and
/// leaves the message of the older line empty, as before.
bool get betterTranslationLinkEnabled =>
    kReleaseBuild ? kBetterTranslationLink : _betterTranslationLinkEnabled;
set betterTranslationLinkEnabled(bool on) =>
    _betterTranslationLinkEnabled = on;
bool _betterTranslationLinkEnabled = kBetterTranslationLink;
// end translate1

// V7 simple1 (owner, 23 November 2026; internal notes "geen bevriezing
// meer", proposal V7 in internal notes;
// review 6 §25.10 and zestig-plus Z-55): "Eenvoudige weergave". Settings →
// "Taal en weergave" gets a switch, off by default; on, Today shows only
// the next act in large letters (what to set, when it is done, one
// button), without the charts, the coming days and the other cards
// (ui/today/simple_view.dart). The choice stays on this phone
// (data/simple_view.dart). Off until the 60+ testers have seen it
// (besluiten 12 November, §25.10: "in 1.1, na de 60+-testers").
const kSimpleView = false;

/// What Settings and Today read for [kSimpleView]; tests set it (a release
/// build reads the constant). Off hides the switch, and Today is the full
/// screen even for a phone that had switched it on.
bool get simpleViewEnabled =>
    kReleaseBuild ? kSimpleView : _simpleViewEnabled;
set simpleViewEnabled(bool on) => _simpleViewEnabled = on;
bool _simpleViewEnabled = kSimpleView;
// end simple1

// N1 machine1 (internal notes, §2a
// N1; internal notes §2): "Bij de machine". A row of the
// plan whose act is setting a timer gets a small button "Bij de machine";
// it opens a full screen with only the timer setting in large letters
// (it follows the clock while it is open: a relative timer's setting
// steps on), when it is done, and the button "Timer gezet". The screen
// stays on for about two minutes (ui/machine_screen.dart). Nothing is
// stored and nothing is sent. Off: it adds a button to Today's rows,
// which the owner sees first (one new element on the main screen).
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kMachineScreen = true;

/// What Today reads for [kMachineScreen]; tests set it (a release build
/// reads the constant).
bool get machineScreenEnabled =>
    kReleaseBuild ? kMachineScreen : _machineScreenEnabled;
set machineScreenEnabled(bool on) => _machineScreenEnabled = on;
bool _machineScreenEnabled = kMachineScreen;
// end machine1

// N6 startcount1 (internal notes,
// §2a N6): after "Timer gezet" the quiet ongoing notification of
// [kRunOngoing] first counts down to the start ("Wasmachine gaat aan
// rond 12:00, klaar rond 14:00"; the phone draws the countdown), and at
// the start it becomes the known "klaar rond" line that counts down to
// the finish. No extra notification and no work in the background: the
// second line is planned once, under the same id. Android only; the
// home-screen widget is left as it is (it shows the start time already).
// Only for a start within an hour (fixer 97: [startCountdownMax] in
// background/messages.dart). On (small, quiet, tested).
const kStartCountdown = true;

/// What the run log reads for [kStartCountdown]; tests set it (a release
/// build reads the constant).
bool get startCountdownEnabled =>
    kReleaseBuild ? kStartCountdown : _startCountdownEnabled;
set startCountdownEnabled(bool on) => _startCountdownEnabled = on;
bool _startCountdownEnabled = kStartCountdown;
// end startcount1

// Group "seizoen" (internal notes §2: E5, N12 and the
// month part of N2; core/season_normal.dart). Both compare with the
// typical year from PVGIS that the app already has; no network, nothing
// stored.

/// E5 (internal notes): on a mixed day
/// that is clearly better than an ordinary day of this month, one calm
/// line in the day card, "Voor deze tijd van het jaar is dit een goede
/// dag", in the place of "De zon is terug" (never beside it, nor beside
/// the record day). On (small, calm, tested; no advice changes).
const kSeasonGoodDay = true;

/// What Today reads for [kSeasonGoodDay]; tests set it (a release build
/// reads the constant).
bool get seasonGoodDayEnabled =>
    kReleaseBuild ? kSeasonGoodDay : _seasonGoodDayEnabled;
set seasonGoodDayEnabled(bool on) => _seasonGoodDayEnabled = on;
bool _seasonGoodDayEnabled = kSeasonGoodDay;

/// N12 with N2's month part (internal notes-
/// 2026-11.md): one line in the month card and the month message, "Er
/// was minder zon dan gewoon voor deze tijd van het jaar. Dat lag aan het
/// weer, niet aan jou." (or more, or about usual). Off until the owner
/// has read the wording and seen a few months of real phones: the line
/// names a cause, so the morning expectations must not run steadily
/// below the typical year.
const kMonthWeatherLine = false;

/// What the month card and the month message read for
/// [kMonthWeatherLine]; tests set it (a release build reads the
/// constant).
bool get monthWeatherLineEnabled =>
    kReleaseBuild ? kMonthWeatherLine : _monthWeatherLineEnabled;
set monthWeatherLineEnabled(bool on) => _monthWeatherLineEnabled = on;
bool _monthWeatherLineEnabled = kMonthWeatherLine;
// end seizoen

// moment group (internal notes §2: N3, E2, E1).

// N3 (internal notes): on a day with
// panels where the main appliance runs wholly on the sun at any start in
// a stretch of at least four hours (core/also_good.dart, wideSunStretch),
// the day's card says "Het tijdstip maakt weinig uit: start tussen 09:00
// en 15:00" in the place of "Ook goed: …" (never both). It changes no
// advice: the plan, its start and its numbers stay the same. On (small,
// calm, tested).
const kTimeMattersLittle = true;

/// What Today reads for [kTimeMattersLittle]; tests set it (a release
/// build reads the constant). Off: the "Ook goed" line as before.
bool get timeMattersLittleEnabled =>
    kReleaseBuild ? kTimeMattersLittle : _timeMattersLittleEnabled;
set timeMattersLittleEnabled(bool on) => _timeMattersLittleEnabled = on;
bool _timeMattersLittleEnabled = kTimeMattersLittle;

// E2 (internal notes): the day's card
// gives the planned moment of its act one of two words, "Heel goed
// moment" (the sun covers at least 90% of the run) or "Goed moment" (at
// least half), from the same counted share as "Waarom?"
// (core/also_good.dart, momentGrade). Only on Today for now, not yet in
// the widget or the messages. Off: it adds a line to the day's card and
// sits beside the existing "Dekt ± 70% met zon" percentage; the owner
// decides where the word goes and whether it replaces that percentage.
const kMomentWord = false;

/// What Today reads for [kMomentWord]; tests set it (a release build
/// reads the constant).
bool get momentWordEnabled =>
    kReleaseBuild ? kMomentWord : _momentWordEnabled;
set momentWordEnabled(bool on) => _momentWordEnabled = on;
bool _momentWordEnabled = kMomentWord;

// E1 (internal notes): with panels and
// hourly prices, tomorrow's tab says above the plan's price rows, once
// tomorrow's prices are in, "De prijzen voor morgen staan vast. Hoeveel
// zon er komt, is nog een schatting." In the place where "De uurprijzen
// voor deze dag zijn er nog niet" stands before they are in. A day's
// day-ahead prices do not change once published (data/day_prices.dart,
// fetchDayPrices). Not in the evening message and not in "Zo rekenen
// we" (see the report of this group). On (small, calm, tested).
const kTomorrowPriceFixed = true;

/// What Today reads for [kTomorrowPriceFixed]; tests set it (a release
/// build reads the constant).
bool get tomorrowPriceFixedEnabled =>
    kReleaseBuild ? kTomorrowPriceFixed : _tomorrowPriceFixedEnabled;
set tomorrowPriceFixedEnabled(bool on) => _tomorrowPriceFixedEnabled = on;
bool _tomorrowPriceFixedEnabled = kTomorrowPriceFixed;
// end moment group

// vertrouwen1 N5 (internal notes,
// "Back-up nakijken"; internal notes §2): after the
// automatic backup writes its file, the app reads that file back from the
// folder, without changing anything, and checks it is the same text and
// one "Bestand openen" can read. Only then may it push an older backup
// out, and Settings says "Nagekeken". A file that cannot be read back
// leaves the older backups in place and shows one calm line in Settings
// (no notification). The copy made just before "Bestand openen" is read
// back too, and the question before a file is read in says how many runs
// its logbook holds. No network; the one new stored value is the time of
// the last good read-back. On: small, calm and tested; it changes no
// advice.
const kBackupReadBack = true;

/// What the backup and "Bestand openen" read for [kBackupReadBack]; tests
/// set it (a release build reads the constant). Off: the backup is
/// written as before, without the read-back.
bool get backupReadBackEnabled =>
    kReleaseBuild ? kBackupReadBack : _backupReadBackEnabled;
set backupReadBackEnabled(bool on) => _backupReadBackEnabled = on;
bool _backupReadBackEnabled = kBackupReadBack;
// end vertrouwen1 N5

// vertrouwen1 N4 (internal notes,
// "Eén scherm 'Komen mijn meldingen aan?'"): "Melding komt niet?" already
// has the one problem, the test message, a line per day and the phone's
// own steps. New: one fold-out "Alles wat de app nakeek" under the
// problem, with every check of the list (notificationCheck in
// feedback/diagnostics.dart: permission, channel, battery, planned,
// background run) and how old the weather forecast is. Only on that
// screen; reads only what is on the phone. On: small, calm and tested;
// it changes no advice.
const kNotificationChecklist = true;

/// What "Melding komt niet?" reads for [kNotificationChecklist]; tests set
/// it (a release build reads the constant). Off: the screen as before.
bool get notificationChecklistEnabled =>
    kReleaseBuild ? kNotificationChecklist : _notificationChecklistEnabled;
set notificationChecklistEnabled(bool on) =>
    _notificationChecklistEnabled = on;
bool _notificationChecklistEnabled = kNotificationChecklist;
// end vertrouwen1 N4

// advies N7 (internal notes §2; the idea:
// internal notes, N7 "Aannames als
// knopjes bij het eerste advies"): the start asks only how many panels;
// their side, tilt and power per panel are the app's own until changed
// (ui/assumptions_screen.dart). In the first week, under the day's card
// on Today, one small row says so: "De app neemt aan:" with a chip per
// assumption ("Zuid", "35° schuin", "430 W per paneel"); a tap opens
// Settings at "Panelen en batterij", "Klopt" hides the row for good
// ([Settings.askAssumptions], in the backup with the other open asks).
// The timer and the programme are already asked before the first advice
// (timer question card), so they get no chip. Changes no number. On.
const kAssumptionChips = true;

/// What Today and the start read for [kAssumptionChips]; tests set it (a
/// release build reads the constant).
bool get assumptionChipsEnabled =>
    kReleaseBuild ? kAssumptionChips : _assumptionChipsEnabled;
set assumptionChipsEnabled(bool on) => _assumptionChipsEnabled = on;
bool _assumptionChipsEnabled = kAssumptionChips;
// end advies N7

// advies N10 (internal notes §2; the idea:
// internal notes, N10 "Snelle vragen
// bij het advies"): the run's menu "Andere tijd" on a sun plan gets one
// item more, "Kan het nu, of later?". It opens the ordinary explanation
// sheet with up to three answers from the planner's own sun measure
// ([quickAnswersOnSun] in core/also_good.dart): how much sun a start now
// gets next to the planned start, the latest start that is still almost
// as good (the V4 margins), and the best start within 3 hours. Nothing
// new on Today itself; the advice and its numbers stay as they are. On.
const kQuickAnswers = true;

/// What Today reads for [kQuickAnswers]; tests set it (a release build
/// reads the constant).
bool get quickAnswersEnabled =>
    kReleaseBuild ? kQuickAnswers : _quickAnswersEnabled;
set quickAnswersEnabled(bool on) => _quickAnswersEnabled = on;
bool _quickAnswersEnabled = kQuickAnswers;
// end advies N10

// taal N13 (internal notes, N13;
// internal notes §2): on the day of a solar eclipse
// (2 August 2027, 26 January 2028; NASA's elements, core/eclipse.dart)
// the day's card on Today says, in the place of the "Pak vandaag" line,
// roughly when and how much of the sun the moon covers at the user's
// place: "Zonsverduistering 10:00–12:30: de maan bedekt hier tot ongeveer
// 40% van de zon. Je panelen leveren dan minder." Only with panels and
// only where it is noticeable (core/eclipse.dart: at least 20% covered
// with the sun at least 10° high, own choices). Text only: the forecast
// and the plan's numbers do not change. On (small, calm, tested).
const kEclipseLine = true;

/// What Today reads for [kEclipseLine]; tests set it (a release build
/// reads the constant).
bool get eclipseLineEnabled => kReleaseBuild ? kEclipseLine : _eclipseLine;
set eclipseLineEnabled(bool on) => _eclipseLine = on;
bool _eclipseLine = kEclipseLine;
// end taal N13

// taal E6 (internal notes, E6;
// internal notes §2): three explanation cards in plain
// words in "Veelgestelde vragen" (internal notes, nl, en and de; the other
// languages read the English list): how to read the inverter or battery
// app (kW, kWh, kWp, self-consumption, SoC, reserve), how to read the
// meter (1.8.x and 2.8.x, the minus sign), and what a power cut does to
// panels. Each with its source and month. Text only, no network. On
// (small, calm, tested); off, the app's list leaves them out (the help
// pages on the website keep them).
const kExplainCards = true;

/// What the help list reads for [kExplainCards]; tests set it (a release
/// build reads the constant).
bool get explainCardsEnabled =>
    kReleaseBuild ? kExplainCards : _explainCards;
set explainCardsEnabled(bool on) => _explainCards = on;
bool _explainCards = kExplainCards;
// end taal E6

// prijs1 (group "prijs", internal notes §2, items E3, E4
// and E8 of internal notes).
//
// E4: on fixed cheap hours (night/day, HP/HC, Economy 7 …) the plan keeps
// a run kCheapEdgeMargin (core/tariff.dart, own choice: 30 minutes) away
// from the edge of the cheap hours when that costs nothing; a run that
// does not fit with that margin stays where it was, and "Waarom?" says
// so. Off: it changes the advised times; the owner looks first.
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kEdgeMargin = true;

/// What the planner reads for [kEdgeMargin]; tests set it (a release
/// build reads the constant).
bool get cheapEdgeMarginEnabled =>
    kReleaseBuild ? kEdgeMargin : _cheapEdgeMarginEnabled;
set cheapEdgeMarginEnabled(bool on) => _cheapEdgeMarginEnabled = on;
bool _cheapEdgeMarginEnabled = kEdgeMargin;

// E8: under "Je stroomprijs" a button "Nieuwe prijs vanaf een datum"
// (ui/settings/price_change.dart): a new price per kWh (and export pay)
// from a day on, the coming 1 January first. Until that day the app
// counts the price of now, from it the new one; the money of earlier
// years keeps the old price (Settings.ownTariffOn). Only the user's own
// amounts; nothing is fetched. On: small, calm, tested, and wanted before
// 1 January 2027 (internal notes §2).
const kPriceChange = true;

/// What Settings reads for [kPriceChange]; tests set it (a release build
/// reads the constant). Off hides the button; a change already stored
/// still counts.
bool get priceChangeEnabled =>
    kReleaseBuild ? kPriceChange : _priceChangeEnabled;
set priceChangeEnabled(bool on) => _priceChangeEnabled = on;
bool _priceChangeEnabled = kPriceChange;

// E3: in a plan row's "Anders" menu "Speciale uren vandaag…": "liever
// niet tussen … en …" (a request of the supplier or grid company, a red
// Tempo day) or "juist goedkoop tussen … en …" (free hours). Counts for
// today only and is gone tomorrow (Settings.specialWindow); the plan on
// the price reads it, nothing is fetched. Off: it changes the advised
// times on every channel; the owner looks first.
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kSpecialWindow = true;

/// What Today and the planner read for [kSpecialWindow]; tests set it (a
/// release build reads the constant). Off: the menu item is gone and a
/// stored window is not used.
bool get specialWindowEnabled =>
    kReleaseBuild ? kSpecialWindow : _specialWindowEnabled;
set specialWindowEnabled(bool on) => _specialWindowEnabled = on;
bool _specialWindowEnabled = kSpecialWindow;
// end prijs1

// schaduw (werklijst-later-2026-11 §2 and §6, MG proposal 1 in
// internal notes): shade that moves with the season.
// The app keeps the day each shade time was filled in (always, also with
// this switch off, so the day is there when it goes on) and, on, turns
// the time into the sun's place on that day: in other months the shade
// follows the sun (core/pv_system.dart, ShadeSky). The explanation under
// the shade question then says so, and that a tree with or without
// leaves does not follow it. Off: it changes the forecast's numbers on
// roofs with shade, and the obstacle's shape is an own assumption; the
// owner looks first.
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kSeasonalShade = true;

/// What the roof's shade reads for [kSeasonalShade]; tests set it (a
/// release build reads the constant).
bool get seasonalShadeEnabled =>
    kReleaseBuild ? kSeasonalShade : _seasonalShadeEnabled;
set seasonalShadeEnabled(bool on) => _seasonalShadeEnabled = on;
bool _seasonalShadeEnabled = kSeasonalShade;

// E14 with MG proposal 2 (internal notes
// E14; internal notes, proposal 2): "Je omvormer mag
// hooguit … W terugleveren" under the home battery's details, and with
// it one sentence on Today in place of the battery's timing line: "Laat
// je batterij vandaag pas rond 11:00 laden", when charging later keeps
// room for the sun above that limit (core/battery.dart,
// limitChargeStart). The app steers nothing; not every battery app can
// set a start time, and the sentence says so. The planner itself uses
// the limit only with kExportLimitPlan (A-12, point 10 of
// internal notes).
/// On since 29 November 2026 (the owner left the call to the coordinator;
/// reasons in internal notes, "switches na de inventaris").
const kExportLimitBattery = true;

/// What Settings and Today read for [kExportLimitBattery]; tests set it.
bool get exportLimitBatteryEnabled =>
    kReleaseBuild ? kExportLimitBattery : _exportLimitBatteryEnabled;
set exportLimitBatteryEnabled(bool on) => _exportLimitBatteryEnabled = on;
bool _exportLimitBatteryEnabled = kExportLimitBattery;
// end schaduw

// Cluster theta (29 Nov 2026), A-44 (internal notes
// T1 and T2; review 16 B1 and B2).
// T1: a province, state or region of the ten detailed countries in every
// app language (ui/place_picker.dart areaName): after the hand-made
// Dutch, German, French and Danish names, the CLDR subdivision names
// (lib/data/area_names_gen.dart, made by tool/area_names.py; Unicode
// License v3). Off: nearly all those names are "provisional" in CLDR
// (taken in from Wikidata) and no native speaker has read them; the
// owner looks first. Town names themselves are not translated.
// On since 30 November 2026: tested (test/area_names_stress_test.dart).
// Every name of the ten countries in all 23 languages was checked against
// a second source, the title of the area's Wikipedia article in that
// language (tool/area_names_wikipedia.json); the 243 CLDR names that are
// not that title are left out (the English name stays there), among them
// wrong ones ("Hasse" for Hesse, Greek "Κάντον οφ Ζυρίχη").
const kAreaNamesAllLanguages = true;

/// What the place picker reads for [kAreaNamesAllLanguages]; tests set it.
bool get areaNamesAllLanguagesEnabled =>
    kReleaseBuild ? kAreaNamesAllLanguages : _areaNamesAllLanguages;
set areaNamesAllLanguagesEnabled(bool on) => _areaNamesAllLanguages = on;
bool _areaNamesAllLanguages = kAreaNamesAllLanguages;

// T2: "Privacy & bronnen" names GeoNames, REFIT and PVGIS with their
// licence in the app's own language (S.bronnenData), next to the weather
// and price credits; until now only the English licence page did. Off:
// new text in 23 languages, not read by native speakers.
// On since 30 Nov 2026 (open findings round): the owner asked for the
// credits in the user's own language; its tests pass.
const kSourceCreditsOwnLanguage = true;

/// What the privacy screen reads for [kSourceCreditsOwnLanguage]; tests
/// set it.
bool get sourceCreditsOwnLanguageEnabled =>
    kReleaseBuild ? kSourceCreditsOwnLanguage : _sourceCreditsOwnLanguage;
set sourceCreditsOwnLanguageEnabled(bool on) =>
    _sourceCreditsOwnLanguage = on;
bool _sourceCreditsOwnLanguage = kSourceCreditsOwnLanguage;
// end cluster theta

// Cluster gamma (29 Nov 2026): planner and battery. Every switch is off;
// the owner looks first (internal notes, 29 November 2026).

// A-13 (E10, internal notes §3b): one
// house plan. The car's charging window keeps out of the heating of the
// planned heavy runs (washer, dishwasher, dryer) and out of the block of
// a boiler's time switch (0.5 kW or more), so they run one after another, not at
// once (core/flex_load.dart, evAdvice `busy`). Off: it moves the car's
// advised window.
const kOneHousePlan = false;

/// What the car's advice reads for [kOneHousePlan]; tests set it.
bool get oneHousePlanEnabled =>
    kReleaseBuild ? kOneHousePlan : _oneHousePlanEnabled;
set oneHousePlanEnabled(bool on) => _oneHousePlanEnabled = on;
bool _oneHousePlanEnabled = kOneHousePlan;

// A-15 (V9, internal notes): "Klaar
// vóór …" per appliance. The user gives one end time per appliance
// (Settings.readyBy); the plan picks the best start that ends before it
// and says how much sun that costs against the best moment
// (DayPlan.readyByLossKwh). Off: new setting and new advice.
// Tester readyBy/battery (30 Nov 2026): the plan on the price keeps it too
// (core/price_advice.dart, readyByDeadline in core/day_plan.dart): the
// coming end time, timer step counted; a dearer moment or no moment is
// said on the price card (S.klaarVoorPrijsDuurder, S.klaarVoorPrijsPastNiet).
// On since 30 Nov 2026: tested (ready_by_stress_test.dart, ready_by_price_stress_test.dart).
const kReadyBy = true;

/// What Settings and the planner read for [kReadyBy]; tests set it.
bool get readyByEnabled => kReleaseBuild ? kReadyBy : _readyByEnabled;
set readyByEnabled(bool on) => _readyByEnabled = on;
bool _readyByEnabled = kReadyBy;

// A-12 (point 10 of internal notes; decision 3
// of the schaduw group in verwerking-stap3.md): the planner uses the
// feed-in limit (Settings.exportLimitW, the field of kExportLimitBattery).
// Among start times that keep every run, the one that uses clearly more
// sun above the limit wins: that sun is lost otherwise (buildDayPlan
// `exportLimitKw`). Off: it changes advised times.
// On since 30 Nov 2026: tested (export_limit_plan_stress_test.dart, gamma_year_stress_test.dart).
const kExportLimitPlan = true;

/// What the planner reads for [kExportLimitPlan]; tests set it.
bool get exportLimitPlanEnabled =>
    kReleaseBuild ? kExportLimitPlan : _exportLimitPlanEnabled;
set exportLimitPlanEnabled(bool on) => _exportLimitPlanEnabled = on;
bool _exportLimitPlanEnabled = kExportLimitPlan;

// A-14 (N24, internal notes; point
// 3b of internal notes): an own power limit in
// kW (a fuse or an agreed power), entered by the user
// (Settings.powerLimitKw). The car then waits for the heavy runs as with
// [kOneHousePlan], and Today warns when planned runs and the car still
// come above the limit together (core/power_limit.dart). No country rule
// and no tariff: the user's own number only. Off: new setting and line.
// On since 30 Nov 2026: tested (own_power_limit_stress_test.dart, gamma_year_stress_test.dart).
const kOwnPowerLimit = true;

/// What Settings, the car's advice and Today read for [kOwnPowerLimit].
bool get ownPowerLimitEnabled =>
    kReleaseBuild ? kOwnPowerLimit : _ownPowerLimitEnabled;
set ownPowerLimitEnabled(bool on) => _ownPowerLimitEnabled = on;
bool _ownPowerLimitEnabled = kOwnPowerLimit;

// Review (Dec 2026): in Italy the helper of the own limit field adds that
// most homes have 3 kW "potenza impegnata" and that the meter allows at
// least 10% more. Source: ARERA, "Cosa è la potenza impegnata?" (Atlante
// per il consumatore, read 4 December 2026,
// https://www.arera.it/atlante-per-il-consumatore/elettricita/il-contratto/potenza-impegnata/cosa-e-la-potenza-impegnata):
// "Per la maggior parte delle abitazioni, la potenza impegnata è di 3 kW";
// the available power "corrisponde alla potenza impegnata aumentata almeno
// del 10%". Off: a new hint, not yet seen by testers.
// Aan sinds 5 december 2026 (productbesluit).
const kItalyLimitHint = true;

/// What Settings reads for [kItalyLimitHint].
bool get italyLimitHintEnabled =>
    kReleaseBuild ? kItalyLimitHint : _italyLimitHintEnabled;
set italyLimitHintEnabled(bool on) => _italyLimitHintEnabled = on;
bool _italyLimitHintEnabled = kItalyLimitHint;

// A-17 (B1 in internal notes; E13 in
// internal notes): one advice sentence for
// a home battery of known size with cheap night hours: tomorrow little
// sun, so charge in the cheap hours, a range in kWh; or tomorrow enough
// sun, so no need to charge from the grid tonight. Always with a range
// and "geschat zonder koppeling" (core/battery_grid_advice.dart). The
// app steers nothing. Off: new battery advice.
// On since 30 Nov 2026: tested (battery_grid_advice_stress_test.dart, gamma_year_stress_test.dart).
const kBatteryGridAdvice = true;

// Review (Dec 2026, battery advice): with a dynamic contract (hourly
// prices) A-17 gives no advice; with this on, Today says why
// (S.accuNetDynamisch). Off: new sentence, not yet reviewed.
// Aan sinds 5 december 2026 (productbesluit).
const kBatteryGridDynamicNote = true;

/// What Today reads for [kBatteryGridDynamicNote]; tests set it.
bool get batteryGridDynamicNoteEnabled => kReleaseBuild
    ? kBatteryGridDynamicNote
    : _batteryGridDynamicNoteEnabled;
set batteryGridDynamicNoteEnabled(bool on) =>
    _batteryGridDynamicNoteEnabled = on;
bool _batteryGridDynamicNoteEnabled = kBatteryGridDynamicNote;

/// What Today reads for [kBatteryGridAdvice]; tests set it.
bool get batteryGridAdviceEnabled =>
    kReleaseBuild ? kBatteryGridAdvice : _batteryGridAdviceEnabled;
set batteryGridAdviceEnabled(bool on) => _batteryGridAdviceEnabled = on;
bool _batteryGridAdviceEnabled = kBatteryGridAdvice;

// A-18, B5 (internal notes): the battery's round-trip
// loss half on charging, half on discharging (each the square root of
// the round trip), instead of the whole loss on the way in. Off: it
// changes the battery's numbers; the owner decides (C-21).
// Tester gamma (30 Nov 2026): kept off. The sums hold (battery_split_
// efficiency_stress_test.dart), but eight settled battery tests and the
// golden today_home_battery change, and texts read the sun's kWh before
// the charging loss ("De zon laadt hem met ongeveer 9,5 kWh" for a full
// 9 kWh battery): needs its own pass over the battery texts first.
// Tester readyBy/battery (30 Nov 2026): that pass is done. The texts say
// what goes into the battery (BatteryDay.storedFromSunKwh, after the
// loss on the way in) and what comes out ("geeft je batterij … voor de
// avond"); the source line says the 89 % counts from the sun, with a part
// lost each way.
// On since 30 Nov 2026: tested (battery_split_efficiency_stress_test.dart, battery_texts_split_stress_test.dart).
const kBatterySplitEfficiency = true;

/// What the battery estimate reads for [kBatterySplitEfficiency].
bool get batterySplitEfficiencyEnabled => kReleaseBuild
    ? kBatterySplitEfficiency
    : _batterySplitEfficiencyEnabled;
set batterySplitEfficiencyEnabled(bool on) =>
    _batterySplitEfficiencyEnabled = on;
bool _batterySplitEfficiencyEnabled = kBatterySplitEfficiency;

// A-20 (R14 in internal notes): "Past je contract bij
// je?" also with one price all day and with hourly prices
// (core/contract_check.dart). Off: new advice.
// On since 30 Nov 2026: tested (contract_check_all_stress_test.dart).
const kContractCheckAll = true;

/// What the contract check reads for [kContractCheckAll]; tests set it.
bool get contractCheckAllEnabled =>
    kReleaseBuild ? kContractCheckAll : _contractCheckAllEnabled;
set contractCheckAllEnabled(bool on) => _contractCheckAllEnabled = on;
bool _contractCheckAllEnabled = kContractCheckAll;

// Review (contract check, big loads): the card names a home battery and a
// heat pump too, like the car (S.contractCheckGroot): their hours are not
// logged, so they are not in the sum and the verdict covers only the
// washing machine, dishwasher and dryer. Off: new text on the card.
// Aan sinds 5 december 2026 (productbesluit).
const kContractCheckBigLoads = true;

/// What the contract card reads for [kContractCheckBigLoads]; tests set it.
bool get contractCheckBigLoadsEnabled =>
    kReleaseBuild ? kContractCheckBigLoads : _contractCheckBigLoadsEnabled;
set contractCheckBigLoadsEnabled(bool on) =>
    _contractCheckBigLoadsEnabled = on;
bool _contractCheckBigLoadsEnabled = kContractCheckBigLoads;
// end cluster gamma

// Cluster epsilon (29 Nov 2026): Today and Settings features (A-25,
// A-23), each behind its own switch; all on since 30 Nov 2026 (tester,
// internal notes). Decision: "switches na de inventaris" (29 Nov), C-22.

// E19 (internal notes): "Contract loopt
// tot" in Settings → Stroom en prijs (Settings.contractEnd, optional),
// and about six weeks before that day one calm card in Today's box with
// the things to look over (cheap hours, export, fixed or dynamic). No
// suppliers, no links; "Begrepen" closes it for that end date
// (ui/today/contract_end_card.dart). Off: new setting and card.
// On since 30 November 2026: tested
// (test/contract_end_card_stress_test.dart). "Begrepen" keeps the
// last four end dates, so two houses do not bring back each other's card.
const kContractEndCard = true;

/// What Settings and Today read for [kContractEndCard]; tests set it.
bool get contractEndCardEnabled =>
    kReleaseBuild ? kContractEndCard : _contractEndCardEnabled;
set contractEndCardEnabled(bool on) => _contractEndCardEnabled = on;
bool _contractEndCardEnabled = kContractEndCard;

// V15 (internal notes): the share
// button in the day's card opens a small choice: "Deel met huisgenoot"
// as before, or "Tijden kopiëren voor slimme stekker": the day's runs as
// plain text with clock times ("Wasmachine: aan 12:15, uit 14:05"; the
// car "Auto laden: 11:00–15:00"), copied to paste into a plug or car
// app (ui/share_text.dart, buildPlugText). Nothing is linked or sent.
// Off: the share button shares at once, as before.
// On since 30 November 2026: tested (test/plug_text_stress_test.dart).
// The line is the shared text's "start ..., klaar rond ..." (no "uit":
// the finish is an estimate, a plug switched off then could cut a
// program); exactly the times of Today's rows, also on the Morgen tab
// and for the cheap hours' rows; no time where a row says "Zet hem nu
// aan".
const kPlugText = true;

/// What Today reads for [kPlugText]; tests set it.
bool get plugTextEnabled => kReleaseBuild ? kPlugText : _plugTextEnabled;
set plugTextEnabled(bool on) => _plugTextEnabled = on;
bool _plugTextEnabled = kPlugText;

// N16 (internal notes): one note
// line per machine ("programma Eco 40 kiezen"), typed under Settings →
// Apparaten (Settings.machineNotes) and shown in "Bij de machine"
// (ui/machine_screen.dart), not on Today. In the file and the backup
// (settings_v1). Text only; no photo. Off: new setting and line.
// On since 30 November 2026: tested (test/machine_notes_stress_test.dart);
// a note on an own appliance follows it in a housemate take-over.
const kMachineNotes = true;

/// What Settings and "Bij de machine" read for [kMachineNotes].
bool get machineNotesEnabled =>
    kReleaseBuild ? kMachineNotes : _machineNotesEnabled;
set machineNotesEnabled(bool on) => _machineNotesEnabled = on;
bool _machineNotesEnabled = kMachineNotes;

// E20 (internal notes): "Jouw systeem"
// under Settings → Panelen en batterij: the installer, the day the
// system was placed and the warranty's end, all optional and typed by
// the user (Settings.yourSystem), in the file and the backup. No
// reminder on Today (the research's optional warranty note is left for
// later). Off: new setting.
// On since 30 November 2026: tested (test/system_card_stress_test.dart).
const kSystemCard = true;

/// What Settings reads for [kSystemCard]; tests set it.
bool get systemCardEnabled =>
    kReleaseBuild ? kSystemCard : _systemCardEnabled;
set systemCardEnabled(bool on) => _systemCardEnabled = on;
bool _systemCardEnabled = kSystemCard;

// A-23 (internal notes, "Rekenregels bijwerken"): "De rekenregels
// zijn openbaar" only under the sheets whose maths is in the public
// package (app/tool/export_rekenregels.sh: the sun model and the
// planner's own sun; `Why.inPackage`), not under prices, money or the
// battery. Off: the link stands under every sheet, as before.
// On since 30 November 2026: tested
// (test/rekenregels_scoped_stress_test.dart); "bewaar de was voor ..."
// (core/week_ahead.dart, not in the package) has no link.
const kRekenregelsScoped = true;

/// What the explanation sheet reads for [kRekenregelsScoped].
bool get rekenregelsScopedEnabled =>
    kReleaseBuild ? kRekenregelsScoped : _rekenregelsScopedEnabled;
set rekenregelsScopedEnabled(bool on) => _rekenregelsScopedEnabled = on;
bool _rekenregelsScopedEnabled = kRekenregelsScoped;
// end cluster epsilon

// Cluster A-33 MeteoSwiss (30 November 2026): MeteoSwiss's ICON-CH1
// (1 km) and ICON-CH2 (2.1 km) in the v3 packs of the Alps
// (weer/icon_ch.py, workflow switch ICON_CH, OFF). CC BY 4.0; its terms
// ask for "Source: MeteoSwiss" and no look of endorsement
// (internal notes). On: a v3 point
// with source flag 64 (FineSource.meteoSwiss) names MeteoSwiss on Today
// and in its credit, and the licence page and "Privacy en bronnen" carry
// the credit. Off: the app ignores flag 64 (it still reads the point's
// hours, as every older version does). So the workflow switch ICON_CH
// goes on only once an app with this switch on is out.
// Aan sinds 5 december 2026 (productbesluit).
const kMeteoSwissWeather = true;

/// What the weather credits read for [kMeteoSwissWeather]; tests set it.
bool get meteoSwissWeatherEnabled =>
    kReleaseBuild ? kMeteoSwissWeather : _meteoSwissWeatherEnabled;
set meteoSwissWeatherEnabled(bool on) => _meteoSwissWeatherEnabled = on;
bool _meteoSwissWeatherEnabled = kMeteoSwissWeather;
// end cluster A-33 MeteoSwiss
// Open findings (30 Nov 2026): the points of honderd perspectieven that
// were still "open" (internal notes
// verwerking-stap4.md). Each new feature is off; the owner looks first.

// P016-0: "Instellingen" as the last item under "Meer" at the foot of
// Today, next to the gear at the top right, which a left thumb hardly
// reaches. Off: new menu item.
// Aan sinds 5 december 2026 (productbesluit).
const kSettingsInMore = true;

/// What Today reads for [kSettingsInMore]; tests set it.
bool get settingsInMoreEnabled =>
    kReleaseBuild ? kSettingsInMore : _settingsInMoreEnabled;
set settingsInMoreEnabled(bool on) => _settingsInMoreEnabled = on;
bool _settingsInMoreEnabled = kSettingsInMore;

// P028-3: the banner "Je telefoon staat in een andere tijdzone" gets a
// second button, "Ik ben een paar dagen weg…" (the away pause: plan,
// messages and widget rest), not only "Meld toch". Nothing about the
// place leaves the phone. Off: new button.
// Aan sinds 5 december 2026 (productbesluit).
const kAwayFromZone = true;

/// What Today reads for [kAwayFromZone]; tests set it.
bool get awayFromZoneEnabled =>
    kReleaseBuild ? kAwayFromZone : _awayFromZoneEnabled;
set awayFromZoneEnabled(bool on) => _awayFromZoneEnabled = on;
bool _awayFromZoneEnabled = kAwayFromZone;

// P036-4: "Je besparing" keeps a card for the month that just ended
// ("Oktober op eigen zon"), right after "Deze maand", from the 70-day log (no new
// storage). On the 1st the old month no longer vanishes from the
// overview. Off: new card.
// Aan sinds 5 december 2026 (productbesluit).
const kLastMonthOverview = true;

/// What "Je besparing" reads for [kLastMonthOverview]; tests set it.
bool get lastMonthOverviewEnabled =>
    kReleaseBuild ? kLastMonthOverview : _lastMonthOverviewEnabled;
set lastMonthOverviewEnabled(bool on) => _lastMonthOverviewEnabled = on;
bool _lastMonthOverviewEnabled = kLastMonthOverview;
/// Batch 2 (cooling): a heat pump or air conditioner that cools on hot
/// days also takes power off the daytime sun ([coolingTempShare],
/// Settings.heatingLoadKwFor), not only one that heats. Off: as before,
/// nothing above [kHeatingLimitC].
/// Aan sinds 5 december 2026 (productbesluit).
const kCoolingLoad = true;

/// What the planner reads for [kCoolingLoad]; tests set it.
bool get coolingLoadEnabled => kReleaseBuild ? kCoolingLoad : _coolingLoad;
set coolingLoadEnabled(bool on) => _coolingLoad = on;
bool _coolingLoad = kCoolingLoad;
// Review (meldingen): someone who only reads the messages (lock screen,
// watch, widget) never taps them, and after [kAutoQuietAfter] of them the
// messages stopped by themselves. On: the messages go quiet only after
// twice as many untapped ones (10 instead of 5). Off: 5, as before.
const kAutoQuietLonger = false;

/// What the scheduler reads for [kAutoQuietLonger]; tests set it.
bool get autoQuietLongerEnabled =>
    kReleaseBuild ? kAutoQuietLonger : _autoQuietLongerEnabled;
set autoQuietLongerEnabled(bool on) => _autoQuietLongerEnabled = on;
bool _autoQuietLongerEnabled = kAutoQuietLonger;

// Review (meldingen): the day's messages are public on the lock screen
// (review 7, fix 18), also where the phone hides sensitive contents, so a
// locked phone shows when appliances run. On: they follow the system's
// choice (private: the contents hidden when the phone hides them). Off:
// public, as before.
// Aan sinds 5 december 2026 (productbesluit).
const kLockScreenPrivate = true;

/// What the messages read for [kLockScreenPrivate]; tests set it.
bool get lockScreenPrivateEnabled =>
    kReleaseBuild ? kLockScreenPrivate : _lockScreenPrivateEnabled;
set lockScreenPrivateEnabled(bool on) => _lockScreenPrivateEnabled = on;
bool _lockScreenPrivateEnabled = kLockScreenPrivate;

// Review (seasons and clocks): in Great Britain some Economy 7 meters stay
// on GMT all year. With this on, own cheap hours get a switch "my meter
// stays on GMT": in British Summer Time the hours then start an hour later
// by the clock (gov.uk: forward "at 1am on the last Sunday in March", back
// "at 2am on the last Sunday in October"). Off: only the note, as before.
// Aan sinds 5 december 2026 (productbesluit).
const kMeterOnGmt = true;

/// What the contract fields read for [kMeterOnGmt]; tests set it.
bool get meterOnGmtEnabled => kReleaseBuild ? kMeterOnGmt : _meterOnGmtEnabled;
set meterOnGmtEnabled(bool on) => _meterOnGmtEnabled = on;
bool _meterOnGmtEnabled = kMeterOnGmt;
// end open findings

// Review 2026-12 (EV charging): the car's kW per ampere at the country's
// charging voltage (core/flex_load.dart, evVoltsPerPhase): 240 V in the
// US instead of 230 V. Off: everywhere 230 V, as before.
// Aan sinds 5 december 2026 (productbesluit).
const kGridVoltsByCountry = true;

/// What the car's advice reads for [kGridVoltsByCountry].
bool get gridVoltsByCountryEnabled =>
    kReleaseBuild ? kGridVoltsByCountry : _gridVoltsByCountryEnabled;
set gridVoltsByCountryEnabled(bool on) => _gridVoltsByCountryEnabled = on;
bool _gridVoltsByCountryEnabled = kGridVoltsByCountry;
// Review (offline and robustness): fixed outage windows, such as a load
// shedding schedule. The owner enters the daily slots of the published
// schedule by hand ([OutageWindows], core/outage_windows.dart); no run
// on the plan may touch one. The app still does not notice an outage
// itself. "Thuis en weg" has a row for it ([Settings.outages]); without
// hours filled in nothing changes.
// Aan sinds 26 december 2026 (productbesluit).
const kOutageWindows = true;

/// What the planner reads for [kOutageWindows]; tests set it.
bool get outageWindowsEnabled =>
    kReleaseBuild ? kOutageWindows : _outageWindowsEnabled;
set outageWindowsEnabled(bool on) => _outageWindowsEnabled = on;
bool _outageWindowsEnabled = kOutageWindows;

// Review (stroomprijzen): own cheap hours of their own for the weekend
// ([Contract.weekendBlocks]), for contracts whose weekend is only partly
// cheap; before, the weekend could only be cheap all day. The contract
// screen asks for them under the own hours ("Andere goedkope uren in het
// weekend", the same rows as the week's). Off: the weekend follows the
// week's hours, and the screen does not ask.
// On since 7 Dec 2026: tested (weekend_season_blocks_ui_test.dart, weekend_blocks_test.dart).
const kWeekendBlocks = true;

/// What the schedule reads for [kWeekendBlocks]; tests set it.
bool get weekendBlocksEnabled =>
    kReleaseBuild ? kWeekendBlocks : _weekendBlocksEnabled;
set weekendBlocksEnabled(bool on) => _weekendBlocksEnabled = on;
bool _weekendBlocksEnabled = kWeekendBlocks;
// Review (round 3, tariffs): own cheap hours that differ by season
// ([Contract.seasonBlocks] in [Contract.seasonMonths]), for contracts with
// summer and winter hours. The contract screen asks for them under the
// own hours: the months and their hours ("Andere goedkope uren in de
// zomer of de winter"). Off: the week's hours hold all year, and the
// screen does not ask.
// On since 7 Dec 2026: tested (weekend_season_blocks_ui_test.dart, season_blocks_test.dart).
const kSeasonBlocks = true;

/// What the schedule reads for [kSeasonBlocks]; tests set it.
bool get seasonBlocksEnabled =>
    kReleaseBuild ? kSeasonBlocks : _seasonBlocksEnabled;
set seasonBlocksEnabled(bool on) => _seasonBlocksEnabled = on;
bool _seasonBlocksEnabled = kSeasonBlocks;
// Review (prices, 2026-12): a tap on the price strip shows that hour:
// its time, its rank and, with the own price formula, its price per kWh.
// Without the formula still no amount (the app never shows the bare
// exchange price). Off: the strip only ranks, as before.
// Aan sinds 5 december 2026 (productbesluit).
const kPriceStripHourTap = true;

/// What the price strip reads for [kPriceStripHourTap]; tests set it.
bool get priceStripHourTapEnabled =>
    kReleaseBuild ? kPriceStripHourTap : _priceStripHourTapEnabled;
set priceStripHourTapEnabled(bool on) => _priceStripHourTapEnabled = on;
bool _priceStripHourTapEnabled = kPriceStripHourTap;

/// Review area "Apparaten en timers": the heavy part of an own appliance
/// ("mostly at the start") lasts as long as the user says (15 minutes up
/// to the whole run, in quarters) instead of a fixed 15 minutes
/// (data/settings.dart [CustomAppliance.heavyMinutes]). Off until tested.
/// Aan sinds 5 december 2026 (productbesluit).
const kCustomHeavyMinutes = true;

/// What the app reads for [kCustomHeavyMinutes]; tests set it to true.
bool get customHeavyMinutesEnabled =>
    kReleaseBuild ? kCustomHeavyMinutes : _customHeavyMinutesEnabled;
set customHeavyMinutesEnabled(bool on) => _customHeavyMinutesEnabled = on;
bool _customHeavyMinutesEnabled = kCustomHeavyMinutes;
// contrast1 (review batch "Onboarding en instellingen", 4 December 2026):
// an own switch "Meer contrast" in Settings -> "Taal en weergave". The app
// already follows the phone's high-contrast setting (main.dart,
// highContrastTheme); this switch gives the same theme to someone whose
// phone has no such setting, or who wants it only here. The choice stays
// on this phone (data/high_contrast.dart). Off: a new row in Settings,
// which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kOwnHighContrast = true;

/// What Settings and the app theme read for [kOwnHighContrast]; tests set
/// it (a release build reads the constant). Off hides the switch, and the
/// theme follows only the phone, even for a phone that had switched it on.
bool get ownHighContrastEnabled =>
    kReleaseBuild ? kOwnHighContrast : _ownHighContrastEnabled;
set ownHighContrastEnabled(bool on) => _ownHighContrastEnabled = on;
bool _ownHighContrastEnabled = kOwnHighContrast;
// end contrast1
// Accessibility review (2026-12): text spacing for readers who need it
// (dyslexia, low vision): the spacing of WCAG 1.4.12 in every text style,
// letters 0.12 em and lines 1.5 apart. Off: the theme's own spacing.
const kWideTextSpacing = false;

/// What the theme reads for [kWideTextSpacing]; tests set it.
bool get wideTextSpacingEnabled =>
    kReleaseBuild ? kWideTextSpacing : _wideTextSpacingEnabled;
set wideTextSpacingEnabled(bool on) => _wideTextSpacingEnabled = on;
bool _wideTextSpacingEnabled = kWideTextSpacing;
// Battery review (2026-12): a card on Today, once, when Android limits the
// app's battery use, before a message is missed (the help stood only in
// "Melding gemist?" and "Melding komt niet?"). "Oplossen" opens the
// phone's battery page for the app. No REQUEST_IGNORE_BATTERY_OPTIMIZATIONS:
// Google Play allows that permission only for a few kinds of app. Off: a
// new card on Today, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kBatteryAdviceCard = true;

/// What Today reads for [kBatteryAdviceCard]; tests set it.
bool get batteryAdviceCardEnabled =>
    kReleaseBuild ? kBatteryAdviceCard : _batteryAdviceCardEnabled;
set batteryAdviceCardEnabled(bool on) => _batteryAdviceCardEnabled = on;
bool _batteryAdviceCardEnabled = kBatteryAdviceCard;
// Review (explanation and trust): the home battery's round trip is one
// manufacturer's figure (kBatteryRoundTrip, 89 %) for every battery. On:
// "Meer details" of the home battery gets a stepper for the user's own
// round trip (from the datasheet), which the estimate then uses. Off: a
// new setting, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kOwnBatteryRoundTrip = true;

/// What the battery settings and the estimate read for
/// [kOwnBatteryRoundTrip]; tests set it.
bool get ownBatteryRoundTripEnabled =>
    kReleaseBuild ? kOwnBatteryRoundTrip : _ownBatteryRoundTripEnabled;
set ownBatteryRoundTripEnabled(bool on) => _ownBatteryRoundTripEnabled = on;
bool _ownBatteryRoundTripEnabled = kOwnBatteryRoundTrip;
// Review (car): the lowest charging current was always 6 A (IEC 61851),
// but some cars only start at 8-10 A. On: Settings asks "Vanaf welke
// stroom laadt je auto?" (6, 8 or 10 A), and the sun window and slow
// charging use it. Off: a new setting, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kOwnEvMinAmps = true;

/// What Settings and the car's advice read for [kOwnEvMinAmps]; tests
/// set it.
bool get ownEvMinAmpsEnabled =>
    kReleaseBuild ? kOwnEvMinAmps : _ownEvMinAmpsEnabled;
set ownEvMinAmpsEnabled(bool on) => _ownEvMinAmpsEnabled = on;
bool _ownEvMinAmpsEnabled = kOwnEvMinAmps;
// Review (explanation and trust): the forecast temperatures (Today's
// "Up to 21 °C" and the week strip) were always in °C. On: for a place in
// the United States they show in °F (°F = °C × 9/5 + 32). Off: a new way
// of showing, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kFahrenheitInUs = true;

/// What Today and the week strip read for [kFahrenheitInUs]; tests set it.
bool get fahrenheitInUsEnabled =>
    kReleaseBuild ? kFahrenheitInUs : _fahrenheitInUsEnabled;
set fahrenheitInUsEnabled(bool on) => _fahrenheitInUsEnabled = on;
bool _fahrenheitInUsEnabled = kFahrenheitInUs;
// Review (onboarding and settings): the boiler question knew only an
// electric and a heat-pump water heater. On: Settings also offers a solar
// water heater whose electric element tops it up (BoilerKind.solarElectric):
// the element gets a shorter sun window than a plain electric boiler. Off:
// a new setting, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kSolarBoiler = true;

/// What Settings reads for [kSolarBoiler]; tests set it.
bool get solarBoilerEnabled =>
    kReleaseBuild ? kSolarBoiler : _solarBoilerEnabled;
set solarBoilerEnabled(bool on) => _solarBoilerEnabled = on;
bool _solarBoilerEnabled = kSolarBoiler;

// Review (sun forecast, PV model): the ground in front of the panels
// reflected a fixed 20% (grass). On: a system can carry its own ground
// albedo ([PvSystem.groundAlbedo], e.g. [kAlbedoFreshSnow] for snow or a
// light roof), which matters most for steep and balcony panels. Off: a new
// model input, which the owner sees first; no settings screen yet.
const kGroundAlbedoChoice = false;

/// What the PV model reads for [kGroundAlbedoChoice]; tests set it.
bool get groundAlbedoChoiceEnabled =>
    kReleaseBuild ? kGroundAlbedoChoice : _groundAlbedoChoiceEnabled;
set groundAlbedoChoiceEnabled(bool on) => _groundAlbedoChoiceEnabled = on;
bool _groundAlbedoChoiceEnabled = kGroundAlbedoChoice;
// Review (PV model, heat): the cell temperature uses one heat model
// (Faiman, u0 25, u1 6.84, open rack) with roof wind at 0.6 of the 10 m
// wind, for roof and balcony alike. On: a plane may say how it is mounted
// ([RoofPlane.mount]); a mounted plane then takes PVsyst's heat-loss
// factors for that mounting (free-standing 29, semi-integrated 20,
// insulated 15 W/m2K, no wind term; pvlib.temperature.pvsyst_cell docs).
// Off: a new model input, which the owner sees first; no settings screen.
const kPanelMountChoice = false;

/// What the PV model reads for [kPanelMountChoice]; tests set it.
bool get panelMountChoiceEnabled =>
    kReleaseBuild ? kPanelMountChoice : _panelMountChoiceEnabled;
set panelMountChoiceEnabled(bool on) => _panelMountChoiceEnabled = on;
bool _panelMountChoiceEnabled = kPanelMountChoice;
// Review (car charging): "Hoeveel laad je meestal?" offers fixed kWh
// chips only; Settings keeps any value from 1 to 200. On: an "other
// amount" chip opens a number field, so a 15, 45 or 100 kWh battery fits.
// Off: a new way of asking, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kEvKwhFreeInput = true;

/// What the car's kWh question reads for [kEvKwhFreeInput]; tests set it.
bool get evKwhFreeInputEnabled =>
    kReleaseBuild ? kEvKwhFreeInput : _evKwhFreeInputEnabled;
set evKwhFreeInputEnabled(bool on) => _evKwhFreeInputEnabled = on;
bool _evKwhFreeInputEnabled = kEvKwhFreeInput;
// Review (messages and background tasks): a forced stop in Android's app
// settings cancels every task and message set until the app is opened
// again (background/ahead.dart), and nothing told the user. On: the
// check that blames battery saving for a missed message also names a
// forced stop. Off: a new text, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kForceStopHint = true;

/// What "Melding komt niet?" reads for [kForceStopHint]; tests set it.
bool get forceStopHintEnabled =>
    kReleaseBuild ? kForceStopHint : _forceStopHintEnabled;
set forceStopHintEnabled(bool on) => _forceStopHintEnabled = on;
bool _forceStopHintEnabled = kForceStopHint;

// Review (notifications, round 3): hand-started runs and the dryer only
// start between 07:00 and 22:00 ([kAwakeFromHour], [kAwakeUntilHour]). On:
// those hours can be set in "Thuis en weg" ([Settings.awakeFromHour],
// [setAwakeHours]), for shift workers, a late rhythm or cheap hours after
// 22:00. Off: a new setting, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kOwnAwakeHours = true;

/// What core/quiet_hours.dart reads for [kOwnAwakeHours]; tests set it.
bool get ownAwakeHoursEnabled =>
    kReleaseBuild ? kOwnAwakeHours : _ownAwakeHoursEnabled;
set ownAwakeHoursEnabled(bool on) => _ownAwakeHoursEnabled = on;
bool _ownAwakeHoursEnabled = kOwnAwakeHours;

// Review (widget, round 3): a car set up in the app (the long, flexible
// load of core/flex_load.dart) gets its charging window on the widget's
// extra line where nothing else stands there ("Auto: laden kan van 11:00
// tot 15:00."), the same sum as the morning message's car line
// ([kMorningCarLine]). Off: a new widget text, which the owner sees first.
// Aan sinds 5 december 2026 (productbesluit).
const kWidgetCarLine = true;

/// What the widget reads for [kWidgetCarLine]; tests set it.
bool get widgetCarLineEnabled =>
    kReleaseBuild ? kWidgetCarLine : _widgetCarLineEnabled;
set widgetCarLineEnabled(bool on) => _widgetCarLineEnabled = on;
bool _widgetCarLineEnabled = kWidgetCarLine;
// Review (seasons and time zones): quiet hours start and end on a whole
// hour only, while the plan looks every quarter hour. On: the two
// dropdowns of "Niet plannen als je slaapt" also offer the half hour
// (22:30, 19:30), stored as minutes beside the hour. Off: a changed
// control, which the owner sees first.
const kQuietHalfHours = false;

/// What Settings reads for [kQuietHalfHours]; tests set it.
bool get quietHalfHoursEnabled =>
    kReleaseBuild ? kQuietHalfHours : _quietHalfHoursEnabled;
set quietHalfHoursEnabled(bool on) => _quietHalfHoursEnabled = on;
bool _quietHalfHoursEnabled = kQuietHalfHours;

// Review (seasons and time zones): one quiet block only, so a midday rest
// (Mittagsruhe, riposo, mesimeri: DE, IT, GR) and the night cannot both
// be kept free. On: a second block beside the first, with its own switch
// and hours ([QuietHours.also]). Off: a new setting, which the owner sees
// first.
// Aan sinds 5 december 2026 (productbesluit).
const kSecondQuietBlock = true;

/// What Settings reads for [kSecondQuietBlock]; tests set it.
bool get secondQuietBlockEnabled =>
    kReleaseBuild ? kSecondQuietBlock : _secondQuietBlockEnabled;
set secondQuietBlockEnabled(bool on) => _secondQuietBlockEnabled = on;
bool _secondQuietBlockEnabled = kSecondQuietBlock;

/// Energinet's day-ahead prices (Energi Data Service, datasets
/// "Day-Ahead Prices" and "Elspot Prices"): the ONE switch for every use
/// of them in the app.
///
/// 24 December 2026: Energinet wrote (case EDSC0001029) that its dataset
/// "Day-Ahead Prices" is on the list of datasets excluded from its open
/// licence: no commercial use without a licence. Its terms page says so
/// too ("The Creative Commons CC BY 4.0 license does not apply to the
/// datasets listed below": Day-Ahead Prices, Elspot Prices, ...;
/// internal notes). Product
/// decision: the price estimate must be legally sound (24 December 2026).
///
/// OFF: no hourly prices for the zones [kEnerginetZones] (Germany,
/// Luxembourg, Denmark and the towns in Norway and Sweden), no
/// German-price notice ([kGermanPriceProxy], NL, BE, AT, CH, CZ, and
/// Germany's own), and no estimate built from them ([kPriceEstimate]:
/// NL, BE). The app does not even ask the CDN for those files
/// ([fetchDayPrices]). Users there plan with their own tariff, their
/// cheap hours or one price, and the contract question says honestly why
/// hourly prices are gone ([Strings.contractUurGestopt]). Grid tariffs
/// (DatahubPricelist) are not on Energinet's excluded list and stay.
///
/// Turn on again only with a licensed source for these prices, written
/// down in internal notes first.
const kEnerginetPrices = false;

/// The price zones whose files came from Energinet's day-ahead prices
/// ([kEnerginetPrices]); our own estimates (NL, BE) were made from them
/// too ([PriceZone.energinetBased]).
const kEnerginetZones = {'DE', 'DK1', 'DK2', 'NO2', 'SE3', 'SE4'};

/// What the app reads for [kEnerginetPrices]; tests set it
/// (test/flutter_test_config.dart turns it on for the tests of the price
/// logic; test/energinet_uit_test.dart tests the release state).
bool get energinetPricesEnabled =>
    kReleaseBuild ? kEnerginetPrices : _energinetPricesEnabled;
set energinetPricesEnabled(bool on) => _energinetPricesEnabled = on;
bool _energinetPricesEnabled = kEnerginetPrices;

// Product decision of 5 December 2026 (internal notes): in the
// Netherlands and Belgium the German (DE-LU) day-ahead price of Energi
// Data Service (COMMERCIEEL OK, internal notes) as an honest proxy
// signal. When it has hours below zero today or tomorrow, Today's one box
// says so once ("In Duitsland is de stroomprijs morgen 13:00–15:00
// negatief. In Nederland is dat dan meestal ook zo."), with the source
// line and, for a dynamic contract, the advice and the cheapest German
// hours, labelled as such (data/german_proxy.dart). The backtest behind
// "meestal": internal notes, "Duitse prijs als signaal voor NL en
// BE". On (product decision). Since 24 December 2026 it works only with
// [kEnerginetPrices] (off): the German file is Energinet's price.
const kGermanPriceProxy = true;

/// What Today reads for [kGermanPriceProxy]; tests set it (a release
/// build reads the constant).
bool get germanPriceProxyEnabled =>
    kReleaseBuild ? kGermanPriceProxy : _germanPriceProxyEnabled;
set germanPriceProxyEnabled(bool on) => _germanPriceProxyEnabled = on;
bool _germanPriceProxyEnabled = kGermanPriceProxy;

// The same notice for a fixed price or net metering ("Je hoeft niets te
// doen"). Off: for those contracts the phone would fetch the German
// price file, and the privacy statement says the price file is fetched
// only with "Ik heb een dynamisch contract" (internal notes,
// "Stroomprijzen"). Turn on only after that text (all languages, a new
// version via tool/juridisch_versie.py) says so.
const kGermanPriceProxyAllContracts = false;

/// What Today reads for [kGermanPriceProxyAllContracts]; tests set it.
bool get germanPriceProxyAllContractsEnabled => kReleaseBuild
    ? kGermanPriceProxyAllContracts
    : _germanPriceProxyAllContractsEnabled;
set germanPriceProxyAllContractsEnabled(bool on) =>
    _germanPriceProxyAllContractsEnabled = on;
bool _germanPriceProxyAllContractsEnabled = kGermanPriceProxyAllContracts;

// The same German-price notice in Austria, Switzerland and Czechia, for a
// dynamic contract only, with weaker words ("kan ook negatief worden", the
// own price app first) and no cheapest hours: when Germany was below
// zero, these countries were too in about half the hours (own backtest,
// internal notes, point 13). On (owner request of 5 December 2026).
const kGermanPriceProxyNeighbours = true;

/// What Today reads for [kGermanPriceProxyNeighbours]; tests set it.
bool get germanPriceProxyNeighboursEnabled => kReleaseBuild
    ? kGermanPriceProxyNeighbours
    : _germanPriceProxyNeighboursEnabled;
set germanPriceProxyNeighboursEnabled(bool on) =>
    _germanPriceProxyNeighboursEnabled = on;
bool _germanPriceProxyNeighboursEnabled = kGermanPriceProxyNeighbours;

// Australia's wholesale prices (NEM regions NSW1, QLD1, VIC1, SA1, TAS1)
// for "Ik heb een dynamisch contract": the region of the state (ACT with
// NSW1); Western Australia and the Northern Territory are not in the NEM,
// so no prices there. Source AEMO NEMWEB (pre-dispatch and trading
// prices, app/tool/prijzen_nem.py); AEMO allows any use with the credit
// "Bron: AEMO", without suggesting AEMO endorses the app
// (internal notes). On (owner request of 6 December 2026).
const kNemPrices = true;

/// What the app reads for [kNemPrices]; tests set it.
bool get nemPricesEnabled => kReleaseBuild ? kNemPrices : _nemPricesEnabled;
set nemPricesEnabled(bool on) => _nemPricesEnabled = on;
bool _nemPricesEnabled = kNemPrices;

/// Dutch day-ahead prices (bidding zone NL) for "Ik heb een dynamisch
/// contract", built ahead and OFF: no source has given a written licence
/// yet (EPEX, Nord Pool, EnergyZero, SMARD and ENTSO-E asked;
/// internal notes, internal notes §3). Off,
/// the Netherlands has no price zone, exactly as before. Turn on only
/// with that licence, the source name in [kNlPriceSource]
/// (data/day_prices.dart), app/tool/prijzen_nl.py in the price workflow
/// (with the owner's permission) and the privacy text naming zone NL
/// (internal notes, item 14).
const kNlPrices = false;

/// What the app reads for [kNlPrices]; tests set it.
bool get nlPricesEnabled => kReleaseBuild ? kNlPrices : _nlPricesEnabled;
set nlPricesEnabled(bool on) => _nlPricesEnabled = on;
bool _nlPricesEnabled = kNlPrices;

/// New Zealand's wholesale price forecast for "Ik heb een dynamisch
/// contract", built 22 December 2026, ON since 27 December 2026: the
/// Electricity Authority (EMI) allows it in a paid app with the credit "Bron: Electricity
/// Authority" (internal notes). Two zones, NZNI (Otahuhu) and NZSI
/// (Benmore), by island; today's forecast only, from early morning (EMI
/// publishes the forecast runs once a day; app/tool/prijzen_nz.py). The
/// files are on Bunny every day (the price workflow with `--markt nz`)
/// and the privacy text names New Zealand (internal notes).
const kNzPrices = true;

/// What the app reads for [kNzPrices]; tests set it.
bool get nzPricesEnabled => kReleaseBuild ? kNzPrices : _nzPricesEnabled;
set nzPricesEnabled(bool on) => _nzPricesEnabled = on;
bool _nzPricesEnabled = kNzPrices;

/// Japan's day-ahead area prices (JEPX, nine areas) for "Ik heb een
/// dynamisch contract", built 22 December 2026, ON since 23 December 2026
/// ("Releasestand: ... Japan voor iedereen", internal notes). JEPX allows
/// showing them in a paid app with "Source: JEPX" and without passing the
/// raw data on as a data feed (written answer of 7 December 2026:
/// "記載の方法でのご利用については特に問題ございません。"), and wrote on
/// 23 December 2026 that it does not prescribe how we store its public
/// data ("弊所公開情報の貴社での保管方法については、弊方から特に指定する
/// ものではございません"), so the per-area per-day files on Bunny fit; its
/// site asks for the source with any use ("利用する場合は、出所を明示した
/// 上でご利用下さい", https://www.jepx.jp/disclaimer/, checked again on
/// 24 December 2026). The privacy text names Japan. The mirror
/// (app/tool/prijzen_jepx.py) still needs JEPX_MIRROR_OK=1, which
/// .github/workflows/prijzen.yml sets (internal notes).
const kJepxPrices = true;

/// What the app reads for [kJepxPrices]; tests set it.
bool get jepxPricesEnabled => kReleaseBuild ? kJepxPrices : _jepxPricesEnabled;
set jepxPricesEnabled(bool on) => _jepxPricesEnabled = on;
bool _jepxPricesEnabled = kJepxPrices;

/// Ontario's day-ahead price (IESO, Ontario Zonal Price since Market
/// Renewal of May 2025) for "Ik heb een dynamisch contract", built 22
/// December 2026 and OFF: IESO says its public data may be used without
/// limitation; a follow-up about the zonal price itself (22 December 2026)
/// is still unanswered (internal notes). One zone, ON, credited
/// "Bron: IESO" (app/tool/prijzen_ieso.py). Turn on only once the files
/// are on Bunny (`--markt ieso`, product decision) and the privacy text
/// names Ontario.
const kIesoPrices = false;

/// What the app reads for [kIesoPrices]; tests set it.
bool get iesoPricesEnabled => kReleaseBuild ? kIesoPrices : _iesoPricesEnabled;
set iesoPricesEnabled(bool on) => _iesoPricesEnabled = on;
bool _iesoPricesEnabled = kIesoPrices;

/// Poland's market price of electricity (RCE, per quarter hour, PLN per
/// MWh, published by the grid operator PSE; app/tool/prijzen_pl.py) for
/// "Ik heb een dynamisch contract", built 27 December 2026 and OFF until
/// PSE confirms that its rule for reuse
/// (https://www.pse.pl/bip/ponowne-wykorzystanie-informacji-publicznej:
/// also commercially, with the source, the date and "processed") covers
/// the API at api.raporty.pse.pl: the rule names its BIP pages and
/// www.pse.pl. One zone, PL. Turn on only with that answer in
/// internal notes, the repository variable PSE_REUSE_OK=1 (then
/// .github/workflows/prijzen.yml makes the files) and the privacy text
/// naming Poland and zone PL. A supplier may use another exchange price
/// than RCE.
const kPlPrices = false;

/// What the app reads for [kPlPrices]; tests set it.
bool get plPricesEnabled => kReleaseBuild ? kPlPrices : _plPricesEnabled;
set plPricesEnabled(bool on) => _plPricesEnabled = on;
bool _plPricesEnabled = kPlPrices;

/// Our OWN estimate of the hourly day-ahead price in the Netherlands and
/// Belgium (app/tool/prijsschatting, internal notes),
/// for "Ik heb een dynamisch contract": there is no licence for the real
/// prices ([kNlPrices]), and the owner decided on 22-12-2026 not to buy
/// one, so this is the route for the foreseeable future. It was built from
/// Energinet's prices and SMARD's forecasts; since 24 December 2026
/// Energinet's day-ahead prices may not be used ([kEnerginetPrices]), the
/// pipeline has no Energinet input left and writes no European estimate,
/// and the app shows none for NL or BE while [kEnerginetPrices] is off
/// (internal notes, "Licentiecheck prijsbronnen"). Always called
/// an estimate ("geschatte prijs"), never the exchange price: the files
/// sit in their own folder (prijs/v1/schatting/NL/, .../BE/) and carry
/// "schatting": true, and the app refuses one without it. [kNlPrices]
/// wins when both are on. OFF: the owner decides (the method doc names
/// what is uncertain, and the daily run is in no workflow yet).
const kPriceEstimate = false;

/// What the app reads for [kPriceEstimate]; tests set it.
bool get priceEstimateEnabled =>
    kReleaseBuild ? kPriceEstimate : _priceEstimateEnabled;
set priceEstimateEnabled(bool on) => _priceEstimateEnabled = on;
bool _priceEstimateEnabled = kPriceEstimate;

/// Afgewezen-A (review repo, herbeoordeling 18 Dec 2026; all points carried
/// out): "Wat zou een thuisbatterij doen?" on "Je besparing" for panels without
/// a battery (core/battery_check.dart). kWh only: no money, no payback time, no
/// advice to buy.
const kBatteryCheck = true;

/// Afgewezen-C (review repo, herbeoordeling 18 Dec 2026; all points carried
/// out): a Shelly plug per appliance, switched on by the user's own tap on the
/// run's button ("Aan via stekker"), never by itself. Android and iPhone, only
/// where linking exists ([deviceLinkOn]), never for an appliance that needs
/// someone home (the dryer). OFF: switching is a step from advice to control;
/// the owner turns it on after a test on a real plug (internal notes).
const kSmartPlugSwitch = false;

/// What the app reads for [kSmartPlugSwitch]; tests turn it on.
bool smartPlugSwitchEnabled = kSmartPlugSwitch;

/// A second car (18 Dec 2026, a rejected idea built after all): its own
/// phases, highest current and days at home; Today gives it the sun
/// window the first car leaves ([secondEvAdvice]), the battery sum and
/// the power-limit warning count it. No price line, rest line or morning
/// message of its own: those stay with the first car.
const kSecondCar = true;

/// What the app reads for [kSecondCar]; tests can turn it off.
bool secondCarEnabled = kSecondCar;

/// Grafieken (owner, 21 Dec 2026): a screen with charts, under "Meer" on
/// Today and under the live line: the day's hourly prices for everyone
/// (no amount without the own price formula), and what the linked
/// devices measured (5-minute bins for 48 hours, kWh per day for 35 days,
/// data/measure_log.dart; the days in the backup, both shared with the
/// housemates in the encrypted household block). For everyone, no lock
/// (owner, 21 Dec 2026). Off: no screen, nothing recorded or shared.
const kCharts = true;

/// What the app reads for [kCharts]; tests set it.
bool get chartsEnabled => kReleaseBuild ? kCharts : _chartsEnabled;
set chartsEnabled(bool on) => _chartsEnabled = on;
bool _chartsEnabled = kCharts;

/// EIGEN-PRIJS (21 December 2026, internal notes
/// L-leverancier-prijzen.md, Tibber): the user's OWN dynamic price, read
/// from Tibber's Data API with their own Tibber account (OAuth 2
/// Authorization Code with PKCE, no client secret, no server of ours;
/// data/tibber_prices.dart). Tibber: a personal token is for "just your
/// data in your own app"; an app given to others registers an OAuth client
/// ("Manage clients", https://data-api.tibber.com/clients/manage).
///
/// Empty: the whole feature is hidden. The owner registers the client and
/// puts its id here (a client id is not a secret; there is no secret).
///
/// Registering a client means accepting Tibber's developer terms, and
/// Tibber is an energy company, while the promise "Onafhankelijk" says
/// "Geen afspraken met energiebedrijven" (belofteOnafhankelijkCheck, also
/// on the website). Settle that wording first (product decision);
/// test/belofte_onafhankelijk_test.dart fails until it is.
const kTibberClientId = '';

/// Where Tibber sends the browser back after the login: one exact HTTPS
/// address the owner controls (Tibber: "one or more exact HTTPS URIs").
/// The page needs no server logic: the app reads the code from the
/// address the user copies back (and later, with Android App Links / iOS
/// Universal Links on this address, straight from the link). The code is
/// useless without the PKCE verifier, which never leaves this phone.
const kTibberRedirectUri = 'https://sunmoment.nl/tibber/';

/// What the app reads: a client id is set and this is a test build (only
/// where linking exists, [deviceLinkOn]: a cloud route with the user's own
/// account, test builds only, as the Fox ESS, SENEC and Victron readers).
/// Tests set [debugTibberClientId].
bool get tibberOn => deviceLinkOn && tibberClientId.isNotEmpty;

/// The client id in use: [kTibberClientId], or the tests' own.
String get tibberClientId =>
    kReleaseBuild ? kTibberClientId : (debugTibberClientId ?? kTibberClientId);

/// Tests set a client id here (never read in a release build).
String? debugTibberClientId;

/// "Plan met de prijs van thuis" (data/home_prices.dart, 27 December 2026):
/// a linked evcc or AMS reader that knows the prices of the user's own
/// contract can give them to the plan, once the user turns that on under
/// "Je eigen stroomprijs". Read in the home network only, with the app
/// open, kept on this phone; nothing goes to a server of ours.
const kHomePrices = true;

/// What the app reads for [kHomePrices]; tests may turn it off.
bool get homePricesEnabled => kReleaseBuild ? kHomePrices : _homePrices;
set homePricesEnabled(bool on) => _homePrices = on;
bool _homePrices = kHomePrices;
