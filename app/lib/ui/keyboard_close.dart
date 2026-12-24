import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// GROUP-Y (cycle 3, angle 243): on an iPhone the keyboards for numbers
/// (a price, a yield, kWh) have no key to put them away, and Flutter
/// leaves a field in focus when you touch next to it. The keyboard then
/// stays over the lower half of the screen until you leave the screen.
/// So on iOS a touch outside the field closes the keyboard, as iPhone
/// users expect. Android keeps its own way: the keyboard there has a
/// "done" key and the back button closes it.
///
/// Around the whole app (MaterialApp.builder): every text field, also
/// the ones in dialogs and sheets, asks the nearest [Actions] what a
/// touch outside means ([EditableTextTapOutsideIntent]).
class KeyboardCloser extends StatelessWidget {
  final Widget child;
  const KeyboardCloser({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Actions(
        actions: {
          EditableTextTapOutsideIntent:
              CallbackAction<EditableTextTapOutsideIntent>(
                  onInvoke: (intent) {
            // Android (and the rest): as Flutter does it itself; a mouse
            // or a pen click outside lets go, a finger does not.
            if (defaultTargetPlatform == TargetPlatform.iOS ||
                intent.pointerDownEvent.kind != PointerDeviceKind.touch) {
              intent.focusNode.unfocus();
            }
            return null;
          }),
        },
        child: child,
      );
}
