// Kernflow B5 (internal notes §4, "Vanzelf stil"):
// after five messages without a tap and without the app being opened,
// the messages stopped (background/nudge_log.dart). Opening the app
// starts them again; this card says why it was quiet, once, in the one
// box (card_budget.dart, group 5).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import '../theme.dart' show tonalButtonStyle;

import '../../background/nudge_log.dart';
import '../../background/scheduler.dart' show runMorningPipeline;
import '../../background/scheduler/message_policy.dart' show allMessagesOff;
import '../../feedback/error_log.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../save_or_say.dart';
import '../whole_words.dart';
import '../app_icon.dart';
import '../icon_scale.dart';

class WasQuietCard extends StatelessWidget {
  final Settings settings;

  /// After an answer: Today reads its settings again.
  final VoidCallback onChanged;
  const WasQuietCard(
      {super.key, required this.settings, required this.onChanged});

  /// Whether the card is owed (the messages went quiet by themselves).
  static Future<bool> due() => NudgeLog.wasQuiet();

  Future<void> _answer(BuildContext context, {required bool back}) async {
    if (!back) {
      // GROUP-P (158): the chosen moment is kept for a later "on".
      // Update 2 (u2msg, D7): every message off, "Nu goedkoop" too.
      allMessagesOff(settings);
      // Group AK (round 7): a save that fails was an error nobody saw,
      // and the card stayed without a word. Said, with "Opnieuw"; the
      // card stays until it is kept.
      final kept = await saveOrSay(context, settings,
          where: 'quiet.save', retry: () => _answer(context, back: false));
      if (!kept) return;
    }
    await NudgeLog.clearQuiet();
    // update 4 (a50 #10): both answers plan the messages again at once:
    // "Liever geen meldingen" withdraws the ones already set, "Ja" sets
    // them again, as every other switch on Today does.
    unawaited(runMorningPipeline()
        .catchError((Object e) => logError('fg.pipeline', e)));
    onChanged();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          key: const ValueKey('was_stil'),
          child: Padding(
            // Alignment round (30 Nov 2026): 16 at the sides, as the other
            // cards (the text started 4 dp further out than in the card above).
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LineIcon(
                        AppIcon(Icons.notifications_paused_outlined,
                            size: scaledIconSize(context, 24)),
                        Theme.of(context).textTheme.titleSmall),
                    const SizedBox(width: 8),
                    Expanded(
                      child: WholeWordsText(S.stilVraag,
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: [
                      TextButton(
                          key: const ValueKey('was_stil_geen'),
                          onPressed: () => _answer(context, back: false),
                          child: Text(S.stilGeen)),
                      FilledButton.tonal(
                          key: const ValueKey('was_stil_terug'),
                          style: tonalButtonStyle(context),
                          onPressed: () => _answer(context, back: true),
                          child: Text(S.stilTerug)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
