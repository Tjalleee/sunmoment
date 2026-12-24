import 'package:flutter/material.dart';

/// The widest the content of a screen gets: on a tablet (iPad) lines of a
/// whole screen wide are hard to read and cards look stretched. The app
/// bar's colour stays full width ([ContentAppBar] keeps its title and
/// actions in the column); the content stands in the middle.
const maxContentWidth = 720.0;

/// From this width on (a tablet held sideways, a large iPad) Today stands
/// in two columns: the day and its plan left, the coming days and the
/// other cards right (r4-t, review 4, #56). Below it: one column.
const twoColumnMinWidth = 840.0;

/// Each of the two columns at least this wide, grown with the phone's
/// text size: with very large text on a tablet two columns of about
/// 400 dp got narrow and tall, so Today keeps one column there.
const minColumnWidth = 360.0;

/// Whether a screen [width] wide, at [textScale] times the normal text
/// size, has room for Today's two columns.
bool twoColumnsFit(double width, double textScale) {
  final scale = textScale < 1 ? 1.0 : textScale;
  final need = 2 * minColumnWidth * scale;
  return width >= (need > twoColumnMinWidth ? need : twoColumnMinWidth);
}

/// The widest the two columns get together.
const maxTwoColumnWidth = 1200.0;

/// Group C, angle 24 (dyslexia, low vision): the widest a screen of
/// running text gets (privacy, help, questions, facts). At 720 dp a line
/// of body text held about 105 characters (Roboto, measured); readable is
/// at most about 80 (WCAG 1.4.8), 60–70 for dyslexia. 540 dp gives about
/// 74 on average (80 at most) at 14 sp, fewer with larger text.
const maxReadableWidth = 540.0;

/// The width of the content column on a screen [width] wide: the screen
/// itself on a phone, [maxContentWidth] on a tablet ([maxReadableWidth]
/// for [readable] text screens), and with [twoColumns] from
/// [twoColumnMinWidth] on the screen up to [maxTwoColumnWidth].
double contentWidthFor(double width,
    {bool twoColumns = false, bool readable = false, double textScale = 1}) {
  if (twoColumns && twoColumnsFit(width, textScale)) {
    return width < maxTwoColumnWidth ? width : maxTwoColumnWidth;
  }
  final most = readable ? maxReadableWidth : maxContentWidth;
  return width < most ? width : most;
}

/// [child] at most [maxContentWidth] wide, in the middle. On a phone
/// (narrower than that) it is [child] itself, unchanged.
///
/// [twoColumns] (Today only): from [twoColumnMinWidth] on the content
/// gets up to [maxTwoColumnWidth], and [ContentWidth.twoColumnsOf] tells
/// the screen to lay it out in two columns.
class ContentWidth extends StatelessWidget {
  final Widget child;
  final bool twoColumns;

  /// A screen of running text: at most [maxReadableWidth] wide.
  final bool readable;
  const ContentWidth(
      {super.key,
      required this.child,
      this.twoColumns = false,
      this.readable = false});

  /// Whether the content above [context] stands in two columns.
  static bool twoColumnsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TwoColumns>()?.on ?? false;

  // Android 15 edge to edge: held sideways, the three navigation buttons
  // or the camera's notch stand at a side of the screen. The content keeps
  // out from under them (left and right only: the app bar and the lists'
  // own bottom padding take care of the top and the bottom).
  @override
  Widget build(BuildContext context) => SafeArea(
      top: false,
      bottom: false,
      child: LayoutBuilder(builder: (context, c) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final wide = twoColumns && twoColumnsFit(c.maxWidth, scale);
        final width = contentWidthFor(c.maxWidth,
            twoColumns: twoColumns, readable: readable, textScale: scale);
        final inner = twoColumns ? _TwoColumns(on: wide, child: child) : child;
        return c.maxWidth <= width
            ? inner
            : Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                    width: width,
                    height: c.hasBoundedHeight ? c.maxHeight : null,
                    child: inner),
              );
      }));
}

class _TwoColumns extends InheritedWidget {
  final bool on;
  const _TwoColumns({required this.on, required super.child});

  @override
  bool updateShouldNotify(_TwoColumns old) => old.on != on;
}

/// Core batch (P015-1): a screen's title in its app bar, on up to two
/// lines, so large text does not cut it to "Waar rekent de app me…".
/// The bar grows with the text ([TextScaledIcons]). Three lines since
/// Dec 2026: long fr/de/lt titles at 200% lost their second half.
Widget appBarTitle(String text) => Text(text,
    maxLines: 3, softWrap: true, overflow: TextOverflow.ellipsis);

/// The app bar of a screen whose content stands in [ContentWidth]: on a
/// tablet its title and actions stand in the same 720 dp column as the
/// cards, not at the screen's edges (r4-b2, review 4, #24). The bar's
/// colour still runs the full width. On a phone it is [bar] itself.
class ContentAppBar extends StatelessWidget implements PreferredSizeWidget {
  final PreferredSizeWidget bar;

  /// As [ContentWidth.twoColumns]: the bar spans both columns.
  final bool twoColumns;

  /// As [ContentWidth.readable]: the title above the text's column.
  final bool readable;
  const ContentAppBar(this.bar,
      {super.key, this.twoColumns = false, this.readable = false});

  @override
  Size get preferredSize => bar.preferredSize;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        // Group J (v2): the same text size as [ContentWidth] reads. With
        // very large text on a tablet the content keeps one 720 dp column
        // ([twoColumnsFit]); without it the bar still spanned the two
        // columns' 1200 dp and its title stood left of the cards.
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final width = contentWidthFor(c.maxWidth,
            twoColumns: twoColumns, readable: readable, textScale: scale);
        return c.maxWidth <= width
            ? bar
            : ColoredBox(
                // The app bar's own colour (theme.dart: surface, no tint
                // when scrolled under).
                color: AppBarTheme.of(context).backgroundColor ??
                    Theme.of(context).colorScheme.surface,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(width: width, child: bar),
                ),
              );
      });
}
