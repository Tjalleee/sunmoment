import 'package:flutter/widgets.dart';

/// Whether a number field below is being typed in. A number under the
/// field's minimum is then not wrong yet ("3" on the way to "3500"): its
/// red line waits until the field is left. A number too large, or no
/// number, is said at once.
class WhileTyping extends StatefulWidget {
  final Widget Function(BuildContext context, bool typing) builder;
  const WhileTyping({super.key, required this.builder});

  @override
  State<WhileTyping> createState() => _WhileTypingState();
}

class _WhileTypingState extends State<WhileTyping> {
  bool _typing = false;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: (on) => setState(() => _typing = on),
        child: Builder(builder: (context) => widget.builder(context, _typing)),
      );
}

/// Whether [text] is a price as its first keys are typed: "0", "0," and
/// "0,0" on the way to "0,28".
bool priceBegun(String text) =>
    RegExp(r'^0+$|^0*[.,]0*$').hasMatch(text.trim());
