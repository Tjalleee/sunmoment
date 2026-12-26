import 'package:flutter/material.dart';

import '../../background/notifications.dart';
import '../../core/day_plan.dart';
import '../../core/day_sentence.dart' show endTimeClock;
import '../../core/place_clock.dart';
import '../../core/run_view.dart';
import '../../l10n/strings.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';
import '../announce.dart';

/// Review 6, §3.6 (R4-A): "Herinner me om 13:00", under "Nog te ver weg
/// voor je timer. Stel hem in vanaf 13:00." The line made the user
/// remember the moment; one tap now asks for one message at that moment,
/// with what to set and the button "Timer gezet"
/// ([Notifications.scheduleTimerReminder]). Nothing is sent without the
/// tap. Once asked: "Je krijgt om 13:00 een melding", with "Annuleren".
/// The message goes when the run is done or left alone
/// (background/widget_sync.dart, markWidgetRunDone).
///
/// When the moment is later today, or tomorrow (F11, verbeteringen ronde
/// 2: "Herinner me morgen om 13:00", from the plan for tomorrow, whether
/// or not a morning message comes: that one comes at the start of the
/// day, not at the moment the timer reaches). Nothing otherwise
/// ([offers]).
class TimerReminderButton extends StatefulWidget {
  final PlannedRun run;

  /// From this moment the timer reaches the start
  /// ([TimerInstruction.settableFromUtc]).
  final DateTime settableFromUtc;

  /// update 4 (a50 #48): the row says "zet hem om 15:00 aan" (no timer, or
  /// the timer not known): the message then says "Zet hem nu aan" and its
  /// button is "Aangezet", not "timer gezet". Default: the appliance has
  /// no timer.
  final bool? noTimer;
  const TimerReminderButton(
      {super.key,
      required this.run,
      required this.settableFromUtc,
      this.noTimer});

  /// Whether a reminder at [atUtc] is offered at [nowUtc]: more than 5
  /// minutes ahead, and today or tomorrow (the roof's dates).
  static bool offers(DateTime atUtc, DateTime nowUtc) {
    if (!atUtc.isAfter(nowUtc.add(const Duration(minutes: 5)))) return false;
    final at = placeTime(atUtc);
    final now = placeTime(nowUtc);
    return sameDate(at, now) ||
        sameDate(at, DateTime(now.year, now.month, now.day + 1));
  }

  /// Whether [run]'s message is the one without a timer.
  static bool withoutTimer(PlannedRun run, bool? noTimer) =>
      noTimer ?? run.appliance.timerKind == TimerKind.none;

  /// What the message says at [atUtc]: "Wasmachine: Zet de timer op 3
  /// uur. Start rond 16:00." (the timer setting as it is at that moment).
  static ({String title, String body}) textFor(PlannedRun run, DateTime atUtc,
      {bool? noTimer}) {
    final name = S.applianceName(run.appliance.id);
    // update 4 (a50 #48): no timer: the start message's words ("Zet hem
    // nu aan. Klaar rond 16:30."), not "Start rond 15:00" alone.
    if (withoutTimer(run, noTimer)) {
      final act = S.zetNuAan;
      return (
        title: name,
        body: S.ochtendRegel(
            name,
            act.endsWith('.') ? act.substring(0, act.length - 1) : act,
            S.klaarRondZin(clockAt(round5(run.endUtc)))),
      );
    }
    // A minute in: at the very first moment the setting may still round
    // up past the timer's reach.
    final at1 = atUtc.add(const Duration(minutes: 1));
    // P054-2: the times of the setting given at that moment, as the card
    // shows them then (one source, core/run_view.dart): a relative timer
    // rounds up a step, so the run can be ready (and start) later than
    // planned.
    final v = runView(LateRun(run, over: false), at1);
    final i = v.instr;
    // update 4 (#13): a "klaar over" timer counts from the moment it is
    // set, so a late reader needs the ready time to check against, as
    // the morning message gives it ("Klaar rond …").
    final start = i.kind == TimerKind.readyIn &&
            !i.beyondTimerRange &&
            !i.startNow
        ? S.klaarRondZin(clockAt(v.readyUtc))
        : S.startRond(clockAt(
            i.beyondTimerRange ? run.startUtc : v.shownStartUtc));
    final act = i.beyondTimerRange || i.startNow
        ? null
        : switch (i.kind) {
            TimerKind.readyIn ||
            TimerKind.startIn =>
              S.zetTimerOp(S.uren(i.delay!)),
            TimerKind.endTime => S.eindtijd(endTimeClock(i)),
            TimerKind.none => null,
          };
    return (
      title: name,
      // The morning message's line: "Wasmachine: Zet de timer op 3 uur.
      // Start rond 16:00".
      body: act == null
          ? S.veld(name, start)
          : S.ochtendRegel(
              name,
              act.endsWith('.') ? act.substring(0, act.length - 1) : act,
              start),
    );
  }

  @override
  State<TimerReminderButton> createState() => _TimerReminderButtonState();
}

class _TimerReminderButtonState extends State<TimerReminderButton> {
  bool _set = false;
  bool _busy = false;

  /// update 4 (a50 #48): the start-moment message ("Op het moment zelf")
  /// already comes for this run at this moment: no second message to ask
  /// for; the row says it comes.
  bool _covered = false;

  /// Ronde 5, groep V (V7): the moment of a reminder that was cancelled
  /// here because the run moved; said above the button, so it does not
  /// go without a word. Null once asked again.
  DateTime? _dropped;

  String get _id => widget.run.appliance.id;

  bool get _noTimer =>
      TimerReminderButton.withoutTimer(widget.run, widget.noTimer);

  @override
  void initState() {
    super.initState();
    Notifications.reminderChanged.addListener(_read);
    _read();
  }

  @override
  void dispose() {
    Notifications.reminderChanged.removeListener(_read);
    super.dispose();
  }

  @override
  void didUpdateWidget(TimerReminderButton old) {
    super.didUpdateWidget(old);
    if (old.run.appliance.id != _id) _dropped = null;
    if (old.run.appliance.id != _id ||
        old.settableFromUtc != widget.settableFromUtc) {
      _read();
    }
  }

  Future<void> _read() async {
    // F10: this appliance's own reminder (one per appliance).
    final r = await Notifications.timerReminder(run: _id);
    var set = r != null;
    DateTime? dropped;
    // Fixer 4 (review r1): asked for another moment (a new forecast or a
    // settings change moved the run): that message would come at the old
    // time with the old text. It goes; the button asks again for the new
    // moment. Cancelled, not moved: two rows of one appliance with other
    // moments must not keep moving it back and forth.
    if (set && !_sameMinute(r.atUtc, widget.settableFromUtc)) {
      set = false;
      dropped = r.atUtc;
      try {
        await Notifications.cancelTimerReminder(forRun: _id);
      } catch (_) {
        // No notification plugin here (tests): nothing to cancel.
      }
    }
    // The run is back where it was (an undo): so is its reminder.
    if (!set &&
        dropped == null &&
        _dropped != null &&
        !_busy &&
        _sameMinute(_dropped!, widget.settableFromUtc)) {
      _dropped = null;
      try {
        set = await _schedule();
      } catch (_) {
        // No notification plugin here (tests): the button asks again.
      }
    }
    var covered = false;
    if (!set && _noTimer) {
      try {
        covered = await Notifications.pendingStartNudgeRun() == _id;
      } catch (_) {
        // No notification plugin here (tests): nothing planned.
      }
    }
    if (mounted && (set != _set || covered != _covered || dropped != null)) {
      setState(() {
        _set = set;
        _covered = covered;
        if (dropped != null) _dropped = dropped;
      });
    }
  }

  static bool _sameMinute(DateTime a, DateTime b) =>
      a.millisecondsSinceEpoch ~/ 60000 == b.millisecondsSinceEpoch ~/ 60000;

  Future<bool> _schedule() {
    final text = TimerReminderButton.textFor(
        widget.run, widget.settableFromUtc,
        noTimer: widget.noTimer);
    return Notifications.scheduleTimerReminder(
        title: text.title,
        body: text.body,
        atUtc: widget.settableFromUtc,
        run: _id,
        expiresUtc: widget.run.startUtc,
        timer: !_noTimer);
  }

  Future<void> _ask() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    var ok = false;
    var allowed = false;
    try {
      // The phone's own question, only now the user asks for a message.
      if (await Notifications.requestPermission()) {
        allowed = true;
        ok = await _schedule();
      } else {
        // u2a11y: said on iOS too (VoiceOver skips a SnackBar).
        if (mounted) announce(context, S.meldingenGeweigerd, alsoShown: true);
        messenger?.showSnackBar(
            SnackBar(
                duration: barTime(S.meldingenGeweigerd),
                content: Text(S.meldingenGeweigerd)));
      }
    } catch (e) {
      await logError('notif.reminder', e, typeOnly: true);
    }
    // Group P (round 4): allowed, but the phone did not take it (an
    // error, or the moment passed while the phone asked): the button
    // stood there as if the tap did nothing (verbeteringen ronde 3, M14).
    if (allowed && !ok && mounted) {
      announce(context, S.pHerinneringMislukt, alsoShown: true);
      messenger?.showSnackBar(SnackBar(
          duration: barTime(S.pHerinneringMislukt),
          content: Text(S.pHerinneringMislukt)));
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _set = ok;
        if (ok) _dropped = null;
      });
      // The button makes way for "Herinnering gezet": said, or a screen
      // reader hears nothing.
      if (ok) announce(context, _setText);
    }
  }

  /// "Herinnering gezet om 13:00", with "morgen" when it is.
  String get _setText {
    final at = widget.settableFromUtc;
    final time = clockAt(at);
    return sameDate(placeTime(at), placeTime(utcNow()))
        ? S.herinneringGezet(time)
        : S.fHerinneringMorgen(time);
  }

  Future<void> _cancel() async {
    setState(() => _set = false);
    announce(context, S.ongedaanGemaakt);
    try {
      await Notifications.cancelTimerReminder(forRun: _id);
    } catch (_) {
      // None planned, or no notification plugin here: nothing to cancel.
    }
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.settableFromUtc;
    final now = utcNow();
    if (!TimerReminderButton.offers(at, now)) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final time = clockAt(at);
    // F11: a moment tomorrow says so.
    final tomorrow = !sameDate(placeTime(at), placeTime(now));
    final gezet = _setText;
    final ask = tomorrow ? S.fHerinnerMeMorgen(time) : S.herinnerMeOm(time);
    if (_covered) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(gezet,
            key: ValueKey('herinnering_start_$_id'),
            style: theme.textTheme.bodyMedium),
      );
    }
    if (_set) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Wrap(
          key: ValueKey('herinnering_gezet_$_id'),
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Text(gezet, style: theme.textTheme.bodyMedium),
            TextButton(
                key: ValueKey('herinnering_weg_$_id'),
                onPressed: _cancel,
                child: Text(S.annuleren)),
          ],
        ),
      );
    }
    final dropped = _dropped;
    final button = Padding(
      padding: const EdgeInsets.only(top: 8),
      // In a narrow column at large text the icon and the words do not
      // fit side by side: then the words alone, wrapping.
      child: LayoutBuilder(
        builder: (context, box) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: box.maxWidth < 240
              ? OutlinedButton(
                  key: ValueKey('herinner_me_$_id'),
                  style:
                      OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: _busy ? null : _ask,
                  child: Text(ask),
                )
              : OutlinedButton.icon(
                  key: ValueKey('herinner_me_$_id'),
                  style:
                      OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
                  icon: const AppIcon(Icons.notifications_none),
                  label: Text(ask),
                  onPressed: _busy ? null : _ask,
                ),
        ),
      ),
    );
    if (dropped == null) return button;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.vMeldingVervallen(clockAt(dropped)),
              key: ValueKey('herinnering_vervallen_$_id'),
              style: theme.textTheme.bodyMedium),
        ),
        button,
      ],
    );
  }
}
