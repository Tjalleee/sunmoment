import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'modal_motion.dart';
import 'whole_words.dart';

// Review 6, §17.2 (R3-E): on an iPhone a question in a window looks like
// iOS (the window and its buttons); everywhere else it is Material's.
// Chips and cards stay the app's own. Switches: `SunSwitchTile`
// (icon_scale.dart).

/// iPhone, iPad or Mac.
bool isApple(BuildContext context) => switch (Theme.of(context).platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => true,
      _ => false,
    };

/// One button of a window made with `AlertDialog.adaptive`: the main one
/// ([primary]) filled, a loss ([destructive]) in the colour of a loss; on
/// iOS the system's own dialog action.
Widget dialogAction(
  BuildContext context, {
  Key? key,
  required String label,
  required VoidCallback? onPressed,
  bool primary = false,
  bool destructive = false,
}) {
  // GROUP-AP (round 7): a window's buttons do not scroll with its text.
  // At 310 % text on a 320 x 640 phone two long answers ("Nein, gleiche
  // Module" / "Ja, anderes Dach") pushed the window 52 px past the
  // screen; the buttons' words stop growing at 200 % (as the SDK's own
  // time picker does), the question and its text still grow.
  final text = Text(label,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2.0));
  if (isApple(context)) {
    return CupertinoDialogAction(
      key: key,
      isDefaultAction: primary && !destructive,
      isDestructiveAction: destructive,
      onPressed: onPressed,
      child: text,
    );
  }
  if (!primary && !destructive) {
    return TextButton(key: key, onPressed: onPressed, child: text);
  }
  final scheme = Theme.of(context).colorScheme;
  return FilledButton(
    key: key,
    style: destructive
        ? FilledButton.styleFrom(
            backgroundColor: scheme.error, foregroundColor: scheme.onError)
        : null,
    onPressed: onPressed,
    child: text,
  );
}

/// A question with two answers; true for [yes]. Closed any other way: no.
Future<bool> askConfirm(
  BuildContext context, {
  String? title,
  String? body,
  required String yes,
  String? no,
  Key? yesKey,
  bool destructive = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (c) => AlertDialog.adaptive(
      // Long text at large sizes scrolls instead of being cut off.
      scrollable: true,
      title: title == null ? null : WholeWords(child: Text(title)),
      content: body == null ? null : Text(body),
      actions: [
        dialogAction(c,
            label: no ?? MaterialLocalizations.of(c).cancelButtonLabel,
            onPressed: () => Navigator.pop(c, false)),
        dialogAction(c,
            key: yesKey,
            label: yes,
            primary: true,
            destructive: destructive,
            onPressed: () => Navigator.pop(c, true)),
      ],
    ),
  );
  return ok ?? false;
}
