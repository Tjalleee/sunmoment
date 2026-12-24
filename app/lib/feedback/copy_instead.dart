import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/strings.dart';
import '../ui/adaptive.dart';
import '../ui/announce.dart';
import '../ui/modal_motion.dart';

/// Review (feedback, help and FAQ): when no app could send a message, the
/// text is not put on the clipboard unasked (other apps and clipboard sync
/// can read it, and a SnackBar that fades says so only afterwards, not
/// always read out by a screen reader). A dialog asks first; only "Copy"
/// copies, and then says so. True when it was copied.
///
/// Group J (v2): the app's own question window (iOS look on an iPhone,
/// no animation with less motion, scrolls with large text), and the
/// "copied" message is said on an iPhone too ([showSaidBar]).
Future<bool> offerCopyInstead(BuildContext context, String text) async {
  final copy = await showDialog<bool>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (context) => AlertDialog.adaptive(
      scrollable: true,
      content: Text(S.feedbackGeenAppVraag),
      actions: [
        dialogAction(context,
            label: MaterialLocalizations.of(context).cancelButtonLabel,
            onPressed: () => Navigator.pop(context, false)),
        dialogAction(context,
            key: const ValueKey('kopieer_in_plaats'),
            label: S.feedbackKopieer,
            primary: true,
            onPressed: () => Navigator.pop(context, true)),
      ],
    ),
  );
  if (copy != true) return false;
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) showSaidBar(messenger, S.feedbackGekopieerd);
  }
  return true;
}
