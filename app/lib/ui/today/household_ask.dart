// Kernflow B13 (internal notes §3.2, §5, 14 November
// 2026): "Woon je niet alleen?" once, after the third run marked as
// started, in the one box. [Koppelen] opens the household with a code at
// once; [Niet nodig] closes it for good. Only the plan and its marks are
// shared, never a purchase (product decision).
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/age_signal.dart';
import '../../l10n/strings.dart';
import '../household_screen.dart';

/// Where "Niet nodig" (or "Koppelen") is kept: the card never returns.
const householdAskKey = 'household_ask_closed_v1';

/// Off in the tests about other cards of the box, whose logs have runs
/// (test/flutter_test_config.dart); test/kernflow_d_test.dart switches
/// it on.
bool debugHouseholdAskOff = false;

/// Runs marked as started before the card may come.
const kHouseholdAskAfterRuns = 3;

class HouseholdAskCard extends StatefulWidget {
  final VoidCallback onChanged;
  const HouseholdAskCard({super.key, required this.onChanged});

  /// Due after [kHouseholdAskAfterRuns] own runs, without housemates,
  /// until answered.
  static Future<bool> due({required int ownRuns, required bool linked}) async {
    if (debugHouseholdAskOff ||
        AgeSignal.underThirteen.value ||
        linked ||
        ownRuns < kHouseholdAskAfterRuns) {
      return false;
    }
    return !(await SharedPreferencesAsync().getBool(householdAskKey) ?? false);
  }

  @override
  State<HouseholdAskCard> createState() => _HouseholdAskCardState();
}

class _HouseholdAskCardState extends State<HouseholdAskCard> {
  bool _closed = false;

  Future<void> _close() async {
    setState(() => _closed = true);
    await SharedPreferencesAsync().setBool(householdAskKey, true);
  }

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    return NotUnderThirteen(
        child: Card(
      key: const ValueKey('huisgenoot_vraag'),
      // Spacing standard (21 Nov 2026): 12 below, as every card.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.huisgenootVraag,
                style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                    key: const ValueKey('huisgenoot_koppelen'),
                    onPressed: () async {
                      await _close();
                      if (!context.mounted) return;
                      // Fixer 3 (review 5): no startNow: nothing is
                      // uploaded before "Toon mijn code" on that screen,
                      // where the settings that go along are named.
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => const HouseholdScreen()));
                      widget.onChanged();
                    },
                    child: Text(S.huisKoppelen)),
                TextButton(
                    key: const ValueKey('huisgenoot_niet_nodig'),
                    onPressed: _close,
                    child: Text(S.nietNodig)),
              ],
            ),
          ],
        ),
      ),
    ));
  }
}
