import 'package:flutter/material.dart';

/// u2a11y (audit 100, dim 89): a menu opened by a word ("Andere tijd",
/// "Meer") as a screen reader should hear it: a node of its own (inside a
/// plan row the menu merged into the row, and the whole row became the
/// button), and its tooltip not spoken a second time beside its label.
/// The menu's child says what it is: `Semantics(label, button: true,
/// excludeSemantics: true)`.
class MenuNode extends StatelessWidget {
  final Widget menu;
  const MenuNode({super.key, required this.menu});

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        child: TooltipTheme(
          data: TooltipTheme.of(context).copyWith(excludeFromSemantics: true),
          child: menu,
        ),
      );
}
