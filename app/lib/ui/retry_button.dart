import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// A text button that says it is busy while its work runs: a small ring
/// beside the label, and no second tap. On a slow network trying again
/// can take half a minute, in which the screen showed nothing.
///
/// [buttonKey] and [style] go to the [TextButton] itself. An [onPressed]
/// that gives no future back makes it a plain button.
class RetryButton extends StatefulWidget {
  final Key? buttonKey;
  final ButtonStyle? style;
  final FutureOr<void> Function()? onPressed;
  final String label;
  const RetryButton(
      {super.key,
      this.buttonKey,
      this.style,
      required this.onPressed,
      required this.label});

  @override
  State<RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<RetryButton> {
  bool _busy = false;

  Future<void> _press() async {
    final work = widget.onPressed?.call();
    if (work is! Future<void>) return;
    setState(() => _busy = true);
    try {
      await work;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton(
        key: widget.buttonKey,
        style: widget.style,
        onPressed: _busy || widget.onPressed == null ? null : _press,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(widget.label, textAlign: TextAlign.start)),
            if (_busy) ...[
              const SizedBox(width: 8),
              SizedBox.square(
                key: const ValueKey('opnieuw_bezig'),
                dimension: 16,
                child: CircularProgressIndicator(
                    strokeWidth: 2, semanticsLabel: S.winkelBezig),
              ),
            ],
          ],
        ),
      );
}
