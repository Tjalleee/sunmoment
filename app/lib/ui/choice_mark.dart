import 'package:flutter/material.dart';

import 'app_icon.dart';
import 'icon_scale.dart' show ScaledControl;
import 'theme.dart';
import 'whole_words.dart';

// Owner's list, 27 November 2026, item 3: a chip in Settings jumped to the
// next line when tapped. Flutter's own check mark is drawn in a space that
// opens only once the chip is chosen, so the chip grows and a row of chips
// wraps anew. The mark now always has its place: an empty circle before
// the choice, a filled one after (the look of a choice tile,
// [BigChoice]); several answers at once get a box. The chip theme draws no
// check mark of its own ([buildTheme]).

/// The mark at the start of a chip: always the same size, only its glyph
/// and colour change when the chip is chosen.
class ChoiceMark extends StatelessWidget {
  final bool selected;

  /// One of several answers that can be on together (a [FilterChip]): a
  /// box instead of a circle.
  final bool multi;
  const ChoiceMark({super.key, required this.selected, this.multi = false});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final IconData icon = switch ((multi, selected)) {
      (false, true) => Icons.radio_button_checked,
      (false, false) => Icons.radio_button_unchecked,
      (true, true) => Icons.check_box,
      (true, false) => Icons.check_box_outline_blank,
    };
    // Animation round (implementer 4): the mark fades with the chip's
    // fill ([chipMotion]) instead of jumping ahead of it; instant when the
    // phone asks for no animations.
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ExcludeSemantics(
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : kChoiceDuration,
        switchInCurve: Curves.easeOutCubic,
        child: AppIcon(icon,
            key: ValueKey(icon),
            size: 18 * ScaledControl.scaleOf(context),
            color: selected ? chosenText(scheme) : scheme.onSurfaceVariant),
      ),
    );
  }
}

/// Animation round (implementer 4): how long a chip's chosen look takes
/// to come or go, the same for its fill and its [ChoiceMark].
const kChoiceDuration = Duration(milliseconds: 150);

/// A chip's own motion on the clock of its [ChoiceMark]; none at all when
/// the phone asks for no animations (Flutter's chip ignores that setting).
ChipAnimationStyle chipMotion(BuildContext context) =>
    (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? ChipAnimationStyle(
            enableAnimation: AnimationStyle.noAnimation,
            selectAnimation: AnimationStyle.noAnimation,
            avatarDrawerAnimation: AnimationStyle.noAnimation,
            deleteDrawerAnimation: AnimationStyle.noAnimation)
        : ChipAnimationStyle(
            selectAnimation: AnimationStyle(
                duration: kChoiceDuration, reverseDuration: kChoiceDuration));

/// The words of a choice that are firmer once chosen ([chosen] style),
/// in a space that already fits the firmer words: bold letters are wider,
/// and without this a long answer broke onto a second line at the tap.
class SteadyChoiceText extends StatelessWidget {
  final String text;
  final TextStyle? style;

  /// The style once chosen; its size is the room kept free.
  final TextStyle? chosenStyle;
  const SteadyChoiceText(this.text,
      {super.key, required this.style, required this.chosenStyle});

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    // Large letters: a long word shrinks to the tile instead of breaking.
    return WholeWords(
        child: Stack(
      children: [
        // Only takes room: not drawn, not read aloud, not a Text widget.
        ExcludeSemantics(
          child: Opacity(
            opacity: 0,
            child: RichText(
              text: TextSpan(text: text, style: asShown(context, base.merge(chosenStyle))),
              textScaler: MediaQuery.textScalerOf(context),
              locale: Localizations.maybeLocaleOf(context),
            ),
          ),
        ),
        Text(text, style: style),
      ],
    ));
  }
}
