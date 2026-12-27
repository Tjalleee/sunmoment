import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/age_signal.dart';
import '../l10n/strings.dart';
import 'error_log.dart';
import 'feedback_kind.dart';
import 'feedback_screen.dart';
import 'system.dart';
import '../ui/app_icon.dart';
import '../core/place_clock.dart' show utcNow;

// Crashes, without any third party (review 4, nr. 3). An error nothing
// caught goes into the same small error log as the others (error_log.dart):
// its kind, its message without web addresses and digits, and where in the
// app's own code it happened (file and function, no line numbers). A crash
// of the Android side leaves a marker file (CrashMarker.kt) that the next
// start folds in. Then Today shows one calm card, "Er ging iets mis. Wil je
// een rapport sturen?", that opens the feedback screen: the user sees the
// whole technical block and sends it with their own mail app. Nothing is
// sent by itself. iOS: Apple's own (opt-in) crash reports; no handler of
// our own for native crashes there (signal handlers are brittle).

/// When the last crash happened that was not offered yet (UTC, ISO).
const crashDueKey = 'crash_report_due_v1';

/// When the card was last answered ("Niet nu" or "Rapport bekijken").
const crashOfferedKey = 'crash_report_offered_v1';

/// The card comes back at most this often, however often the app fails.
const crashOfferEvery = Duration(days: 30);

/// At most this many uncaught errors per app run go into the log: an error
/// while drawing can repeat every frame, and the log keeps only
/// [errorLogSize] (30).
const _maxPerRun = 3;
int _loggedThisRun = 0;
final _seenThisRun = <String>{};

/// For tests: forget what this run already logged.
@visibleForTesting
void resetCrashLogForTest() {
  _loggedThisRun = 0;
  _seenThisRun.clear();
}

/// Catches what nothing else catches: errors while building or drawing
/// (FlutterError.onError) and errors in async code outside the framework
/// (PlatformDispatcher.onError). A zone (runZonedGuarded) is not needed
/// next to the second. The default reporting stays (console in debug).
void installCrashHandlers() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    // Silent ones are expected (e.g. a lost image): log, no card.
    unawaited(recordUncaught('flutter', details.exception, details.stack,
        offer: !details.silent));
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) debugPrint('uncaught: $error\n$stack');
    unawaited(recordUncaught('platform', error, stack));
    // Handled: logged, and the app goes on where it can.
    return true;
  };
}

/// Up to [max] places in the app's own code from [stack], newest first:
/// "ui/today.dart _TodayState.build". No line numbers, no other packages.
@visibleForTesting
List<String> appFrames(StackTrace? stack, {int max = 3}) {
  if (stack == null) return const [];
  final frame = RegExp(r'^#\d+\s+(.+?) \(package:sunmoment/([^:)]+)');
  final out = <String>[];
  for (final line in '$stack'.split('\n')) {
    final m = frame.firstMatch(line.trim());
    if (m == null) continue;
    final fn = m.group(1)!.replaceAll(RegExp(r'[^A-Za-z0-9_.<> ]'), '');
    final file = m.group(2)!.replaceAll(RegExp(r'[^A-Za-z0-9_./]'), '');
    out.add('$file $fn');
    if (out.length >= max) break;
  }
  return out;
}

/// The log line of an uncaught error: [errorLine] plus where it happened.
@visibleForTesting
String uncaughtLine(String where, Object error, StackTrace? stack,
    DateTime nowUtc) {
  final frames = appFrames(stack);
  final base = errorLine('uncaught.$where', error, nowUtc);
  return frames.isEmpty ? base : '$base @ ${frames.join(' < ')}';
}

/// Logs an uncaught error ([uncaughtLine]) and, with [offer], lets Today
/// offer a report once ([crashReportDue]). Never throws.
Future<void> recordUncaught(String where, Object error, StackTrace? stack,
    {bool offer = true, DateTime? nowUtc}) async {
  try {
    final now = (nowUtc ?? utcNow());
    final line = uncaughtLine(where, error, stack, now);
    // The same error again (minus the time): once is enough.
    final same = line.substring(line.indexOf(' ') + 1);
    if (_loggedThisRun >= _maxPerRun || !_seenThisRun.add(same)) return;
    _loggedThisRun++;
    await logErrorLine(line);
    if (offer) await _markDue(now);
  } catch (_) {
    // Noting a crash must never crash itself.
  }
}

Future<void> _markDue(DateTime nowUtc) async {
  try {
    await SharedPreferencesAsync()
        .setString(crashDueKey, nowUtc.toIso8601String());
  } catch (e) {
    await logError('keep.crash', e, typeOnly: true);
  }
}

/// The Android marker (CrashMarker.kt: "2026-11-08T05:31Z android.crash
/// IllegalStateException @ Class.method") as a log line: only letters,
/// digits and a few signs, one line, at most 160 characters, with the time
/// of [nowUtc] when the marker has none.
@visibleForTesting
String nativeCrashLine(String marker, DateTime nowUtc) {
  var m = marker
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'[^A-Za-z0-9_.:@<>$ -]'), '')
      .trim();
  if (!RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\dZ ').hasMatch(m)) {
    final t = nowUtc.toUtc().toIso8601String().substring(0, 16);
    m = '${t}Z $m';
  }
  return m.length > 160 ? m.substring(0, 160) : m;
}

/// At start: a crash of the Android side since the last run goes into the
/// log, and Today offers a report. Nothing on iOS.
Future<void> foldNativeCrash() async {
  try {
    final marker = await SystemChannel.takeCrashMarker();
    if (marker == null || marker.trim().isEmpty) return;
    final now = utcNow();
    await logErrorLine(nativeCrashLine(marker, now));
    await _markDue(now);
  } catch (_) {
    // No marker to read (no channel in tests, another system): no crash to fold
    // in.
  }
}

/// Whether Today should offer a report: a crash since the card was last
/// answered, and that was at least [crashOfferEvery] ago.
Future<bool> crashReportDue({DateTime? nowUtc}) async {
  try {
    final prefs = SharedPreferencesAsync();
    if (await prefs.getString(crashDueKey) == null) return false;
    final offered = DateTime.tryParse(await prefs.getString(crashOfferedKey) ?? '');
    if (offered == null) return true;
    final now = (nowUtc ?? utcNow());
    return now.difference(offered) >= crashOfferEvery;
  } catch (_) {
    return false;
  }
}

/// The card was answered: it stays away until a next crash, and at least
/// [crashOfferEvery].
Future<void> crashReportAnswered({DateTime? nowUtc}) async {
  try {
    final prefs = SharedPreferencesAsync();
    await prefs.remove(crashDueKey);
    await prefs.setString(crashOfferedKey,
        (nowUtc ?? utcNow()).toIso8601String());
  } catch (e) {
    await logError('keep.crash', e, typeOnly: true);
  }
}

/// "Er ging iets mis. Wil je een rapport sturen?": one calm card on Today
/// (in the one-notice slot, ui/top10_cards.dart). "Rapport bekijken" opens
/// the feedback screen with the technical block, which the user reads and
/// sends; "Niet nu" closes it.
class CrashReportCard extends StatelessWidget {
  final VoidCallback onClose;
  const CrashReportCard({super.key, required this.onClose});

  void _answer() {
    onClose();
    unawaited(crashReportAnswered());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NotUnderThirteen(
        child: Padding(
      key: const ValueKey('crash_rapport'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppIcon(Icons.info_outline),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.crashKaartTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(S.crashKaartTekst, style: theme.textTheme.bodyMedium),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton(
                      key: const ValueKey('crash_rapport_later'),
                      onPressed: _answer,
                      child: Text(S.nietNu)),
                  TextButton.icon(
                    key: const ValueKey('crash_rapport_open'),
                    icon: const AppIcon(Icons.mail_outline),
                    label: Text(S.crashKaartKnop),
                    onPressed: () {
                      final nav = Navigator.of(context);
                      _answer();
                      nav.push(MaterialPageRoute(
                          builder: (_) => const FeedbackScreen(
                              initialKind: FeedbackKind.fout)));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ));
  }
}
