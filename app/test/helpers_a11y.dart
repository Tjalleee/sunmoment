// Cycle 2, round 6 (16 November 2026): a guideline Flutter does not have.
//
// A `Semantics(button: true, excludeSemantics: true, child: TextButton(…))`
// gives the button its own spoken label, but `excludeSemantics` also drops
// the button's tap action: TalkBack (Android 8+) then reads "Waarom?,
// knop" and a double tap does nothing; Switch Access and Voice Access
// skip it. Flutter's own guidelines miss it: the tap-target and label
// guidelines only look at nodes WITH a tap action.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every node that says it is an enabled button can be pressed through
/// the accessibility tree (it has a tap action).
class ButtonsCanBePressedGuideline extends AccessibilityGuideline {
  const ButtonsCanBePressedGuideline();

  @override
  String get description =>
      'A node that is a button (and not disabled) has a tap action';

  @override
  FutureOr<Evaluation> evaluate(WidgetTester tester) {
    var result = const Evaluation.pass();
    for (final RenderView view in tester.binding.renderViews) {
      result += _traverse(view.owner!.semanticsOwner!.rootSemanticsNode!);
    }
    return result;
  }

  Evaluation _traverse(SemanticsNode node) {
    var result = const Evaluation.pass();
    node.visitChildren((child) {
      result += _traverse(child);
      return true;
    });
    if (node.isMergedIntoParent ||
        node.isInvisible ||
        node.flagsCollection.isHidden) {
      return result;
    }
    final data = node.getSemanticsData();
    if (!data.flagsCollection.isButton) return result;
    // A disabled button may have no action.
    if (data.flagsCollection.isEnabled == ui.Tristate.isFalse) {
      return result;
    }
    // Flutter's own DropdownMenu opens through "expand" (its design).
    if (!data.hasAction(ui.SemanticsAction.tap) &&
        !data.hasAction(ui.SemanticsAction.expand)) {
      result += Evaluation.fail(
          '"${data.label}": a button without a tap action (a screen reader '
          'cannot press it)');
    }
    return result;
  }
}

/// See [ButtonsCanBePressedGuideline].
const buttonsCanBePressed = ButtonsCanBePressedGuideline();
