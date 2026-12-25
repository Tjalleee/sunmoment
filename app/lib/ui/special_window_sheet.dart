import 'dart:math' show max;

import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../core/tariff.dart' show SpecialWindow;
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'announce.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'save_or_say.dart';
import 'section_heading.dart';

/// E3 (prijs1; internal notes, E3):
/// "Speciale uren vandaag" from a plan row's "Anders" menu. A supplier or
/// grid company asks by mail or text message to use less between two
/// times (or gives free hours); no other app can plan with that. The
/// user types the two times; the window holds today only
/// ([Settings.specialToday]) and is gone tomorrow. Nothing is fetched.
///
/// Stores the choice in [s] and saves; true when something changed.
Future<bool> pickSpecialWindow(BuildContext context, Settings s) async {
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  final current = s.specialToday;
  final pick = await showModalBottomSheet<String>(
    context: context,
    sheetAnimationStyle: stillSheetStyle(context),
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: SectionHeading(child: Text(S.specialTitel,
                  style: Theme.of(context).textTheme.titleMedium)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                  current == null
                      ? S.specialUitleg
                      : S.specialWaarom(current.avoid,
                          clockAt(current.startUtc), clockAt(current.endUtc)),
                  key: const ValueKey('speciaal_tekst'),
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            for (final (label, icon, value) in [
              (S.specialLieverNiet, Icons.do_not_disturb_on_outlined, 'niet'),
              (S.specialJuist, Icons.bolt, 'juist'),
            ])
              ListTile(
                key: ValueKey('speciaal_$value'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: AppIcon(icon),
                title: Text(label),
                // F7 (verbeteringen ronde 2): which kind today's window
                // is, marked as a choice is everywhere (a check and
                // "selected" for a screen reader); a tap changes its
                // hours.
                selected: current != null && current.avoid == (value == 'niet'),
                trailing: current != null && current.avoid == (value == 'niet')
                    ? const AppIcon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, value),
              ),
            if (current != null)
              ListTile(
                key: const ValueKey('speciaal_weg'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: const AppIcon(Icons.close),
                title: Text(S.weghalen),
                onTap: () => Navigator.pop(context, 'weg'),
              ),
          ],
        ),
      ),
    ),
  );
  if (pick == null || !context.mounted) return false;
  if (pick == 'weg') {
    s.specialWindow = null;
    return _save(context, s);
  }
  // F4 (verbeteringen ronde 2): the next whole hour, but after 23:00
  // the time it is now: (23 + 1) clamped to 23:00 proposed a start in
  // the past.
  final from = await _time(context, S.specialVan, specialStartProposal(now));
  if (from == null || !context.mounted) return false;
  final f = from.hour * 60 + from.minute;
  // F4: no end can lie after 23:59 today: say so at once, rather than
  // ask for an end time that can never be right.
  final nowMin = now.hour * 60 + now.minute;
  if (f >= 23 * 60 + 59 || nowMin >= 23 * 60 + 59) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) showSaidBar(messenger, S.specialFout);
    return false;
  }
  // fixer 76: the proposed end always lies after the start (two hours
  // later, at most 23:59), also for a start at 23:xx. F5: and an hour
  // after now at the least, for a start typed in the past.
  final end = max(f + 120, nowMin + 60).clamp(0, 23 * 60 + 59);
  var to = await _time(
      context, S.specialTot, TimeOfDay(hour: end ~/ 60, minute: end % 60));
  if (to == null || !context.mounted) return false;
  var t = to.hour * 60 + to.minute;
  // Today only, never over midnight: the end after the start.
  // fixer 76: on a wrong end time the end picker opens again with the
  // reason on top; the start time stays (a short message at the bottom
  // was easy to miss, and all steps had to be done again).
  // F5 (verbeteringen ronde 2): an end that has already passed today
  // holds nothing any more (the plan would not change, and the line in
  // "Waarom?" would name hours that are gone): asked again in the same
  // way, with its own reason.
  for (var why = specialEndProblem(f, t, nowMin);
      why != null;
      why = specialEndProblem(f, t, nowMin)) {
    announce(context, why);
    to = await _time(
        context, why, TimeOfDay(hour: end ~/ 60, minute: end % 60));
    if (to == null || !context.mounted) return false;
    t = to.hour * 60 + to.minute;
  }
  s.specialWindow = SpecialWindow(
      day: today, fromMin: f, toMin: t, avoid: pick == 'niet');
  return _save(context, s);
}

/// F4 (verbeteringen ronde 2): the start the time picker proposes at
/// [now] (the town's clock): the next whole hour; from 23:00 the time it
/// is now (the next whole hour would be tomorrow).
@visibleForTesting
TimeOfDay specialStartProposal(DateTime now) => now.hour >= 23
    ? TimeOfDay(hour: now.hour, minute: now.minute)
    : TimeOfDay(hour: now.hour + 1, minute: 0);

/// F5 (verbeteringen ronde 2): why an end at minute [to] of today does
/// not go with a start at [from] at minute [now] of the day, or null when
/// it does: before or at the start ([Strings.specialFout]), or already
/// passed ([Strings.fSpecialAlVoorbij]).
@visibleForTesting
String? specialEndProblem(int from, int to, int now) => to <= from
    ? S.specialFout
    : to <= now
        ? S.fSpecialAlVoorbij
        : null;

Future<TimeOfDay?> _time(
        BuildContext context, String help, TimeOfDay initial) =>
    showStillTimePicker(
      context: context,
      initialTime: initial,
      // Batch UI (P011-2) opened the fields to type in with large text;
      // GROUP-AP: now the dial, also with large text: the SDK's fields to
      // type in have a fixed height and cut off "OK" from 130 % text
      // (35-509 px over); the fields stay one tap away.
      helpText: help,
    );

/// The hours count now; a phone that cannot store them says so.
Future<bool> _save(BuildContext context, Settings s) async {
  await keepOrSay(context, s, 'today.special');
  return true;
}
