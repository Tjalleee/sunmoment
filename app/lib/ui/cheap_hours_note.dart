import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config.dart';
import '../core/outage_windows.dart' show OutageWindows;
import '../core/place_clock.dart';
import '../core/tariff.dart';
import '../data/settings.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'icon_scale.dart';
import 'theme.dart';
import 'announce.dart';

// GROUP-W (angle 228, behind kCheapHoursNote): the fixed cheap hours of
// the coming seven days as plain text, for the share sheet: to send to a
// housemate, or to mail to yourself and print for the fridge. Only for a
// contract with fixed cheap hours ("Goedkoper op vaste uren"): those hours
// are on the bill and hold all week. Never the sun plan (it changes with
// the weather every day) and never hourly prices (known a day ahead).

/// The cheap stretches that start on [day] (a date on the town's clock)
/// in [t], as text ("23:00–07:00"; "de hele dag"; "–" when none). A
/// stretch that runs past midnight goes on to its real end the next day,
/// and is not named again on that next day. Without the hours of [off].
String _cheapOn(TariffSchedule t, DateTime day, {OutageWindows? off}) {
  // update 4 (a50 #20): [cheapIn], per day: a day cheap at two prices
  // (Ontario ULO weekend) names its cheapest hours, not "de hele dag".
  final today = tariffQuarters(t, day);
  if (today.isEmpty) return '–';
  final cheap = cheapIn(today);
  if (today.every(cheap)) return S.heleDagUren;
  final before =
      tariffQuarters(t, DateTime(day.year, day.month, day.day - 1));
  final after = tariffQuarters(t, DateTime(day.year, day.month, day.day + 1));
  final cheapBefore = cheapIn(before);
  final cheapAfter = cheapIn(after);
  final spans = <String>[];
  void add(DateTime from, DateTime to) => spans.addAll([
        for (final w in off?.freeIn(from, to) ?? [(fromUtc: from, toUtc: to)])
          windowText(w.fromUtc, w.toUtc),
      ]);
  // The stretch from midnight is the end of last night's, named there;
  // after a day that was cheap all day it is named here.
  var skip = cheap(today.first) &&
      before.isNotEmpty &&
      cheapBefore(before.last) &&
      !before.every(cheapBefore);
  DateTime? from;
  for (final q in today) {
    if (cheap(q)) {
      if (!skip) from ??= q.startUtc;
    } else {
      if (from != null) add(from, q.startUtc);
      from = null;
      skip = false;
    }
  }
  if (from != null) {
    var to = today.last.endUtc;
    // Not when tomorrow is cheap all day: that day says so itself.
    if (!after.every(cheapAfter)) {
      for (final q in after) {
        if (!cheapAfter(q)) break;
        to = q.endUtc;
      }
    }
    add(from, to);
  }
  return spans.isEmpty ? '–' : spans.join(S.listSeparator);
}

/// Group A (24 Dec 2026): the cheap stretches of an ordinary working day
/// after [today] (a day that is, as the day before it, outside
/// [TariffSchedule.weekendDays], so no cheap weekend runs into it), for
/// the boiler's time switch in a home without panels: one setting that
/// holds for weeks. Null when that day has no cheap stretch, or is cheap
/// all day. [off]: the hours without power on a schedule, left out
/// on every day.
String? workdayCheapText(TariffSchedule t, DateTime today,
    {OutageWindows? off}) {
  var d = DateTime(today.year, today.month, today.day + 1);
  for (var k = 0; k < 7; k++) {
    final before = DateTime(d.year, d.month, d.day - 1);
    if (!t.weekendDays.contains(d.weekday) &&
        !t.weekendDays.contains(before.weekday)) {
      break;
    }
    d = DateTime(d.year, d.month, d.day + 1);
  }
  final text = _cheapOn(t, d, off: off?.everyDay);
  return text == '–' || text == S.heleDagUren ? null : text;
}

/// The note for [s]: a title, a line per day from [today] (a date on the
/// town's clock; default: now) for seven days ("di 17 nov.: 23:00–07:00"),
/// and where the hours come from. Null without a contract with fixed cheap
/// hours, with hourly prices, off the grid, and when no hour of the week
/// differs (nothing to hang on the fridge).
String? cheapHoursNote(Settings s, {DateTime? today}) {
  final t = s.tariffSchedule;
  if (t == null ||
      s.dynamicContract ||
      s.offGrid != null ||
      s.contract?.kind != ContractKind.timeOfUse) {
    return null;
  }
  final now = today ?? placeNow();
  final days = [
    for (var i = 0; i < 7; i++) DateTime(now.year, now.month, now.day + i),
  ];
  final texts = [for (final d in days) _cheapOn(t, d)];
  if (texts.every((x) => x == '–') || texts.every((x) => x == S.heleDagUren)) {
    return null;
  }
  return [
    S.koelkastTitel,
    for (var i = 0; i < 7; i++) S.veld(S.datumMetDag(days[i]), texts[i]),
    '',
    S.koelkastVoet,
  ].join('\n');
}

/// The button under "Hoe betaal je je stroom?" (Settings → Stroom en
/// prijs). Nothing with the switch off or without a note.
class CheapHoursNoteButton extends StatelessWidget {
  final Settings settings;
  const CheapHoursNoteButton({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    if (!cheapHoursNoteEnabled || cheapHoursNote(settings) == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        style: startEdgeLink(),
        key: const ValueKey('goedkope_uren_delen'),
        icon: AppIcon(shareIcon, size: 18),
        label: Text(S.koelkastKnop),
        onPressed: () async {
          final text = cheapHoursNote(settings);
          if (text == null) return;
          final messenger = ScaffoldMessenger.maybeOf(context);
          final shared =
              await SystemChannel.share(subject: S.koelkastTitel, text: text);
          if (shared) return;
          // No share sheet: the clipboard, as "Deel met huisgenoot".
          await Clipboard.setData(ClipboardData(text: text));
          // Group J (v2): said on an iPhone too ([showSaidBar]).
          if (messenger != null) showSaidBar(messenger, S.feedbackGekopieerd);
        },
      ),
    );
  }
}
