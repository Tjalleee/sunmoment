import 'dart:async';

import 'package:flutter/material.dart';

import '../data/age_signal.dart';
import '../background/scheduler.dart';
import '../billing/shop.dart';
import '../config.dart'
    show assumptionChipsEnabled, phoneRegionEnabled, quickFirstAdviceEnabled;
import '../core/country_guess.dart';
import '../core/off_grid.dart';
import '../feedback/system.dart' show SystemChannel;
import '../core/tariff.dart';
import '../data/access.dart';
import '../core/regelboek.dart' show plugInByPlugAllowed, plugInRuleFor;
import '../data/countries.dart';
import '../data/day_prices.dart'
    show energinetPricesStopped, offersDynamicPrices;
import '../data/dk_grid_store.dart';
import '../core/dk_grid.dart' show GridCompany;
import '../data/places.dart';
import '../data/savings.dart';
import '../data/settings.dart';
import '../data/world_countries.dart';
import '../data/world_savings.dart';
import '../l10n/strings.dart';
import '../core/place_clock.dart' show usePlaceZone;
import 'adaptive.dart' show askConfirm;
import 'contract_fields.dart';
import '../sync/household.dart';
import '../sync/shared_settings.dart';
import '../sync/sync.dart' show HousemateSettingsPeek, peekHousemateSettings;
import 'grid_company_screen.dart';
import 'household_screen.dart';
import 'info_screens.dart' show PrivacyScreen;
import 'language_picker.dart';
import 'move_and_shade.dart' show openPhoneMoveFile;
import 'off_grid_fields.dart';
import 'place_picker.dart';
import 'detail_number_field.dart';
import 'plug_in_rules_link.dart';
import 'setup_fields.dart';
import 'sky_art.dart';
import 'theme.dart';
import 'content_width.dart';
import 'icon_scale.dart';
import '../feedback/error_log.dart';
import 'announce.dart';
import 'app_icon.dart';
import 'example_day_screen.dart';
import 'faq_screen.dart' show PanelsUnknownLink;
import 'balcony_trial.dart' show balconyDirectionsFor;
import 'section_heading.dart';
import 'calm_column.dart';
import 'choice_mark.dart';
import 'modal_motion.dart';
import 'paywall.dart' show freeAfterTrialLine, sunStaysFree;
import 'safe_start_card.dart' show settingsPath;
import 'bar_action.dart';
import 'whole_words.dart';

/// Three or four short questions, no personal data (product decision, 7
/// November 2026; internal notes): panels (with the
/// phone's language and country as one line), the town, about how many
/// panels, how you pay for power. Appliances, someone home and the
/// notifications have a default and are asked once on Today, when they
/// matter ([Settings.openAsks]).
/// Reads a housemate's shared settings right after joining
/// ([peekHousemateSettings]); tests put their own here.
@visibleForTesting
Future<HousemateSettingsPeek> Function() housemateSettingsReader =
    peekHousemateSettings;

/// Update 2 (u2settings, D37, D88): whether the setup may promise a trial
/// of its own: nothing bought, and no trial started on this phone (kept
/// through "Alles wissen") or, on iOS, on this Apple account (restored at
/// launch). Before, the last step always said "21 dagen gratis" and on
/// iOS offered the trial product: a reinstall then opened locked right
/// after, and a buyer got Apple's sheet for the trial. Null (not read
/// yet): as a first start.
bool freshTrialFor(Access? a) =>
    a == null || (!a.purchased && a.trialStartUtc == null);

class OnboardingScreen extends StatefulWidget {
  final void Function(Settings) onFinished;
  const OnboardingScreen({super.key, required this.onFinished});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  /// The steps for the answers so far: no roof without panels, no
  /// contract off-grid (internal notes §2).
  ///
  /// Kernflow B3 (§2): with panels two screens (the question, then the
  /// place with about how many panels); the contract is asked only
  /// without panels, where the advice depends on it. With panels it
  /// stays "Weet ik niet" and can be set under Stroom en prijs.
  List<Widget Function()> get _pages => [
        _stepWelcome,
        if (_panelAnswer != PanelAnswer.no)
          _stepPlaceAndRoof
        // v1first ([quickFirstAdviceEnabled]): the town and the contract
        // on one screen, as the town and the panels.
        else if (quickFirstAdviceEnabled)
          _stepPlaceAndContract
        else
          _stepPlace,
        // R3-D (review 6, §2.10): off-grid: the battery as a step of its
        // own; the first screen stays a welcome without a form.
        if (_panelAnswer == PanelAnswer.no && !quickFirstAdviceEnabled)
          _stepContract,
        if (_panelAnswer == PanelAnswer.offGrid) _stepBattery,
      ];

  /// Kernflow B3: the place and the panel count on one screen.
  Widget _stepPlaceAndRoof() => CalmColumn(
        stretch: false,
        children: [
          _stepPlace(),
          // Spacing standard (21 Nov 2026): the roof/balcony chips belong
          // to the place (12); the panel question is a new section (24).
          const SizedBox(height: 12),
          _stepRoof(),
        ],
      );

  /// v1first: without panels the town, and under it, once picked, how
  /// the power is paid (the presets depend on the town).
  Widget _stepPlaceAndContract() => CalmColumn(
        children: [
          _stepPlace(),
          if (_place != null)
            Padding(
                key: _contractKey,
                padding: const EdgeInsets.only(top: 24),
                child: KeyedSubtree(
                    key: const ValueKey('start_contract_onder_plaats'),
                    child: _stepContract())),
        ],
      );
  int get _stepCount => _pages.length;
  int _step = 0;

  /// "Heb je zonnepanelen?" Batch UI (P001-1): no answer chosen at the
  /// start (null), so "Verder" never goes on as a panel owner by itself.
  /// Until then the steps are counted as for "Ja".
  PanelAnswer? _panelAnswer;

  /// "Hoe betaal je je stroom?" (null: "Weet ik niet").
  Contract? _contract;

  /// Denmark: "Je netbedrijf", optional (null: "Weet ik niet", the common
  /// 17–21 rule). Review 4, #22: asked in the start, one list.
  GridCompany? _gridCompany;

  late AppLanguage _language;
  late Country _country;

  /// Picked by hand: a language change then leaves the country alone.
  bool _countryChosen = false;

  /// "Wijzig" tapped on the line "Nederland · Nederlands": the language
  /// and country fields are open.
  bool _editLangCountry = false;
  // The country code when [_country] is [Country.world].
  String? _worldCc;

  Place? _place;
  int _panels = 10;

  /// "Weet ik niet" chosen for the count: the plan uses [_defaultPanels].
  bool _panelsUnknown = false;
  int _wp = Settings.defaultWpPerPanel;

  /// Verbeteringen I: the total power typed instead of a count ("Ik weet
  /// mijn totale vermogen"), null when none; [_panels] and [_wp] follow
  /// it ([panelsForKwp]).
  double? _kwpTyped;
  bool _kwpOpen = false;

  /// Verbeteringen I: the roof's side as answered on the panels step:
  /// an index of [Strings.compassLong], null for "Weet ik niet" (the side
  /// facing the equator, [_compassIdx]); [_roofEastWest] for two sides.
  int? _roofIdx;
  bool _roofEastWest = false;

  /// A balcony set's side as picked, or null: the side facing the equator.
  int? _compassPicked;
  int get _compassIdx => _compassPicked ?? _equatorIdx;

  /// South of the equator panels usually face north.
  int get _equatorIdx => _southern ? 0 : 4;

  /// Whether the home is south of the equator: the town once picked, before
  /// that the chosen country's largest town (Australia started with "we
  /// reckon with south").
  bool get _southern {
    final lat = _place?.lat ??
        (_country == Country.world && _worldCc != null
            ? searchWorldPlaces('', cc: _worldCc, limit: 1).firstOrNull?.lat
            : null);
    return lat != null && lat < 0;
  }
  PanelPlace _panelPlace = PanelPlace.roof;
  int? _panelsBeforePlugIn;
  bool _legacyNetting = false;

  /// "Geen aansluiting op het net": the battery (null = on the grid).
  OffGrid? _offGrid;
  bool _busy = false;
  final double _tilt = Settings.defaultTiltDeg;

  final BatteryKind _battery = BatteryKind.none;

  /// iOS: the trial is the App Store's free "21-day Trial" product, started
  /// with a tap at the end (App Review Guidelines 3.1.1; internal notes, 2b).
  bool get _offersTrial =>
      usesAppleTrial && shop is TrialShop && freshTrialFor(_access);

  /// Update 2 (u2settings, D37, D88): the access as stored (null until
  /// read). After "Alles wissen" it is kept on purpose, and on iOS the
  /// App Store's restore at launch fills it (the trial's date, a
  /// purchase) long before the last step.
  Access? _access;
  StreamSubscription<ShopEvent>? _shopEvents;

  Future<void> _readAccess() async {
    try {
      final a = await Access.load();
      if (mounted) setState(() => _access = a);
    } catch (_) {
      // Unreadable: as a first start.
    }
  }

  /// The answers so far as settings at [p]: what [_freeForGood],
  /// [_cheapHoursFreeLine] and [_sunFree] look at.
  Settings _trialProbe(Place p) {
    final probe = Settings(
        country: _country,
        placeName: p.name,
        lat: p.lat,
        lon: p.lon,
        placeCc: p.cc,
        placeRegion: p.region,
        placeArea: p.area,
        hasPanels: _panelAnswer == PanelAnswer.yes,
        legacyNetting: _legacyNetting && _panelAnswer == PanelAnswer.yes,
        offGrid: _panelAnswer == PanelAnswer.offGrid
            ? _offGrid ?? const OffGrid()
            : null,
        contract: _contract);
    probe.dynamicContract = _contract?.kind == ContractKind.dynamic &&
        offersDynamicPrices(probe);
    return probe;
  }

  /// iOS (r5-i): a home with nothing to lock (no panels, one price all
  /// day; Access.nothingToLockFor) is free for good, so the setup offers
  /// no trial and shows no trial terms: they would promise a lock and a
  /// price that never come (App Review Guidelines 3.1.1 and 2.3.1).
  bool get _freeForGood {
    final p = _place;
    if (_panelAnswer != PanelAnswer.no || p == null) return false;
    final probe = _trialProbe(p);
    return Access.nothingToLockFor(probe);
  }

  /// Today's sunniest moment stays free after the trial, as the purchase
  /// card says it ([sunStaysFree]): not under an old netting scheme, nor
  /// where the plan follows the price alone.
  bool get _sunFree {
    if (_panelAnswer == PanelAnswer.no) return false;
    final p = _place;
    return p == null || sunStaysFree(_trialProbe(p));
  }

  /// Fixer 8 (review 22): no panels, but fixed cheap hours or hourly
  /// prices: today's cheap hours stay free after the trial, as the
  /// purchase card and the FAQ say (paywall.dart freeAfterTrialLine).
  bool get _cheapHoursStayFree => _cheapHoursFreeLine != null;

  /// The line on what stays free after the trial without panels: fixed
  /// cheap hours ([S.koopGratisDal]) or hourly prices ([S.koopGratisDalUur]),
  /// as the purchase card says it ([freeAfterTrialLine]).
  String? get _cheapHoursFreeLine {
    final p = _place;
    if (_sunFree || p == null) return null;
    return freeAfterTrialLine(_trialProbe(p));
  }

  /// The trial's one line without panels, with what stays free after it
  /// ([freeAfterTrialLine]), on the last step and on the housemate door.
  static String _noPanelsTrialLine(String? free) => free == null
      ? S.proefEenRegel(Access.trialDays)
      : '${S.proefEenRegel(Access.trialDays)} $free';

  /// iOS: the trial's terms and its button on the last step.
  bool get _showsTrial => _offersTrial && !_freeForGood;

  /// iOS: the App Store's price of the full version. It is said before the
  /// trial starts; without it (no store) the setup ends without the trial,
  /// and the purchase card offers it later.
  String? _fullPrice;

  /// iOS: whether the free trial product itself is in this storefront
  /// (fixer 7, r24): a price alone does not say so. Without it the
  /// button never promises the trial, as on the paywall.
  bool _trialThere = false;

  @override
  void initState() {
    super.initState();
    // R5-B (user test, 5): asked everywhere, so the last step can say
    // what the full version costs (the store's own price, never a
    // number of ours).
    Future<String?>.sync(() => shop.price()).then((p) {
      if (mounted && p != null) setState(() => _fullPrice = p);
    }).catchError((Object _) {});
    final store = shop;
    if (store is TrialShop) {
      Future<bool>.sync(() => (store as TrialShop).trialAvailable()).then((ok) {
        if (mounted && ok) setState(() => _trialThere = true);
      }).catchError((Object _) {});
    }
    // Update 2 (u2settings, D37): what the store restored meanwhile.
    unawaited(_readAccess());
    try {
      _shopEvents = shop.changes.listen((_) => unawaited(_readAccess()));
    } catch (_) {
      // No store here.
    }
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    _language = appLanguage.value;
    _country = Country.fromLocale(locale.countryCode, locale.languageCode);
    // A phone from a country outside the ten: that country is preselected.
    final cc = locale.countryCode?.toUpperCase();
    if (_country == Country.world &&
        cc != null &&
        worldCountryNames.containsKey(cc)) {
      // Review 15 A3: a phone in Europe's time zones with the region of a
      // country far away (an iPhone on "English (US)" in Utrecht): no
      // guess, the user picks the country.
      if (!looksAway(cc, debugClockOffset ?? DateTime.now().timeZoneOffset)) {
        _worldCc = cc;
      }
    } else if (_country == Country.world && cc == null) {
      // No region on the phone: the home country of its language
      // (Svenska → Sverige). English or an untranslated language: none.
      final lang = AppLanguage.fromCode(locale.languageCode);
      if (lang != AppLanguage.en) _setCountry(suggestedCountryCode(lang, null));
    }
    if (phoneRegionEnabled) _usePhoneRegion(cc);
    _preloadTowns();
  }

  /// Round 6 (AD16): a country outside the ten detailed ones has its
  /// towns in a file read when the town picker first opens: read it
  /// while the first question is answered, so the next step shows its
  /// towns at once.
  void _preloadTowns() {
    if (_country != Country.world) return;
    unawaited(loadWorldPlaces().catchError((Object _) {}));
  }

  /// Masterplan P11: the phone's own region (native, no permission) as a
  /// hint, only while no country was picked by hand.
  Future<void> _usePhoneRegion(String? localeCc) async {
    final hint = phoneRegionHint(await SystemChannel.phoneRegion(), localeCc);
    // Round 6 (AD9): not once the user went on or picked a town: a late
    // answer emptied the town already chosen on the next step.
    if (hint == null ||
        !mounted ||
        _countryChosen ||
        _step > 0 ||
        _place != null) {
      return;
    }
    // LAUNCH-FLAGS: as the language's region (review 15 A3): a region far
    // from the phone's clock (a foreign SIM in Utrecht) is no guess.
    if (looksAway(hint, debugClockOffset ?? DateTime.now().timeZoneOffset)) {
      return;
    }
    setState(() => _setCountry(hint));
  }

  void _setCountry(String code) {
    final country = countryForCode(code);
    final worldCc = country == Country.world ? code : null;
    if (country == _country && worldCc == _worldCc) return;
    _country = country;
    _worldCc = worldCc;
    _preloadTowns();
    _place = null;
    _gridCompany = null;
    _legacyNetting = false;
    // Hours and prices of another country.
    _contract = null;
  }

  /// The old scheme of the world town [p]'s state or province
  /// ([worldLegacySchemeFor]), where the country has none of its own to
  /// ask on the first screen (US, CA).
  String? _regionSchemeOf(Place? p) =>
      _country == Country.world &&
              p != null &&
              !legacyNettingSchemes.containsKey(_worldCc)
          ? worldLegacySchemeFor(p.cc, worldRegionOf(p.cc, p.name, p.area),
              town: p.name)
          : null;

  /// Fixer 9 (review 25): the steps share one scroll view; each new
  /// step opens at its top, with its title in view.
  final _stepScroll = ScrollController();

  /// 14 Dec 2026: text of the step lies under the buttons (scroll for
  /// more): a thin line above them says so, as under a toolbar.
  final _moreBelow = ValueNotifier<bool>(false);

  bool _measure(Notification n) {
    if (n is ScrollMetricsNotification || n is ScrollUpdateNotification) {
      final m = n is ScrollMetricsNotification
          ? n.metrics
          : (n as ScrollUpdateNotification).metrics;
      if (m.axis == Axis.vertical) _moreBelow.value = m.extentAfter > 1;
    }
    return false;
  }

  @override
  void dispose() {
    _contractWait?.cancel();
    _stepScroll.dispose();
    _moreBelow.dispose();
    _shopEvents?.cancel();
    _placeFocus.dispose();
    super.dispose();
  }

  /// iOS: opens Apple's sheet for the free trial product and waits for
  /// its answer (started, cancelled, failed), so Today opens with the
  /// trial running. Whatever the answer, the setup goes on: without the
  /// trial, today stays open and the purchase card offers it.
  Future<void> _startTrial() async {
    final store = shop;
    if (store is! TrialShop) return;
    final answer = store.changes
        .firstWhere(
            (e) => e != ShopEvent.bought && e != ShopEvent.refunded)
        .timeout(const Duration(minutes: 3), onTimeout: () => ShopEvent.failed);
    try {
      // Apple's sheet may never open (a hanging StoreKit call): the plan,
      // already stored, must not wait for it.
      if (!await (store as TrialShop)
          .startTrial()
          .timeout(const Duration(seconds: 20), onTimeout: () => false)) {
        return;
      }
      await answer;
    } catch (e) {
      await logError('shop.trial', e, typeOnly: true);
    }
  }

  Future<void> _finish({bool withTrial = false}) async {
    // One tap is enough: the first network fetch can take a while.
    if (_busy) return;
    // Fixer 7 (r24): never without a place ("Niet nu" on the last step).
    final hadPlace = _place != null;
    if (_step == 1 && !_settlePlace() || _place == null) {
      _askPlace();
      return;
    }
    // The town was only typed: how the power is paid is asked now
    // ([_stepPlaceAndContract]), not skipped.
    if (!hadPlace && _panelAnswer == PanelAnswer.no) return;
    setState(() => _busy = true);
    final plugInOnly = _panelAnswer != PanelAnswer.no &&
        _panelPlace == PanelPlace.plugInOnly;
    final s = Settings(
      language: _language,
      country: _country,
      placeName: _place!.name,
      lat: _place!.lat,
      lon: _place!.lon,
      placeCc: _place!.cc,
      placeTz: _place!.tz,
      placeRegion: _place!.region,
      placeArea: _place!.area,
      panels: _panels,
      wpPerPanel: _wp,
      // Verbeteringen I: the roof's side as answered (east and west: the
      // first side east, the second opposite, half the panels each, as
      // Settings writes two sides); "Weet ik niet" keeps the side facing
      // the equator. A balcony set keeps its own side.
      azimuthDeg: Strings.azimuthOfIndex(plugInOnly
          ? _compassIdx
          : _roofEastWest
              ? 2
              : _roofIdx ?? _equatorIdx),
      twoSided: !plugInOnly && _roofEastWest,
      // Update 2 (u2settings, D60): a balcony set alone hangs upright, as
      // everywhere else in the app (the parts editor, a set next to the
      // roof, the trial); 35° made a railing set's June forecast 2.4×.
      // Only what the last answer kept: "Ja", a balcony set, back,
      // "Nee" leaves no set (and no old netting) behind.
      tiltDeg: plugInOnly ? RoofPart.uprightTiltDeg : _tilt,
      plugInSolar: plugInOnly,
      // P008-7: the start does not ask the set's own watts: the
      // country's limit, until Settings says otherwise.
      plugInWatts: null,
      legacyNetting: _panelAnswer == PanelAnswer.yes &&
          !plugInOnly &&
          _legacyNetting,
      // The own tariff and the yearly use are not asked in the start:
      // Today or Settings asks for them (their defaults until then).
      offGrid: _panelAnswer == PanelAnswer.offGrid ? _offGrid : null,
      hasPanels: _panelAnswer != PanelAnswer.no,
      contract: _panelAnswer == PanelAnswer.offGrid ? null : _contract,
      battery: _battery,
      // The defaults until Today asks (washing machine and dishwasher,
      // someone home); the timers too. Notifications only once the user
      // says yes on Today, when the first useful message would come (the
      // permission is asked then).
      timersConfirmed: false,
      timerReachConfirmed: false,
      openAsks: {
        Settings.askAppliances,
        Settings.askHome,
        Settings.askNotify,
        // R3-B (review 6, §25.5): asked on Today in the first week.
        Settings.askBattery,
        // c5pkg2 (concurrentie p2-A): the car and the boilers, on Today
        // from day 8 ([bigUsersAskDue]).
        Settings.askBigUsers,
        // advies N7 (kAssumptionChips): what the app assumes about the
        // panels, under the first advice on Today.
        if (assumptionChipsEnabled && _panelAnswer != PanelAnswer.no)
          Settings.askAssumptions,
      },
      morningNotification: false,
      eveningNotification: false,
    );
    // Plug-in panels next to the roof: a part of their own, two upright
    // panels facing the sun (adjustable in Settings).
    if (_panelPlace == PanelPlace.roofAndPlugIn &&
        _panelAnswer != PanelAnswer.no) {
      s.addPlugInPart();
    }
    // P002-1 (open findings, 30 Nov 2026): "Weet ik niet" for the count
    // is kept, so "Waar rekent de app mee?" can say it is a guess.
    if (_panelsUnknown && _panelAnswer != PanelAnswer.no) {
      s.guessedPanels = s.totalPanels;
    }
    // "Elk uur een andere prijs": the hourly prices where the app has them.
    s.dynamicContract = _contract?.kind == ContractKind.dynamic &&
        s.offGrid == null &&
        offersDynamicPrices(s);
    // Denmark: the grid company picked in the start, as in Settings.
    final grid = _gridCompany;
    if (grid != null && _asksGridCompany(s)) {
      s.dkGridId = grid.id;
      s.dkGridName = grid.name;
      s.dkGridZone = grid.zone;
    }
    // Group J (98): a full phone cannot save: say so, and give the button
    // back (it stayed grey for good, with no way on).
    if (!await _saved(s, retry: () => _finish(withTrial: withTrial))) {
      return;
    }
    // Its tariff file in the background; Today reads it when it is in.
    if (s.dkGridId case final id?) unawaited(DkGridStore.refresh(id));
    // Update 1 (audit 30, dim. 21): the trial's first day on the town's
    // clock, as the other two start paths do.
    usePlaceZone(s.tzName);
    // The free trial starts now (lib/data/access.dart); on iOS with the
    // App Store's free trial product, when chosen. The settings are
    // stored: a failure here must not keep the user on this screen.
    try {
      await Access.startTrialIfNeeded();
      if (withTrial) await _startTrial();
    } catch (e) {
      await logError('start.trial', e, typeOnly: true);
    }
    // The plan shows at once; notifications and widget follow in the
    // background (a slow network must not hold the first impression).
    unawaited(scheduleNextFetch()
        .then((_) => runMorningPipeline())
        .catchError((Object _) {}));
    if (mounted) widget.onFinished(s);
  }

  /// Saves [s]; false (said on screen, the button back) when the phone
  /// cannot store it, e.g. when its storage is full (group J, 98).
  ///
  /// Lux round: [retry] gives the bar a "Opnieuw" button, as the bar lies
  /// over the button the user would tap to try again.
  Future<bool> _saved(Settings s, {VoidCallback? retry}) async {
    try {
      await s.save();
      return true;
    } catch (e) {
      await logError('start.save', e, typeOnly: true);
      if (!mounted) return false;
      setState(() => _busy = false);
      // Batch UI (P050-1): ten seconds; the button is back to try again.
      // Said on iPhone too: VoiceOver does not read the bar by itself
      // (once: it was said twice).
      announce(context, S.bewarenMislukt, alsoShown: true);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          key: const ValueKey('bewaren_mislukt'),
          persist: keepBar(context),
          duration: const Duration(seconds: 10),
          action: retry == null
              ? null
              : BarAction(
                  key: const ValueKey('bewaren_opnieuw'),
                  label: S.opnieuw,
                  onPressed: retry),
          content: Text(S.bewarenMislukt)));
      return false;
    }
  }

  /// "Nieuwe telefoon? Zet je gegevens over": a file from the old phone
  /// (data/phone_move.dart) replaces the introduction.
  Future<void> _fromOldPhone() => openPhoneMoveFile(context,
          // The start's own buttons wait while the old phone's data is
          // put in place, so no second setup is stored over it.
          onStart: () {
        if (mounted) setState(() => _busy = true);
      }, onFail: () {
        if (mounted) setState(() => _busy = false);
      }, onDone: (s) async {
        useLanguage(s.language);
        useTheme(s.appTheme);
        usePlaceZone(s.tzName);
        try {
          await Access.startTrialIfNeeded();
        } catch (e) {
          await logError('start.trial', e, typeOnly: true);
        }
        unawaited(scheduleNextFetch()
            .then((_) => runMorningPipeline())
            .catchError((Object _) {}));
        // Update 1 (audit 30, dim. 20): as stored (migrations run, the
        // boiler's time switch read), as the next start would load it.
        final loaded = await Settings.load().catchError((Object _) => null);
        if (mounted) widget.onFinished(loaded ?? s);
      });

  /// Review 6, §13.6 (R4-A): "Gebruikt een huisgenoot SunMoment al? Scan
  /// de code". The household screen links this phone with the code; then
  /// the house's settings of the housemate are read once and taken over
  /// (the place, the roof, the appliances, the prices: sync/
  /// shared_settings.dart; this phone keeps its own language), and the
  /// app goes to Today. When the housemate shares no settings (an older
  /// version, or no network now), the phone stays linked and the normal
  /// questions follow.
  Future<void> _withHousemate() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    var joined = await Household.load() != null;
    if (!joined) {
      await nav.push(MaterialPageRoute<void>(
          builder: (_) => HouseholdScreen(
              enterCode: true,
              onJoined: () async {
                joined = true;
                nav.pop();
              })));
    }
    if (!joined || !mounted) return;
    setState(() => _busy = true);
    Settings? taken;
    var offline = false;
    try {
      final peek = await housemateSettingsReader();
      offline = peek.offline;
      final shared = peek.data;
      if (shared != null &&
          shared['placeName'] is String &&
          shared['lat'] is num &&
          shared['lon'] is num) {
        // Update 2 (u2house, D45): from the place the housemate shares
        // (checked just above), not from the country's default town: for
        // the world list (JP, US, …) that needs the towns loaded, and
        // threw before step 1 had loaded them.
        final place = (
          name: shared['placeName'] as String,
          lat: (shared['lat'] as num).toDouble(),
          lon: (shared['lon'] as num).toDouble(),
        );
        // C37 (update 1, u1house): the first-start state of [_finish]:
        // messages off until the user says yes on Today (where the
        // permission is asked), and the first-week questions about this
        // phone's people. These are not shared, so the take-over keeps
        // them.
        final base = Settings(
            country: _country,
            placeName: place.name,
            lat: place.lat,
            lon: place.lon,
            openAsks: {Settings.askHome, Settings.askNotify},
            morningNotification: false,
            eveningNotification: false)
          ..language = _language;
        taken = await takeOverHere(base, shared);
      }
    } catch (e) {
      // Offline, or nothing shared (the reader logs its own error): the usual
      // questions follow. Update 2 (u2house, D45): anything else is
      // counted (type only), not swallowed.
      await logError('onboarding.housemate', e, typeOnly: true);
    }
    if (!mounted) return;
    if (taken == null) {
      setState(() => _busy = false);
      // 16.19.1: no answer is not "nothing shared": say so, and offer
      // to try again.
      if (offline) {
        announce(context, S.huisgenootStartOffline, alsoShown: true);
        messenger.showSnackBar(SnackBar(
            key: const ValueKey('huisgenoot_start_offline'),
            duration: const Duration(seconds: 10),
            persist: keepBarOf(messenger),
            action: BarAction(
                key: const ValueKey('huisgenoot_start_opnieuw'),
                label: S.opnieuw,
                onPressed: () {
                  if (mounted && !_busy) unawaited(_withHousemate());
                }),
            content: Text(S.huisgenootStartOffline)));
        return;
      }
      announce(context, S.huisgenootStartGeen, alsoShown: true);
      messenger.showSnackBar(SnackBar(
          key: const ValueKey('huisgenoot_start_geen'),
          // Fixer 8 (review 21): three sentences; as long as the other
          // start message (bewaren_mislukt).
          duration: const Duration(seconds: 10),
          content: Text(S.huisgenootStartGeen)));
      return;
    }
    // R5-B (user test, pairing): never by itself, as the household
    // screen promises: a visible choice. "Nee": the phone stays linked
    // and the usual questions follow.
    // Fixer 9 (review 24, R6-D1): this door starts the trial too, so the
    // same one calm line as on the last step; not for a home that stays
    // free or after an earlier trial.
    final trialLine = !freshTrialFor(_access) || Access.nothingToLockFor(taken)
        ? null
        : usesAppleTrial
            ? S.proefStartIosLater(Access.trialDays)
            // The sunniest moment only where it stays free: also off-grid,
            // not where the plan follows the price alone.
            : sunStaysFree(taken)
                ? S.proefEenRegelZon(Access.trialDays)
                : _noPanelsTrialLine(freeAfterTrialLine(taken));
    final ok = await askConfirm(context,
        title: S.huisInstellingenVraag,
        body: trialLine == null
            ? S.huisInstellingenUitleg
            : '${S.huisInstellingenUitleg}\n\n$trialLine',
        no: S.zelfInvullen,
        yes: S.huisInstellingenKnop,
        yesKey: const ValueKey('start_overnemen_ja'));
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      return;
    }
    if (!await _saved(taken)) return;
    usePlaceZone(taken.tzName);
    // Stored: a failure from here must not keep the user on this screen.
    try {
      await OwnApplianceKeys.keep(taken);
      await Access.startTrialIfNeeded();
    } catch (e) {
      await logError('start.trial', e, typeOnly: true);
    }
    unawaited(scheduleNextFetch()
        .then((_) => runMorningPipeline())
        .catchError((Object _) {}));
    if (mounted) widget.onFinished(taken);
  }

  bool get _canContinue => switch (_step) {
        0 => !_countryMissing && _panelAnswer != null,
        1 => _place != null,
        _ => true,
      };

  /// GROUP-S (cycle 3, angles 181/189, internal notes
  /// invalshoeken-groep-S-2026-11.md): no country yet (a phone without a
  /// region, or one far from its clock). "Verder" used to go on, and the
  /// town search then looked in the whole world WITHOUT the ten detailed
  /// countries (they have their own lists): "Utrecht" gave "Geen plaats
  /// gevonden", "London" only London in Canada and the US. Now the first
  /// screen asks for the country, as the second asks for the town.
  bool get _countryMissing => _country == Country.world && _worldCc == null;
  bool _countryAsked = false;

  void _askCountry() {
    setState(() => _countryAsked = true);
    // VoiceOver does not reliably read the live region: say it.
    announce(context, S.kiesEerstLand, alsoShown: true);
    // Update 4 (u4onboard): the country now stands below the panels
    // question; bring "Kies eerst je land" into view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _countryKey.currentContext;
      if (c != null && c.mounted) {
        Scrollable.ensureVisible(c,
            duration: SunMotion.of(c, SunMotion.medium),
            curve: SunMotion.move,
            alignment: 0.2);
      }
    });
  }

  final _countryKey = GlobalKey();

  /// Batch UI (P001-1): "Verder" before "Ja" or "Nee": one red line
  /// above the question, brought into view.
  bool _panelsAsked = false;
  final _panelsKey = GlobalKey();

  void _askPanels() {
    setState(() => _panelsAsked = true);
    announce(context, S.kiesEerstJaNee, alsoShown: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _panelsKey.currentContext;
      if (c != null && c.mounted) {
        Scrollable.ensureVisible(c,
            duration: SunMotion.of(c, SunMotion.medium),
            curve: SunMotion.move,
            alignment: 0.2);
      }
    });
  }

  /// Review 7, fix 6: "Toon mijn plan" without a place: the search
  /// field gets the focus, with "Kies eerst je plaats" above it.
  final _placeFocus = FocusNode();
  final _placeTyped = PlacePickerTyped();

  /// "Verder" or "Toon mijn plan" with a town typed but not tapped in the
  /// list: the one town it can be is taken; with more than one the list
  /// asks. True when the town is settled.
  bool _settlePlace() {
    if (_placeTyped.settle()) return _place != null;
    return false;
  }
  bool _placeAsked = false;

  /// With towns of that name in the list ("Zwolle" twice) the one tap
  /// that is left, not "choose your town" to someone who typed it.
  String get _askPlaceText =>
      _placeTyped.listed ? S.kiesPlaatsUitLijst : S.kiesEerstPlaats;

  void _askPlace() {
    setState(() => _placeAsked = true);
    _placeFocus.requestFocus();
    // After the frame: the field's label, read on focus, does not cut it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) announce(context, _askPlaceText, alsoShown: true);
    });
  }

  /// Review 7, fix 25: "Al SunMoment ergens anders?": a new phone, or a
  /// housemate's code.
  Future<void> _elsewhere() async {
    final pick = await showModalBottomSheet<int>(
      context: context,
      sheetAnimationStyle: stillSheetStyle(context),
      showDragHandle: true,
      // GROUP-AP: scrolls on a small phone with large text.
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('verhuis_start'),
                leading: const AppIcon(Icons.file_open_outlined),
                title: Text(S.verhuisStart),
                onTap: () => Navigator.pop(context, 0),
              ),
              NotUnderThirteen(child: ListTile(
                key: const ValueKey('huisgenoot_start'),
                // Fixer 55 (review 137): the code often comes as text, so
                // not a camera icon.
                leading: const AppIcon(Icons.group_outlined),
                title: Text(S.huisgenootStart),
                onTap: () => Navigator.pop(context, 1),
              )),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (!mounted || pick == null) return;
    if (pick == 0) {
      await _fromOldPhone();
    } else {
      await _withHousemate();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    // Android's back gesture goes one step back instead of leaving the app
    // (and losing everything entered so far).
    return PopScope(
      // Not while a move or a housemate's settings are still saving.
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0 && !_busy) _go(-1);
      },
      child: Scaffold(
      // u2a11y (dim 91): the title and the progress band above the steps'
      // column on a tablet, as on every other screen.
      appBar: ContentAppBar(AppBar(
        // R3-D (review 6, §2.8): not on the welcome step: the name stands
        // in "Welkom bij SunMoment" already.
        title: _step == 0 ? null : Text(S.appName),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(10),
          // Read as "Stap 1 van 4", not as a percentage.
          child: Semantics(
            label: S.stapVan(_step + 1, _stepCount),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: TweenAnimationBuilder<double>(
                // The answer on the first step decides how many steps
                // follow: the band waits there instead of going back and
                // forth with "Ja" and "Nee".
                tween: Tween(
                    end: _step == 0 ? 1 / 3 : (_step + 1) / _stepCount),
                duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                // A thin band of sun filling up.
                builder: (context, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                  color: SunColors.of(context).sun,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHigh,
                ),
              ),
            ),
          ),
        ),
      )),
      body: ContentWidth(
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                  child: NotificationListener<Notification>(
                      onNotification: _measure,
                      child: SingleChildScrollView(
                      controller: _stepScroll,
                      // R5-B (user test, a screen 664 pt high): the two
                      // side doors of the first step scroll with the
                      // page, so the answers to "Heb je zonnepanelen?"
                      // are not hidden behind them.
                      child: HoldTapped(
                      child: AnimatedSwitcher(
                        // The next step fades in, as another day on Today.
                        duration: SunMotion.of(
                            context, const Duration(milliseconds: 220)),
                        layoutBuilder: (current, previous) =>
                            current ?? const SizedBox.shrink(),
                        transitionBuilder: dayPartTransition,
                      child: CalmColumn(
                        // One tree for a step, whatever comes under it: a
                        // price from the store that came in while someone
                        // typed the town built the step anew, and the field
                        // was empty.
                        key: ValueKey('stap_$_step'),
                        children: [
                      pages[_step](),
                      // Fixer 8 (review 22): only with the store's price,
                      // when the trial can start from the button below.
                      // iOS: the trial's terms on the last step.
                      if (_step == _stepCount - 1 && _trialReady)
                        Padding(
                            key: const ValueKey('stap_proef'),
                            padding: const EdgeInsets.only(top: 16),
                            child: _trialCard())
                      // Review 6, §2.1 (R6-D1): elsewhere one calm line
                      // about the trial and what comes after it, so the
                      // trial does not seem to start in secret. Not for a
                      // home that stays free. No amount here (review 7,
                      // fix 5): the price is on the trial card in Today's
                      // one box.
                      else if (_step == _stepCount - 1 &&
                          !_freeForGood &&
                          // Update 2 (u2settings, D88): no promise of 21
                          // free days after a wipe, a restore or a
                          // purchase.
                          freshTrialFor(_access))
                        Padding(
                          key: const ValueKey('stap_proefregel'),
                          padding: const EdgeInsets.only(top: 16),
                          // Review 7, fix 5: one line; the rest is on the
                          // trial card in Today's one box.
                          child: Text(
                              // R5-B (user test, iPhone): there the trial
                              // never starts by itself: say where its
                              // button is. P002-2: with panels (or
                              // off-grid) also what stays free, as the iOS
                              // trial card.
                              usesAppleTrial
                                  ? S.proefStartIosLater(Access.trialDays)
                                  : _sunFree
                                      ? S.proefEenRegelZon(Access.trialDays)
                                      : _noPanelsTrialLine(
                                          _cheapHoursFreeLine),
                              key: const ValueKey('proef_regel'),
                              style: Theme.of(context).textTheme.bodyMedium),
                        ),
              // A new phone (top 10, 5) or a housemate's code (review 6,
              // §13.6): review 7, fix 25: one small link for both.
              if (_step == 0) ...[
                const SizedBox(height: 8),
                // Alignment round (30 Nov 2026): at the text edge, as
                // "Wat de app verstuurt" above it, not centred.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const ValueKey('al_elders'),
                    style: startEdgeLink(),
                    // Busy with the old phone's file or a housemate's
                    // settings: said here, where it was tapped.
                    icon: _busy
                        ? SizedBox.square(
                            key: const ValueKey('al_elders_bezig'),
                            dimension: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, semanticsLabel: S.winkelBezig))
                        : const AppIcon(Icons.devices_outlined),
                    label: Text(S.alElders, textAlign: TextAlign.start),
                    onPressed: _busy ? null : _elsewhere,
                  ),
                ),
                // Afgewezen 1485: an example day, labelled so, without
                // amounts; under the other links, so nothing moves.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: const ValueKey('welkom_voorbeeld'),
                    style: startEdgeLink(),
                    icon: const AppIcon(Icons.wb_sunny_outlined),
                    label: Text(S.voorbeeldKnop, textAlign: TextAlign.start),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const ExampleDayScreen())),
                  ),
                ),
              ],
                        ],
                      )))))),
              // 14 Dec 2026: the line shows only while there is more.
              SizedBox(
                height: 12,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ValueListenableBuilder<bool>(
                    valueListenable: _moreBelow,
                    builder: (context, more, _) => Visibility(
                      visible: more,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: const Divider(
                          key: ValueKey('onboarding_meer_lijn'), height: 1),
                    ),
                  ),
                ),
              ),
              // The step's one main action wide at the bottom, "back"
              // quietly beside it. Flexible: with large text the labels
              // wrap instead of running off the screen.
              // Round 6 (AD3): at most twice the text size here. At the
              // largest iPhone sizes (310 %) on a small screen the wrapped
              // labels took the whole height: the step above shrank to
              // nothing and its town could not be tapped.
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 2,
                child: Row(
                children: [
                  if (_step > 0) ...[
                    // Narrow and quiet; the label wraps with large text.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: TextButton(
                        style: TextButton.styleFrom(
                            minimumSize: const Size(64, 52)),
                        onPressed:
                            _busy ? null : () => _go(-1),
                        child: Text(S.terug),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (_step < _stepCount - 1)
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        onPressed: _busy
                            ? null
                            : _canContinue
                            ? () => _go(1)
                            : _step == 0
                                ? (_panelAnswer == null
                                    ? _askPanels
                                    : _askCountry)
                                : () => _go(1),
                        child: Text(S.verder, textAlign: TextAlign.center),
                      ),
                    )
                  else ...[
                    // The last step: one wide button to the plan.
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52)),
                        icon: _busy
                            ? const SizedBox.square(
                                dimension: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : const AppIcon(Icons.wb_sunny_outlined),
                        label: WholeWords(child: Text(
                            _trialReady
                                ? S.proefStartKnop(Access.trialDays)
                                // P001-6 (open findings, 30 Nov 2026):
                                // one price all day shows no plan, so the
                                // last button does not promise one.
                                : _freeForGood
                                    ? S.klaar
                                    : S.zonderMelding,
                            textAlign: TextAlign.center)),
                        // Review 7, fix 6: never grey; without a place
                        // the search field asks for one.
                        onPressed: _busy
                            ? null
                            : () => _finish(withTrial: _trialReady),
                      ),
                    ),
                  ],
                ],
              )),
            ],
          ),
        ),
      ),
      ),
    ),
    );
  }

  /// Batch UI (P013-0): one step on or back. The content changes under
  /// the button, out of a screen reader's focus, so the new step is said
  /// ("Stap 2 van 3"); its title is a heading to jump to.
  void _go(int delta) {
    // Forward from the town: never with another town still typed.
    if (delta > 0 && _step == 1 && !_settlePlace()) {
      _askPlace();
      return;
    }
    // Back here later: the one line again.
    if (_step == 0) _editLangCountry = false;
    // Fixer 9 (review 25): not halfway down the next step.
    if (_stepScroll.hasClients) _stepScroll.jumpTo(0);
    setState(() => _step += delta);
    announce(context, S.stapVan(_step + 1, _stepCount));
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SectionHeading(
            child: Text(t, style: Theme.of(context).textTheme.headlineSmall)),
      );

  Widget _stepWelcome() {
    final theme = Theme.of(context);
    return CalmColumn(
      children: [
        // A phone on its side or half a screen: the first words and the
        // question need the room more than the picture does.
        if (MediaQuery.sizeOf(context).height >= 380) ...[
          const HorizonArt(),
          const SizedBox(height: 16),
        ],
        // A heading to jump to, as every other step's title ([_title]).
        SectionHeading(
            child: WholeWords(child: Text(S.welkomTitel,
                style: theme.textTheme.headlineMedium))),
        const SizedBox(height: 8),
        // R3-D (review 6, §2.8): two sentences, then one small line.
        Text(S.welkomUitleg,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text(S.welkomKlein,
            key: const ValueKey('welkom_klein'),
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        // Update 4 (u4onboard): the question right under the welcome
        // text (kernflow §2: title, line, question), above the language
        // and country line: on a 360–393 dp phone "Nee" was under the
        // fold while "Ja" stood chosen, so a home without panels went on
        // with ten panels it does not have.
        const SizedBox(height: 16),
        if (_panelsAsked && _panelAnswer == null) ...[
          Semantics(
            key: _panelsKey,
            liveRegion: true,
            child: Text(S.kiesEerstJaNee,
                key: const ValueKey('kies_eerst_ja_nee'),
                style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.error)),
          ),
          const SizedBox(height: 8),
        ],
        // Panels, none, or off-grid (kWh and the battery instead of
        // money, and no question about net metering).
        PanelsQuestion(
          value: _panelAnswer,
          // R3-D (review 6, §2.8): the first question is the main thing
          // on this screen.
          large: true,
          plugInPanels: _plugInWordNeutral,
          onChanged: (a) {
            // Fixer 10 (r26): a balcony set's micro-inverter switches off
            // without a grid: off-grid has no balcony chip, and one picked
            // before goes back to the roof.
            if (a == PanelAnswer.offGrid &&
                _panelPlace == PanelPlace.plugInOnly) {
              _pickPanelPlace(PanelPlace.roof);
            }
            setState(() {
            _panelAnswer = a;
            // Another answer keeps the battery filled in so far ([_finish]
            // only takes it along off the grid): back is back.
            if (a == PanelAnswer.offGrid) _offGrid ??= const OffGrid();
          });
          },
        ),
        if (_panelAnswer == PanelAnswer.yes &&
            _country == Country.world &&
            legacyNettingSchemes.containsKey(_worldCc)) ...[
          const SizedBox(height: 8),
          SunSwitchTile(
            contentPadding: EdgeInsets.zero,
            title: Text(S.oudeRegelingVraag(
                S.regelingNaam(legacyNettingSchemes[_worldCc]!))),
            subtitle: Text(S.oudeRegelingUitleg),
            value: _legacyNetting,
            onChanged: (v) => setState(() => _legacyNetting = v),
          ),
        ],
        // c5pkg1 (p2-C): car and boiler, under the question so that "Nee"
        // stays above the fold (update 4, u4onboard).
        // P007-1: without panels the boiler is never asked (it follows the
        // sun), and off-grid neither is the car: the line says only what
        // the app does. Before the answer, as it was.
        if (_panelAnswer != PanelAnswer.offGrid) ...[
          const SizedBox(height: 8),
          Text(
              _panelAnswer == PanelAnswer.no
                  ? S.welkomAuto
                  : S.welkomAutoBoiler,
              key: const ValueKey('welkom_auto_boiler'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
        // GROUP-F (persona 59, someone who distrusts apps and reads the
        // privacy text first): what the app sends, before any data is
        // given (the place is on the next screen); the same screen as
        // Settings → Hulp en info. Update 4 (u4onboard): under the panels
        // question, as one of the small links of kernflow §2.
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('welkom_privacy'),
            style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: EdgeInsets.zero),
            icon: const AppIcon(Icons.privacy_tip_outlined),
            label: Text(S.privacyKopVerstuurt),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => PrivacyScreen(
                    languageCode: _language.languageCode,
                    siteCode: _language.siteCode,
                    country: _country == Country.world ? null : _country))),
          ),
        ),
        const SizedBox(height: 16),
        // The phone knows both: one line, open with "Wijzig".
        if (!_langCountryOpen) _langCountryLine(theme) else ...[
        SectionHeading(child: Text(S.taalMeertalig, style: theme.textTheme.titleMedium)),
        const SizedBox(height: 8),
        LanguagePicker(
          value: _language,
          // Fixer 8 (review 21): text only in the first-start questions,
          // as the picker's own doc says.
          reviewNoteOpensFeedback: false,
          onChanged: (l) => setState(() {
            _language = l;
            useLanguage(l);
            // Nederlands → Nederland, until a country is picked. Round 6
            // (AD10): or a town (back on this step): the town says where
            // the home is, and it was emptied without a word.
            if (!_countryChosen && _place == null) {
              _setCountry(suggestedCountryCode(l,
                  WidgetsBinding.instance.platformDispatcher.locale
                      .countryCode));
            }
          }),
        ),
        const SizedBox(height: 24),
        if (_countryAsked && _countryMissing) ...[
          Semantics(
            key: _countryKey,
            liveRegion: true,
            child: Text(S.kiesEerstLand,
                key: const ValueKey('kies_eerst_land'),
                style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.error)),
          ),
          const SizedBox(height: 8),
        ],
        CountryPicker(
          code: _country == Country.world ? _worldCc : codeOf(_country),
          onChanged: (code) => setState(() {
            // The choice stays in view, under the finger that made it.
            _editLangCountry = true;
            _countryChosen = true;
            _countryFromTown = false;
            _setCountry(code);
          }),
        ),
        ],
        // r5-b (review 5, §5.6): no money card here; the amount comes back
        // in the first week's card, after the plan has been seen once.
      ],
    );
  }

  /// R3-D (review 6, §2.10): off-grid, the battery (was a form on the
  /// welcome screen).
  Widget _stepBattery() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(S.ogKaartTitel),
          OffGridFields(
            key: const ValueKey('stap_batterij'),
            value: _offGrid,
            withSwitch: false,
            onChanged: (v) => setState(() => _offGrid = v ?? _offGrid),
          ),
        ],
      );

  /// The country came with a town picked on the second screen.
  bool _countryFromTown = false;

  void _placeChosen(Place p) {
    _showContractOnce(firstPick: _place == null);
    setState(() {
      // Another state or region may have another old scheme, or none.
      if (_country == Country.world
          ? _regionSchemeOf(p) != _regionSchemeOf(_place)
          : p.region != _place?.region) {
        _legacyNetting = false;
      }
      // Logic cycle 2, round 2 (E2): the grid company is where the
      // meter is; another town is asked again.
      if (p.name != _place?.name ||
          p.lat != _place?.lat ||
          p.lon != _place?.lon) {
        _gridCompany = null;
      }
      // A tariff preset of the old place that does not exist here
      // gives no hours: forgotten, as after a move (Settings).
      _contract = contractKeptAt(
          _contract, _trialProbe(p).tariffPlace);
      _place = p;
    });
  }

  Widget _stepPlace() {
    return CalmColumn(
      stretch: false,
      children: [
        // Without panels the question is about the home.
        _title(_panelAnswer == PanelAnswer.no ? S.plaatsVraag : S.stap1Titel),
        // P001-2 (honderd perspectieven): without panels the place is
        // first for the prices and the cheap hours, not only the weather.
        // Round 6 (AD5): off the grid there are no power prices: the
        // place is for the weather only.
        Text(switch (_panelAnswer) {
          PanelAnswer.no => S.plaatsUitlegZonder,
          PanelAnswer.offGrid => S.adPlaatsUitlegOffGrid,
          _ => S.stap1Uitleg,
        }),
        if (_placeAsked && (_place == null || _placeTyped.open)) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(_askPlaceText,
                key: const ValueKey('kies_eerst_plaats'),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.error)),
          ),
        ],
        const SizedBox(height: 16),
        // Review 6, §2.5 (R4-A): one picker everywhere (a round search
        // field, five large towns as tiles); §2.3 (R6-D1): a search
        // without a hit says what to do.
        PlacePicker(
          key: ValueKey((_country, _worldCc)),
          focusNode: _placeFocus,
          typed: _placeTyped,
          country: _country,
          countryCode: _country == Country.world ? _worldCc : null,
          selected: _place,
          // "Geen adres, geen GPS" stands right above ([stap1Uitleg]).
          privacyLine: false,
          // The same words as the standing hint said nothing new when a
          // typed name was not found: say that first.
          notFound: Text(S.geenPlaatsGevonden,
              key: const ValueKey('plaats_niet_gevonden')),
          // Review 6, §2.3: what to do when your village is not listed,
          // in the normal text size. R5-B (user test): once, not also
          // under the "not found" line that says the same.
          help: Text(S.plaatsNietGevonden,
              key: const ValueKey('plaats_hulp'),
              style: Theme.of(context).textTheme.bodyMedium),
          onSelected: _placeChosen,
          // A home abroad typed under the phone's own country: the town
          // brings its country along.
          onElsewhere: (code, p) {
            setState(() {
              _countryChosen = true;
              _countryFromTown = true;
              _setCountry(code);
            });
            _placeChosen(p);
          },
        ),
      ],
    );
  }

  /// Batch UI (P001-3): without panels the contract question appears
  /// under the town once one is picked; on a small phone it was under the
  /// fold. The first pick brings it into view (once).
  final _contractKey = GlobalKey();
  Timer? _contractWait;

  void _showContractOnce({required bool firstPick}) {
    if (!firstPick ||
        _panelAnswer != PanelAnswer.no ||
        !quickFirstAdviceEnabled) {
      return;
    }
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // The keyboard goes and the question opens first; then the page moves,
    // once, by what is really there.
    FocusManager.instance.primaryFocus?.unfocus();
    _contractWait?.cancel();
    _contractWait = Timer(still ? Duration.zero : kExpandDuration, () {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          final c = _contractKey.currentContext;
          if (c == null || !c.mounted) return;
          Scrollable.ensureVisible(c,
              duration: still ? Duration.zero : kExpandDuration,
              curve: kExpandCurve,
              alignment: 0.1);
        })
        ..scheduleFrame();
    });
  }

  /// The count the plan uses after "Weet ik niet": the usual count of the
  /// setup (10), or 2 for a plug-in set.
  int get _defaultPanels => _panelPlace == PanelPlace.plugInOnly ? 2 : 10;

  void _setPanels(int n) => setState(() {
        _panels = n;
        _panelsUnknown = false;
        // A count of its own: the typed total no longer holds (the field
        // empties; the power per panel stays as it was worked out).
        _kwpTyped = null;
      });

  /// Verbeteringen I: the total power typed in ([panelsForKwp]); null
  /// (emptied or out of range) leaves the count as it is.
  void _setKwp(double? kwp) => setState(() {
        _kwpTyped = kwp;
        if (kwp == null) return;
        final (panels, wp) = panelsForKwp(kwp);
        _panels = panels;
        _wp = wp;
        _panelsUnknown = false;
        _panelsBeforePlugIn = null;
      });

  /// One question first: about how many panels (with "Weet ik niet").
  /// Everything else has a default and sits under "Meer details"; the
  /// plan works with the defaults (internal notes
  /// §2.1). Settings keep the full detail.
  Widget _stepRoof() {
    final theme = Theme.of(context);
    return PlainSliders(
      child: CalmColumn(
      stretch: false,
      children: [
        // Kernflow B3 (§2): [Op het dak] [Balkonset] in view. KE: both
        // (roof + plug-in panels) as the third chip here, so "Meer
        // details" no longer asks the place again.
        // Off grid there is only the roof: a question with one answer,
        // already chosen, asks nothing.
        if (_panelAnswer != PanelAnswer.offGrid)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Review 7, fix 7: two chips; both, the direction and the
            // rest of the roof are in Settings → Plaats en panelen.
            // Fix 17: Australia has no word for a balcony set in the
            // rules (regels/plug_in.json): the neutral "Plug-in panels".
            for (final (p, label) in [
              (PanelPlace.roof, S.panelenOpDak),
              (
                PanelPlace.plugInOnly,
                _plugInWordNeutral ? S.stekkerDeel : S.balkonsetKnop
              ),
            ])
              ChoiceChip(
                key: ValueKey('plek_${p.name}'),
                label: ChipText(label),
                avatar: ChoiceMark(selected: _panelPlace == p),
                selected: _panelPlace == p,
                onSelected: (_) => _pickPanelPlace(p),
              ),
          ],
        ),
        // Logica-ronde 5 (round 4, open 3): where a set may not go into a
        // socket (Denmark), the setup says so when it is picked, with the
        // sentence of Settings' ⓘ.
        if (_panelPlace == PanelPlace.plugInOnly && !_plugAllowedHere) ...[
          const SizedBox(height: 8),
          Text(S.stekkerAlleenVast,
              key: const ValueKey('plek_alleen_vast'),
              style: theme.textTheme.bodyMedium),
        ],
        // Review area 12: where no plug-in rule is known (South Africa,
        // Turkey, Czechia ...), the setup says the rules are unknown
        // rather than letting the default (allowed, 800 W) speak.
        if (_panelPlace == PanelPlace.plugInOnly &&
            _plugAllowedHere &&
            !_plugRuleKnownHere) ...[
          const SizedBox(height: 8),
          Text(S.stekkerRegelsOnbekend,
              key: const ValueKey('plek_regels_onbekend'),
              style: theme.textTheme.bodyMedium),
        ],
        // Owner (24 December 2026): under the balcony advice, the rules
        // of the chosen place. The line only where the text above does
        // not already say that the rules differ per country.
        if (_panelPlace == PanelPlace.plugInOnly && _plugInProbe != null) ...[
          const SizedBox(height: 8),
          PlugInRulesLink(
              settings: _plugInProbe!,
              line: _plugAllowedHere && _plugRuleKnownHere),
        ],
        if (_panelAnswer != PanelAnswer.offGrid) const SizedBox(height: 24),
        // [_title] brings its 8 below, as on every step.
        _title(S.panelenOngeveer),
        ValueStepper(
          key: const ValueKey('panelen_stepper'),
          text: S.panelenAantal(_panels),
          // Review 6, §14.7 (R3-E): a sentence for a screen reader.
          minusTip: S.paneelMinder,
          plusTip: S.paneelMeer,
          large: true,
          // Verbeteringen I: the quote and the inverter app give kWp, not
          // a count: the sum under it, so a wrong count shows at once.
          // Not after "Weet ik niet": a guess gets no exact-looking sum.
          hint: _panelsUnknown ? null : kwpLine(_panels, _wp),
          onMinus: _panels > 1 ? () => _setPanels(_panels - 1) : null,
          onPlus: _panels < Settings.maxPanels
              ? () => _setPanels(_panels + 1)
              : null,
        ),
        // P002-3 (open findings, 30 Nov 2026): at the top of the stepper
        // one line says where a larger roof goes (a second roof part).
        if (_panels >= Settings.maxPanels)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                S.panelenMeerDan(
                    Settings.maxPanels,
                    settingsPath(
                        S.instellingen,
                        settingsPath(S.grpPlaatsPanelen,
                            settingsPath(S.grpDak, S.meerDetails)))),
                key: const ValueKey('panelen_meer_dan'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant)),
          ),
        // Review 7, fix 27: plus and minus only (no slider).
        const SizedBox(height: 8),
        Center(
          child: ChoiceChip(
            key: const ValueKey('panelen_weet_niet'),
            label: Text(S.tariefWeetNiet),
            avatar: ChoiceMark(selected: _panelsUnknown),
            selected: _panelsUnknown,
            // A second tap takes the guess back.
            onSelected: (on) => setState(() {
              if (on) {
                _panels = _defaultPanels;
                _wp = Settings.defaultWpPerPanel;
                _kwpTyped = null;
              }
              _panelsUnknown = on;
            }),
          ),
        ),
        // Verbeteringen I: who has the quote or the inverter's app knows
        // the total power (kWp), not always the count. The count and the
        // power per panel follow from it, so the total is exact.
        if (_panelPlace != PanelPlace.plugInOnly) ...[
          const SizedBox(height: 8),
          if (!_kwpOpen)
            Center(
              child: TextButton(
                key: const ValueKey('panelen_kwp_open'),
                onPressed: () => setState(() => _kwpOpen = true),
                child: Text(S.iKwpWeetIk, textAlign: TextAlign.center),
              ),
            )
          else
            DetailNumberField(
              key: const ValueKey('panelen_kwp'),
              label: S.iKwpVeld,
              helper: S.iKwpUitleg,
              suffix: S.iKwpEenheid,
              value: _kwpTyped,
              min: kMinStartKwp,
              max: kMaxStartKwp,
              onChanged: _setKwp,
            ),
        ],
        if (_panelsUnknown) ...[
          const SizedBox(height: 8),
          Text(S.panelenGeschat(S.panelenAantal(_panels)),
              key: const ValueKey('panelen_geschat'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge),
          // Once: under the direction when that is not known either.
          if (_panelPlace != PanelPlace.plugInOnly &&
              (_roofEastWest || _roofIdx != null))
            PanelsUnknownLink(country: _country),
        ],
        // Verbeteringen I: the roof's side, on this step (no extra one):
        // an east or west roof makes its sun hours earlier or later than
        // the side facing the equator the start used to take for granted.
        // "Weet ik niet" (chosen at first) keeps that side.
        if (_panelPlace != PanelPlace.plugInOnly) ...[
          const SizedBox(height: 24),
          QuestionText(S.richting),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in balconyDirectionsFor(_southern ? -1 : 1))
                ChoiceChip(
                  key: ValueKey('dak_richting_$i'),
                  label: ChipText(S.compassLong[i]),
                  avatar: ChoiceMark(
                      selected: !_roofEastWest && _roofIdx == i),
                  selected: !_roofEastWest && _roofIdx == i,
                  onSelected: (_) => setState(() {
                    _roofIdx = i;
                    _roofEastWest = false;
                  }),
                ),
              ChoiceChip(
                key: const ValueKey('dak_richting_oostwest'),
                label: ChipText(S.iOostEnWest),
                avatar: ChoiceMark(selected: _roofEastWest),
                selected: _roofEastWest,
                onSelected: (_) => setState(() {
                  _roofEastWest = true;
                  _roofIdx = null;
                }),
              ),
              ChoiceChip(
                key: const ValueKey('dak_richting_weet_niet'),
                label: ChipText(S.tariefWeetNiet),
                avatar: ChoiceMark(
                    selected: !_roofEastWest && _roofIdx == null),
                selected: !_roofEastWest && _roofIdx == null,
                onSelected: (_) => setState(() {
                  _roofIdx = null;
                  _roofEastWest = false;
                }),
              ),
            ],
          ),
          if (!_roofEastWest && _roofIdx == null) ...[
            const SizedBox(height: 8),
            Text(S.iRichtingGeschat(S.compassLong[_equatorIdx]),
                key: const ValueKey('dak_richting_geschat'),
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant)),
            PanelsUnknownLink(country: _country),
          ],
        ],
        // An old scheme is about a roof on the grid: with only a balcony set
        // there is nothing to answer, so it stands under the roof's own
        // questions.
        if (_panelPlace != PanelPlace.plugInOnly) ...[
          // Its country's old scheme is asked on the first screen, which is
          // past.
          if (_countryFromTown &&
              _panelAnswer == PanelAnswer.yes &&
              _country == Country.world &&
              legacyNettingSchemes.containsKey(_worldCc)) ...[
            const SizedBox(height: 24),
            SunSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(S.oudeRegelingVraag(
                  S.regelingNaam(legacyNettingSchemes[_worldCc]!))),
              subtitle: Text(S.oudeRegelingUitleg),
              value: _legacyNetting,
              onChanged: (v) => setState(() => _legacyNetting = v),
            ),
          ],
          // A state with an old scheme of its own (California's NEM 1.0/2.0):
          // known only now the town is picked.
          if (_panelAnswer == PanelAnswer.yes &&
              _regionSchemeOf(_place) != null) ...[
            const SizedBox(height: 24),
            SunSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(S.oudeRegelingVraag(
                  S.regelingNaam(_regionSchemeOf(_place)!))),
              subtitle: Text(S.oudeRegelingUitleg),
              value: _legacyNetting,
              onChanged: (v) => setState(() => _legacyNetting = v),
            ),
          ],
          // A region with an old net-metering scheme (Wallonia). Abroad the
          // question comes with the country, on the first screen.
          if (_panelAnswer == PanelAnswer.yes &&
              _country != Country.world &&
              legacySchemeFor(_country, null, _place?.region) != null) ...[
            const SizedBox(height: 24),
            SunSwitchTile(
              contentPadding: EdgeInsets.zero,
              title: Text(S.oudeRegelingVraag(S.regelingNaam(
                  legacySchemeFor(_country, null, _place?.region)!))),
              subtitle: Text(S.oudeRegelingUitleg),
              value: _legacyNetting,
              onChanged: (v) => setState(() => _legacyNetting = v),
            ),
          ],
        ],
        // Batch UI (P010-0): a balcony faces where the building does; the
        // upright set's hours depend on it. A field with a default (the
        // side facing the equator) on this screen, no extra step.
        if (_panelPlace == PanelPlace.plugInOnly) ...[
          const SizedBox(height: 24),
          QuestionText(S.richting),
          const SizedBox(height: 8),
          // Owner (24 December 2026): the same compass as the direction
          // in Settings (CompassPicker), the same compass index.
          CompassPicker(
            keyPrefix: 'balkon_richting',
            // No side marked until one is picked: "Weet ik niet" is.
            selected: _compassPicked ?? -1,
            onSelected: (i) => setState(() {
              _compassPicked = i;
            }),
          ),
          const SizedBox(height: 8),
          // As for a roof: who does not know the side says so, instead of
          // leaving a south that looks like their own answer.
          Center(
            child: ChoiceChip(
              key: const ValueKey('balkon_richting_weet_niet'),
              label: ChipText(S.tariefWeetNiet),
              avatar: ChoiceMark(selected: _compassPicked == null),
              selected: _compassPicked == null,
              onSelected: (_) => setState(() => _compassPicked = null),
            ),
          ),
          if (_compassPicked == null) ...[
            const SizedBox(height: 8),
            Text(S.iRichtingGeschat(S.compassLong[_equatorIdx]),
                key: const ValueKey('balkon_richting_geschat'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant)),
          ],
        ],
      ],
      ),
    );
  }

  /// Fix 17: Australia has no word for a balcony set in the rules
  /// (regels/plug_in.json): the neutral "plug-in panels", on the chip and
  /// (round 6, AD8) on the welcome step's line under "Ja" and "Nee".
  bool get _plugInWordNeutral =>
      (_country == Country.world ? _worldCc : codeOf(_country)) == 'AU';

  /// The chosen place as settings with only a balcony set, for the
  /// rules link ([PlugInRulesLink]); null before a place is chosen.
  Settings? get _plugInProbe {
    final p = _place;
    if (p == null) return null;
    return Settings(
        country: _country,
        placeName: p.name,
        lat: p.lat,
        lon: p.lon,
        placeCc: p.cc,
        placeRegion: p.region,
        placeArea: p.area,
        plugInSolar: true);
  }

  /// Whether a plug-in set may go into a socket at the chosen place
  /// ([plugInByPlugAllowed]; not in Denmark).
  bool get _plugAllowedHere {
    final p = _place;
    final world = _country == Country.world;
    return plugInByPlugAllowed(_country,
        cc: world ? (p?.cc ?? _worldCc) : null,
        adm: world && p != null ? worldRegionOf(p.cc, p.name, p.area) : null,
        region: world ? null : p?.region); // u1price (C20)
  }

  /// Whether the app knows the plug-in rule at the chosen place
  /// ([plugInRuleFor]).
  bool get _plugRuleKnownHere {
    final p = _place;
    final world = _country == Country.world;
    return plugInRuleFor(_country,
            cc: world ? (p?.cc ?? _worldCc) : null,
            adm: world && p != null ? worldRegionOf(p.cc, p.name, p.area) : null,
            region: world ? null : p?.region) !=
        null;
  }

  void _pickPanelPlace(PanelPlace p) => setState(() {
        final only = p == PanelPlace.plugInOnly;
        if (only) {
          // Verbeteringen I: a balcony set has its own panels: the total
          // typed for a roof does not carry over.
          _wp = Settings.defaultWpPerPanel;
          _kwpTyped = null;
          _kwpOpen = false;
        }
        if (only && _panelPlace != p && _panels > 4) {
          // A balcony set has few panels.
          _panelsBeforePlugIn = _panels;
          _panels = 2;
        } else if (!only && _panelsBeforePlugIn != null) {
          // Chosen back by mistake: the old count returns.
          _panels = _panelsBeforePlugIn!;
          _panelsBeforePlugIn = null;
        }
        _panelPlace = p;
        // "Weet ik niet" follows the place: 2 for a balcony set, 10 else.
        if (_panelsUnknown) {
          _panels = _defaultPanels;
          _panelsBeforePlugIn = null;
        }
      });

  /// "Hoe betaal je je stroom?": the hours here, the prices later in
  /// Settings (design §0: at most three questions at the start).
  Widget _stepContract() {
    final p = _place;
    final place = TariffPlace(_country,
        cc: _country == Country.world ? (p?.cc ?? _worldCc) : null,
        adm: _country == Country.world && p != null
            ? worldRegionOf(p.cc, p.name, p.area)
            : null,
        region: p?.region,
        placeName: p?.name ?? '',
        area: p?.area,
        lat: p?.lat,
        lon: p?.lon);
    final probe = p == null
        ? null
        : Settings(
            country: _country,
            placeName: p.name,
            lat: p.lat,
            lon: p.lon,
            placeCc: p.cc,
            placeRegion: p.region,
            placeArea: p.area);
    return CalmColumn(
      children: [
        // [_title] brings its 8 below, as on every step.
        _title(S.contractVraag),
        ContractFields(
          // Another place: other presets.
          key: ValueKey('${_country.name}|${p?.name}'),
          value: _contract,
          place: place,
          currency: currencyFor(_country, _worldCc),
          offersDynamic: probe != null && offersDynamicPrices(probe),
          pricesStopped: probe != null && energinetPricesStopped(probe),
          onChanged: (c) => setState(() => _contract = c),
          hasPanels: _panelAnswer != PanelAnswer.no,
        ),
        // Denmark: the grid company, optional (review 4, #22).
        if (probe != null && _asksGridCompany(probe)) ...[
          const SizedBox(height: 8),
          ListTile(
            key: const ValueKey('start_netbedrijf'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(Icons.electrical_services_outlined),
            title: Text(S.netbedrijfVraag),
            subtitle: Text(_gridCompany?.name ?? S.netbedrijfHint),
            trailing: const AppIcon(Icons.chevron_right),
            onTap: _pickGridCompany,
          ),
        ],
      ],
    );
  }

  /// Whether the start asks for the grid company: Denmark with the
  /// mirror, not with own cheap hours (those are what the user pays), as
  /// in Settings.
  bool _asksGridCompany(Settings probe) =>
      DkGridStore.offered(probe) &&
      _contract?.kind != ContractKind.timeOfUse;

  /// The list of grid companies ([GridCompanyScreen]): "Weet ik niet" on
  /// top clears the pick; back keeps it.
  Future<void> _pickGridCompany() async {
    final picked = await Navigator.of(context).push<GridCompany>(
        MaterialPageRoute(
            builder: (_) => GridCompanyScreen(current: _gridCompany?.id)));
    if (picked == null || !mounted) return;
    setState(() => _gridCompany = picked.id.isEmpty ? null : picked);
  }

  /// The language and country fields are open: after "Wijzig", or when
  /// the phone gives no country to show.
  bool get _langCountryOpen =>
      _editLangCountry || (_country == Country.world && _worldCc == null);

  /// "[NL] Nederland · Nederlands   Wijzig": what the phone said, in one
  /// line (product decision, 7 November 2026).
  Widget _langCountryLine(ThemeData theme) {
    final world = _country == Country.world;
    final name = world ? worldCountryName(_worldCc!) : S.countryName(_country);
    final cc = world ? _worldCc : codeOf(_country);
    return LayoutBuilder(
      builder: (context, box) => Row(
        key: const ValueKey('taal_land_regel'),
        children: [
          AppIcon(Icons.translate, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          CountryBadge(cc),
          const SizedBox(width: 8),
          Expanded(
            child: WholeWords(child: Text('$name · ${_language.nativeName}',
                style: theme.textTheme.titleMedium)),
          ),
          // As wide as its word, at most 40% of the line: a long word
          // (hu) at large text wraps inside the button instead of pushing
          // the row past the screen edge.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * 0.4),
            child: TextButton(
              key: const ValueKey('taal_land_wijzig'),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _editLangCountry = true),
              child: WholeWords(child: Text(S.taalLandWijzig, textAlign: TextAlign.center)),
            ),
          ),
        ],
      ),
    );
  }

  /// iOS: the trial can start once its terms, price included, are on
  /// the screen.
  bool get _trialReady => _showsTrial && _fullPrice != null && _trialThere;

  /// iOS, before the trial starts: how long it lasts, what closes after
  /// it and what the full version costs (App Review Guidelines 3.1.1).
  /// "Niet nu" ends the setup without the trial.
  Widget _trialCard() {
    final theme = Theme.of(context);
    final price = _fullPrice;
    return Card(
      key: const ValueKey('proef_intro'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeading(child: Text(S.proefStartTitel(Access.trialDays),
                style: theme.textTheme.titleMedium)),
            const SizedBox(height: 8),
            // Without panels car and boiler follow no sun: the short
            // line. Fixer 8 (review 22): fixed cheap hours or hourly
            // prices stay free after it (paywall.dart, §25.1).
            Text(_sunFree
                ? S.proefStartUitleg(Access.trialDays)
                : S.proefStartKort(Access.trialDays)),
            if (_cheapHoursStayFree) ...[
              const SizedBox(height: 8),
              Text(_cheapHoursFreeLine!,
                  key: const ValueKey('proef_gratis_dal')),
            ],
            // R5-B (user test, iPhone): what Apple asks after the tap.
            const SizedBox(height: 8),
            Text(S.proefAppleVraagt,
                key: const ValueKey('proef_apple_vraagt')),
            const SizedBox(height: 12),
            Text(S.proefStartDicht,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            // Lux round: off-grid has no car and boiler on the price
            // either (as the buy card, PaywallCard._basePoints).
            for (final point in _panelAnswer == PanelAnswer.no ||
                    _panelAnswer == PanelAnswer.offGrid
                ? S.koopPunten.take(S.koopPunten.length - 1)
                : S.koopPunten)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LineIcon(
                        AppIcon(Icons.lock_outline,
                            size: scaledIconSize(context, 18),
                            color: theme.colorScheme.onSurfaceVariant),
                        null),
                    const SizedBox(width: 8),
                    Expanded(child: Text(point)),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Text(price == null ? S.eenmalig : S.proefStartPrijs(price),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (_trialReady)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const ValueKey('proef_niet_nu'),
                  onPressed: _busy
                      ? null
                      : _place == null
                          ? _askPlace
                          : () => _finish(),
                  child: Text(S.nietNu),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Verbeteringen I: the range of the total power the start takes: one
/// panel of 100 Wp up to [Settings.maxPanels] panels of
/// [Settings.maxWpPerPanel].
const kMinStartKwp = 0.1;
const kMaxStartKwp = Settings.maxPanels * Settings.maxWpPerPanel / 1000;

/// Verbeteringen I: a total power of [kwp] kWp as a count of panels and
/// the power per panel the stored setup has (no field of its own for the
/// total): the count of usual panels ([Settings.defaultWpPerPanel]) that
/// comes closest, then the power per panel that makes the total exact
/// (to the watt), within what Settings takes (100 to
/// [Settings.maxWpPerPanel] Wp).
(int, int) panelsForKwp(double kwp) {
  final watts = kwp * 1000;
  final panels = (watts / Settings.defaultWpPerPanel)
      .round()
      .clamp(1, Settings.maxPanels);
  final wp = (watts / panels).round().clamp(100, Settings.maxWpPerPanel);
  return (panels, wp);
}

/// Verbeteringen I: "Samen ongeveer 4,3 kWp (430 Wp per paneel)" for
/// [panels] of [wp] watt-peak each: two decimals below 1 kWp, one below
/// 100, none above.
String kwpLine(int panels, int wp) {
  final kwp = panels * wp / 1000;
  return S.iKwpSamen(
      S.decimal(kwp, digits: kwp < 1 ? 2 : kwp < 100 ? 1 : 0), S.wp(wp));
}

/// Review 15 A3: whether the phone's region [cc] is a country outside
/// Europe while its clock ([offset]) is on European time (UTC+0 to +3):
/// then the region is a language setting, not where the user lives.
///
/// C36 (update 1, u1house): not when that country itself can have this
/// offset ([_nearHours]): Saudi Arabia at +3, Israel or Egypt at +2/+3,
/// South Africa at +2, Morocco at +0/+1 are where those phones are.
bool looksAway(String cc, Duration offset) {
  final c = cc.toUpperCase();
  if (europeCodes.contains(c) ||
      offset < Duration.zero ||
      offset > const Duration(hours: 3)) {
    return false;
  }
  final hours = _nearHours[c];
  return hours == null ||
      offset.inMinutes % 60 != 0 ||
      !hours.contains(offset.inHours);
}

/// C36: countries outside [europeCodes] whose clocks (standard or summer time)
/// can be at UTC+0 to +3, with those whole hours. Countries outside this
/// list never are.
const _nearHours = <String, Set<int>>{
  // North and West Africa.
  'MA': {0, 1}, 'EH': {0, 1}, 'DZ': {1}, 'TN': {1}, 'LY': {2},
  'MR': {0}, 'SN': {0}, 'GM': {0}, 'GW': {0}, 'GN': {0}, 'SL': {0},
  'LR': {0}, 'CI': {0}, 'ML': {0}, 'BF': {0}, 'GH': {0}, 'TG': {0},
  'ST': {0}, 'SH': {0}, 'BJ': {1}, 'NE': {1}, 'NG': {1}, 'TD': {1},
  'CM': {1}, 'CF': {1}, 'GQ': {1}, 'GA': {1}, 'CG': {1}, 'CD': {1, 2},
  'AO': {1},
  // East and southern Africa.
  'EG': {2, 3}, 'SD': {2}, 'SS': {2}, 'ER': {3}, 'ET': {3}, 'DJ': {3},
  'SO': {3}, 'KE': {3}, 'UG': {3}, 'TZ': {3}, 'RW': {2}, 'BI': {2},
  'ZM': {2}, 'MW': {2}, 'MZ': {2}, 'ZW': {2}, 'BW': {2}, 'NA': {2},
  'ZA': {2}, 'LS': {2}, 'SZ': {2}, 'MG': {3}, 'KM': {3}, 'YT': {3},
  // The Middle East, and Russia west of the Urals.
  'IL': {2, 3}, 'PS': {2, 3}, 'LB': {2, 3}, 'JO': {3}, 'SY': {3},
  'IQ': {3}, 'SA': {3}, 'YE': {3}, 'KW': {3}, 'BH': {3}, 'QA': {3},
  'RU': {2, 3},
};

/// Tests: the phone's offset from UTC as [looksAway] reads it (null: the
/// real one).
Duration? debugClockOffset;
