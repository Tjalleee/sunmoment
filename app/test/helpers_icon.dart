// LAUNCH-FLAGS (16 November 2026): with the new look on (config.dart
// kNewLook) every icon of the app is drawn by AppIcon from Material
// Symbols (ui/app_icon.dart, [symbolFor]); `find.byIcon(Icons.x)` then
// finds nothing. [findIcon] finds the icon in either look: the Material
// icon itself, or the Symbol AppIcon draws for it.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/app_icon.dart' show symbolFor;

Finder findIcon(IconData icon) {
  final symbol = symbolFor[icon]?.$1;
  return find.byWidgetPredicate(
      (w) => w is Icon && (w.icon == icon || (symbol != null && w.icon == symbol)),
      description: 'icon $icon (or its Symbol)');
}
