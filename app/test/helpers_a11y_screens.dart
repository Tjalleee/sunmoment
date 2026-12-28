// Shared by the accessibility sweeps (group Y, round 5; group AP, round 7):
// every screen and dialog that can be opened on its own, the app around it
// (theme, "remove animations", text size, direction), and the checks.
//
// Moved here from extra_v5y_a11y_sweep_test.dart so the round-7 sweeps
// (extra_v7ap_*_test.dart) measure the very same screens.
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show debugTibberClientId;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart' show placeNow;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/home_prices.dart' show debugHomePriceRead;
import 'package:sunmoment/data/own_price.dart' show ownPriceDay;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/home_price_page.dart';
import 'package:sunmoment/feedback/copy_instead.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/adaptive.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/away_sheet.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/example_day_screen.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/focus_ring.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';
import 'package:sunmoment/ui/home_connect_screen.dart';
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/invite_card.dart';
import 'package:sunmoment/ui/kwh_info.dart';
import 'package:sunmoment/ui/machine_screen.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/net_log_screen.dart';
import 'package:sunmoment/ui/own_price_screen.dart';
import 'package:sunmoment/ui/rules_screen.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/epsilon_fields.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';
import 'package:sunmoment/ui/settings/outage_hours_screen.dart';
import 'package:sunmoment/core/outage_windows.dart';
import 'package:sunmoment/ui/settings/help_group.dart';
import 'package:sunmoment/ui/settings_unreadable.dart';
import 'package:sunmoment/ui/smart_plug_screen.dart';
import 'package:sunmoment/ui/special_window_sheet.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/timer_help.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/ui/settings/backup_secrets_tile.dart';
import 'package:sunmoment/ui/settings/price_change.dart';
import 'package:sunmoment/ui/today/extras.dart' show adjustHabits;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'helpers_a11y.dart';
import 'helpers_clock.dart';
import 'helpers_settings.dart';


Settings a11ySettings() {
  final p = Country.nl.defaultPlace;
  return Settings(
    language: AppLanguage.nl,
    country: Country.nl,
    placeName: p.name,
    lat: p.lat,
    lon: p.lon,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    homecomingHour: 18,
  );
}

/// "Je eigen stroomprijs" with all its parts: a linked evcc that gives the
/// prices of today (the switch), and the Tibber part of a test build.
class _OwnPriceCase extends StatefulWidget {
  const _OwnPriceCase();

  @override
  State<_OwnPriceCase> createState() => _OwnPriceCaseState();
}

class _OwnPriceCaseState extends State<_OwnPriceCase> {
  final Settings _s = a11ySettings()
    ..devices = DevicesConfig.empty.withDevice(DeviceConfig(
        protocol: DeviceProtocol.evcc,
        host: '192.168.1.20',
        label: 'evcc',
        addedAt: '2026-12-01'));

  @override
  void initState() {
    super.initState();
    debugTibberClientId = 'client-x';
    debugHomePriceRead = (_) async {
      final n = placeNow();
      final (from, to) = ownPriceDay(n.year, n.month, n.day);
      return HomePricePage(currency: 'EUR', perKwh: {
        for (var t = from; t < to; t += 900) t: 0.2 + t % 7200 / 36000,
      });
    };
  }

  @override
  void dispose() {
    debugTibberClientId = null;
    debugHomePriceRead = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      OwnPriceScreen(settings: _s, save: () async {});
}

class A11yCase {
  final String name;

  /// The screen itself, or (with [open]) the screen a dialog opens over.
  final Widget Function() build;

  /// Opens a dialog or sheet from a context inside the app.
  final void Function(BuildContext context)? open;
  final double height;
  const A11yCase(this.name, this.build, {this.open, this.height = 1600});
}

Widget a11yHost() => Scaffold(
    appBar: AppBar(title: const Text('Host')),
    body: const SizedBox.expand());

A11yCase a11yDialog(String name, void Function(BuildContext context) open,
        {double height = 1000}) =>
    A11yCase(name, a11yHost, open: open, height: height);

DateTime a11yNoon() {
  final n = DateTime.now().toUtc();
  return DateTime.utc(n.year, n.month, n.day, 12);
}

final a11yCases = <A11yCase>[
  // -------------------------------------------------------------- screens
  A11yCase('rules', () => RulesScreen(settings: a11ySettings()), height: 3000),
  A11yCase('assumptions', () => AssumptionsScreen(settings: a11ySettings()),
      height: 2600),
  A11yCase('faq', () => const FaqScreen(country: Country.nl), height: 3000),
  A11yCase('example_day', () => const ExampleDayScreen(), height: 2400),
  A11yCase('timer_help', () => const TimerHelpScreen(), height: 3000),
  A11yCase('grid_company', () => const GridCompanyScreen(), height: 2400),
  A11yCase('net_log', () => const NetLogScreen(hasDevice: true)),
  A11yCase(
      'settings_unreadable',
      () => SettingsUnreadableScreen(
          onRetry: () async {}, onStartOver: () {})),
  A11yCase('smart_plug',
      () => const SmartPlugScreen(
          appliances: [Appliance.washer, Appliance.dishwasher])),
  A11yCase('own_price', () => const _OwnPriceCase(), height: 2400),
  A11yCase('grid_hours',
      () => GridHoursScreen(settings: a11ySettings(), save: () async {}),
      height: 2400),
  A11yCase('outage_hours',
      () => OutageHoursScreen(
          settings: a11ySettings()
            ..outages = const [
              OutageSlot(840, 990),
              OutageSlot(1320, 30, days: {1, 3, 5}),
            ],
          save: () async {}),
      height: 2400),
  A11yCase('outage_slot',
      () => const OutageSlotScreen(slot: OutageSlot(1320, 30, days: {1, 3})),
      height: 2400),
  A11yCase('glossary', () => const GlossaryScreen(), height: 3000),
  A11yCase('tips', () => TipsScreen(settings: a11ySettings()), height: 3000),
  A11yCase('balcony_trial', () => BalconyTrialScreen(settings: a11ySettings()),
      height: 2400),
  A11yCase('devices',
      () => DevicesScreen(
          s: a11ySettings(),
          edit: (c) => c(),
          discover: () async => const []),
      height: 3000),
  A11yCase('home_connect',
      () => HomeConnectScreen(s: a11ySettings(), edit: (c) => c()),
      height: 2400),
  A11yCase('contract_compare',
      () => ContractCompareScreen(settings: a11ySettings()), height: 2400),
  A11yCase('all_in_formula', () => AllInFormulaScreen(settings: a11ySettings()),
      height: 2000),
  A11yCase('help_improve',
      () => const HelpImproveScreen(),
      height: 2000),
  A11yCase('feedback_sentence',
      () => const FeedbackScreen(initialKind: FeedbackKind.zin),
      height: 1800),
  A11yCase('invite_join', () => const InviteJoinScreen(code: 'ABCD-EFGH')),
  A11yCase(
      'machine',
      () => MachineScreen(
            late: LateRun(
                PlannedRun(
                    appliance: Appliance.washer,
                    startUtc: a11yNoon().add(const Duration(hours: 1))),
                over: false),
            plan: DayPlan(
                verdict: DayVerdict.zonnig,
                windowStartUtc: a11yNoon(),
                windowEndUtc: a11yNoon().add(const Duration(hours: 4)),
                maxSurplusKw: 3,
                runs: const []),
            button: (v, close) =>
                FilledButton(onPressed: close, child: Text(S.timerGezet)),
          )),
  // ------------------------------------------------------ dialogs, sheets
  a11yDialog('kwh_info', (c) => showKwhInfo(c, washerRunKwh: 0.9)),
  a11yDialog('away_sheet', (c) => pickAway(c, a11ySettings())),
  a11yDialog('special_window_sheet', (c) => pickSpecialWindow(c, a11ySettings())),
  a11yDialog(
      'text_line',
      (c) => askTextLine(c,
          title: 'Naam', help: 'Hulp', initial: 'Thuis', maxLength: 30)),
  a11yDialog('confirm',
      (c) => askConfirm(c, title: 'Weet je het zeker?', body: 'Tekst',
          yes: 'Ja', no: 'Nee', destructive: true)),
  a11yDialog('house_name',
      (c) => askHouseName(c, title: 'Naam', initial: 'Thuis')),
  a11yDialog('battery_level', (c) => askBatteryLevel(c, 60)),
  a11yDialog('generator', (c) => askGenerator(c)),
  a11yDialog('copy_instead', (c) => offerCopyInstead(c, 'Tekst')),
  a11yDialog(
      'habits',
      (c) => adjustHabits(
          c,
          const {
            'wasmachine': Habit('wasmachine', 3, HabitSource.standard),
            'vaatwasser': Habit('vaatwasser', 4, HabitSource.learned),
            'wasdroger': Habit('wasdroger', 0, HabitSource.standard),
          },
          a11ySettings(),
          () {}),
      height: 1400),
  a11yDialog('price_change',
      (c) => pickPriceChange(c,
          const OwnTariff(price: 0.25, export: 0.05, currency: 'EUR'),
          settings: a11ySettings()),
      height: 1400),
  a11yDialog('new_backup_passphrase', (c) => askNewBackupPassphrase(c)),
];

// ---------------------------------------------------------------- the app

final a11yDark = ValueNotifier(false);
final a11yStill = ValueNotifier(false);

/// The phone's text size (1.0 = 100 %); round 7 measures 2.0 and 3.1.
final a11yTextScale = ValueNotifier(1.0);

Widget a11yApp(AppLanguage l, Widget home,
        {List<NavigatorObserver> observers = const []}) => ValueListenableBuilder(
      valueListenable: a11yDark,
      builder: (_, dark, _) => ValueListenableBuilder(
          valueListenable: a11yStill,
          builder: (_, still, _) => MaterialApp(
                debugShowCheckedModeBanner: false,
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: [
                  for (final l in AppLanguage.values)
                    Locale(l.languageCode, l.countryCode)
                ],
                locale: Locale(l.languageCode, l.countryCode),
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                theme: buildTheme(Brightness.light),
                darkTheme: buildTheme(Brightness.dark),
                builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                        disableAnimations: still,
                        textScaler: TextScaler.linear(a11yTextScale.value)),
                    // As in the app (main.dart): the ring, and the
                    // keyboard's place after a press.
                    child: KeyboardFocusRing(child: child!)),
                navigatorObservers: observers,
                home: home,
              )),
    );

Future<void> a11ySettle(WidgetTester t) async {
  for (var k = 0; k < 6; k++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> a11yTheme(WidgetTester t, bool dark) async {
  if (a11yDark.value == dark) return;
  a11yDark.value = dark;
  for (var k = 0; k < 3; k++) {
    await t.pump(const Duration(milliseconds: 300));
  }
}

void a11yView(WidgetTester t, double height, {double width = 360}) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = Size(width, height) * 2.0;
}

// ---------------------------------------------------------- own checks

List<SemanticsNode> a11yVisible(WidgetTester t) {
  final out = <SemanticsNode>[];
  void visit(SemanticsNode n) {
    if (n.isInvisible || n.flagsCollection.isHidden) return;
    if (!n.isMergedIntoParent) out.add(n);
    // Children in reading order.
    for (final c in n.debugListChildrenInOrder(DebugSemanticsDumpOrder.traversalOrder)) {
      visit(c);
    }
  }

  for (final RenderView view in t.binding.renderViews) {
    final root = view.owner?.semanticsOwner?.rootSemanticsNode;
    if (root != null) visit(root);
  }
  return out;
}

Rect a11yGlobal(SemanticsNode n) {
  var r = n.rect;
  SemanticsNode? p = n;
  while (p != null) {
    if (p.transform != null) {
      r = MatrixUtils.transformRect(p.transform!, r);
    }
    p = p.parent;
  }
  // The root's transform holds the device pixel ratio: logical pixels.
  final dpr = n.owner == null ? 1.0 : a11yDpr;
  return Rect.fromLTRB(r.left / dpr, r.top / dpr, r.right / dpr, r.bottom / dpr);
}

const a11yDpr = 2.0;

String a11ySaid(SemanticsData d) =>
    [d.label, d.value, d.tooltip].where((s) => s.isNotEmpty).join(' ');

List<String> a11yOwnChecks(WidgetTester t, {required bool hasAppBar}) {
  final out = <String>[];
  // IconButtons with a tooltip.
  for (final e in find.byType(IconButton).evaluate()) {
    final b = e.widget as IconButton;
    if (b.onPressed == null) continue;
    // A Tooltip right around it (InfoButton: the tooltip shows the name,
    // the screen reader says "Uitleg: <name>") counts too.
    var wrapped = false;
    var silent = false;
    var up = 0;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is Tooltip && up < 12) wrapped = true;
      // Not in the accessibility tree (Flutter's DropdownMenu arrow).
      if (w is ExcludeSemantics && w.excluding) silent = true;
      // Flutter's own DropdownMenu arrow: the menu field has the name.
      if (w is DropdownMenu) silent = true;
      up++;
      return true;
    });
    // Only what is on the top route (not the screen behind a dialog).
    if (silent || !(ModalRoute.of(e)?.isCurrent ?? true)) continue;
    if (!wrapped && (b.tooltip ?? '').trim().isEmpty) {
      // A Semantics label around it is a name too, but no long-press hint.
      String? where;
      e.visitAncestorElements((a) {
        final k = a.widget.key;
        if (k is ValueKey) {
          where = '$k';
          return false;
        }
        return true;
      });
      final file = e.debugGetCreatorChain(12).split(' ← ').where((x) => !x.startsWith('IconButton')).take(3).join(' ← ');
      out.add('IconButton without a tooltip: ${b.icon.runtimeType} '
          'under $where ($file)');
    }
  }
  // A busy bar or circle says what it is (an unnamed one is silent).
  for (final e in find.byType(ProgressIndicator, skipOffstage: false).evaluate()) {
    final p = e.widget as ProgressIndicator;
    if (!(ModalRoute.of(e)?.isCurrent ?? true)) continue;
    if ((p.semanticsLabel ?? '').isNotEmpty || p.value != null) continue;
    var named = false;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is ExcludeSemantics && w.excluding) named = true;
      if (w is Semantics &&
          (w.properties.label ?? '').isNotEmpty &&
          w.excludeSemantics) {
        named = true;
      }
      return !named;
    });
    if (!named) out.add('a busy indicator without a name: ${e.debugGetCreatorChain(4)}');
  }
  final nodes = a11yVisible(t);
  // The app bar's title as a heading.
  if (hasAppBar) {
    final headers = nodes
        .where((n) => n.getSemanticsData().flagsCollection.isHeader)
        .toList();
    if (headers.isEmpty) out.add('no heading on the screen');
  }
  // Duplicates.
  String? previous;
  Rect? previousRect;
  for (final n in nodes) {
    final d = n.getSemanticsData();
    if (d.tooltip.isNotEmpty &&
        d.label.isNotEmpty &&
        d.label.toLowerCase().contains(d.tooltip.toLowerCase())) {
      out.add('said twice (label and tooltip): "${d.label}"');
    }
    final said = a11ySaid(d).trim();
    if (said.isEmpty) continue;
    if (said == previous && said.length > 2) {
      out.add('two neighbouring nodes both say "$said" '
          '(${a11yGlobal(n)}, after $previousRect)');
    }
    previous = said;
    previousRect = a11yGlobal(n);
  }
  // Reading order: in one column (overlapping horizontally) a node is not
  // read after a node that starts clearly below it.
  final screen = t.view.physicalSize / t.view.devicePixelRatio;
  final focusable = [
    for (final n in nodes)
      if (a11ySaid(n.getSemanticsData()).isNotEmpty &&
          // The barrier behind a sheet ("Scrim") covers everything.
          !n.getSemanticsData().hasAction(SemanticsAction.dismiss) &&
          a11yGlobal(n).height < screen.height * 0.9)
        n
  ];
  for (var i = 1; i < focusable.length; i++) {
    final a = a11yGlobal(focusable[i - 1]);
    final b = a11yGlobal(focusable[i]);
    final sameColumn = a.left < b.right && b.left < a.right;
    if (sameColumn && b.bottom < a.top - 4) {
      out.add('reading order goes up: "${a11ySaid(focusable[i].getSemanticsData())}"'
          ' after "${a11ySaid(focusable[i - 1].getSemanticsData())}"');
    }
  }
  return out;
}

Future<List<String>> a11yCheck(WidgetTester t, bool screen) async {
        final failures = <String>[];
        for (final dark in [false, true]) {
          await a11yTheme(t, dark);
          for (final g in [
            androidTapTargetGuideline,
            iOSTapTargetGuideline,
            labeledTapTargetGuideline,
            textContrastGuideline,
            buttonsCanBePressed,
          ]) {
            final r = await g.evaluate(t);
            if (!r.passed) {
              failures.add('${dark ? 'dark' : 'light'} ${g.description}:\n'
                  '${r.reason}');
            }
          }
        }
        failures.addAll(a11yOwnChecks(t,
            hasAppBar: screen && find.byType(AppBar).evaluate().isNotEmpty));
        await a11yTheme(t, false);
        return failures;
}

// ------------------------------------------------------ tap through

/// Every route a tap pushes (dialog, sheet, page).
class A11yRoutes extends NavigatorObserver {
  final pushed = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      pushed.add(route);
}

class A11yTarget {
  final String label;
  final int nth;
  const A11yTarget(this.label, this.nth);
  @override
  String toString() => nth == 0 ? label : '$label #$nth';
}

/// The tap targets on screen, in reading order, by what they say.
List<(A11yTarget, Rect)> a11yTargets(WidgetTester t) {
  final out = <(A11yTarget, Rect)>[];
  final seen = <String, int>{};
  for (final n in a11yVisible(t)) {
    final d = n.getSemanticsData();
    if (!d.hasAction(SemanticsAction.tap)) continue;
    final f = d.flagsCollection;
    if (f.isChecked != ui.CheckedState.none ||
        f.isToggled != ui.Tristate.none ||
        f.isSelected != ui.Tristate.none ||
        // An open fold (a group of Settings) would close.
        f.isExpanded == ui.Tristate.isTrue ||
        f.isTextField ||
        f.isInMutuallyExclusiveGroup) {
      continue;
    }
    final said = a11ySaid(d).replaceAll('\n', ' ').trim();
    final nth = seen[said] ?? 0;
    seen[said] = nth + 1;
    out.add((A11yTarget(said, nth), a11yGlobal(n)));
  }
  return out;
}

class A11yStart {
  final String name;
  final Widget Function() build;
  final Future<void> Function(WidgetTester t)? prepare;
  final double height;
  final AppLanguage language;
  final Map<String, Object> Function()? prefs;
  const A11yStart(this.name, this.build,
      {this.prepare,
      this.height = 2400,
      this.language = AppLanguage.nl,
      this.prefs});
}

TodayScreen a11yTodayScreen() => TodayScreen(
    key: UniqueKey(),
    settings: a11ySettings(),
    weather: FakeWeatherSource(
        firstDayUtc: roofTodayUtc(), cloudFactorPerDay: const [1.0, 0.6]));

final a11yStarts = <A11yStart>[
  A11yStart('Today', a11yTodayScreen, height: 2600),
  A11yStart('Today (Arabic, right to left)', a11yTodayScreen,
      height: 2600, language: AppLanguage.ar),
  // The trial over: the card to buy and the question to use it free.
  A11yStart('Today after the trial', a11yTodayScreen,
      height: 2800,
      prefs: () => {
            'access_trial_start_utc': DateTime.now()
                .toUtc()
                .subtract(const Duration(days: 23))
                .toIso8601String(),
          }),
  // Without panels, cheap hours at night.
  A11yStart(
      'Today without panels',
      () => TodayScreen(
          key: UniqueKey(),
          settings: a11ySettings()
            ..hasPanels = false
            ..contract = const Contract(
                kind: ContractKind.timeOfUse,
                blocks: [HourBlock(23 * 60, 7 * 60)],
                weekendCheap: true),
          weather: FakeWeatherSource(
              firstDayUtc: roofTodayUtc(),
              cloudFactorPerDay: const [1.0, 0.6])),
      height: 2600),
  A11yStart('Settings', () => SettingsScreen(settings: a11ySettings()),
      prepare: openSettingsGroups, height: 6000),
  A11yStart(
      'Settings without panels',
      () => SettingsScreen(
          settings: a11ySettings()
            ..hasPanels = false
            ..contract = const Contract(
                kind: ContractKind.timeOfUse,
                blocks: [HourBlock(23 * 60, 7 * 60)],
                weekendCheap: true)),
      prepare: openSettingsGroups,
      height: 5000),
  A11yStart('the start', () => OnboardingScreen(onFinished: (_) {}),
      height: 1400),
  A11yStart(
      'Op eigen zon',
      () => SavingsScreen(
          settings: a11ySettings(),
          log: SunLog(['${a11yDayKey(roofToday())}|vaatwasser'], null, 6.2)),
      height: 1600),
  A11yStart('grid hours',
      () => GridHoursScreen(settings: a11ySettings(), save: () async {}),
      height: 2400),
];

String a11yDayKey(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Words of buttons not to press: they leave the app or start a real
/// purchase, or close the screen itself.
bool a11ySkip(String said) => said.isEmpty;

void a11yTapThrough() {
  for (final st in a11yStarts) {
    testWidgets('${st.name}: every dialog, sheet and page a tap opens is '
        'accessible', (t) async {
      final semantics = t.ensureSemantics();
      addTearDown(t.view.reset);
      useLanguage(st.language);
      addTearDown(() => useLanguage(AppLanguage.nl));
      final problems = <String>[];
      final opened = <String>[];
      final errors = <String>[];
      final previous = FlutterError.onError;
      String? when;
      FlutterError.onError = (d) =>
          errors.add('$when: ${d.exceptionAsString().split('\n').first}');
      addTearDown(() => FlutterError.onError = previous);

      Future<A11yRoutes> open() async {
        a11yDark.value = false;
        // "Remove animations" on: every dialog, sheet and menu a tap opens
        // must then appear at once.
        a11yStill.value = true;
        a11yView(t, st.height);
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance = st.prefs == null
            ? InMemorySharedPreferencesAsync.empty()
            : InMemorySharedPreferencesAsync.withData(st.prefs!());
        final routes = A11yRoutes();
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(a11yApp(st.language, st.build(),
            observers: [routes]));
        await a11ySettle(t);
        await st.prepare?.call(t);
        await a11ySettle(t);
        var height = st.height;
        for (var k = 0; k < 4; k++) {
          final rest = t
              .stateList<ScrollableState>(find.byType(Scrollable))
              .map((s) => s.position)
              .where((p) => p.axis == Axis.vertical && p.hasContentDimensions)
              .fold(0.0, (m, p) => max(m, p.maxScrollExtent));
          if (rest <= 0) break;
          height += rest;
          a11yView(t, height);
          await t.pump();
          await t.pump(const Duration(milliseconds: 100));
        }
        routes.pushed.clear();
        return routes;
      }

      await atRoofTime(9, 40, () async {
        var routes = await open();
        final all = a11yTargets(t);
        // Every start has buttons that open something.
        expect(all, isNotEmpty);
        for (final (target, _) in all) {
          if (a11ySkip(target.label)) continue;
          // A switch, a choice or a chip changes the screen, not opens
          // something: left alone, so the screen stays as it was opened.
          var now = a11yTargets(t)
              .where((x) => x.$1.label == target.label && x.$1.nth == target.nth)
              .toList();
          if (now.isEmpty) {
            routes = await open();
            now = a11yTargets(t)
                .where((x) =>
                    x.$1.label == target.label && x.$1.nth == target.nth)
                .toList();
            if (now.isEmpty) continue;
          }
          when = '$target';
          routes.pushed.clear();
          await t.tapAt(now.first.$2.center);
          await a11ySettle(t);
          if (routes.pushed.isEmpty) continue;
          await t.pumpAndSettle(const Duration(milliseconds: 100),
              EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5))
              .catchError((_) => 0);
          final r = routes.pushed.last;
          final kind = r is PopupRoute ? 'dialog' : 'page';
          final found = await a11yCheck(t, kind == 'page');
          if (r is PopupRoute && r.transitionDuration > Duration.zero) {
            found.add('animates (${r.transitionDuration.inMilliseconds} ms) '
                'with "remove animations" on');
          }
          opened.add('"$target" → ${r.runtimeType}');
          for (final f in found) {
            problems.add('"$target" → $kind: $f');
          }
          // Back to the screen.
          final nav = t.state<NavigatorState>(find.byType(Navigator).first);
          nav.popUntil((r) => r.isFirst);
          await a11ySettle(t);
          await t.pumpAndSettle(const Duration(milliseconds: 100),
              EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5))
              .catchError((_) => 0);
        }
      });
      semantics.dispose();
      FlutterError.onError = previous;
      expect(problems, isEmpty, reason: problems.join('\n\n'));
      // A tap that throws is a bug of its own.
      expect(errors, isEmpty, reason: errors.join('\n'));
      // The sweep really opened things (a start whose buttons all
      // stopped opening anything would pass empty-handed).
      expect(opened, isNotEmpty, reason: st.name);
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}

/// Every vertical list, scrolled from top to bottom and back (group AP:
/// every lazy row is built once, so a layout error anywhere shows).
Future<void> a11yScrollThrough(WidgetTester t) async {
  final states = t
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) => s.position.axis == Axis.vertical)
      .toList();
  for (final s in states) {
    if (!s.mounted) continue;
    final p = s.position;
    if (!p.hasContentDimensions || p.maxScrollExtent <= 0) continue;
    final step = max(40.0, p.viewportDimension * 0.8);
    for (var y = 0.0; y < p.maxScrollExtent + step; y += step) {
      p.jumpTo(y.clamp(0, p.maxScrollExtent));
      await t.pump();
    }
    p.jumpTo(0);
    await t.pump();
  }
}
