// advies N7 (flag kAssumptionChips; internal notes §2,
// the idea in internal notes, N7
// "Aannames als knopjes bij het eerste advies"): the start asks only how
// many panels. Their side, tilt and power per panel are the app's own
// (ui/assumptions_screen.dart) and matter most for the moment. In the
// first week, under the day's card, one quiet row says so, with a chip
// per assumption. A chip opens Settings at "Panelen en batterij", where
// the change is made with everything that goes with it; "Klopt" hides the
// row for good. The timer and the programme are asked before the first
// advice already (the timer question card), so they get no chip.
library;

import 'package:flutter/material.dart';

import '../../config.dart' show assumptionChipsEnabled;
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../assumptions_screen.dart' show panelDetailsAssumed;
import '../setup_fields.dart' show ChipText;

/// Whether the row shows for [s]: switched on, still open (no "Klopt"
/// yet), panels whose side, tilt and power are still the start's, in the
/// first week of use, and the timer question answered (until then that
/// question is the one thing to do; one thing at a time).
bool assumptionChipsDue(Settings s, {required bool firstWeek}) =>
    assumptionChipsEnabled &&
    firstWeek &&
    s.openAsks.contains(Settings.askAssumptions) &&
    s.hasPanels &&
    !timerUnknown(s) &&
    panelDetailsAssumed(s);

/// The chips' texts for [s]: the side, the tilt, the power per panel.
List<String> assumptionChipTexts(Settings s) => [
      S.compassLong[Strings.compassIndex(s.azimuthDeg)],
      S.aannameChipHoek(s.tiltDeg.round()),
      // Verbeteringen I: watt-peak, as Settings writes it.
      S.aannameChipWatt(S.wp(s.wpPerPanel)),
    ];

class AssumptionChips extends StatelessWidget {
  final Settings settings;

  /// Opens Settings at the panels.
  final VoidCallback onChange;

  /// "Klopt": the caller removes [Settings.askAssumptions] and saves.
  final VoidCallback onConfirm;
  const AssumptionChips(
      {super.key,
      required this.settings,
      required this.onChange,
      required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      key: const ValueKey('aanname_knopjes'),
      // Spacing standard: every block of the day carries 12 below it.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.aannameChipsKop,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (i, text) in assumptionChipTexts(settings).indexed)
                // One node with the chip: the hint apart went to the text
                // around it, once for every chip.
                MergeSemantics(
                  child: Semantics(
                    hint: S.aannameChipsHint,
                    child: ActionChip(
                      key: ValueKey('aanname_knopje_$i'),
                      label: ChipText(text),
                      onPressed: onChange,
                    ),
                  ),
                ),
              ActionChip(
                key: const ValueKey('aanname_klopt'),
                avatar: const AppIcon(Icons.check, size: 18),
                label: ChipText(S.aannameChipsKlopt),
                onPressed: onConfirm,
              ),
            ],
          ),
          // Fixer 2: the tap hint visible too, not only for screen readers
          // (they hear it on each chip already).
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Text(S.aannameChipsHint,
                style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}
