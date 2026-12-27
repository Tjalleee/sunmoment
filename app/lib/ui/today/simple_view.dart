// V7 simple1 (config.dart, kSimpleView): "Eenvoudige weergave". Today as
// only the essential advice, in large letters: the appliance, what to set
// or do (the timer setting), when it is done, and one button. No charts,
// no coming days, no other cards (review 6 §25.10; zestig-plus Z-55: "de
// zin, de knop, en morgen"). The choice is the user's, in Settings →
// "Taal en weergave" ([SimpleViewSwitch]); it stays on this phone
// (data/simple_view.dart).
//
// What the card says comes from the plan's rows (plan_row_model.dart), so
// it never says anything the full screen does not.
library;

import 'package:flutter/material.dart';

import '../../core/place_clock.dart';
import '../../data/simple_view.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../appliance_icons.dart';
import '../icon_scale.dart';
import '../theme.dart';
import 'plan_row_model.dart';

/// The one advice the simple view shows: the next run to act on.
class SimpleAdvice {
  /// The row of the plan it comes from.
  final PlanRowModel row;

  /// What to set or do: "Zet de timer op 2 uur", "Zet hem nu aan",
  /// "Start rond 13:00".
  final String act;

  /// "Klaar rond 11:40.", or null when [act] says it already (the
  /// homecoming run).
  final String? ready;

  const SimpleAdvice({required this.row, required this.act, this.ready});

  String get applianceId => row.applianceId;
}

/// The advice for [rows], or null when no run waits for an act (all done,
/// skipped or over): the screen then shows the day's card instead.
///
/// The run the day's card names ([heroId]) goes first when it still waits;
/// else the first run in the plan's order that does.
SimpleAdvice? simpleAdviceOf(PlanRows rows, {String? heroId}) {
  bool waits(PlanRowModel r) =>
      !r.logged &&
      r.skip == null &&
      switch (r.action) {
        PlanRowAction.hero ||
        PlanRowAction.instruction ||
        PlanRowAction.startOnly ||
        PlanRowAction.beyondRange =>
          true,
        _ => false,
      };
  final waiting = rows.rows.where(waits).toList();
  if (waiting.isEmpty) return null;
  final row = waiting.firstWhere((r) => r.applianceId == heroId,
      orElse: () => waiting.first);
  final view = row.view;
  switch (row.action) {
    case PlanRowAction.hero || PlanRowAction.instruction:
      // The row's own big line ("Zet de timer op 2 uur"); with the
      // homecoming it ends in "klaar rond …" already.
      return SimpleAdvice(
          row: row,
          act: row.line,
          ready: row.homecoming
              ? null
              : S.klaarRondZin(clockAt(row.logReadyUtc)));
    default:
      // The timer cannot be set yet (not chosen, or beyond its reach):
      // the planned start and its end, as the row and the morning
      // message say them.
      // The start [PlanRowModel.startLocal] shows, as an instant.
      final startUtc = row.action == PlanRowAction.startOnly
          ? (row.clock ? view.handStartUtc : view.steadyStartUtc)
          : view.shownStartUtc;
      return SimpleAdvice(
          row: row,
          act: S.startRond(hhmm(row.startLocal)),
          ready: row.homecoming
              ? null
              : S.klaarRondZin(clockAt(
                  round5(startUtc.add(view.run.appliance.programDuration)))));
  }
}

/// The simple view's card: the appliance, the act in large letters, when
/// it is done, and [button] (the run's one button, or null on another day
/// than today).
class SimpleAdviceCard extends StatelessWidget {
  final SimpleAdvice advice;
  final Widget? button;

  /// One more sentence under the act ([timerCutLines]), or null.
  final String? note;
  const SimpleAdviceCard(
      {super.key, required this.advice, this.button, this.note});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = S.applianceName(advice.applianceId);
    final ready = advice.ready;
    return Card(
      key: const ValueKey('eenvoudig_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The appliance: a heading, so a screen reader can jump to it.
            Semantics(
              header: true,
              child: Row(children: [
                AppIcon(applianceIcon(advice.applianceId),
                    size: scaledIconSize(context, 28),
                    color: SunColors.of(context).sunText),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(name,
                      key: const ValueKey('eenvoudig_naam'),
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            // The act (the timer setting) is the biggest line.
            Text(advice.act,
                key: const ValueKey('eenvoudig_actie'),
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            if (ready != null) ...[
              const SizedBox(height: 8),
              Text(ready,
                  key: const ValueKey('eenvoudig_klaar'),
                  style: theme.textTheme.titleLarge),
            ],
            if (note case final n?) ...[
              const SizedBox(height: 12),
              Text(n,
                  key: const ValueKey('eenvoudig_stroomuitval'),
                  style: theme.textTheme.bodyLarge),
            ],
            if (button case final b?) ...[
              const SizedBox(height: 24),
              // One big button over the card's full width, its words as
              // big as the line above them.
              Theme(
                data: theme.copyWith(
                  filledButtonTheme: FilledButtonThemeData(
                      style: FilledButton.styleFrom(
                          textStyle: theme.textTheme.titleLarge,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16))),
                  outlinedButtonTheme: OutlinedButtonThemeData(
                      style: OutlinedButton.styleFrom(
                          textStyle: theme.textTheme.titleLarge,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16))),
                  textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                          textStyle: theme.textTheme.titleLarge,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 16))),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: b,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The link to the full Today for as long as the screen is open, named
/// after what it holds ("Alle tijden en afvinken"), with one muted line
/// under it built from the plan's own rows ([rowCount]). Quiet, under the
/// card; the switch itself is in Settings.
class SimpleShowAll extends StatelessWidget {
  final VoidCallback onPressed;

  /// The rows the full plan shows; 0 leaves the preview line out.
  final int rowCount;
  const SimpleShowAll(
      {super.key, required this.onPressed, this.rowCount = 0});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = rowCount > 0 ? S.planVoorproef(rowCount) : null;
    return MergeSemantics(
      child: Semantics(
        button: true,
        expanded: false,
        onTap: onPressed,
        label: S.joinNames([S.planAlleTijden, ?preview]),
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('eenvoudig_alles'),
                style: startEdgeLink(),
                icon: ExcludeSemantics(
                  child: AppIcon(Icons.expand_more,
                      size: scaledIconSize(context, 18)),
                ),
                label: Text(S.planAlleTijden),
                onPressed: onPressed,
              ),
            ),
            if (preview != null)
              Text(
                preview,
                key: const ValueKey('eenvoudig_alles_voorproef'),
                maxLines: 2,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

/// The switch in Settings → "Taal en weergave".
class SimpleViewSwitch extends StatelessWidget {
  const SimpleViewSwitch({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: simpleViewChosen,
        builder: (context, on, _) => SwitchListTile.adaptive(
          key: const ValueKey('eenvoudig_schakelaar'),
          contentPadding: EdgeInsets.zero,
          title: Text(S.eenvoudigeWeergave),
          subtitle: Text(S.eenvoudigeWeergaveUitleg),
          value: on,
          onChanged: setSimpleView,
        ),
      );
}
