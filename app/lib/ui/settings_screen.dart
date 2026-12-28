import 'dart:async';
import 'dart:convert';

import '../data/age_signal.dart';
import 'devices_screen.dart';
import 'package:flutter/material.dart';

import '../background/notifications.dart';
import '../background/scheduler.dart' show runMorningPipeline;
import '../background/widget_sync.dart' show clearWidgetDays;
import '../config.dart';
import '../core/place_clock.dart';
import '../data/access.dart';
import '../data/savings.dart';
import '../data/settings.dart';
import '../data/sun_log.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/household.dart';
import 'setup_fields.dart';
import '../data/profiles.dart';
import 'home.dart';
import 'theme.dart';
import 'today/ask_cards.dart' show notifyAnswered;
import 'today/messages_off_line.dart'
    show phoneBlocksMessages, checkPhoneBlocksMessages;
import 'calm_column.dart' show HoldTapped;
import 'content_width.dart';
import 'settings/appliances_group.dart';
import 'settings/car_boiler_group.dart';
import 'settings/contract_group.dart';
import 'settings/full_version_group.dart';
import 'settings/help_group.dart';
import 'settings/home_away_group.dart';
import 'settings/household_group.dart';
import 'settings/houses_group.dart';
import 'settings/language_group.dart';
import 'settings/move_group.dart';
import 'settings/notifications_group.dart';
import 'settings/off_grid_group.dart';
import 'settings/place_group.dart';
import 'settings/roof_group.dart';
import 'settings/settings_group.dart';
import 'announce.dart' show keepBar;
import 'save_or_say.dart';
import 'bar_action.dart';

// Each group in its own file under settings/ (review 4, nr. 53); these
// two stay importable from here.
export 'settings/notifications_group.dart'
    show morningTimeChoices, eveningTimeChoices;
export 'settings/roof_group.dart' show applyPanelAnswer;

/// Update 2 (u2settings, D8): counts each time Settings was left (or the
/// app hidden) with changed settings, after [replanAfterSettings] started.
/// Today listens and draws its plan again, whichever way Settings was
/// opened (the gear, "Wat is nieuw", Savings, the contract card).
final settingsReplanned = ValueNotifier<int>(0);

/// Update 2 (u2settings, D8): what follows a change in Settings, the same
/// for every way in and out: the messages, the widget and the shortcuts
/// planned again (with an iOS button set in the new language,
/// Notifications._useCategory). Before, only Today's gear did this after
/// the screen closed: a pause chosen here and then Home still let
/// tonight's and tomorrow's messages come. Tests replace it.
Future<void> Function() replanAfterSettings = () => runMorningPipeline()
    .catchError((Object e) => logError('fg.pipeline', e));

/// Update 3 (u3msg): what [SettingsScreen] compares to decide whether
/// leaving it plans again (the stored form of [s]). Today's gear uses the
/// same key, so one pipeline run follows, not two.
String settingsPlanKey(Settings s) {
  try {
    return jsonEncode(s.toJson());
  } catch (_) {
    return '';
  }
}

/// Tester kHouses, round 2 (30 Nov 2026): after a switch of house. What
/// the messages and the widget show (and plan) is about the house left,
/// and their buttons ("Wasmachine aangezet", "Vandaag niet") act on the
/// house in use: a tap would log the old house's run in the new one. All
/// of it goes; the new house's plan writes its own when the app starts
/// over in it (replanFromApp). Never throws.
Future<void> leaveHouseMessages() async {
  try {
    await Notifications.cancelAllMessages();
  } catch (e) {
    await logError('houses.messages', e, typeOnly: true);
  }
  try {
    await clearWidgetDays();
  } catch (e) {
    await logError('houses.widget', e, typeOnly: true);
  }
}

/// Group H (round 2): the first element under [context] whose widget has
/// one of [keys], tried in that order; null when none is built.
@visibleForTesting
BuildContext? settingsElementByKey(
    BuildContext context, List<Key> keys) {
  final found = <Key, Element>{};
  void visit(Element e) {
    final k = e.widget.key;
    if (k != null && keys.contains(k)) found.putIfAbsent(k, () => e);
    e.visitChildElements(visit);
  }

  context.visitChildElements(visit);
  for (final k in keys) {
    if (found[k] case final e?) return e;
  }
  return null;
}

/// A place in Settings another screen can open: the main group it is in
/// and what comes into view, tried in this order.
enum SettingsSpot {
  panels('hoofd1', ['groep2']),
  panelDetails('hoofd1', ['panelen_details', 'groep2']),
  battery(
      'hoofd1', ['thuisbatterij_vraag', 'stekkerbatterij_vraag', 'groep2']),
  offGrid('hoofd1', ['groep_offgrid', 'hoofd1']),
  appliances('hoofd3', ['hoofd3']),
  carBoiler('hoofd3', ['groep4', 'hoofd3']),
  home('hoofd4', ['groep_thuis', 'hoofd4']),

  /// From Android's own notification page (SettingsLinkActivity.kt).
  messages('hoofd4', ['groep5', 'hoofd4']);

  const SettingsSpot(this.group, this.targets);
  final String group;
  final List<String> targets;
}

/// Opens Settings at [spot] for a line that names a wrong assumption.
Future<void> openSettingsAt(
        BuildContext context, Settings settings, SettingsSpot spot) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => SettingsScreen(settings: settings, openAt: spot)));

class SettingsScreen extends StatefulWidget {
  final Settings settings;

  /// Opened from "Stroomprijs invullen": the tariff group open and in view.
  final bool openTariff;

  /// Opened from "Kies je goedkope uren" with panels: "Hoe betaal je je
  /// stroom?" open and in view.
  final bool openContract;

  /// Review 6, §11.12 (R4-A): opened from "Bekijk de volledige versie":
  /// the group "SunMoment volledig" open and in view.
  final bool openFull;

  /// 1.0.19 "Wat is er nieuw" (the automatic backup): the group "App"
  /// open, scrolled to "Je gegevens" ([MoveGroup]).
  final bool openData;

  /// 1.0.33 "Wat is er nieuw" (linking for everyone): the group "Plaats
  /// en panelen" open, scrolled to the linked devices ([DevicesPart]).
  final bool openDevices;

  /// 1.0.33 "Wat is er nieuw" (housemates with an invite): the group
  /// "App" open, scrolled to "Huisgenoten" (only there with a sync
  /// server; else the group alone).
  final bool openHousehold;

  /// Core batch (P004-0): opened from the battery question on Today: the
  /// group with the panels and the battery open, for its size.
  final bool openBattery;

  /// Fixer 99 (r254): opened from the assumption chips on Today: also
  /// the fold "Meer details" with the direction, roof and watts open.
  final bool openPanelDetails;

  /// Opened from an assumption ("Waar rekent de app mee?", "Waarom?").
  final SettingsSpot? openAt;
  const SettingsScreen(
      {super.key,
      required this.settings,
      this.openTariff = false,
      this.openContract = false,
      this.openFull = false,
      this.openData = false,
      this.openDevices = false,
      this.openHousehold = false,
      this.openBattery = false,
      this.openPanelDetails = false,
      this.openAt});

  /// The contract's group is the one to open and show.
  bool get _toContract => openContract || (openTariff && !settings.hasPanels);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    implements SettingsHost {
  @override
  Settings get s => widget.settings;

  // Fixer 99 (r254).
  @override
  bool get openPanelDetails =>
      widget.openPanelDetails || widget.openAt == SettingsSpot.panelDetails;

  @override
  int? panelsBeforeSteps;

  @override
  PriceChange? droppedPriceChange;

  @override
  List<RoofPart>? partsBeforeSteps;

  @override
  int? panelsBeforePlugIn;

  /// Two roof sides before "only plug-in" was chosen: they return when the
  /// roof is chosen back.
  @override
  bool twoSidedBeforePlugIn = false;

  @override
  double? tiltBeforePlugIn;

  @override
  double? azimuthBeforePlugIn;

  // The yearly yield and correction as the screen opened: typing the same
  // value back must not wipe weeks of daily answers.
  @override
  late final double? yearlyAtOpen;

  @override
  late final double calibrationAtOpen;

  // Fixer 12: the place as the screen opened ([placeAsAtOpen]).
  late final double _latAtOpen;
  late final double _lonAtOpen;

  @override
  bool get placeAsAtOpen => s.lat == _latAtOpen && s.lon == _lonAtOpen;

  @override
  Access? access;

  @override
  Household? household;

  // Not linked: the key did not come back with a restored backup (iOS).
  @override
  bool householdLost = false;

  // The sun log, for the learned "how often a week".
  @override
  List<String> logEntries = const [];

  // r4-p (#54): the houses; the group "Huizen" only with more than one.
  Houses? houses;

  @override
  Future<void> loadAccess() async {
    final a = await Access.load();
    final h = await Household.load();
    final lost = h == null && await Household.keyLost();
    final houses = await Houses.load();
    List<String>? entries;
    try {
      entries = (await SunLog.load()).entries;
    } catch (e) {
      // Without the log the usual numbers show.
    }
    if (mounted) {
      setState(() {
        access = a;
        household = h;
        householdLost = lost;
        this.houses = houses;
        if (entries != null) logEntries = entries;
      });
    }
  }

  late final AppLifecycleListener _lifecycle;

  /// Update 2 (u2settings, D8): the settings as last planned.
  late String _planned;
  String _fingerprint() => settingsPlanKey(s);

  @override
  Future<void> replanNow() async {
    final now = _fingerprint();
    if (now == _planned) return;
    _planned = now;
    settingsReplanned.value++;
    await replanAfterSettings();
  }

  /// Every change here goes through this: the suggested German feed-in
  /// limit follows the panels ([Settings.followDeCap]).
  @override
  void setState(VoidCallback fn) => super.setState(() {
        final suggested = s.deCapLimitW;
        fn();
        s.followDeCap(suggested);
      });

  void _onPhoneBlocks() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _planned = _fingerprint();
    final known = loadAccess();
    // Review 9 #4 (R9B): whether the phone blocks the messages, now and
    // when the user comes back from the phone's settings.
    phoneBlocksMessages.addListener(_onPhoneBlocks);
    unawaited(checkPhoneBlocksMessages());
    _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(checkPhoneBlocksMessages()),
        // Update 2 (u2settings, D8): Home pressed or the phone locked
        // while here: the change holds now, not at the next app open.
        onHide: () => unawaited(replanNow()));
    // A roof with "two sides" (onboarding, older versions) shows as two
    // roof parts, but only becomes them on the first change there: just
    // opening Settings changes nothing (the yield watchdog's yardstick
    // depends on [Settings.twoSided]).
    yearlyAtOpen = s.yearlyKwh;
    calibrationAtOpen = s.calibration;
    _latAtOpen = s.lat;
    _lonAtOpen = s.lon;
    if (widget.openTariff ||
        widget.openContract ||
        widget.openFull ||
        widget.openData ||
        widget.openDevices ||
        widget.openHousehold) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        // The purchase card comes once it is known who has what: only then
        // is there something to bring into view.
        if (widget.openFull) {
          await known;
          if (!mounted) return;
          // And open: a page that still grows cannot scroll that far.
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) return;
          final open = SunMotion.of(context, kExpandDuration);
          if (open > Duration.zero) await Future<void>.delayed(open);
          if (!mounted) return;
        }
        final c = (widget.openFull
                ? _fullKey
                : widget.openData
                    ? _dataKey
                    : widget.openDevices
                        ? _devicesKey
                        : widget.openHousehold
                            ? _householdKey
                            : tariffKey)
            .currentContext;
        if (c != null && c.mounted) {
          // At once when the phone asks for no animations.
          final still = MediaQuery.maybeDisableAnimationsOf(c) ?? false;
          Scrollable.ensureVisible(c,
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 300));
        }
      });
    } else if (widget.openPanelDetails ||
        widget.openBattery ||
        widget.openAt != null) {
      // Group H (round 2): opened from Today's assumption chips or the
      // battery question: the group opened, but its panels' "Meer
      // details" (direction, tilt, watts: what the timer's hours rest
      // on) or the battery question stood below the place, out of sight.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = settingsElementByKey(context, [
          if (widget.openAt case final spot?)
            for (final k in spot.targets) ValueKey(k),
          if (widget.openPanelDetails) const ValueKey('panelen_details'),
          const ValueKey('thuisbatterij_vraag'),
          const ValueKey('stekkerbatterij_vraag'),
          const ValueKey('groep2'),
        ]);
        if (target == null) return;
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        // Its top at the top: the open fold is often taller than the
        // screen, and its first rows are the ones asked for.
        Scrollable.ensureVisible(target,
            duration:
                still ? Duration.zero : const Duration(milliseconds: 300));
      });
    }
  }

  @override
  late final yearlyCtrl = TextEditingController(
      text: s.yearlyKwh == null ? '' : s.yearlyKwh!.round().toString());

  /// The own tariff as entered; only one in this country's currency.
  @override
  OwnTariff? get ownHere =>
      s.ownTariff?.currency == s.currency ? s.ownTariff : null;

  @override
  late final priceCtrl = TextEditingController(text: amountText(ownHere?.price));

  @override
  late final exportCtrl =
      TextEditingController(text: amountText(ownHere?.export));

  // terugleverkosten (the Netherlands only, [asksExportCost]).
  @override
  late final costCtrl =
      TextEditingController(text: amountText(ownHere?.exportCost));

  @override
  final tariffKey = GlobalKey();

  @override
  String amountText(double? v) =>
      v == null || s.currency == null ? '' : S.perKwhInput(v, s.currency!);

  @override
  Future<void> save() async {
    // Group J (98): a phone that cannot store is said ([saveOrSay]).
    await saveOrSay(context, s, where: 'settings.save', retry: save);
  }

  @override
  void dispose() {
    // Update 2 (u2settings, D8, D38): leaving Settings, by any route:
    // planned again when something changed, and the undo bar goes (its
    // button needs this screen).
    unawaited(replanNow());
    hideSettingsUndo();
    phoneBlocksMessages.removeListener(_onPhoneBlocks);
    _lifecycle.dispose();
    _openGroup.dispose();
    yearlyCtrl.dispose();
    priceCtrl.dispose();
    exportCtrl.dispose();
    costCtrl.dispose();
    super.dispose();
  }

  /// Switching a notification on asks Android for permission (13+) first;
  /// only a yes switches it on ([apply]; [undo] is not needed then); a no
  /// leaves it off, and the message says
  /// where to turn it on. Returns whether it is on.
  @override
  Future<bool> enableNotifications(
      void Function() apply, void Function() undo) async {
    // Answered here: Today does not ask again (a25fix5, asks-1: nor its
    // second chance).
    notifyAnswered(s);
    // lux-4: asked first, switched on after a yes: on, then off again
    // after a no opened the "Wanneer" block and closed it a moment later.
    bool granted;
    try {
      granted = await Notifications.requestPermission();
    } catch (_) {
      // No answer from Android (no plugin): not a no.
      granted = true;
    }
    if (granted) {
      if (mounted) {
        setState(apply);
      } else {
        apply();
      }
    }
    await save();
    if (!granted) {
      if (mounted) {
        showSettingsMessage(ScaffoldMessenger.of(context), SnackBar(
          persist: keepBar(context),
          content: Text(S.meldingenGeweigerd),
          action: BarAction(
            label: S.openAppInstellingen,
            onPressed: SystemChannel.openAppSettings,
          ),
        ));
      }
    }
    return granted;
  }

  @override
  Future<void> eveningOnForAway({String? what, VoidCallback? undo}) async {
    final on = await enableNotifications(
        () => s.eveningNotification = true,
        () => s.eveningNotification = false);
    if (!on || !mounted) return;
    // One bar for both: this message took the place of "Gewijzigd: … ·
    // Ongedaan maken" of the answer that switched it on.
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..removeCurrentSnackBar();
    showSettingsUndo(
        messenger,
        SnackBar(
            key: const ValueKey('avondmelding_aan'),
            duration: const Duration(seconds: 10),
            persist: keepBar(context),
            content: Text([
              if (what != null) S.gewijzigd(what),
              S.avondmeldingAan(settingsClock(s.eveningHour, s.eveningMinute)),
            ].join('\n')),
            action: BarAction(
                label: S.ongedaanMaken,
                onPressed: () {
                  if (!mounted) return;
                  setState(() {
                    s.eveningNotification = false;
                    undo?.call();
                  });
                  save();
                })));
  }

  // Review 6, §12.4 (R3-E): the one group that is open.
  late final _openGroup = ValueNotifier<Key?>(
      widget.openTariff || widget.openContract
          ? const ValueKey('hoofd2')
          : widget.openFull
              ? const ValueKey('hoofd6')
              : widget.openData || widget.openHousehold
                  ? const ValueKey('hoofd5')
                  : widget.openBattery || widget.openDevices
                      ? const ValueKey('hoofd1')
                      : switch (widget.openAt) {
                          final spot? => ValueKey(spot.group),
                          null => null,
                        });

  @override
  void openFullGroup() {
    _openGroup.value = const ValueKey('hoofd6');
    // Once the group above has closed: the heading at the top.
    Future<void>.delayed(kExpandDuration, () {
      final c = _fullKey.currentContext;
      if (c == null || !c.mounted) return;
      final still = MediaQuery.maybeDisableAnimationsOf(c) ?? false;
      Scrollable.ensureVisible(c,
          duration: still
              ? Duration.zero
              : const Duration(milliseconds: 300));
    });
  }

  bool _opensAt(String group) => widget.openAt?.group == group;

  // Review 6, §11.12 (R4-A): where "SunMoment volledig" is, to scroll to.
  final _fullKey = GlobalKey();

  // 1.0.19: where "Je gegevens" is (the automatic backup), to scroll to.
  final _dataKey = GlobalKey();

  // 1.0.33: where the linked devices and the housemates are, to scroll to.
  final _devicesKey = GlobalKey();
  final _householdKey = GlobalKey();

  /// A change from a group widget (review 5, §8.8, [SettingsEdit]).
  void _edit(VoidCallback change) {
    setState(change);
    save();
  }

  @override
  Widget build(BuildContext context) {
    // update 4 (a50 #26): planned again as the screen is left, before the
    // screen below goes on (it sees [settingsReplanned] change and does
    // not plan a second time). [dispose] still covers any other way out.
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) unawaited(replanNow());
      },
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.instellingen))),
      // Not a lazy list: an open group must stay open while it scrolls
      // out of sight.
      body: ContentWidth(child: _stillWhenAsked(context, SettingsAccordion(
        open: _openGroup,
        child: PlainSliders(
        child: SingleChildScrollView(
        // Dragging the page closes the number pad (it has no "Gereed").
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        // Spacing standard (21 Nov 2026): 12 at the top.
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        // Owner, 24 Nov 2026: the tapped heading stays put while groups
        // open and close (internal notes).
        child: SettingsArriving(
        child: SettingsScrollAnchor(
        // What was tapped stays put when a line above it changes (the
        // group's summary, one line or two).
        child: HoldTapped(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Review 6, §12.1 (R3-E): said once, at the top: nothing
            // here waits for a "save" button.
            Padding(
              // Spacing standard (21 Nov 2026): 12 to the first group.
              // Refinement 2026-11: on the same edge as the title and the
              // cards (it stood 4 dp in, on no line), and in the quiet
              // grey of a note, below the title in rank.
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(S.instellingenMeteenBewaard,
                  key: const ValueKey('meteen_bewaard'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ),
            // Kernflow round A, A5 (§6, 13 November 2026): six groups,
            // seven since help stands apart (28 Nov 2026). The groups of
            // before are the parts inside them, with their keys and their
            // order of questions.
            ..._mainGroups(),
          ],
        ),
        ),
        ),
        ),
      ),
      )))),
    );
  }

  /// §241: with "less movement" on the phone the parts that open inside
  /// a group ("Meer details") open at once too.
  static Widget _stillWhenAsked(BuildContext context, Widget child) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false
          ? ExpansionTileTheme(
              data: ExpansionTileTheme.of(context)
                  .copyWith(expansionAnimationStyle: AnimationStyle.noAnimation),
              child: child)
          : child;

  /// The seven groups of Settings (kernflow §6): place and panels, power
  /// and price, appliances, notifications and home, the app, the full
  /// version, and help (its own group since 28 Nov 2026).
  List<Widget> _mainGroups() {
    final place = [
      PlaceGroup(this).build(),
      // The panels before the price, as in the setup: whether there
      // are panels decides which price questions follow (UX review
      // 3, idea 4).
      RoofGroup(this).build(),
      // KOPPEL-1: a meter or inverter in the home wifi (koppelen §1.1).
      // Only in a build with linking ([kDeviceLink]); the public version
      // has no row (internal notes, 1a).
      if (deviceLinkOn)
        KeyedSubtree(
            key: _devicesKey,
            child: DevicesPart(
                key: const ValueKey(DevicesPart), s: s, edit: _edit)),
      // Chosen at "Heb je zonnepanelen?" in the roof's part.
      if (s.offGrid != null)
        OffGridGroup(
            key: const ValueKey(OffGridGroup),
            s: s,
            edit: _edit,
            // fixer 41 (r114): as the messages group's lock line.
            locked: !(access?.unlocked(utcNow()) ?? true)),
    ];
    final appliances = [
      AppliancesGroup(this).build(),
      // Car and boiler follow the sun; without panels the car goes
      // on the cheap hours (top 10, 8) and the boiler is not asked.
      // update 4 (#17, u4plan): not off-grid, as the ask card on Today.
      if (s.offGrid == null)
        CarBoilerGroup(
            key: const ValueKey(CarBoilerGroup),
            s: s,
            edit: _edit,
            host: this,
            locked: !(access?.unlocked(utcNow()) ?? true)),
    ];
    final notify = [
      NotificationsGroup(this).build(),
      // Review 5, §7 (r5-f): who is home, per weekday, the pause and
      // the quiet hours.
      HomeAwayGroup(this).build(),
    ];
    final full = [
      KeyedSubtree(key: _fullKey, child: FullVersionGroup(this).build()),
    ];
    return [
      settingsMainGroup(
          key: const ValueKey('hoofd1'),
          icon: Icons.place_outlined,
          title: S.grpPlaatsPanelen,
          initiallyExpanded: widget.openBattery ||
              widget.openDevices ||
              _opensAt('hoofd1'),
          parts: place),
      // Not for a country without a currency (Antarctica), nor
      // off-grid: nothing is bought or sold there. "Stroom en prijs":
      // how you pay, and with panels your price (review 4, #22).
      if (s.currency != null && s.offGrid == null)
        settingsMainGroup(
            key: const ValueKey('hoofd2'),
            // P051-5: a price tag (app_icon.dart), not the clock of the
            // message times.
            icon: Icons.euro_outlined,
            title: S.stroomEnPrijs,
            initiallyExpanded: widget.openTariff || widget.openContract,
            parts: [ContractGroup(this).build()]),
      settingsMainGroup(
          key: const ValueKey('hoofd3'),
          icon: Icons.local_laundry_service_outlined,
          title: S.grpApparaten,
          initiallyExpanded: _opensAt('hoofd3'),
          parts: appliances),
      settingsMainGroup(
          key: const ValueKey('hoofd4'),
          icon: Icons.notifications_outlined,
          title: S.grpMeldingenThuis,
          initiallyExpanded: _opensAt('hoofd4'),
          parts: notify),
      // Language and look first: the translate icon keeps it findable
      // for who cannot read the language that is on (review 4, #22).
      settingsMainGroup(
          key: const ValueKey('hoofd5'),
          icon: Icons.translate,
          title: S.grpApp,
          initiallyExpanded: widget.openData || widget.openHousehold,
          // lux-4: what is chosen, not the names of the parts
          // ("Taal / Language · Je gegevens" read as labels).
          summary: languageSummary(s),
          parts: [
            LanguageGroup(
                key: const ValueKey(LanguageGroup), s: s, edit: _edit,
                openFull: (access?.unlocked(utcNow()) ?? true)
                    ? null
                    : openFullGroup),
            // Housemates: only when a sync server is set (config.dart).
            if (syncUrl.isNotEmpty)
              KeyedSubtree(
                  key: _householdKey,
                  // Linked already: the way to unlink stays.
                  child: household == null
                      ? NotUnderThirteen(child: HouseholdGroup(this).build())
                      : HouseholdGroup(this).build()),
            if (houses case final hs? when hs.several && housesEnabled)
              HousesGroup(
                  key: const ValueKey(HousesGroup),
                  houses: hs,
                  beforeSwitch: save,
                  onSwitched: restartInHouse,
                  onChanged: (h) => setState(() => houses = h)),
            KeyedSubtree(
              key: _dataKey,
              child: MoveGroup(
                key: const ValueKey(MoveGroup),
                houses: houses,
                beforeSwitch: save,
                onSwitched: restartInHouse,
                onImported: restartWith),
            ),
          ]),
      settingsMainGroup(
          key: const ValueKey('hoofd6'),
          icon: Icons.workspace_premium_outlined,
          title: S.volledigTitel,
          initiallyExpanded: widget.openFull,
          summary: switch (full.first) {
            KeyedSubtree(child: SettingsGroupCard(:final summary)) => summary,
            _ => null,
          },
          parts: full),
      // Owner, 28 Nov 2026: help is a menu of its own, the last one
      // (internal notes). One part, as "Stroom en prijs": under the
      // group's own title its rows stand without a second heading.
      settingsMainGroup(
          key: const ValueKey('hoofd7'),
          icon: Icons.help_outline,
          title: S.grpHulp,
          parts: [
            HelpGroup(
                key: const ValueKey(HelpGroup),
                s: s,
                replan: replanNow,
                onChanged: () {
                  if (mounted) setState(() {});
                }),
          ]),
    ];
  }

  /// After a switch of house: the app starts over with that house's
  /// settings (as after a file read in).
  Future<void> restartInHouse() async {
    await leaveHouseMessages();
    final next = await Settings.load();
    if (!mounted) return;
    if (next != null) {
      restartWith(next);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const SunMomentHome()),
          (_) => false);
    }
  }

  /// After a file was read in: the app starts over with its settings.
  @override
  void restartWith(Settings imported) {
    useLanguage(imported.language);
    useTheme(imported.appTheme);
    usePlaceZone(imported.tzName);
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SunMomentHome()),
        (_) => false);
  }

  @override
  bool get toContract => widget._toContract;

  @override
  bool get openTariff => widget.openTariff;
}
