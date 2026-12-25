import 'dart:async';

import 'package:flutter/material.dart';

import 'theme.dart' show kExpandCurve, kExpandDuration;

/// Animation pass (implementer 3): bottom sheets and dialogs follow "less
/// movement" (MediaQuery.disableAnimations), which the SDK's modal routes
/// ignore on their own (internal notes: reduced motion respected).
///
/// With motion on, null keeps the SDK's own calm defaults: a sheet slides
/// in 250 ms and out 200 ms, a dialog fades 150 ms.
bool _still(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// For showModalBottomSheet's `sheetAnimationStyle`.
AnimationStyle? stillSheetStyle(BuildContext context) =>
    _still(context) ? AnimationStyle.noAnimation : null;

/// For showDialog's `animationStyle`.
AnimationStyle? stillDialogStyle(BuildContext context) =>
    _still(context) ? AnimationStyle.noAnimation : null;

/// Group Y (round 5): for PopupMenuButton's `popUpAnimationStyle`. A
/// menu ("Meer", "Andere tijd", a house's ⋮) grew open in 300 ms even
/// with "less movement" on: the SDK's menus ignore it, as its sheets do.
AnimationStyle? stillMenuStyle(BuildContext context) =>
    _still(context) ? AnimationStyle.noAnimation : null;

/// With "less movement" every fold (ExpansionTile) in the app opens and
/// closes at once, not only those in Settings: FAQ, help, privacy, the
/// setup's "Meer details", "Wat telde mee" (§241, now app-wide; used in
/// MaterialApp.builder).
Widget stillFoldsWhenAsked(BuildContext context, Widget child) =>
    _still(context)
        ? ExpansionTileTheme(
            data: ExpansionTileTheme.of(context)
                .copyWith(expansionAnimationStyle: AnimationStyle.noAnimation),
            child: child)
        : child;

/// A fold ("Meer details", a question of the FAQ) low on the screen opened
/// its text below the screen's edge: only the arrow turned, and nothing
/// seemed to happen. Once open, the list moves up just far enough to show
/// what came out; a fold taller than the screen moves to the top. Nothing
/// moves when all of it is in view already.
class FoldInView extends StatefulWidget {
  /// The tile; give it [opened] as its onExpansionChanged.
  final Widget Function(ValueChanged<bool> opened) builder;
  const FoldInView({super.key, required this.builder});

  @override
  State<FoldInView> createState() => _FoldInViewState();
}

class _FoldInViewState extends State<FoldInView> {
  Timer? _wait;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _opened(bool open) {
    _wait?.cancel();
    if (!open) return;
    final still = _still(context);
    // After the opening itself: only then is its height known.
    _wait = Timer(still ? Duration.zero : kExpandDuration, () {
      WidgetsBinding.instance
        ..addPostFrameCallback((_) => _show(still))
        ..scheduleFrame();
    });
  }

  void _show(bool still) {
    if (!mounted) return;
    final list = Scrollable.maybeOf(context, axis: Axis.vertical);
    final box = context.findRenderObject();
    if (list == null || box is! RenderBox || !box.hasSize) return;
    final tall = box.size.height > list.position.viewportDimension;
    unawaited(Scrollable.ensureVisible(context,
        duration: still ? Duration.zero : kExpandDuration,
        curve: kExpandCurve,
        alignmentPolicy: tall
            ? ScrollPositionAlignmentPolicy.explicit
            : ScrollPositionAlignmentPolicy.keepVisibleAtEnd));
  }

  @override
  Widget build(BuildContext context) => widget.builder(_opened);
}

/// Group Y (round 5): [showTimePicker], following "less movement". The
/// SDK's picker has no animation setting of its own and faded in over
/// 150 ms with animations off (the sweep in
/// test/extra_v5y_a11y_sweep_test.dart measured it); then the same
/// dialog opens at once. With motion on it is the SDK's call itself.
Future<TimeOfDay?> showStillTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  TimePickerEntryMode initialEntryMode = TimePickerEntryMode.dial,
  String? helpText,
}) {
  if (!_still(context)) {
    return showTimePicker(
        context: context,
        initialTime: initialTime,
        initialEntryMode: initialEntryMode,
        helpText: helpText,
        builder: (_, child) => pickerText(child!));
  }
  return showDialog<TimeOfDay>(
    context: context,
    animationStyle: AnimationStyle.noAnimation,
    builder: (_) => pickerText(TimePickerDialog(
        initialTime: initialTime,
        initialEntryMode: initialEntryMode,
        helpText: helpText)),
  );
}

/// GROUP-AP (round 7): the SDK's time and date pickers have a fixed
/// height. At the iPhone's largest text (310 %) on a 320 x 640 phone their
/// title and buttons grew past it: "OK" and "Annuleren" were cut off (24
/// to 259 px over, in all 23 languages; test/extra_v7ap_grote_tekst_test.dart).
/// Up to 200 % (Android's largest) they fit, so the text in a picker stops
/// growing there.
Widget pickerText(Widget child) =>
    MediaQuery.withClampedTextScaling(maxScaleFactor: 2.0, child: child);

/// Group Y (round 5): [showDatePicker], following "less movement", as
/// [showStillTimePicker].
Future<DateTime?> showStillDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
}) {
  if (!_still(context)) {
    return showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        helpText: helpText,
        builder: (_, child) => pickerText(child!));
  }
  Widget dialog = DatePickerDialog(
      initialDate: DateUtils.dateOnly(initialDate),
      firstDate: DateUtils.dateOnly(firstDate),
      lastDate: DateUtils.dateOnly(lastDate),
      helpText: helpText);
  // As the SDK's own: a locale set on the picker's theme.
  final locale = DatePickerTheme.of(context).locale;
  if (locale != null) {
    dialog =
        Localizations.override(context: context, locale: locale, child: dialog);
  }
  return showDialog<DateTime>(
    context: context,
    animationStyle: AnimationStyle.noAnimation,
    builder: (_) => pickerText(dialog),
  );
}
