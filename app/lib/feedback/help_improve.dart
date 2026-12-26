import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../background/notifications.dart';
import '../background/nudge_log.dart';
import '../config.dart';
import '../core/place_clock.dart';
import '../data/access.dart';
import '../data/settings.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../l10n/strings.dart';
import '../ui/content_width.dart';
import '../ui/theme.dart';
import 'diagnostics.dart' show phoneFact;
import 'feedback_screen.dart' show diagnosticsTimeout;
import 'morning_why.dart';
import 'copy_instead.dart';
import 'system.dart';
import '../ui/app_icon.dart';
import '../ui/announce.dart';

/// "Help SunMoment verbeteren" (review-4 #19): a few numbers the user reads
/// first and then sends in a mail of their own. The only funnel figure the
/// app has, without tracking software: nothing is counted for it, nothing
/// goes automatically; it only reads what the phone already keeps.
///
/// The app does not count how often it is opened, so there is no such
/// line: the closest honest figure is the number of days the app could
/// help ([Access.usableDays]).
class HelpImproveFacts {
  final DateTime? trialStartUtc;
  final int helpDays;
  final int sunRuns;
  final int cheapRuns;
  final int tips;
  final String trial;
  final bool? notificationsAllowed;
  final Settings? settings;
  final SystemInfo app;

  /// Review 6, §22.6 (r6-f): on how many of the last 14 days the phone
  /// sent (or planned) a message, from the record for the weekly budget
  /// ([NudgeLog]). Null: not read.
  final int? messageDays;

  /// The morning record of the last week ([MorningWhyLog]) counted per
  /// reason, e.g. "planned 4, noGoodMoment 2". Null: not read.
  final String? mornings;

  /// R11B (review 11, #20): days from the start of the trial to the first
  /// run ([firstRunDays]): how quickly the app gets used. Null: unknown
  /// (no trial start, or the logs may have dropped the first run).
  /// [noRunYet]: no run so far.
  final int? daysToFirstRun;
  final bool noRunYet;

  const HelpImproveFacts({
    this.messageDays,
    this.daysToFirstRun,
    this.noRunYet = false,
    this.mornings,
    required this.trialStartUtc,
    required this.helpDays,
    required this.sunRuns,
    required this.cheapRuns,
    required this.tips,
    required this.trial,
    required this.notificationsAllowed,
    required this.settings,
    required this.app,
  });
}

/// The trial line, in plain English (the developer reads it).
String trialState(Access a, DateTime nowUtc) {
  if (a.purchased) return 'bought';
  // free1: free on request says only "full version": the choice itself is
  // never told to anyone, not even in a message the user sends.
  if (a.freeOnRequest) return 'full version';
  if (a.nothingToLock) return 'free (nothing to lock)';
  if (a.storeCannotSell) return 'free (store cannot sell here)';
  if (a.trialNotStarted || a.trialStartUtc == null) return 'not started';
  if (a.inTrial(nowUtc)) return 'in trial, ${a.trialDaysLeft(nowUtc)} days left';
  return 'trial over';
}

/// Review 6, §22.6: the buy card, from the trial line. The app keeps no
/// record of what was looked at, so this says whether the card is what
/// Today shows now, not whether someone read it.
String buyCardState(String trial) {
  if (trial == 'bought') return 'bought';
  if (trial == 'full version') return 'not needed';
  if (trial.startsWith('free')) return 'not needed';
  if (trial == 'trial over') return 'on Today now (trial over)';
  return 'not yet (trial not over)';
}

/// Review 6, §22.6: the question cards on Today. The app keeps which are
/// still open, not whether a closed one was answered or tapped away.
String askCardsState(Settings? s) {
  if (s == null) return '?';
  final open = s.openAsks.toList()..sort();
  return '${open.isEmpty ? 'none open' : 'open ${open.join(', ')}'}'
      ', timers confirmed ${s.timersConfirmed ? 'yes' : 'no'}';
}

/// The morning record counted per reason, in a fixed order.
String morningsSummary(Map<String, MorningRecord> records) {
  final n = <MorningWhy, int>{};
  for (final r in records.values) {
    n[r.why] = (n[r.why] ?? 0) + 1;
  }
  if (n.isEmpty) return 'no record';
  return [
    for (final w in MorningWhy.values)
      if (n[w] != null) '${w.name} ${n[w]}'
  ].join(', ');
}

Future<int?> _messageDays(DateTime today) async {
  try {
    var n = 0;
    for (var i = 0; i < 14; i++) {
      if (await NudgeLog.has(
          DateTime(today.year, today.month, today.day - i))) {
        n++;
      }
    }
    return n;
  } catch (_) {
    return null;
  }
}

/// R11B (review 11, #20): the days from [trialStartUtc] to the first run
/// on the sun or in the cheap hours, from the logs on this phone: as a
/// record (days, none yet), or null when unknown. The logs keep 70 days,
/// so after 60 days, or once the sun log dropped runs, the first one may
/// be gone: unknown then, never a guess.
({int? days, bool none})? firstRunDays(
    DateTime? trialStartUtc, SunLog sun, ShiftLog shift, DateTime today) {
  if (trialStartUtc == null) return null;
  // u2a11y (D90): the start day on the town's clock, as the logs keep
  // their days, and calendar days (daysBetween): a 23-hour day at the
  // summer-time start counted one day less with Duration.inDays.
  final startDay = dateOf(placeFields(trialStartUtc));
  if (daysBetween(startDay, today) > 60) return null;
  if ((sun.lifetimeRuns ?? sun.own.length) > sun.own.length) return null;
  DateTime? first;
  for (final d in [
    for (final e in sun.own) e.split('|').first,
    for (final e in shift.entries)
      if (e.isRun) e.day,
  ]) {
    final day = DateTime.tryParse(d);
    if (day != null && (first == null || day.isBefore(first))) first = day;
  }
  if (first == null) return (days: null, none: true);
  final days = daysBetween(startDay, first);
  return (days: days < 0 ? 0 : days, none: false);
}

Future<HelpImproveFacts> collectHelpImprove() async {
  final now = utcNow();
  final settings =
      await Settings.load().catchError((Object _) => null as Settings?);
  final access = await Access.load();
  final sun = await SunLog.load();
  final shifts = await ShiftLog.load();
  final total = ShiftTotal.of(shifts.entries, null);
  final today = placeNow();
  final first = firstRunDays(access.trialStartUtc, sun, shifts, today);
  return HelpImproveFacts(
    messageDays: await _messageDays(today),
    daysToFirstRun: first?.days,
    noRunYet: first?.none ?? false,
    mornings: morningsSummary(await MorningWhyLog.load()),
    trialStartUtc: access.trialStartUtc,
    helpDays: access.usableDays.length,
    sunRuns: sun.lifetimeRuns ?? sun.own.length,
    cheapRuns: total.runs,
    tips: total.tips,
    trial: trialState(access, now),
    // Group J (v2): a question to the phone that never answers is
    // unknown ("?"), not a bar that runs for ever ([phoneFact]).
    notificationsAllowed:
        await phoneFact<bool?>(Notifications.areEnabled(), null),
    settings: settings,
    app: await phoneFact(SystemChannel.appInfo(), SystemInfo.unknown),
  );
}

String _yesNo(bool? v) => v == null ? '?' : (v ? 'yes' : 'no');

/// The mail body: exactly what the screen shows. Plain English keys, as
/// the technical block of the feedback (diagnostics.dart).
String helpImproveText(HelpImproveFacts f) {
  final s = f.settings;
  final start = f.trialStartUtc;
  final morning = s == null
      ? '?'
      : s.morningNotification
          ? 'on ${hhmm24(DateTime(2000, 1, 1, s.notifyHour, s.notifyMinute))}'
              ', rhythm ${s.nudgeRhythm.name}'
          : 'off';
  return [
    '--- SunMoment: help improve ---',
    'trial started: ${start == null ? '-' : isoDay(placeFields(start))}',
    'days the app could help: ${f.helpDays}',
    'runs on own sun (since start): ${f.sunRuns}',
    'runs in cheap hours (last 70 days): ${f.cheapRuns}',
    ('days from trial start to first run: '
        '${f.noRunYet ? 'no run yet' : f.daysToFirstRun ?? '?'}'),
    'tips ticked (last 70 days): ${f.tips}',
    'trial: ${f.trial}',
    'buy card: ${buyCardState(f.trial)}',
    'days with a message (last 14 days): ${f.messageDays ?? '?'}',
    'mornings (last week): ${f.mornings ?? '?'}',
    'question cards: ${askCardsState(s)}',
    ('notifications: allowed ${_yesNo(f.notificationsAllowed)}, '
        'morning $morning, '
        'evening ${s == null ? '?' : (s.eveningNotification ? 'on' : 'off')}'),
    ('country: ${s == null ? '?' : s.country.name}'
        '${s?.placeCc == null ? '' : ' (${s!.placeCc})'}'),
    'language: ${s == null ? '?' : s.language.name}',
    'phone: ${f.app.device}',
    'app: SunMoment ${f.app.versionName} (${f.app.versionCode})',
  ].join('\n');
}

/// Shows the numbers, then hands them to the user's own mail app (as the
/// feedback screen does).
class HelpImproveScreen extends StatefulWidget {
  /// For tests: the facts to show instead of the phone's own.
  final Future<HelpImproveFacts> Function()? collect;
  const HelpImproveScreen({super.key, this.collect});

  @override
  State<HelpImproveScreen> createState() => _HelpImproveScreenState();
}

class _HelpImproveScreenState extends State<HelpImproveScreen> {
  // Batch UI (P050-0): not final, so "Opnieuw" can read them again.
  late Future<HelpImproveFacts> _facts = _collect();

  /// Group J (v2): as the feedback screen's block ([diagnosticsTimeout]):
  /// numbers that do not come in time give the "could not be read" line
  /// with "Opnieuw", not a bar that runs for ever with Send off.
  Future<HelpImproveFacts> _collect() =>
      (widget.collect ?? collectHelpImprove)().timeout(diagnosticsTimeout);

  String get _subject => 'SunMoment – ${S.helpVerbeterenTitel}';

  Future<void> _send(String text) async {
    final shared = await SystemChannel.share(
      subject: _subject,
      text: text,
      email: supportEmail.isEmpty ? null : supportEmail,
    );
    if (shared || !mounted) return;
    await offerCopyInstead(context, '$_subject\n\n$text');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.helpVerbeterenTitel))),
      body: ContentWidth(child: FutureBuilder<HelpImproveFacts>(
        future: _facts,
        builder: (context, snap) {
          final f = snap.data;
          final text = f == null ? null : helpImproveText(f);
          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              Text(S.helpVerbeterenUitleg),
              // update 4 (u4infra, a50 #47): where to send it, visible as
              // on the feedback screen, so it can be pasted anywhere.
              if (supportEmail.isNotEmpty) ...[
                const SizedBox(height: 4),
                // Group Y (round 5): 48 dp to long-press (one line: 20).
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: SelectableText(S.feedbackNaar(supportEmail),
                      key: const ValueKey('help_adres')),
                ),
              ],
              const SizedBox(height: 12),
              // GROUP-Y (angle 242): the numbers could not be read: say
              // so instead of a bar that runs for ever.
              // Batch UI (P050-0): its own sentence and a way on, not
              // the household's "probeer het later".
              if (snap.hasError) ...[
                Text(S.helpGetallenFout,
                    key: const ValueKey('help_mislukt')),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    style: startEdgeLink(),
                    key: const ValueKey('help_opnieuw'),
                    icon: const AppIcon(Icons.refresh),
                    label: Text(S.opnieuw),
                    onPressed: () => setState(() {
                          _facts = _collect();
                        }),
                  ),
                ),
              ] else if (text == null)
                // Group Z (round 5): a screen reader hears that it works,
                // as on the notification check.
                LinearProgressIndicator(
                    key: const ValueKey('help_bezig'),
                    semanticsLabel: S.winkelBezig)
              else
                Container(
                  key: const ValueKey('help_getallen'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(SunRadii.m),
                  ),
                  child: SelectableText(
                    text,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(
                            fontFamily: 'monospace',
                            fontFamilyFallback: monospaceFallback),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const ValueKey('help_versturen'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                icon: const AppIcon(Icons.send),
                label: Text(S.feedbackVersturen),
                onPressed: text == null ? null : () => _send(text),
              ),
              const SizedBox(height: 4),
              // Alignment round (30 Nov 2026): at the text edge, not
              // centred under the wide button.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: startEdgeLink(),
                  icon: const AppIcon(Icons.copy),
                  label: Text(S.feedbackKopieer),
                  onPressed: text == null
                      ? null
                      : () async {
                          await Clipboard.setData(
                              ClipboardData(text: '$_subject\n\n$text'));
                          // Group J (v2): said on an iPhone too.
                          if (context.mounted) {
                            showSaidBar(ScaffoldMessenger.of(context),
                                S.feedbackGekopieerd);
                          }
                        },
                ),
              ),
            ],
          );
        },
      )),
    );
  }
}
