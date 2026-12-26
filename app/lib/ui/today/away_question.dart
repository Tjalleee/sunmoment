import 'package:flutter/material.dart';

import '../../l10n/strings.dart';

/// "Mag hij aan als er niemand thuis is?" for an appliance without a timer,
/// on Today where "zet aan vlak voor je weggaat" would come: a plain
/// question with the safety advice, not a card. Without an answer that
/// advice never comes; Settings → Apparaten can change it.
class AwayQuestion extends StatelessWidget {
  final String applianceId;
  final ValueChanged<bool> onAnswer;
  const AwayQuestion(
      {super.key, required this.applianceId, required this.onAnswer});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget answer(bool yes, String label) => TextButton(
        key: ValueKey('weg_vraag_${yes ? 'ja' : 'nee'}'),
        onPressed: () => onAnswer(yes),
        child: Text(label));
    return Padding(
      key: const ValueKey('weg_vraag'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.applianceName(applianceId),
                    style: theme.textTheme.titleSmall),
                Text(S.eigenWegVraag, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 4),
                Text(S.brandveilig,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Wrap(
                spacing: 8,
                children: [answer(true, S.ja), answer(false, S.nee)]),
          ),
        ],
      ),
    );
  }
}
