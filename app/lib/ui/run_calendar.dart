import 'dart:convert' show utf8;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../feedback/system.dart';
import '../core/place_clock.dart' show isoDay, placeTime;
import '../l10n/strings.dart';
import 'announce.dart' show showSaidBar;

// "Toevoegen aan agenda" per run (r4-m5, review 4 #50c): a calendar entry
// survives a phone that kills notifications. No permission anywhere: on
// Android the calendar app opens with the entry filled in (the user saves
// it there); on iOS, or without a calendar app, an .ics file goes to the
// share sheet (Mail, Messages, Files; opened from Files or Mail it can be
// added to Calendar). The iOS share sheet has no Calendar target, so on
// iOS the menu item says what it does ([calendarActionLabel]; u1surf,
// C33). EventKitUI's editor would add the entry directly, but before
// iOS 17 it needs full calendar access (a permission prompt and a usage
// string the app does not have; the app runs from iOS 15), and it cannot
// be built or tried here. The app never reads a calendar.

/// The menu item's words: "Toevoegen aan agenda" where the calendar app
/// opens with the entry (Android); on iOS "Delen als agendabestand"
/// (u1surf, C33): there it goes to the share sheet as an .ics file.
String calendarActionLabel() => defaultTargetPlatform == TargetPlatform.iOS
    ? S.inAgendaBestand
    : S.inAgenda;

/// u1surf (C5): the event's UID: the appliance and the plan day the run
/// belongs to ([planDay], a local date: the day of the card it is shared
/// from). Sharing the same run again later, after the timer's start moved
/// a step, or after the timer became known, replaces the first entry
/// instead of adding a second one (on the .ics path; the Android calendar
/// app takes no UID).
///
/// u2widget (D87): by the plan day, not by the date of the planned start.
/// A cheap run that moved from 22:00 to 02:00 when tomorrow's prices came
/// got a second UID (a duplicate entry), and last night's 02:00 run and
/// today's 13:00 run shared one (the second share moved the first).
String runIcsUid(String applianceId, DateTime planDay) =>
    '$applianceId-${isoDay(planDay)}';

/// One run as an iCalendar file (RFC 5545): one event from [startUtc] to
/// [endUtc], in UTC. [uid] with a rising SEQUENCE (minutes since
/// 2026-01-01 at [nowUtc]) makes a second share of the same run replace
/// the first in most calendars; with an equal SEQUENCE many skip it.
String runIcs({
  required String uid,
  required DateTime startUtc,
  required DateTime endUtc,
  required String title,
  required String note,
  required DateTime nowUtc,
}) {
  String two(int n) => n.toString().padLeft(2, '0');
  String stamp(DateTime d) {
    final u = d.toUtc();
    return '${u.year.toString().padLeft(4, '0')}${two(u.month)}${two(u.day)}'
        'T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  }

  // TEXT values: backslash, semicolon, comma and newlines escaped.
  String text(String s) => s
      .replaceAll(r'\', r'\\')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,')
      .replaceAll(RegExp(r'\r?\n'), r'\n');
  // Review-022: seconds, so two shares within one minute still count up
  // (fits a 32-bit integer until 2094).
  int sequence(DateTime d) {
    final m = d.toUtc().difference(DateTime.utc(2026)).inSeconds;
    return m < 0 ? 0 : m;
  }

  // Review-021 (RFC 5545 3.1): lines over 75 octets folded, never inside a
  // character; a folded line goes on after CRLF and one space.
  String fold(String line) {
    final out = StringBuffer();
    var used = 0;
    for (final r in line.runes) {
      final c = String.fromCharCode(r);
      final n = utf8.encode(c).length;
      if (used + n > 75) {
        out.write('\r\n ');
        used = 1;
      }
      out.write(c);
      used += n;
    }
    return out.toString();
  }

  final end = endUtc.isAfter(startUtc)
      ? endUtc
      : startUtc.add(const Duration(minutes: 15));
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//SunMoment//Run//EN',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'BEGIN:VEVENT',
    'UID:${text(uid)}@app.sunmoment',
    'SEQUENCE:${sequence(nowUtc)}',
    'DTSTAMP:${stamp(nowUtc)}',
    'DTSTART:${stamp(startUtc)}',
    'DTEND:${stamp(end)}',
    'SUMMARY:${text(title)}',
    'DESCRIPTION:${text(note)}',
    // u2widget (low, dim 32/94): an alert of its own at the start, so the
    // entry reminds also in a calendar without a default alert for
    // imported events (the point of the entry).
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'DESCRIPTION:${text(title)}',
    'TRIGGER:-PT5M',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].map(fold).join('\r\n');
}

/// The file's name: "sunmoment-wasmachine-2026-11-09.ics".
String runIcsName(String applianceId, DateTime startLocal) {
  String two(int n) => n.toString().padLeft(2, '0');
  final id = applianceId.replaceAll(RegExp(r'[^a-z0-9-]'), '-');
  return 'sunmoment-$id-${startLocal.year}-${two(startLocal.month)}-'
      '${two(startLocal.day)}.ics';
}

/// Puts the run of [applianceId] ([startUtc] to [endUtc]) in the user's
/// calendar: the Android calendar app, else an .ics file to share. A
/// message when neither is possible. [planDay]: the day of the card the
/// run stands on, for the event's UID ([runIcsUid]); without it the date
/// of [plannedStartUtc] (the plan's own start), else of [startUtc].
Future<void> addRunToCalendar(
  BuildContext context, {
  required String applianceId,
  required DateTime startUtc,
  required DateTime endUtc,
  required DateTime startLocal,
  required DateTime nowUtc,
  DateTime? plannedStartUtc,
  DateTime? planDay,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final title = S.agendaTitel(S.applianceName(applianceId));
  const note = 'SunMoment';
  if (await SystemChannel.addToCalendar(
      beginUtc: startUtc, endUtc: endUtc, title: title, note: note)) {
    return;
  }
  final ok = await SystemChannel.shareFile(
    name: runIcsName(applianceId, startLocal),
    text: runIcs(
        uid: runIcsUid(
            applianceId, planDay ?? placeTime(plannedStartUtc ?? startUtc)),
        startUtc: startUtc,
        endUtc: endUtc,
        title: title,
        note: note,
        nowUtc: nowUtc),
    subject: title,
    mime: 'text/calendar',
  );
  if (!ok) {
    // P050-2: said on iPhone too.
    showSaidBar(messenger, S.agendaMislukt);
  }
}
