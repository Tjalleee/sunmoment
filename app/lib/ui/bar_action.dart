import 'dart:math';

import 'package:flutter/material.dart';

import 'announce.dart' show keepBar;
import 'app_icon.dart';

/// GROUP-AP (round 7): the button on a bar ("Ongedaan maken"), as
/// [SnackBarAction], but its words wrap. Flutter's own lays the button out
/// in a row of unbounded width: at 200 % text on a 320 dp phone a label
/// such as "Rückgängig machen" ran 250 px off the right edge (a layout
/// error, the end of the word cut off). Same colours, same behaviour: one
/// press, then the bar closes.
class BarAction extends SnackBarAction {
  const BarAction({super.key, required super.label, required super.onPressed});

  @override
  State<SnackBarAction> createState() => _BarActionState();
}

class _BarActionState extends State<SnackBarAction> {
  bool _pressed = false;

  /// As the bar was made: whether it stays until closed.
  late final bool _kept = keepBar(context);

  void _press() {
    if (_pressed) return;
    setState(() => _pressed = true);
    widget.onPressed();
    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar(reason: SnackBarClosedReason.action);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bar = SnackBarTheme.of(context);
    final color = widget.textColor ??
        bar.actionTextColor ??
        (theme.useMaterial3 ? scheme.inversePrimary : scheme.secondary);
    final off = widget.disabledTextColor ??
        bar.disabledActionTextColor ??
        (theme.useMaterial3
            ? scheme.onInverseSurface
            : scheme.onSurface.withValues(alpha: 0.38));
    // The bar's width less its margins: 16 on each side of the floating
    // bar, 16 before its text and 8 on each side of the button.
    final room = max(48.0, MediaQuery.sizeOf(context).width - 64);
    final button = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: color,
        overlayColor: color,
        disabledForegroundColor: off,
      ),
      onPressed: _pressed ? null : _press,
      child: Text(widget.label, textAlign: TextAlign.center),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: room),
      // A bar that stays until it is closed ([keepBar]) can be closed
      // without a swipe and without undoing anything.
      child: !_kept
          ? button
          : Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                button,
                IconButton(
                  key: const ValueKey('balk_dicht'),
                  icon: const AppIcon(Icons.close),
                  color: bar.closeIconColor ?? scheme.onInverseSurface,
                  tooltip:
                      MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => ScaffoldMessenger.of(context)
                      .hideCurrentSnackBar(
                          reason: SnackBarClosedReason.dismiss),
                ),
              ],
            ),
    );
  }
}
