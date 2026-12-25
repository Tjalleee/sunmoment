import 'package:flutter/material.dart';

import '../core/place_clock.dart';
import '../data/settings.dart';
import '../l10n/strings.dart';
import 'adaptive.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'save_or_say.dart';
import 'section_heading.dart';

/// Review 6, §12.7 (R3-E): "Ik ben een paar dagen weg…" from a plan row's
/// menu. Setting a holiday was three layers deep (Instellingen → Thuis en
/// weg → Pauze); this is the same pause with the plan and the widget
/// resting too ([Settings.awayFrom], [Settings.awayUntil]), from today:
/// three days, a week or two weeks. Other dates stay in Settings.
///
/// Stores the choice in [s] and saves; true when a pause was set.
Future<bool> pickAway(BuildContext context, Settings s) async {
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  DateTime plus(int days) =>
      DateTime(today.year, today.month, today.day + days);
  final days = await showModalBottomSheet<int>(
    context: context,
    sheetAnimationStyle: stillSheetStyle(context),
    showDragHandle: true,
    isScrollControlled: true,
    // Edge to edge: a tall sheet stops below the status bar.
    useSafeArea: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: SectionHeading(child: Text(S.pauzeSamenTitel,
                  style: Theme.of(context).textTheme.titleMedium)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(S.pauzeOokPlan,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            for (final (label, n) in [
              (S.pauze3Dagen, 3),
              (S.pauzeWeek, 7),
              (S.pauze2Weken, 14),
            ])
              ListTile(
                key: ValueKey('weg_$n'),
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                title: Text(label),
                subtitle: Text(S.wegVanTot(S.datumMetDag(today),
                    S.datumMetDag(Settings.pauseLastDay(today, n)))),
                onTap: () => Navigator.pop(context, n),
              ),
            // KD (kernflow §3.1): "3 dagen · 1 week · 2 weken · datum".
            ListTile(
              key: const ValueKey('weg_datum'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              leading: const AppIcon(Icons.event_outlined),
              title: Text(S.pauzeDatum),
              onTap: () => Navigator.pop(context, 0),
            ),
          ],
        ),
      ),
    ),
  );
  if (days == null) return false;
  // u1plan: "3 dagen" is today and the next two (the last day counts).
  var last = Settings.pauseLastDay(today, days);
  if (days == 0) {
    if (!context.mounted) return false;
    final picked = await showStillDatePicker(
      context: context,
      // Update 2 (low of dim 35): as "1 week" above (the last day
      // counts), not a day longer.
      initialDate: Settings.pauseLastDay(today, 7),
      firstDate: today,
      lastDate: plus(90),
      helpText: S.pauzeSamenTitel,
    );
    if (picked == null) return false;
    last = DateTime(picked.year, picked.month, picked.day);
  }
  // Update 2 (low of dims 6, 68): one away period is kept. A trip planned
  // ahead in Settings is not replaced without a word.
  final planned = s.awayPeriod(today);
  if (planned != null && planned.from.isAfter(today)) {
    if (!context.mounted) return false;
    final replace = await askConfirm(context,
        title: S.wegVanTot(
            S.datumMetDag(planned.from), S.datumMetDag(planned.until)),
        body: S.wegVervangVraag,
        no: S.annuleren,
        yes: S.doorgaanKnop,
        yesKey: const ValueKey('weg_vervang_ja'));
    if (!replace) return false;
  }
  // update 4 (a50 #11): a pause of the messages that lasts beyond the
  // trip stays; only one that ends sooner is taken up in it.
  final pause = s.quietLastDay(today);
  s
    ..quietUntil = pause != null && pause.isAfter(last) ? s.quietUntil : null
    ..awayFrom = isoDay(today)
    ..awayUntil = isoDay(last);
  if (context.mounted) {
    await keepOrSay(context, s, 'today.away');
  } else {
    await s.save();
  }
  return true;
}
