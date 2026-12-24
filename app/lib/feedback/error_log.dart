import '../data/json_store.dart';
import '../core/place_clock.dart' show utcNow;

/// A small log of the last errors, for the technical block of a feedback
/// message (diagnostics.dart). It stays on the phone unless the user sends
/// it, after seeing it.
///
/// Privacy: an entry holds only the time (UTC, minutes), where it
/// happened, the kind of error and at most 80 characters of its message,
/// with web addresses and every run of digits taken out (so no
/// coordinates, household numbers or codes).
const errorLogKey = 'error_log_v1';

/// How many errors the log keeps (the newest). 30 since review 6, §21.8
/// (was 10): a few offline days no longer push out what came before.
const errorLogSize = 30;

/// One line of the log, as stored: "2026-10-27T05:31Z bg.pipeline
/// SocketException: Failed host lookup …".
///
/// With [typeOnly] the message is left out (network errors can name the
/// server and the household's path).
String errorLine(String where, Object e, DateTime nowUtc,
    {bool typeOnly = false}) {
  final t = nowUtc.toUtc().toIso8601String().substring(0, 16);
  final kind = '${t}Z $where ${e.runtimeType}';
  return typeOnly ? kind : '$kind: ${redactErrorMessage('$e')}';
}

/// [message] without web addresses and digits, on one line, at most 80
/// characters.
///
/// Cycle 3, group A, angle 5: also only its first line (a FormatException
/// prints the text it could not read below it: a piece of the stored
/// settings with a town or a device), and without quoted values (an
/// appliance's or town's name), e-mail addresses, host names (`.local`
/// devices, "box.fritz.box", a DDNS name)
/// and long codes of letters and digits (serials, tokens).
String redactErrorMessage(String message) {
  final firstLine = message.trimLeft().split('\n').first;
  var m = firstLine
      .replaceAll(RegExp(r'[a-zA-Z][a-zA-Z0-9+.-]*://\S*'), '<url>')
      .replaceAll(RegExp(r'\S+@\S+'), '<mail>')
      .replaceAll(RegExp(r'"[^"]*"' "|'[^']*'" r'|“[^”]*”|„[^“”]*[“”]|«[^»]*»|»[^«]*«|‹[^›]*›'),
          '"…"')
      .replaceAll(RegExp(r'[\w.-]+\.local\b', caseSensitive: false), '<host>')
      // Review (feedback): other host names too ("homeassistant.fritz.box",
      // a DDNS name): two or more dotted labels ending in letters.
      .replaceAll(
          RegExp(r'\b[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\b'),
          '<host>')
      // Review-N1056 (18 December 2026): base64 and base64url codes (a
      // pairing code holds the household key) as one piece: a run of 16 or
      // more code characters with upper and lower case and a digit or one
      // of + / _ =. Before, "-" and "_" split such a code into pieces the
      // rule below left standing (only their digits became #). A
      // snake_case name ("storekit2_restore_failed") has no capital and
      // stays readable.
      .replaceAll(
          RegExp(r'(?<![A-Za-z0-9+/_=-])(?=[A-Za-z0-9+/_=-]*[0-9+/_=])'
              r'(?=[A-Za-z0-9+/_=-]*[A-Z])(?=[A-Za-z0-9+/_=-]*[a-z])'
              r'[A-Za-z0-9+/_=-]{16,}'),
          '<id>')
      .replaceAll(
          RegExp(r'\b(?=[0-9A-Za-z]*\d)(?=[0-9A-Za-z]*[A-Za-z])[0-9A-Za-z]{8,}\b'),
          '<id>')
      .replaceAll(RegExp(r'\b[0-9a-fA-F]{0,4}(:[0-9a-fA-F]{0,4}){2,7}\b'), '<ip>')
      .replaceAll(RegExp(r'\d+'), '#')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (m.length > 80) m = m.substring(0, 80);
  return m;
}

/// Adds [e] to the log ([errorLine]). Never throws: a broken log must not
/// break the thing that failed.
Future<void> logError(String where, Object e, {bool typeOnly = false}) =>
    logErrorLine(errorLine(where, e, utcNow(), typeOnly: typeOnly));

/// The stored log (data/json_store.dart), oldest first: one change at a
/// time across the app's isolates. An unreadable log starts over.
final _store = JsonStore<List<String>>(
  key: errorLogKey,
  empty: () => [],
  decode: (v, _) => v is List ? [for (final e in v) if (e is String) e] : [],
  encode: (list) => list,
);

/// Adds a [line] made elsewhere (already without personal data, e.g. a
/// crash: feedback/crash_report.dart). Never throws.
Future<void> logErrorLine(String line) async {
  try {
    await _store.update((list) {
      list.add(line);
      trimErrorLog(list);
    });
  } catch (_) {
    // The log itself cannot be written: there is nowhere to say so.
  }
  try {
    final parts = line.split(' ');
    if (parts.length < 2 || parts[1].isEmpty) return;
    final day = parts[0].length >= 10 ? parts[0].substring(0, 10) : '';
    await _counts.update((m) {
      m[parts[1]] = (n: (m[parts[1]]?.n ?? 0) + 1, last: day);
      // A bound, should a place tag ever hold something that varies.
      while (m.length > errorCountTags) {
        m.remove(m.keys.first);
      }
    });
  } catch (_) {
    // The counts cannot be written: the line above is in the log (or neither).
  }
}

/// Review 6, §21.8: how often each place failed and when last, kept next
/// to the log (which holds only the newest lines). Only the place tag (a
/// fixed word from the code, like "bg.prices"), a count and a date: no
/// message, nothing of the user. It stays on the phone unless the user
/// sends the technical info, after seeing it.
const errorCountsKey = 'error_counts_v1';

/// At most this many place tags are counted. 120 since review 6, §21.8
/// (R4-B; was 60): the code has some 75 fixed tags now that the empty
/// `catch` blocks around storage say where they failed.
const errorCountTags = 120;

typedef ErrorCount = ({int n, String last});

final _counts = JsonStore<Map<String, ErrorCount>>(
  key: errorCountsKey,
  empty: () => {},
  decode: (v, _) => {
    if (v is Map)
      for (final e in v.entries)
        if (e.value case {'n': final int n, 'last': final String last})
          '${e.key}': (n: n, last: last)
  },
  encode: (m) => {
    for (final e in m.entries) e.key: {'n': e.value.n, 'last': e.value.last}
  },
);

/// The counts per place, most frequent first. Empty when there are none.
Future<Map<String, ErrorCount>> errorCounts() async {
  try {
    final m = await _counts.load();
    final keys = m.keys.toList()
      ..sort((a, b) {
        final c = m[b]!.n.compareTo(m[a]!.n);
        return c != 0 ? c : a.compareTo(b);
      });
    return {for (final k in keys) k: m[k]!};
  } catch (_) {
    return const {};
  }
}

/// [errorCounts] as one line for the technical info: "bg.prices 12×
/// (2026-11-13), fetch 3× (2026-11-02)"; "-" when there are none.
String errorCountsLine(Map<String, ErrorCount> counts) => counts.isEmpty
    ? '-'
    : [
        for (final e in counts.entries)
          '${e.key} ${e.value.n}× (${e.value.last})'
      ].join(', ');

/// How many crash lines ([isCrashLine]) the log keeps however many routine
/// errors follow (review 5, §2.16): a crash followed by a few offline days
/// must still be in the report when the crash card is answered.
const errorLogCrashLines = 3;

/// Whether [line] is a crash: an uncaught Dart error
/// (feedback/crash_report.dart, "… uncaught.flutter …") or the Android
/// marker ("… android.crash …").
bool isCrashLine(String line) =>
    RegExp(r'^\S+ (uncaught\.|android\.crash)').hasMatch(line);

/// Trims [list] (oldest first) to [errorLogSize]: routine lines go first,
/// oldest first; crash lines only when there are more than
/// [errorLogCrashLines] of them (then the oldest crash goes), or when
/// nothing else is left. The order stays.
void trimErrorLog(List<String> list) {
  while (list.length > errorLogSize) {
    final crashes = list.where(isCrashLine).length;
    final i = crashes > errorLogCrashLines
        ? list.indexWhere(isCrashLine)
        : list.indexWhere((l) => !isCrashLine(l));
    list.removeAt(i < 0 ? 0 : i);
  }
}

/// The logged errors, oldest first. Empty when there are none (or the log
/// cannot be read).
Future<List<String>> recentErrors() async {
  try {
    return await _store.load();
  } catch (_) {
    return const [];
  }
}
