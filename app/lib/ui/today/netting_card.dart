// Kernflow B9 (internal notes §3.6, 14 November 2026):
// where every household with panels nets (app/regels/schemes.json,
// `everyone_nets`), the first sentence is the honest one: the time of day
// changes little on the bill. [Klopt] keeps it that way (no plan, no daily
// message, the days do not count for the trial); [Bij mij is het anders]
// gives the ordinary plan.
library;

import 'package:flutter/material.dart';

import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../save_or_say.dart';

/// The question, above the plan, until it is answered.
class NettingAskCard extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const NettingAskCard(
      {super.key, required this.settings, required this.onChanged});

  Future<void> _answer(BuildContext context, bool same) async {
    settings.nettingSaid = same;
    // Group AK (round 7): not kept: said, with "Opnieuw"; the question
    // stays (before: an error nobody saw, and it came back next time).
    if (!await saveOrSay(context, settings,
        where: 'netting.save', retry: () => _answer(context, same))) {
      return;
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const ValueKey('salderen_vraag'),
      // Spacing standard (21 Nov 2026): 12 below, as every card.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.salderenZin(settings.placeName),
                style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton(
                    key: const ValueKey('salderen_klopt'),
                    onPressed: () => _answer(context, true),
                    child: Text(S.salderenKlopt)),
                TextButton(
                    key: const ValueKey('salderen_anders'),
                    onPressed: () => _answer(context, false),
                    child: Text(S.salderenAnders)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// After "Klopt": the sentence in place of the plan, and the way back.
class NettingLine extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const NettingLine(
      {super.key, required this.settings, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('salderen_zin'),
      // Spacing standard (21 Nov 2026): 12 below, as every block.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.salderenZin(settings.placeName),
              style: theme.textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(S.salderenToch, style: theme.textTheme.bodyMedium),
          TextButton(
              key: const ValueKey('salderen_dagzin_aan'),
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
              onPressed: () async {
                settings.nettingSaid = false;
                // Group AK (round 7): said when not kept.
                Future<void> store() async {
                  if (await saveOrSay(context, settings,
                      where: 'netting.save', retry: store)) {
                    onChanged();
                  }
                }

                await store();
              },
              child: Text(S.salderenDagzinAan)),
        ],
      ),
    );
  }
}
