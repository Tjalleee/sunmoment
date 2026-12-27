// N1 machine1 (config.dart, kMachineScreen): "Bij de machine"
// (internal notes, §2a N1). One tap
// from a plan row whose act is setting a timer opens a full screen with
// only that setting in large letters, to read while standing at the
// machine: the appliance, what to set ("Zet de timer op 6 uur"), when it
// is done, and the one button "Timer gezet". The setting follows the
// clock while the screen is open (a relative timer steps on), and the
// screen stays on for about two minutes. Nothing is stored or sent.
//
// The words are the plan row's own (plan_row_model.dart, the same
// [runView] as Today), so this screen never says anything Today does not.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/day_plan.dart' show DayPlan, LateRun, TimerKind, isRunOver;
import '../core/quiet_hours.dart' show QuietHours;
import '../core/day_sentence.dart' show endTimeClock;
import '../core/home_connect_logic.dart' show HomeConnectConfig;
import '../core/place_clock.dart';
import '../core/outage_text.dart';
import '../core/run_view.dart';
import '../data/day_skips.dart' show SkipKind;
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'appliance_icons.dart';
import 'content_width.dart';
import 'home_connect_screen.dart' show HomeConnectPanel;
import 'icon_scale.dart';
import 'theme.dart';
import 'timer_help.dart';
import 'today/plan_row_model.dart' show lateNowPctOf;
import 'whole_words.dart';

/// How long "Bij de machine" keeps the screen on: about two minutes, as
/// the proposal says (long enough to walk to the machine and set it).
const machineKeepAwake = Duration(minutes: 2);

/// How often the screen reads the clock again. A relative timer steps a
/// half or whole hour at a time, so a quarter of a minute is plenty.
const machineTick = Duration(seconds: 15);

/// What the screen says for [v]: the act in large letters, and when the
/// run is done (null when the act says it already: an end time). The
/// same words as the row on Today ([PlanRowModel] in
/// today/plan_row_model.dart).
///
/// F2 (verbeteringen ronde 2): [start] is when a relative timer ("klaar
/// over", "start over") really starts the run, "Start zelf rond 14:00",
/// as the row on Today says it under the act: whoever stands at the
/// machine can check the setting against it. Null for the other acts
/// (their act or ready time says it already).
({String act, String? ready, String? start}) machineLines(RunView v) {
  final i = v.instr;
  final ready = S.klaarRondZin(clockAt(v.readyUtc));
  if (i.startNow) return (act: S.zetNuAan, ready: ready, start: null);
  return switch (i.kind) {
    TimerKind.readyIn || TimerKind.startIn => (
        act: S.zetTimerOp(S.uren(i.delay!)),
        ready: ready,
        start: S.startZelfRond(clockAt(v.shownStartUtc))
      ),
    TimerKind.endTime =>
      (act: S.eindtijd(endTimeClock(i)), ready: null, start: null),
    TimerKind.none => (
        act: S.startOm(clockAt(v.shownStartUtc)),
        ready: ready,
        start: null
      ),
  };
}

/// F1 (verbeteringen ronde 2): whether the run on "Bij de machine" can no
/// longer be followed at [nowUtc]: it was over when the screen opened, or
/// it became over while the screen stayed open (or in the background):
/// the same rule as Today ([isRunOver] with the plan's window and quiet
/// hours). Without a window: only as it was at the opening.
bool machineRunOver(LateRun late, DateTime nowUtc,
        {DateTime? windowEndUtc, QuietHours? quiet}) =>
    late.over ||
    (windowEndUtc != null &&
        isRunOver(late.run, nowUtc, windowEndUtc: windowEndUtc, quiet: quiet));

/// The full screen. [button] builds the run's own "Timer gezet" button
/// (Today's, so the tap is logged as from the card) for the view of the
/// moment; [close] takes the screen away after the tap.
class MachineScreen extends StatefulWidget {
  final LateRun late;
  final Widget Function(RunView view, VoidCallback close) button;

  /// N16 (cluster epsilon, kMachineNotes): the user's own note line for
  /// this machine ("programma Eco 40 kiezen"), or null.
  final String? note;

  /// WITGOED: the kept Home Connect appliances (settings_v1).
  final HomeConnectConfig homeConnect;

  /// WITGOED: after Home Connect set the time for [view] (the machine
  /// waits or runs): logged as "Timer gezet", as the button would.
  final void Function(RunView view)? onHomeConnectSet;

  /// WITGOED: the link no longer works: open the link screen.
  final VoidCallback? onHomeConnectRelink;

  /// F1: the day's plan, so the screen notices when the run becomes over
  /// while it is open ([machineRunOver], with the plan's window and quiet
  /// hours) and, as the row on Today, still offers a late start that gets
  /// most of its power from the sun ([lateNowPctOf]). Null: as it was at
  /// the opening.
  final DayPlan? plan;

  /// The runs marked and left alone today, as Today has them (for the
  /// dryer that waits for the wash, [lateNowPctOf]).
  final Map<String, DateTime?> started;
  final Map<String, SkipKind> skipped;
  const MachineScreen(
      {super.key,
      required this.late,
      required this.button,
      this.plan,
      this.started = const {},
      this.skipped = const {},
      this.note,
      this.homeConnect = HomeConnectConfig.empty,
      this.onHomeConnectSet,
      this.onHomeConnectRelink});

  @override
  State<MachineScreen> createState() => _MachineScreenState();
}

class _MachineScreenState extends State<MachineScreen>
    with WidgetsBindingObserver {
  Timer? _tick;
  Timer? _awake;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(SystemChannel.keepScreenOn(true));
    _awake = Timer(machineKeepAwake, _sleep);
    _startTick();
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(machineTick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // As Today: no ticks for a screen nobody sees (each one wakes the
    // app). Back in front, the setting is read from the clock at once.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _tick?.cancel();
      _tick = null;
    }
    if (state == AppLifecycleState.resumed && _tick == null) {
      _startTick();
      setState(() {});
    }
    // Back at the machine after the two minutes ran out (the user went
    // away and came back): keep the screen on for another while.
    // F1: not for a run that has become over in the meantime.
    if (state == AppLifecycleState.resumed &&
        _awake == null &&
        _state(utcNow()).act) {
      unawaited(SystemChannel.keepScreenOn(true));
      _awake = Timer(machineKeepAwake, _sleep);
    }
  }

  /// F1: whether the run is over at [nowUtc], and whether there is still
  /// something to do (not over, or a late start that pays, [latePct]).
  ({bool over, int? latePct, bool act}) _state(DateTime nowUtc) {
    final plan = widget.plan;
    final over = machineRunOver(widget.late, nowUtc,
        windowEndUtc: plan?.windowEndUtc, quiet: plan?.quiet);
    final pct = over && plan != null
        ? lateNowPctOf(plan, widget.late.run.appliance, nowUtc,
            started: widget.started, skipped: widget.skipped)
        : null;
    return (over: over, latePct: pct, act: !over || pct != null);
  }

  void _sleep() {
    _awake?.cancel();
    _awake = null;
    unawaited(SystemChannel.keepScreenOn(false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    if (_awake != null) _sleep();
    super.dispose();
  }

  void _close() {
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = utcNow();
    final view = runView(widget.late, now);
    final lines = machineLines(view);
    final id = view.applianceId;
    // F1: left open (or in the background) past the moment the run still
    // pays: no setting and no button any more, the row's own words. The
    // screen kept saying "Zet hem nu aan" for a run of hours ago.
    final st = _state(now);
    // A late start that still pays keeps its button, with Today's words
    // ("Zet je hem nu aan, dan …"): one rule for both ([lateNowPctOf]).
    final over = !st.act;
    final lateLine = st.latePct == null ? null : S.nuNogZon(st.latePct!);
    const big = EdgeInsets.symmetric(horizontal: 24, vertical: 16);
    return Scaffold(
      key: const ValueKey('machine_scherm'),
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.bijDeMachine)),
          readable: true),
      body: ContentWidth(
        readable: true,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 24, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Semantics(
              header: true,
              child: Row(children: [
                AppIcon(applianceIcon(id),
                    size: scaledIconSize(context, 32),
                    color: SunColors.of(context).sunText),
                const SizedBox(width: 12),
                Expanded(
                  child: WholeWordsText(S.applianceName(id),
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            const SizedBox(height: 24),
            // The setting is the biggest line on the screen; a screen
            // reader hears it again when it steps on.
            Semantics(
              liveRegion: true,
              child: WholeWordsText(
                  over ? S.momentVoorbij : lateLine ?? lines.act,
                  textKey: const ValueKey('machine_actie'),
                  style: (over
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.displaySmall)
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (lines.ready case final ready? when !over) ...[
              const SizedBox(height: 16),
              WholeWordsText(ready,
                  textKey: const ValueKey('machine_klaar'),
                  style: theme.textTheme.headlineSmall),
            ],
            // F2: when a relative timer starts it, as the row says.
            if (lines.start case final start? when !over && lateLine == null) ...[
              const SizedBox(height: 8),
              WholeWordsText(start,
                  textKey: const ValueKey('machine_start'),
                  style: theme.textTheme.titleLarge),
            ],
            // The power goes off before the start: the timer may lose its
            // setting.
            if (!over && lateLine == null)
              for (final line in timerCutLines(
                  [view], utcNow(), widget.plan?.quiet?.allOutages)) ...[
                const SizedBox(height: 16),
                WholeWordsText(line,
                    textKey: const ValueKey('machine_stroomuitval'),
                    style: theme.textTheme.bodyLarge),
              ],
            // N16: the own note line, under what to set.
            if (widget.note case final note?) ...[
              const SizedBox(height: 24),
              Row(
                key: const ValueKey('machine_notitie'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIcon(Icons.sticky_note_2_outlined,
                      size: scaledIconSize(context, 24),
                      color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    // Tester (30 Nov 2026): typed text the other way
                    // than the screen keeps its own order.
                    child: WholeWordsText(
                        isolateOwnName(note,
                            rtl: Directionality.of(context) ==
                                TextDirection.rtl),
                        style: theme.textTheme.titleLarge),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 48),
            // One big button over the full width, its words as big as a
            // title (as the simple view's, ui/today/simple_view.dart).
            if (!over) Theme(
              data: theme.copyWith(
                filledButtonTheme: FilledButtonThemeData(
                    style: FilledButton.styleFrom(
                        textStyle: theme.textTheme.titleLarge,
                        padding: big)),
                outlinedButtonTheme: OutlinedButtonThemeData(
                    style: OutlinedButton.styleFrom(
                        textStyle: theme.textTheme.titleLarge,
                        padding: big)),
                textButtonTheme: TextButtonThemeData(
                    style: TextButton.styleFrom(
                        textStyle: theme.textTheme.titleLarge,
                        padding: big)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: widget.button(view, _close),
                ),
              ),
            ),
            // WITGOED (21 Dec 2026): what a machine linked through Home
            // Connect says itself, and "Zet eindtijd" (only with
            // config.dart homeConnectOn and a link; else nothing). F1: not
            // for a run that is over (no end time to set for it).
            if (!over) HomeConnectPanel(
                applianceId: id,
                config: widget.homeConnect,
                adviceStartUtc: view.shownStartUtc,
                adviceReadyUtc: view.readyUtc,
                onSet: widget.onHomeConnectSet == null
                    ? null
                    : () => widget.onHomeConnectSet!(view),
                onRelink: widget.onHomeConnectRelink),
            const SizedBox(height: 24),
            // How to set it, for whoever stands there unsure (the same
            // screen as on Today and in Settings).
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('machine_hulp'),
                style: startEdgeLink(),
                onPressed: () => unawaited(openTimerHelp(context)),
                child: Text(S.timerHulpTitel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens [MachineScreen] for [late].
Future<void> openMachineScreen(BuildContext context,
        {required LateRun late,
        required Widget Function(RunView view, VoidCallback close) button,
        String? note,
        DayPlan? plan,
        Map<String, DateTime?> started = const {},
        Map<String, SkipKind> skipped = const {},
        HomeConnectConfig homeConnect = HomeConnectConfig.empty,
        void Function(RunView view)? onHomeConnectSet,
        VoidCallback? onHomeConnectRelink}) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => MachineScreen(
            late: late,
            button: button,
            plan: plan,
            started: started,
            skipped: skipped,
            note: note,
            homeConnect: homeConnect,
            onHomeConnectSet: onHomeConnectSet,
            onHomeConnectRelink: onHomeConnectRelink)));
