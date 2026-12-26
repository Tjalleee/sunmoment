// The "Aangezet" button under a run, with its way back.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/run_log.dart';
import '../../devices/smart_plug.dart';
import '../../feedback/error_log.dart' show logError;
import '../../config.dart' show newLookEnabled;
import '../../l10n/strings.dart';
import '../announce.dart' show announce, barTime;
import '../app_icon.dart';
import '../icon_scale.dart' show scaledIconSize;
import '../theme.dart' show startEdgeLink;

/// One-tap "Aangezet" log for the Zonweek counter. Milestones trigger a cheer
/// (and later the official in-app review ask). Once logged, it is the way
/// back ("Ongedaan maken").
/// GROUP-O (angle 145): the one feel of "I did it" (and of taking it
/// back): a light tap, with [kNewLook]. The sunny card and the cheap-hours
/// card share it, so both halves of the app feel the same.
void runTapFeel() {
  if (newLookEnabled) unawaited(HapticFeedback.lightImpact());
}

class AangezetButton extends StatefulWidget {
  final DateTime day;
  final String applianceId;

  /// Marked today (the screen's own record of the log).
  final bool logged;

  /// The run's act is setting a timer: the button says "Timer gezet".
  final bool timer;

  /// The start the card shows, kept with the check mark.
  final DateTime shownStartUtc;
  final VoidCallback onLogged;

  /// After "undo": the plan treats the run as not started again.
  final VoidCallback onUnlogged;

  /// A run's kWh, for the "since you started" total.
  final double Function(String id) kwhOf;

  /// What this run saves at [shownStartUtc] (the extra own-sun kWh,
  /// [SunLog.saved]); null when the plan does not know.
  final double? savedKwh;

  /// r5-d: a run "uit je batterij": the kWh the battery gives it
  /// (day_inputs.dart loggedBatteryKwh), kept for the overview's
  /// "Batterij" line; null for a run on the sun.
  final double? batteryKwh;

  /// Review 6, §4.1 (R6-D1): the run that is due now: a filled button,
  /// the strongest on the card. False for the runs after it (outlined).
  final bool primary;

  /// Afgewezen-C (stekker-simulatie, 23 Dec 2026): whether this run may
  /// be switched on by a plug at all ([smartPlugAllowedFor] of its
  /// appliance). False by default: a plug kept for an appliance that
  /// later came to need someone home (the dryer, an own appliance) shows
  /// no "Aan via stekker".
  final bool plugAllowed;
  const AangezetButton({
    super.key,
    required this.day,
    required this.applianceId,
    required this.logged,
    this.timer = false,
    required this.shownStartUtc,
    required this.onLogged,
    required this.onUnlogged,
    required this.kwhOf,
    this.savedKwh,
    this.batteryKwh,
    this.primary = true,
    this.plugAllowed = false,
  });

  @override
  State<AangezetButton> createState() => _AangezetButtonState();
}

class _AangezetButtonState extends State<AangezetButton> {
  /// Group J (96): a second tap while the first is still being noted
  /// (the button turns only after it) does nothing: no second milestone
  /// cheer, no second "logged" for the screen.
  bool _busy = false;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Future<void> _log() async {
    if (_busy) return;
    _busy = true;
    try {
      await _logOnce();
    } finally {
      _busy = false;
    }
  }

  Future<void> _logOnce() async {
    // BACKLOG-UI (review 6, §17.5, kNewLook): felt without looking.
    runTapFeel();
    // The log, the widget and the housemates: data/run_log.dart.
    // Taken before the wait, as in [_unlogOnce]: the card can be gone by
    // then, and the screen must still learn the run is done.
    final onLogged = widget.onLogged;
    final LogResult done;
    try {
      done = await logRun(widget.day, widget.applianceId, RunSource.card,
          shownStartUtc: widget.shownStartUtc,
          kwhOf: widget.kwhOf,
          savedKwh: widget.savedKwh,
          batteryKwh: widget.batteryKwh);
    } catch (e) {
      // Not kept: the button stays as it was, and the user hears it.
      await _notSaved(e);
      return;
    }
    onLogged();
    if (!mounted) return;
    // Fixer 77 (r205): the tapped button is swapped for "Ongedaan maken",
    // so a screen reader loses its focus and says nothing. One sentence,
    // as the shortcut path does (today.dart). TalkBack reads the
    // milestone message by itself; on Apple it goes in the same sentence.
    final name = S.applianceName(widget.applianceId);
    final said = widget.timer ? S.actieTimerGezet(name) : S.actieAangezet(name);
    final apple = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    announce(
        context,
        done.milestone && apple
            ? '$said. ${S.ongedaanMaken}. ${S.mijlpaal(done.total)}'
            : '$said. ${S.ongedaanMaken}.');
    // The card itself says it and holds "Ongedaan maken": no snackbar,
    // only a milestone is cheered.
    if (done.milestone) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(
            duration: barTime(S.mijlpaal(done.total)),
            content: partyText(S.mijlpaal(done.total))));
    }
    // R11B (review 11, #6): the rating is asked when the app comes back
    // (feedback/review_ask.dart), not at the tap.
  }

  Future<void> _unlog() async {
    if (_busy) return;
    _busy = true;
    try {
      await _unlogOnce();
    } finally {
      _busy = false;
    }
  }

  Future<void> _unlogOnce() async {
    runTapFeel();
    // Taken before the wait: the card can be gone by then (a new plan),
    // and the screen must still forget the run.
    final onUnlogged = widget.onUnlogged;
    final day = widget.day, id = widget.applianceId;
    try {
      await unlogRun(day, id, RunSource.card, kwhOf: widget.kwhOf);
    } catch (e) {
      await _notSaved(e);
      return;
    }
    onUnlogged();
    // The words of the button and its row change in silence: said.
    if (mounted) announce(context, S.ongedaanGemaakt);
  }

  /// Afgewezen-C ([kSmartPlugSwitch]): the user's tap switches the plug
  /// on; only when it answered is the run noted, as "Gedaan" does.
  Future<void> _plugOn(String host) async {
    if (_busy) return;
    // Review-N3177 (19 Dec 2026): a second tap while the plug answers sends
    // nothing more.
    _busy = true;
    try {
      final id = widget.applianceId;
      final pin = await SmartPlugs.pin(id);
      final result = await smartPlugOn(host,
          password: await SmartPlugs.password(id), pin: pin);
      final seen = result.pin;
      if (result.ok && seen != null && seen != pin) {
        unawaited(SmartPlugs.setPin(id, seen));
      }
      if (!result.ok) {
        unawaited(logError('today.plug', 'plug ${result.outcome.name}'));
        if (!mounted) return;
        final said = switch (result.outcome) {
          PlugOutcome.needsPassword ||
          PlugOutcome.wrongPassword =>
            S.stekkerFoutWachtwoord,
          PlugOutcome.refused => S.stekkerFoutGeweigerd,
          PlugOutcome.httpsOnly => S.stekkerFoutHttps,
          PlugOutcome.otherDevice => S.stekkerFoutAnder,
          _ => S.stekkerFout,
        };
        announce(context, said);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(
            duration: barTime(said),
            content: Text(said)));
        return;
      }
      // Stekker-simulatie: the plug is on, so the run is noted even when
      // the card went away meanwhile (a new plan): [_logOnce] tells the
      // screen and skips what needs the card.
      await _logOnce();
      final off = result.offInSeconds;
      if (off != null && mounted) {
        final said = S.stekkerTimer((off / 60).ceil());
        announce(context, said);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(
            duration: barTime(said),
            content: Text(said)));
      }
    } finally {
      _busy = false;
    }
  }

  /// Saving the tap failed (cause unknown): logged, shown and said.
  Future<void> _notSaved(Object e) async {
    unawaited(logError('today.run', e, typeOnly: true));
    if (!mounted) return;
    announce(context, S.nietBewaard);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(
            duration: barTime(S.nietBewaard),
            content: Text(S.nietBewaard)));
  }

  @override
  Widget build(BuildContext context) {
    // A screen reader hears which appliance: two cards both say "Aangezet".
    final name = S.applianceName(widget.applianceId);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // Animation round (implementer 4): the width settles on the same
    // clock as the fade, so what is beside or under it does not jump.
    final time = still ? Duration.zero : const Duration(milliseconds: 200);
    // One stop for a screen reader and one place for the keyboard, before
    // and after the press: only its words change. With a new button for
    // "Ongedaan maken" the reader started again at the top of the screen
    // and the keyboard's focus went to another button.
    final button = Semantics(
      container: true,
      label: widget.logged
          ? S.veld(name, S.ongedaanMaken)
          : widget.timer
              ? S.markeerTimerGezet(name)
              : S.markeerAangezet(name),
      button: true,
      // Cycle 2, round 6: excludeSemantics drops the button's own tap
      // action; without onTap a screen reader cannot press it.
      onTap: widget.logged ? _unlog : _log,
      excludeSemantics: true,
      child: AnimatedSwitcher(
        duration: time,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        // The new button fades in; the old one is gone at once.
        layoutBuilder: (current, previous) =>
            current ?? const SizedBox.shrink(),
        child: widget.logged
            ? TextButton.icon(
                key: const ValueKey('undo'),
                focusNode: _focus,
                // Animation round (implementer 4): as high as "Gedaan",
                // so the card does not jump when the two swap. Alignment
                // round (30 Nov 2026): at the row's text edge.
                style: startEdgeLink(
                    TextButton.styleFrom(minimumSize: const Size(64, 48))),
                onPressed: _unlog,
                icon: AppIcon(Icons.undo, size: scaledIconSize(context, 18)),
                label: Text(S.ongedaanMaken))
            // Review 6, §4.1 (R6-D1): no check mark before the tap (it
            // read as "already done"); the check mark comes with the
            // done line after it. Filled and 48 high for the run that is
            // due, outlined for the ones after it.
            : KeyedSubtree(
                key: const ValueKey('log'),
                child: widget.primary
                ? FilledButton(
                    focusNode: _focus,
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 48)),
                    onPressed: _log,
                    child: Text(widget.timer ? S.timerGezet : S.gedaan))
                : OutlinedButton(
                    focusNode: _focus,
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 48)),
                    onPressed: _log,
                    child: Text(widget.timer ? S.timerGezet : S.gedaan))),
      ),
    );
    // Afgewezen-C: "Aan via stekker" beside it, for a run whose act is
    // switching on (not a timer) and that has a plug on this phone.
    final plug = widget.logged || widget.timer || !widget.plugAllowed
        ? null
        : SmartPlugs.hostFor(widget.applianceId);
    final shown = plug == null
        ? button
        : Wrap(
            key: const ValueKey('met_stekker'),
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('stekker_aan'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48)),
                onPressed: () => _plugOn(plug),
                icon: AppIcon(Icons.power_outlined,
                    size: scaledIconSize(context, 18)),
                label: Text(S.stekkerKnop,
                    semanticsLabel: S.veld(name, S.stekkerKnop)),
              ),
              button,
            ],
          );
    return AnimatedSize(
      duration: time,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.centerStart,
      child: shown,
    );
  }
}

/// A small, calm grow when something appears (the check mark after "Aangezet").
/// Still when the phone asks for no animations.
class PopIn extends StatelessWidget {
  final Widget child;

  /// Fixer 2: what the pop marks ([PlayOnce]); null pops on every build.
  final String? once;
  const PopIn({super.key, required this.child, this.once});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) return child;
    // Fixer 2: once per [once] ([PlayOnce]); the merge of the animation
    // round had dropped this and the check popped on every rebuild.
    return PlayOnce(
      id: once,
      builder: (play) => !play
          ? child
          : TweenAnimationBuilder<double>(
              // Animation round (implementer 4): a calm arrival, no spring
              // past full size (was 0.4 with easeOutBack), and a short fade
              // with it.
              tween: Tween(begin: 0.85, end: 1),
              // GROUP-Y (angle 241): 300 ms at most (was 420).
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                  opacity: ((t - 0.85) / 0.15).clamp(0.0, 1.0),
                  child: Transform.scale(scale: t, child: child)),
              child: child,
            ),
    );
  }
}

/// Fixer 2: a moment's movement plays the first time [id] is shown in
/// this app session, not again when the same thing is built anew (a
/// switch from Vandaag to Morgen and back, "Alles laten zien"). Decided
/// once per element, so a rebuild halfway never cuts the movement off.
/// A null [id] plays every time, as before.
class PlayOnce extends StatefulWidget {
  final String? id;
  final Widget Function(bool play) builder;
  const PlayOnce({super.key, required this.id, required this.builder});

  static final Set<String> _seen = {};

  @override
  State<PlayOnce> createState() => _PlayOnceState();
}

class _PlayOnceState extends State<PlayOnce> {
  late final bool _play =
      widget.id == null || PlayOnce._seen.add(widget.id!);

  @override
  Widget build(BuildContext context) => widget.builder(_play);
}

/// Review 15 A10: the milestone's 🎉 is for the eye; a screen reader
/// would read "party popper". Shown as is, read without it.
Widget partyText(String text) {
  final spoken = text.replaceAll('\u{1F389}', '').trim();
  if (spoken == text) return Text(text);
  return Semantics(
      label: spoken, excludeSemantics: true, child: Text(text));
}
