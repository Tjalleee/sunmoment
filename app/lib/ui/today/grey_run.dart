// Masterplan P2 (internal notes P2, review 14 #6): a
// run of grey days. After a week with little sun on the roof, one calm
// line in the one box (card_budget.dart, group 5): the app is not broken,
// there is just little sun. Once per run of grey days, and at most once in
// [kGreyRunAgainDays] days; the messages are
// not changed.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart' show daysBetween;
import '../../l10n/strings.dart';
import '../whole_words.dart';
import '../app_icon.dart';

/// Where the run is kept.
const greyRunKey = 'grey_run_v1';

/// Days of little sun in a row before the line shows.
const kGreyRunDays = 7;

/// A gap of more days than this between two looks starts a new run: the
/// days in between are not known. Batch UI (P037-2): 4, not 2: in deep
/// winter grey days bring no morning message, so many people look every
/// three days or less, and their run never reached a week.
const kGreyRunGapDays = 4;

/// The line does not come again within this many days: a winter has many
/// runs of grey days, and the line says the same each time (own choice).
const kGreyRunAgainDays = 60;

/// The run of grey days as the app saw it: the first grey day of the run
/// ([start]), the last day the app looked ([last]), and the run the line
/// was shown for ([toldFor], on [toldOn]). Days are 'yyyy-mm-dd'.
class GreyRun {
  final String? start;
  final String? last;
  final String? toldFor;
  final String? toldOn;
  const GreyRun({this.start, this.last, this.toldFor, this.toldOn});

  /// The run after a look on [today] that was [grey] or not.
  GreyRun seen(String today, {required bool grey}) {
    if (!grey) {
      return GreyRun(last: today, toldFor: toldFor, toldOn: toldOn);
    }
    final gap = last == null ? null : _days(last!, today);
    final keep = start != null && gap != null && gap >= 0 &&
        gap <= kGreyRunGapDays;
    return GreyRun(
        start: keep ? start : today,
        last: today,
        toldFor: toldFor,
        toldOn: toldOn);
  }

  /// Whether the run is long enough on [today].
  bool long(String today) =>
      start != null &&
      last == today &&
      _days(start!, today) >= kGreyRunDays - 1;

  /// Whether the line belongs on [today]: a long run it was not shown for,
  /// or shown for today (it stays the whole day); not again within
  /// [kGreyRunAgainDays].
  bool due(String today) {
    if (!long(today)) return false;
    if (toldOn == today) return true;
    if (toldFor == start) return false;
    final ago = toldOn == null ? -1 : _days(toldOn!, today);
    return ago < 0 || ago >= kGreyRunAgainDays;
  }

  /// The run once the line is shown on [today].
  GreyRun told(String today) =>
      GreyRun(start: start, last: last, toldFor: start, toldOn: today);

  factory GreyRun.fromJson(Map<String, dynamic> j) => GreyRun(
        start: j['start'] as String?,
        last: j['last'] as String?,
        toldFor: j['toldFor'] as String?,
        toldOn: j['toldOn'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'start': ?start,
        'last': ?last,
        'toldFor': ?toldFor,
        'toldOn': ?toldOn,
      };

  static int _days(String from, String to) {
    final a = DateTime.tryParse(from);
    final b = DateTime.tryParse(to);
    if (a == null || b == null) return -1;
    return daysBetween(a, b);
  }

  static Future<GreyRun> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(greyRunKey);
      if (raw == null) return const GreyRun();
      return GreyRun.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const GreyRun();
    }
  }

  Future<void> save() async {
    try {
      await SharedPreferencesAsync()
          .setString(greyRunKey, jsonEncode(toJson()));
    } catch (_) {
      // Not kept: the line may come once more. Harmless.
    }
  }

  /// Notes today's look ([grey]: little sun on the roof today) and says
  /// whether the line belongs on Today. Until it is shown ([markTold]) it
  /// stays due for the rest of the run, so another card of the box never
  /// takes its turn away.
  static Future<bool> note(String today, {required bool grey}) async {
    final before = await load();
    final run = before.seen(today, grey: grey);
    if (jsonEncode(run.toJson()) != jsonEncode(before.toJson())) {
      await run.save();
    }
    return run.due(today);
  }

  /// The line was shown on [today]: not again in this run (after today).
  static Future<void> markTold(String today) async {
    final run = await load();
    if (run.start == null || run.toldFor == run.start) return;
    await run.told(today).save();
  }
}

/// The one line: "Al een week weinig zon …".
class GreyRunCard extends StatefulWidget {
  /// The day it is shown ('yyyy-mm-dd').
  final String today;
  const GreyRunCard({super.key, required this.today});

  @override
  State<GreyRunCard> createState() => _GreyRunCardState();
}

class _GreyRunCardState extends State<GreyRunCard> {
  @override
  void initState() {
    super.initState();
    GreyRun.markTold(widget.today);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          key: const ValueKey('grijze_week'),
          child: Padding(
            // Alignment round (30 Nov 2026): 16 at the sides, as the other
            // cards (the text started 4 dp further out than in the card above).
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                const AppIcon(Icons.cloud_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: WholeWordsText(S.grijzeWeek,
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        ),
      );
}
