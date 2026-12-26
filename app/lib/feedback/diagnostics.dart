import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';

import '../background/notifications.dart';
import '../background/scheduler/message_policy.dart'
    show cheapNowOn, dailyMessagesSilent, messagesOn;
import '../config.dart' show forceStopHintEnabled;
import '../data/access.dart';
import '../data/forecast_cache.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'error_log.dart';
import 'morning_why.dart';
import 'start_time.dart';
import 'system.dart';

/// Written by the background task after each run, so the notification check
/// can tell whether Android lets the app refresh at all.
const lastBackgroundRunKey = 'last_background_run';

/// GROUP-R (angle 172): the background chains run twice a day (early in
/// the morning and in the evening); a last run older than this (about a
/// day and a half, so well past a missed night) means the phone held them
/// back. One yardstick for the check list ([notificationCheck]) and the
/// one problem named first ([notificationProblem]).
const backgroundRunStaleAfter = Duration(hours: 36);

/// How far after "now" a kept moment may lie and still count as fresh: a
/// clock that was corrected by a little. Further ahead, the phone's clock
/// was wrong then or was set back since, and the moment says nothing.
const clockSlack = Duration(hours: 1);

/// Whether [at] is fresh at [nowUtc]: younger than
/// [backgroundRunStaleAfter], and not dated after now by more than
/// [clockSlack]. A run dated a year ahead (the clock was wrong that
/// night) otherwise counted as recent for a year, also when the phone
/// held every run back since. The next real run writes a good moment.
bool freshAt(DateTime? at, DateTime nowUtc) =>
    at != null &&
    nowUtc.difference(at) < backgroundRunStaleAfter &&
    at.difference(nowUtc) <= clockSlack;

Future<void> recordBackgroundRun(DateTime nowUtc) => SharedPreferencesAsync()
    .setString(lastBackgroundRunKey, nowUtc.toIso8601String());

/// Everything the feedback message and the notification check show. All of
/// it stays on the phone unless the user sends it, after seeing it.
class Diagnostics {
  final SystemInfo app;
  final Settings? settings;
  final bool? notificationsAllowed;
  final bool? morningChannelOn;
  final bool? batteryUnrestricted;
  final bool morningScheduled;

  /// Whether any daily message waits ([Notifications.isDailyScheduled]).
  final bool dailyScheduled;
  final DateTime? lastForecastUtc;
  final DateTime? lastBackgroundRunUtc;

  /// False after the trial without buying: then nothing is sent.
  final bool? unlocked;

  /// The last errors the app logged (error_log.dart), oldest first.
  final List<String> recentErrors;

  /// Review 6, §21.8: how often each place failed and when last
  /// (feedback/error_log.dart, [errorCounts]).
  final Map<String, ErrorCount> errorCounts;

  /// Per day why a morning message was (not) planned ([MorningWhyLog]).
  final Map<String, MorningRecord> morningDays;

  /// The day of the morning message Android still holds, if any.
  final String? morningPendingDay;

  const Diagnostics({
    required this.app,
    required this.settings,
    required this.notificationsAllowed,
    this.morningChannelOn,
    required this.batteryUnrestricted,
    required this.morningScheduled,
    bool? dailyScheduled,
    required this.lastForecastUtc,
    required this.lastBackgroundRunUtc,
    this.unlocked,
    this.recentErrors = const [],
    this.errorCounts = const {},
    this.morningDays = const {},
    this.morningPendingDay,
  }) : dailyScheduled = dailyScheduled ?? morningScheduled;
}

/// Group J (v2): how long one question to the phone (a platform channel)
/// may take in [collectDiagnostics] and the help-improve numbers. One that
/// never answers counts as unknown, so the other facts still show; before,
/// it held back the whole block (the feedback screen gave up after
/// [diagnosticsTimeout] and showed none of them).
const phoneFactTimeout = Duration(seconds: 4);

/// [f], or [fallback] when it fails or takes longer than [phoneFactTimeout].
Future<T> phoneFact<T>(Future<T> f, T fallback,
    {Duration timeout = phoneFactTimeout}) async {
  try {
    return await f.timeout(timeout);
  } catch (_) {
    return fallback;
  }
}

Future<Diagnostics> collectDiagnostics() async {
  final settings = await Settings.load();
  // Group J (v2): the questions to the phone side by side, each on its
  // own clock ([phoneFact]), next to the stored facts, instead of one
  // after the other.
  // The questions to the phone never fail ([phoneFact]); started first,
  // they run while the stored facts are read.
  final appF = phoneFact(SystemChannel.appInfo(), SystemInfo.unknown);
  final allowedF = phoneFact<bool?>(Notifications.areEnabled(), null);
  final channelOnF =
      phoneFact<bool?>(Notifications.isMorningChannelOn(), null);
  final batteryF =
      phoneFact<bool?>(SystemChannel.batteryUnrestricted(), null);
  final scheduledF = phoneFact(Notifications.isMorningScheduled(), false);
  final dailyF = phoneFact(Notifications.isDailyScheduled(), false);
  final pendingDayF =
      phoneFact<String?>(Notifications.pendingMorningDay(), null);
  final (cache, lastRun, access, errors, counts, mornings) = await (
    ForecastCache.load(),
    SharedPreferencesAsync().getString(lastBackgroundRunKey),
    Access.load(settings: settings),
    recentErrors(),
    errorCounts(),
    MorningWhyLog.load(),
  ).wait;
  final (app, allowed, channelOn, battery, scheduled, daily, pendingDay) =
      await (
    appF,
    allowedF,
    channelOnF,
    batteryF,
    scheduledF,
    dailyF,
    pendingDayF,
  ).wait;
  return Diagnostics(
    unlocked: access.unlocked(utcNow()),
    app: app,
    settings: settings,
    notificationsAllowed: allowed,
    morningChannelOn: channelOn,
    batteryUnrestricted: battery,
    morningScheduled: scheduled,
    dailyScheduled: daily,
    lastForecastUtc: cache?.fetchedUtc,
    lastBackgroundRunUtc: lastRun == null
        ? null
        : DateTime.tryParse(lastRun)?.toUtc(),
    recentErrors: errors,
    errorCounts: counts,
    morningDays: mornings,
    morningPendingDay: pendingDay,
  );
}

/// Date and time on the town's clock, as every other time the app shows,
/// e.g. "2026-10-12 05:31" (not the phone's: on a trip it differs).
String formatLocal(DateTime utc) {
  final t = placeFields(utc);
  return '${isoDay(t)} ${hhmm24(t)}';
}

/// Fixer 98 (review r255): the same moment for the user's own eyes, in
/// the app's words ("vr 27 nov. 08:15", the clock as the language
/// writes it), not the developer format of [formatLocal].
String shownLocal(DateTime utc) {
  final t = placeFields(utc);
  return '${S.datumMetDag(DateTime(t.year, t.month, t.day))} ${clockAt(utc)}';
}

String _yesNo(bool? v) => v == null ? '?' : (v ? 'yes' : 'no');

/// The technical block appended to feedback. Plain English keys, so the
/// developer can read reports in any UI language; only the header is
/// translated, because the user reads that line.
String diagnosticsText(Diagnostics d) {
  final s = d.settings;
  final lines = <String>[
    '--- ${S.techInfoKop} ---',
    'app: SunMoment ${d.app.versionName} (${d.app.versionCode})',
    // iOS: the Swift side gives the iOS version in "android"
    // (AppDelegate.swift), and there is no API level.
    defaultTargetPlatform == TargetPlatform.iOS
        ? 'ios: ${d.app.android}, ${d.app.device}'
        : 'android: ${d.app.android} (API ${d.app.sdk}), ${d.app.device}',
  ];
  if (s != null) {
    final morning = hhmm24(DateTime(2000, 1, 1, s.notifyHour, s.notifyMinute));
    final parts = s.hasRoofParts
        ? 'parts ${s.roofParts!.join(' ')} (direction/tilt/panels), '
        : '';
    final twoSided = s.hasTwoSides
        ? 'yes (${s.side2Panels} on ${s.side2AzimuthDeg.round()})'
        : 'no';
    lines.addAll([
      ('language/country: ${s.language.name} / ${s.country.name}, '
          'place: ${s.placeName}${s.placeCc == null ? '' : ' (${s.placeCc})'}, '
          'zone ${s.tzName} (phone ${DateTime.now().timeZoneName}), '
          'theme: ${s.appTheme.name}'),
      ('roof: ${s.totalPanels} x ${s.wpPerPanel} Wp, $parts'
          'azimuth ${s.azimuthDeg.round()}, '
          'tilt ${s.tiltDeg.round()}, two-sided $twoSided, '
          'plug-in ${_yesNo(s.plugInSolar)}, battery ${s.battery.name}, '
          'calibration ${s.computedCalibration().toStringAsFixed(2)}'),
      ('appliances: ${(s.applianceIds.toList()..sort()).join(', ')}; '
          'timer ${s.washerTimerKind.name} max ${s.timerMaxAheadHours} h; '
          'dryer timer ${s.dryerSameAsWasher ? 'same' : s.dryerTimerKind.name}; '
          // Privacy review: whether someone is home (and which appliances
          // run only then) is left out: support does not need it and it
          // tells when a house is empty.
          // update 4 (#15): a self-regulating charger is a car too.
          'car ${s.evSelf ? 'self-regulating' : s.evPhases == 0 ? 'no' : '${s.evPhases}-phase ${s.evMaxAmps} A'}, '
          'boiler ${s.boiler.name}, own appliances ${s.customAppliances.length}'),
      ('notifications: morning ${s.morningNotification ? 'on $morning' : 'off'} '
          '(scheduled ${_yesNo(d.morningScheduled)}), '
          'evening ${s.eveningNotification ? 'on' : 'off'}'
          // update 4 (a50 #11): the away period stops the messages too.
          // Batch UI (P073-0): only whether a pause is set, no dates (the
          // privacy statement keeps the away period on the phone).
          ', paused ${_yesNo(s.quietUntil != null || s.awayFrom != null)}'),
    ]);
  }
  lines.addAll([
    ('allowed: ${_yesNo(d.notificationsAllowed)}, '
        'morning channel on: ${_yesNo(d.morningChannelOn)}, '
        'battery unrestricted: ${_yesNo(d.batteryUnrestricted)}, '
        'unlocked: ${_yesNo(d.unlocked)}'),
    ('last forecast: ${d.lastForecastUtc == null ? '-' : formatLocal(d.lastForecastUtc!)}, '
        'last background run: ${d.lastBackgroundRunUtc == null ? '-' : formatLocal(d.lastBackgroundRunUtc!)}'),
    'recent errors: ${d.recentErrors.isEmpty ? '-' : d.recentErrors.join('; ')}',
    'errors per place: ${errorCountsLine(d.errorCounts)}',
    // Review 6, §21.10: this start of the app (memory only).
    // Batch UI (P067-3): from Dart's start, so the engine's own start
    // (often the larger part on an old phone) is not in it.
    'start: ${startToFirstFrameMs == null ? '-' : '$startToFirstFrameMs ms from Dart start to first frame'}',
    ('morning per day: ${d.morningDays.isEmpty ? '-' : [
      for (final e in (d.morningDays.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key))))
        ('${e.key} ${e.value.why.name}'
            '${e.value.at == null ? '' : ' ${hhmm24(e.value.at!)}'}')
    ].join(', ')}'
        '${d.morningPendingDay == null ? '' : ' (waiting: ${d.morningPendingDay})'}'),
  ]);
  return lines.join('\n');
}

/// update 4 (a50 #10, #11): the last day the messages stay still, seen
/// on [today]: the pause ("Even geen meldingen") or an away period that
/// has begun ("Ik ben weg"), whichever lasts longer. Both stop every
/// message ([HomeRhythm.quietOn]); null when neither holds today.
DateTime? quietThrough(Settings s, DateTime today) {
  final pause = s.quietLastDay(today);
  final away = s.awayPeriod(today);
  final awayLast =
      away != null && !away.from.isAfter(today) ? away.until : null;
  if (pause == null) return awayLast;
  if (awayLast == null) return pause;
  return awayLast.isAfter(pause) ? awayLast : pause;
}

/// One line of the notification check: ok or a problem, with its text.
typedef CheckItem = ({bool ok, String text});

/// What can stop the morning notification, in the user's language.
List<CheckItem> notificationCheck(Diagnostics d, {required DateTime nowUtc}) {
  final run = d.lastBackgroundRunUtc;
  // The chain runs once a night; older than ~1.5 days means Android held it.
  final runRecent = freshAt(run, nowUtc);
  final now = placeNow();
  final s = d.settings;
  // Update 2 (u2msg, D85): the pause holds for "Nu goedkoop" alone too
  // ([messagesOn], as Settings).
  final quiet = s == null || !messagesOn(s)
      ? null
      : quietThrough(s, DateTime(now.year, now.month, now.day));
  return [
    // "Even geen meldingen" is the first reason when it holds.
    if (quiet != null) (ok: false, text: S.pauzeCheck(S.datumMetDag(quiet))),
    if (d.unlocked == false) (ok: false, text: S.meldingenVolledig),
    (
      ok: d.notificationsAllowed != false,
      text: S.checkToestemming(d.notificationsAllowed != false),
    ),
    if (d.morningChannelOn != null)
      (
        ok: d.morningChannelOn!,
        text: S.checkKanaal(d.morningChannelOn!, S.kanaalDag),
      ),
    if (d.batteryUnrestricted != null)
      (
        ok: d.batteryUnrestricted!,
        text: S.checkBatterij(d.batteryUnrestricted!),
      ),
    (
      ok: _morningOnly(d) ? d.morningScheduled : d.dailyScheduled,
      text: _plannedText(d)
    ),
    (
      ok: runRecent,
      text: run == null
          ? S.checkAchtergrond(null)
          : runRecent
              ? S.checkAchtergrond(shownLocal(run))
              : S.checkAchtergrondOudHier(shownLocal(run)),
    ),
  ];
}

/// vertrouwen1 N4 (kNotificationChecklist): every line of
/// [notificationCheck], and with panels how old the weather forecast is
/// (the morning message is planned from it). A forecast older than
/// [backgroundRunStaleAfter] counts as a problem, the same yardstick as
/// the background run that fetches it. Only what is on the phone.
List<CheckItem> notificationChecklist(Diagnostics d,
    {required DateTime nowUtc}) {
  final fetched = d.lastForecastUtc;
  return [
    ...notificationCheck(d, nowUtc: nowUtc),
    if (d.settings?.hasPanels ?? false)
      (
        ok: freshAt(fetched, nowUtc),
        text: S.checkWeerbericht(
            fetched == null ? null : shownLocal(fetched)),
      ),
  ];
}

/// Whether the morning message is the daily message: on, and not "Op het
/// moment zelf" (then the start message, or "Nu goedkoop", is).
bool _morningOnly(Diagnostics d) {
  final s = d.settings;
  if (s == null) return true;
  if (s.notifyWhen == NotifyWhen.moment) return false;
  return s.morningNotification || !messagesOn(s);
}

/// Whether the next morning notification is ready, and if not, the reason
/// when the app knows it: switched off, or the phone in another time zone
/// than the panels. Otherwise the usual reasons (little sun, not one of
/// the sunniest days).
///
/// With another moment than the morning ([_morningOnly]) the line is about
/// the next message of any kind: "no morning message" was no news there,
/// also while the evening or start message waited.
String _plannedText(Diagnostics d) {
  final s = d.settings;
  final morningOnly = _morningOnly(d);
  if (morningOnly ? d.morningScheduled : d.dailyScheduled) {
    return morningOnly ? S.checkGepland(true) : S.checkMeldingKlaar;
  }
  // No daily message is sent at all here, whatever the switches say.
  if (s != null && dailyMessagesSilent(s) && !cheapNowOn(s)) {
    return S.meldingenGeenTijd;
  }
  if (s != null && !messagesOn(s)) return S.checkGeplandUit;
  if (!(d.settings == null
      ? phoneInPlaceZone()
      : messagesOnHomeClock(d.settings!))) {
    return S.checkGeplandTijdzone;
  }
  if (!morningOnly) return S.checkMeldingGeen;
  // Without panels the message follows the cheap hours, not the sun.
  if (d.settings?.hasPanels == false) return S.checkGeplandGeenPanelen;
  return S.checkGepland(false);
}

/// The one thing that stops the morning notification now, the most
/// important first, with the settings page that fixes it where Android
/// has one. Null when nothing is wrong.
///
/// Battery saving only counts with a sign that it held the app back: no
/// background run for 36 hours, a message Android still holds long after
/// its time, or a day the app did not run at all. Many phones restrict
/// apps by default and still deliver.
({String text, NotificationFix? fix, bool battery})? notificationProblem(Diagnostics d,
    {required DateTime nowUtc}) {
  final s = d.settings;
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  // Before the pause: resuming brings no messages without the full version.
  if (d.unlocked == false) {
    return (
        text: S.meldingenVolledig, fix: NotificationFix.full, battery: false);
  }
  final quiet = s == null || !messagesOn(s) ? null : quietThrough(s, today);
  if (quiet != null) {
    return (
        text: S.pauzeCheck(S.datumMetDag(quiet)),
        fix: NotificationFix.resume,
        battery: false);
  }
  // The time does not matter for the bill: no message is sent, so neither
  // the phone nor battery saving is the reason. Before "switched off":
  // Settings shows no switch to turn on then.
  if (s != null && dailyMessagesSilent(s) && !cheapNowOn(s)) {
    return (text: S.meldingenGeenTijd, fix: null, battery: false);
  }
  // C40 (update 1, u1house): "off" only when the evening message is off
  // too; an evening-only home goes on to the permission, the zone and
  // battery saving, which hold for both messages.
  // Update 2 (u2msg, D85): nor with only "Nu goedkoop" on: then the
  // permission and the rest below are the reason.
  if (s != null &&
      !s.morningNotification &&
      !s.eveningNotification &&
      !cheapNowOn(s)) {
    return (
        text: S.checkGeplandUit,
        fix: NotificationFix.messages,
        battery: false);
  }
  if (d.notificationsAllowed == false) {
    return (
        text: S.checkToestemming(false),
        fix: NotificationFix.notifications,
        battery: false);
  }
  // Update 2 (u2msg, D85): every daily message uses this channel (the
  // evening one and "Nu goedkoop" too), not only the morning message.
  if (d.morningChannelOn == false && (s == null || messagesOn(s))) {
    return (
      text: S.checkKanaal(false, S.kanaalDag),
      fix: NotificationFix.morningChannel,
      battery: false,
    );
  }
  if (!(s == null ? phoneInPlaceZone() : messagesOnHomeClock(s))) {
    return (text: S.checkGeplandTijdzone, fix: null, battery: false);
  }
  final run = d.lastBackgroundRunUtc;
  final runOld = run != null && !freshAt(run, nowUtc);
  // r4-d: a paused or away day is never a missed morning.
  final lines = dayLines(d.morningDays, now,
      pendingDay: d.morningPendingDay, quietOn: s?.quietOn);
  final heldBack = lines.any((l) =>
      !(s?.quietOn(l.day) ?? false) &&
      (l.note == DayNote.heldBack || l.note == DayNote.notRun));
  // iOS has no battery list to open: the app sets messages days ahead
  // and refreshes them when it is opened (internal notes, 2c).
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    if (runOld) {
      return (
          text: S.checkAchtergrondOudHier(shownLocal(run)),
          fix: null,
          battery: false);
    }
    return null;
  }
  // Battery optimisation already off: the maker's own settings remain
  // ([dontKillMyAppUrl]), not Android's list.
  final fix =
      d.batteryUnrestricted == true ? null : NotificationFix.battery;
  if (runOld) {
    return (
        text: S.checkAchtergrondOudHier(shownLocal(run)), fix: fix, battery: true);
  }
  // u2widget (low, dim 88): a background task that never ran is the
  // strongest sign of all (autostart off, "Restricted" from the start),
  // once the app has been planning for longer than a run may lag: its
  // oldest day record is [backgroundRunStaleAfter] old. Before, no run at
  // all counted as fine forever.
  final firstDay = [
    for (final k in d.morningDays.keys)
      if (DateTime.tryParse(k) case final DateTime t) t,
  ].fold<DateTime?>(
      null, (a, b) => a == null || b.isBefore(a) ? b : a);
  final neverRan = run == null &&
      firstDay != null &&
      nowUtc.difference(placeDateUtc(firstDay.year, firstDay.month, firstDay.day)) >=
          backgroundRunStaleAfter;
  if (heldBack || neverRan) {
    // A forced stop wipes the messages set too ([kForceStopHint]).
    return (
        text: forceStopHintEnabled
            ? S.checkBatterijOfStop
            : S.checkBatterij(false),
        fix: fix,
        battery: true);
  }
  return null;
}
