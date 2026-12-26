// "Wat telde mee": the runs of the last seven days, each with "Weghalen".
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../background/widget_sync.dart' show markWidgetRunDone;
import '../core/place_clock.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import '../sync/sync.dart';
import 'announce.dart' show announce, keepBarOf, showSaidBar;
import 'calm_column.dart';
import 'theme.dart' show kExpandCurve, kExpandDuration;
import 'bar_action.dart';
import 'modal_motion.dart' show FoldInView;

/// One run that counted: the day, the appliance and its kWh, and how to
/// take it out of the totals and put it back exactly as it was.
class CountedItem {
  final DateTime day;
  final String applianceId;
  final double kwh;
  final Future<void> Function() remove;
  final Future<void> Function() restore;
  const CountedItem(
      {required this.day,
      required this.applianceId,
      required this.kwh,
      required this.remove,
      required this.restore});
}

/// How many days back a run can still be taken away (today included).
const countedDays = 7;

bool _within(DateTime day, DateTime today) {
  final t = DateTime.utc(today.year, today.month, today.day);
  final age = t.difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  return age >= 0 && age < countedDays;
}

/// Review 6, §5.5 (R3-A): this phone's own runs on the sun of the last
/// [countedDays] days, newest first. Housemates' runs are theirs to take
/// back. Taking one away is [SunLog.unlogDone] (the run leaves the week,
/// the month, "Sinds je begon" and the earn-back); putting it back logs it
/// again with the start, the saving, the battery share and the tap it had.
List<CountedItem> countedSunRuns(
    SunLog log, DateTime today, double Function(String id) kwhOf) {
  final out = <CountedItem>[];
  for (final e in log.own) {
    final parts = e.split('|');
    final day = parts.length == 2 ? DateTime.tryParse(parts.first) : null;
    if (day == null || !_within(day, today)) continue;
    final id = parts.last;
    final start = DateTime.tryParse(log.starts[e] ?? '');
    final saved = log.saved[e];
    final battery = log.battery[e];
    // GROUP-X (angle 235): the kWh the run counted then; it comes back
    // with the same figure.
    final used = log.used[e];
    final tap = log.tapOf(day, id);
    final isToday = sameDate(day, today);
    void after({required bool done}) {
      if (isToday) {
        unawaited(markWidgetRunDone(day, id, done: done)
            .catchError((Object _) {}));
      }
      unawaited(syncHousehold(force: true).catchError((Object _) => null));
    }

    out.add(CountedItem(
      day: day,
      applianceId: id,
      kwh: log.usedOf(e, kwhOf),
      remove: () async {
        await log.unlogDone(day, id, kwhOf: kwhOf);
        after(done: false);
      },
      restore: () async {
        await log.logDone(day, id,
            shownStartUtc: start,
            kwhOf: kwhOf,
            savedKwh: saved,
            batteryKwh: battery,
            usedKwh: used,
            via: tap?.via ?? TapVia.app,
            tapUtc: tap?.utc);
        after(done: true);
      },
    ));
  }
  out.sort((a, b) => b.day.compareTo(a.day));
  return out;
}

/// As [countedSunRuns], for the runs in the cheap hours (no panels): the
/// entry goes out of the [ShiftLog] and comes back as it was. Tips done
/// are not runs and stay.
List<CountedItem> countedShiftRuns(ShiftLog log, DateTime today) {
  final out = <CountedItem>[];
  for (final e in [...log.entries]) {
    final day = DateTime.tryParse(e.day);
    if (!e.isRun || day == null || !_within(day, today)) continue;
    final isToday = sameDate(day, today);
    out.add(CountedItem(
      day: day,
      applianceId: e.id,
      kwh: e.kwh,
      remove: () async {
        await log.remove(e.day, e.id);
        // A housemate started it too: it stays done on the widget.
        if (isToday && !log.isStarted(e.day, e.id)) {
          unawaited(markWidgetRunDone(day, e.id, done: false)
              .catchError((Object _) {}));
        }
        unawaited(syncHousehold(force: true).catchError((Object _) => null));
      },
      restore: () async {
        await log.add(e);
        if (isToday) {
          unawaited(
              markWidgetRunDone(day, e.id).catchError((Object _) {}));
        }
        unawaited(syncHousehold(force: true).catchError((Object _) => null));
      },
    ));
  }
  out.sort((a, b) => b.day.compareTo(a.day));
  return out;
}

/// Review 6, §5.5 (R3-A): "Wat telde mee", closed until opened: per run
/// of the last seven days "za 7 nov. · Wasmachine · ± 0,9 kWh" with
/// "Weghalen", and then one line "Weggehaald" with "Ongedaan maken". A
/// wrong tap on "Timer gezet" seen a day later no longer counts for
/// ever. Nothing to show: no widget at all.
class CountedList extends StatelessWidget {
  final List<CountedItem> items;

  /// About [kwh] as the screen writes it ("0,9").
  final String Function(double kwh) kwhText;

  /// After a run went out or came back: the totals above draw again.
  final VoidCallback onChanged;

  /// Distinguishes the list on the sun from the one in the cheap hours.
  final String keyName;
  const CountedList(
      {super.key,
      required this.items,
      required this.kwhText,
      required this.onChanged,
      this.keyName = 'telde_mee'});

  /// [change] kept, or said that it was not (a full phone): before, the tap
  /// seemed to do nothing, and an "Ongedaan maken" that failed lost the run
  /// without a word.
  static Future<bool> _kept(
      ScaffoldMessengerState messenger, Future<void> Function() change) async {
    try {
      await change();
      return true;
    } catch (e) {
      await logError('overview.counted', e, typeOnly: true);
      if (messenger.mounted) showSaidBar(messenger, S.bewarenMislukt);
      return false;
    }
  }

  Future<void> _remove(BuildContext context, CountedItem item) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await _kept(messenger, item.remove)) return;
    onChanged();
    // Group J (v2): VoiceOver does not read the bar by itself; the removal
    // (and that it can be undone) is said, as elsewhere ([announce]).
    if (messenger.mounted) {
      announce(messenger.context, S.weggehaald, alsoShown: true);
    }
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(
        key: const ValueKey('telde_mee_weg'),
        persist: keepBarOf(messenger),
        // Group C, angle 25 (a shaky hand): ten seconds to find the undo,
        // as for the other removals (4 by default).
        duration: const Duration(seconds: 10),
        content: Text(S.weggehaald),
        action: BarAction(
          label: S.ongedaanMaken,
          onPressed: () async {
            if (await _kept(messenger, item.restore)) onChanged();
          },
        ),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Animation round (implementer 4): a removed run (and the last one,
    // with the whole list) closes in the expand motion instead of in one
    // frame, and "Ongedaan maken" opens it the same way; instant when the
    // phone asks for no animations.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    // (No AnimatedSize with less motion: one with a zero duration asserts.)
    // The fold itself is not inside a second motion: what stands under the
    // list follows it at once ([CalmColumn]).
    return CalmColumn(children: [
      if (items.isNotEmpty) Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
        // A PageStorageKey: the list keeps open or closed when the last
        // run goes and "Ongedaan maken" brings it back.
        key: PageStorageKey<String>(keyName),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        // Spacing standard (21 Nov 2026): a 48 dp row, like a link.
        minTileHeight: 48,
        shape: const Border(),
        collapsedShape: const Border(),
        expansionAnimationStyle: still ? AnimationStyle.noAnimation : null,
        title: Text(S.watTeldeMee, style: theme.textTheme.bodyMedium),
        children: [
          _sized(still,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          for (final item in items)
            Row(
              children: [
                Expanded(
                  // Review (4 Dec 2026): on a narrow screen date, appliance
                  // and kWh ran together into one dense block beside the
                  // button; the date now has its own line.
                  child: Text(
                      '${S.datumMetDag(item.day)}\n'
                      '${S.applianceName(item.applianceId)} · '
                      '${S.approxKwh(kwhText(item.kwh))}',
                      style: theme.textTheme.bodyMedium),
                ),
                Semantics(
                  // Owner items 17 Nov: a button is its own node.
                  container: true,
                  label: S.veld(
                      S.joinNames([
                        S.applianceName(item.applianceId),
                        S.datumMetDag(item.day),
                      ]),
                      S.weghalen),
                  button: true,
                  // Cycle 2, round 6: the tap action, as the button's.
                  onTap: () => _remove(context, item),
                  excludeSemantics: true,
                  child: TextButton(
                    key: ValueKey('weghalen_${isoDay(item.day)}_'
                        '${item.applianceId}'),
                    style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48)),
                    onPressed: () => _remove(context, item),
                    child: Text(S.weghalen),
                  ),
                ),
              ],
            ),
              ],
            ),
          ),
        ],
      )),
    ),
    ]);
  }
}

/// [child] in an [AnimatedSize] with the expand motion, or as it is when the
/// phone asks for less motion.
Widget _sized(bool still, Widget child) => still
    ? child
    : AnimatedSize(
        duration: kExpandDuration,
        curve: kExpandCurve,
        alignment: Alignment.topCenter,
        child: child,
      );
