// G26 §2.1 (owner's go, 23 December 2026): what a screen reader says, and
// in which order, on the main screens.
//
// TalkBack and VoiceOver step through the accessibility tree with a swipe
// right. This test walks that same tree in its reading order and writes
// one line per stop: what it says, its role (button, heading, switch, …)
// and its state (on/off, selected, open/closed). Per screen and language
// the lines are compared with a stored transcript in test/schermlezer/;
// a changed order or label fails the test and shows the difference.
//
// Besides the transcript, per screen:
//  - every stop that can be tapped has words and a role;
//  - no image is announced without a name (decorative pictures are left
//    out of the tree);
//  - the screen has a heading;
//  - live regions (spoken by TalkBack when they change) are few and named,
//    and do not change while nothing happens (no spoken tick every second);
//  - at 200 % text: Flutter's tap-target, label and contrast guidelines.
//
// What it cannot test: the words TalkBack and VoiceOver add themselves
// ("knop", "dubbeltik om te activeren") and their real speech. That stays
// a round by a person (G26 §3.1).
//
// Run:            cd app && TZ=Europe/Amsterdam flutter test test/schermlezer_volgorde_test.dart
// New transcript: cd app && TZ=Europe/Amsterdam flutter test --update-goldens test/schermlezer_volgorde_test.dart
// and read the changed files in test/schermlezer/ before committing them.
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/invite_card.dart';
import 'package:sunmoment/ui/machine_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/extras.dart' show MonthCard;

import 'helpers_a11y_screens.dart';
import 'helpers_clock.dart';
import 'helpers_start.dart';

/// The store as on a phone that has not answered yet: the purchase card
/// says "a moment" (as the transcripts show). The real store would ask the
/// plugin, whose answer comes in real time: under a busy machine it came
/// before the screen was read, sometimes not, and the transcript of the
/// screens with the card (Settings, the card to buy) changed with it.
/// Everything else stays the app's own shop ([PlayShop]), so the screens
/// offer what they offer on a phone (the code to redeem, the tip jar).
class _StoreNotAnswering extends PlayShop {
  @override
  Future<String?> price() => Completer<String?>().future;
  @override
  Future<StorePrice?> priceInfo() => Completer<StorePrice?>().future;
  @override
  Future<bool> trialAvailable() => Completer<bool>().future;
  @override
  Future<TipOffer?> tipOffer() => Completer<TipOffer?>().future;
  @override
  Future<TipOffer?> bigTipOffer() => Completer<TipOffer?>().future;
}

/// The store answered without the product (no network, not signed in):
/// the card says so and offers "Opnieuw proberen".
class _StoreAway extends PlayShop {
  @override
  Future<String?> price() async => null;
  @override
  Future<StorePrice?> priceInfo() async => null;
  @override
  Future<bool> trialAvailable() async => false;
  @override
  Future<TipOffer?> tipOffer() async => null;
  @override
  Future<TipOffer?> bigTipOffer() async => null;
}

/// A fixed day (a Monday in June), so the transcripts do not change with
/// the date the suite runs on.
final _day = DateTime(2027, 6, 14);
DateTime get _dayUtc => DateTime.utc(_day.year, _day.month, _day.day);

class _Screen {
  final String name;
  final Widget Function(AppLanguage l) build;
  final Future<void> Function(WidgetTester t)? interact;
  final double height;
  final Map<String, Object> Function()? prefs;

  /// The store on this screen; by default one that has not answered yet.
  final Shop Function() shop;
  const _Screen(this.name, this.build,
      {this.interact,
      this.height = 2400,
      this.prefs,
      this.shop = _StoreNotAnswering.new});
}

Settings _settings(AppLanguage l) => a11ySettings()..language = l;

TodayScreen _today(Settings s) => TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: _dayUtc, cloudFactorPerDay: const [1.0, 0.6]));

/// 12:00 on the fixed day in Amsterdam (summer time: UTC+2).
DateTime _noon() => DateTime.utc(_day.year, _day.month, _day.day, 10);

final _screens = <_Screen>[
  _Screen('vandaag', (l) => _today(_settings(l)), height: 2800),
  _Screen(
      'vandaag_zonder_panelen',
      (l) => _today(_settings(l)
        ..hasPanels = false
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60)],
            weekendCheap: true)),
      height: 2600),
  // The plan of one appliance: "Zet de timer op …" (a tap on a run).
  _Screen(
      'plan_timer',
      (l) => MachineScreen(
            late: LateRun(
                PlannedRun(
                    appliance: Appliance.washer,
                    startUtc: _noon().add(const Duration(hours: 1))),
                over: false),
            plan: DayPlan(
                verdict: DayVerdict.zonnig,
                windowStartUtc: _noon(),
                windowEndUtc: _noon().add(const Duration(hours: 4)),
                maxSurplusKw: 3,
                runs: const []),
            button: (v, close) =>
                FilledButton(onPressed: close, child: Text(S.timerGezet)),
          ),
      height: 1600),
  _Screen('instellingen', (l) => SettingsScreen(settings: _settings(l)),
      height: 2000),
  _Screen(
      'koopkaart',
      (_) => Scaffold(
            appBar: AppBar(),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [PaywallCard(onUnlocked: () {})],
            ),
          ),
      height: 1400),
  // The same card once the store answered without the product.
  _Screen(
      'koopkaart_winkel_weg',
      (_) => Scaffold(
            appBar: AppBar(),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [PaywallCard(onUnlocked: () {})],
            ),
          ),
      shop: _StoreAway.new,
      height: 1400),
  _Screen('koppelen', (_) => const HouseholdScreen(), height: 1400),
  _Screen('koppelen_code', (_) => const InviteJoinScreen(code: 'ABCD-EFGH'),
      height: 1400),
  _Screen('start', (_) => OnboardingScreen(onFinished: (_) {}),
      height: 1600),
  // The start, step 2 (the place), after "Ja" and "Verder".
  _Screen('start_stap2', (_) => OnboardingScreen(onFinished: (_) {}),
      interact: (t) async {
    await answerPanelsYesIfOpen(t);
    await t.tap(find.text(S.verder).last);
    await t.pumpAndSettle();
  }, height: 1600),
  // The trial over: Today with the card to buy.
  _Screen('vandaag_na_proef', (l) => _today(_settings(l)),
      prefs: () => {
            'access_trial_start_utc': _dayUtc
                .subtract(const Duration(days: 23))
                .toIso8601String(),
          },
      height: 2800),
  _Screen(
      'maandkaart',
      (_) => Scaffold(
            appBar: AppBar(title: const Text('—')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                MonthCard(
                  month: const SunMonth(
                      year: 2027,
                      month: 5,
                      runs: 9,
                      days: 7,
                      kwh: 8.4,
                      perAppliance: {'wasmachine': 5, 'vaatwasser': 4},
                      together: false),
                  onClose: () {},
                  onOpen: () {},
                ),
              ],
            ),
          ),
      height: 1000),
];

const _languages = [AppLanguage.nl, AppLanguage.en];

// ------------------------------------------------------------ the lines

/// The role a screen reader names, as one word.
String _role(SemanticsData d) {
  final f = d.flagsCollection;
  if (f.isHeader) return 'kop';
  if (f.isTextField) return 'invoerveld';
  if (f.isToggled != ui.Tristate.none) return 'schakelaar';
  if (f.isChecked != ui.CheckedState.none) {
    return f.isInMutuallyExclusiveGroup ? 'keuzerondje' : 'vinkje';
  }
  if (f.isSlider ||
      d.hasAction(SemanticsAction.increase) ||
      d.hasAction(SemanticsAction.decrease)) {
    return 'schuif';
  }
  if (f.isLink) return 'link';
  if (f.isButton) return 'knop';
  // Flutter's ExpansionTile: a row that says "dubbeltik om uit te vouwen"
  // (its tap hint, sent as an action override) and "Samengevouwen" /
  // "Uitgevouwen" (its hint).
  if (d.hasAction(SemanticsAction.tap) && (d.customSemanticsActionIds?.isNotEmpty ?? false)) {
    return 'uitklapper';
  }
  if (f.isImage) return 'afbeelding';
  if (d.hasAction(SemanticsAction.tap)) return 'tikbaar';
  return 'tekst';
}

String _state(SemanticsData d) {
  final f = d.flagsCollection;
  return [
    if (f.isToggled == ui.Tristate.isTrue) 'aan',
    if (f.isToggled == ui.Tristate.isFalse) 'uit',
    if (f.isChecked == ui.CheckedState.isTrue) 'aangevinkt',
    if (f.isChecked == ui.CheckedState.isFalse) 'niet aangevinkt',
    if (f.isSelected == ui.Tristate.isTrue) 'gekozen',
    if (f.isExpanded == ui.Tristate.isTrue) 'open',
    if (f.isExpanded == ui.Tristate.isFalse) 'dicht',
    if (f.isEnabled == ui.Tristate.isFalse) 'uitgeschakeld',
    if (f.isLiveRegion) 'live',
  ].join(', ');
}

String _one(String s) => s.replaceAll(RegExp(r'\s*\n\s*'), ' / ').trim();

String _line(SemanticsData d) {
  final said = _one(a11ySaid(d));
  final st = _state(d);
  final hint = d.hint.isEmpty ? '' : ' (hint: ${_one(d.hint)})';
  return '[${_role(d)}${st.isEmpty ? '' : '; $st'}] $said$hint';
}

/// The nodes a swipe can land on. Not the ones that block focus
/// (ExpansionTile's own live region that says "Uitgevouwen" after a tap
/// without being a stop).
List<SemanticsNode> _nodes(WidgetTester t) => [
      for (final n in a11yVisible(t))
        if (!n.getSemanticsData().flagsCollection.isAccessibilityFocusBlocked) n
    ];

/// The stops a swipe visits: nodes that say something or can be used.
List<SemanticsNode> _stops(WidgetTester t) => [
      for (final n in _nodes(t))
        if (a11ySaid(n.getSemanticsData()).trim().isNotEmpty ||
            n.getSemanticsData().hasAction(SemanticsAction.tap))
          n
    ];

List<String> _problems(WidgetTester t, List<SemanticsNode> stops) {
  final out = <String>[];
  var headers = 0;
  final live = <SemanticsData>[];
  for (final n in _nodes(t)) {
    final d = n.getSemanticsData();
    final f = d.flagsCollection;
    final said = a11ySaid(d).trim();
    if (f.isHeader) headers++;
    if (f.isLiveRegion) live.add(d);
    if (d.hasAction(SemanticsAction.tap) || d.hasAction(SemanticsAction.longPress)) {
      if (said.isEmpty) out.add('a tap target without words: ${n.rect}');
      if (_role(d) == 'tikbaar' && !f.isInMutuallyExclusiveGroup) {
        out.add('a tap target without a role (button, link, switch): "$said"');
      }
    }
    if (f.isImage && said.isEmpty) {
      out.add('an image without a name (decorative: exclude it)');
    }
    if (f.isButton &&
        f.isEnabled != ui.Tristate.isFalse &&
        !d.hasAction(SemanticsAction.tap) &&
        !d.hasAction(SemanticsAction.expand)) {
      out.add('a button that cannot be pressed: "$said"');
    }
  }
  if (headers == 0) out.add('no heading');
  // A screen with many live regions talks over itself.
  if (live.length > 3) {
    out.add('${live.length} live regions: '
        '${live.map((d) => '"${_one(a11ySaid(d))}"').join(', ')}');
  }
  for (final d in live) {
    if (a11ySaid(d).trim().isEmpty) out.add('a live region without words');
  }
  return out;
}

// ------------------------------------------------------------- the test

Future<void> _open(WidgetTester t, _Screen s, AppLanguage l,
    {double scale = 1.0}) async {
  a11yDark.value = false;
  a11yStill.value = true;
  a11yTextScale.value = scale;
  a11yView(t, s.height);
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({});
  shop = s.shop();
  SharedPreferencesAsyncPlatform.instance = s.prefs == null
      ? InMemorySharedPreferencesAsync.empty()
      : InMemorySharedPreferencesAsync.withData(s.prefs!());
  useLanguage(l);
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(a11yApp(l, s.build(l)));
  await a11ySettle(t);
  await s.interact?.call(t);
  await a11ySettle(t);
  // The view grows until nothing scrolls: the whole screen is read, as a
  // swipe scrolls on.
  var height = s.height;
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
}

void main() {
  final appShop = shop;
  tearDown(() => shop = appShop);
  tearDown(() {
    useLanguage(AppLanguage.nl);
    a11yTextScale.value = 1.0;
    a11yStill.value = false;
  });

  for (final l in _languages) {
    for (final s in _screens) {
      testWidgets('${l.name} ${s.name}: reading order and roles', (t) async {
        final semantics = t.ensureSemantics();
        addTearDown(t.view.reset);
        final problems = <String>[];
        late List<String> lines;
        await atRoofTime(9, 40, date: _day, () async {
          await _open(t, s, l);
          final stops = _stops(t);
          lines = [for (final n in stops) _line(n.getSemanticsData())];
          problems.addAll(_problems(t, stops));

          // Live regions stay still while nothing happens: a minute later
          // they say the same (a ticking countdown in a live region would
          // be read out again and again).
          String liveNow() => [
                for (final n in a11yVisible(t))
                  if (n.getSemanticsData().flagsCollection.isLiveRegion)
                    a11ySaid(n.getSemanticsData())
              ].join('|');
          final before = liveNow();
          for (var k = 0; k < 6; k++) {
            await t.pump(const Duration(seconds: 10));
          }
          if (liveNow() != before) {
            problems.add('a live region changed while nothing happened: '
                '"$before" → "${liveNow()}"');
          }

          // 200 % text: still usable.
          await _open(t, s, l, scale: 2.0);
          for (final g in [
            androidTapTargetGuideline,
            iOSTapTargetGuideline,
            labeledTapTargetGuideline,
            textContrastGuideline,
          ]) {
            final r = await g.evaluate(t);
            if (!r.passed) problems.add('200 %: ${g.description}: ${r.reason}');
          }
          await t.pumpWidget(const SizedBox());
        });
        final overflow = t.takeException();
        if (overflow != null) problems.add('200 %: $overflow');
        semantics.dispose();

        final file = File('test/schermlezer/${s.name}_${l.name}.txt');
        final text = '${lines.join('\n')}\n';
        if (autoUpdateGoldenFiles || Platform.environment['SCHERMLEZER_SCHRIJF'] == '1') {
          file.parent.createSync(recursive: true);
          file.writeAsStringSync(text);
        } else {
          expect(file.existsSync(), isTrue,
              reason: 'no transcript yet: run with --update-goldens');
          expect(text, file.readAsStringSync(),
              reason: 'what a screen reader says on ${s.name} (${l.name}) '
                  'changed; read the difference, then --update-goldens');
        }
        expect(problems, isEmpty, reason: problems.join('\n'));
      }, timeout: const Timeout(Duration(minutes: 5)));
    }
  }
}
