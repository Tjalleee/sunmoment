import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'theme.dart' show kDialogMaxWidth;

// r5-b (review 5, §2.14): with large letters a title must never break
// inside a word ("Wasmachin-e", "ochtendmeldin-g"). Flutter breaks a word
// that is wider than the line by its letters; this text instead shrinks
// its font until its longest word fits the line.

/// Words without spaces between them (Japanese, Chinese): the line may
/// break anywhere there, so they never shrink the text.
final _noSpaces = RegExp(r'[぀-ヿ㐀-鿿豈-﫿＀-￯]');

/// Whether a line of [text] may end at (almost) any letter.
bool breaksAnywhere(String text) => _noSpaces.hasMatch(text);

/// Where a line may end between words. Not at a no-break space: "3,5
/// Stunden" with one is a single piece, and was cut as "3,5 S|tunden"
/// when only its halves were measured.
final _mayBreak = RegExp('[ \\t\\n\\r\u200b\u2002-\u2006\u2008-\u200a\u3000]+');

/// [text] with its ranges ("11:00–13:00") on one line: a line may
/// otherwise end after the dash, and the second time then stands alone.
String keepRanges(String text) => text.replaceAllMapped(
    RegExp('([0-9\u2069])–(?=[0-9\u2066])'), (m) => '${m[1]}\u2060–\u2060');

/// The font size for [text] in [style] so that its longest word fits
/// [maxWidth], or [style]'s own size when it fits already.
double? wholeWordsFontSize(String text, TextStyle style, double maxWidth,
    {required TextScaler scaler, required TextDirection direction}) {
  final size = style.fontSize;
  if (size == null || !maxWidth.isFinite || maxWidth <= 0) return size;
  var widest = 0.0;
  for (final w in text.split(_mayBreak)) {
    if (w.isEmpty || _noSpaces.hasMatch(w)) continue;
    final p = TextPainter(
        text: TextSpan(text: w, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1)
      ..layout();
    widest = max(widest, p.width);
    p.dispose();
  }
  if (widest <= maxWidth) return size;
  // A hair smaller than the exact fit: rounding must not break it again.
  return size * maxWidth / widest * 0.98;
}

/// [style] as [Text] draws it on this phone: bold when the phone asks for
/// bold text ([MediaQuery.boldTextOf]), as [Text] itself does. Logic
/// cycle 2, round 4: a bold word is wider, so a measure without it let
/// the longest word break inside after all ("Wasmachin-e") with bold text
/// and large letters.
TextStyle asShown(BuildContext context, TextStyle style) =>
    MediaQuery.boldTextOf(context)
        ? style.merge(const TextStyle(fontWeight: FontWeight.bold))
        : style;

/// A title that breaks only between words. Without [maxWidth] it measures
/// the room it gets (not inside a widget that asks for intrinsic sizes,
/// such as a dialog's title: give [maxWidth] there, [dialogTitleWidth]).
class WholeWordsText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final double? maxWidth;

  /// The key of the [Text] inside (tests read its words).
  final Key? textKey;

  /// As on [Text] (review 6, §1.23: a summary of at most three lines).
  final int? maxLines;
  final TextOverflow? overflow;
  const WholeWordsText(this.text,
      {super.key,
      this.style,
      this.maxWidth,
      this.textKey,
      this.maxLines,
      this.overflow});

  Widget _text(BuildContext context, double width) {
    final base = DefaultTextStyle.of(context).style.merge(style);
    final size = wholeWordsFontSize(text, asShown(context, base), width,
        scaler: MediaQuery.textScalerOf(context),
        direction: Directionality.of(context));
    return Text(text,
        key: textKey,
        maxLines: maxLines,
        overflow: overflow,
        style: size == base.fontSize ? style : base.copyWith(fontSize: size));
  }

  @override
  Widget build(BuildContext context) {
    final w = maxWidth;
    if (w != null) return _text(context, w);
    return LayoutBuilder(
        builder: (context, c) => _text(context, c.maxWidth));
  }
}

/// The widest a dialog's title can be on this screen: the screen less the
/// dialog's inset ([RoomyDialogs]; 40 a side otherwise) and the title's
/// padding (24 a side), at most the dialog's own width
/// ([kDialogMaxWidth]) less that padding.
double dialogTitleWidth(BuildContext context) =>
    min(
        MediaQuery.sizeOf(context).width -
            (DialogTheme.of(context).insetPadding?.horizontal ?? 2 * 40),
        kDialogMaxWidth) -
    2 * 24;

/// Dialogs nearer to the screen's edges (16 instead of Flutter's 40) with
/// large text on a phone: at 320 dp a quarter of the width was margin,
/// and the text at 200 % stood three words to a line.
class RoomyDialogs extends StatelessWidget {
  final Widget child;
  const RoomyDialogs({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tight = MediaQuery.textScalerOf(context).scale(1) > 1.3 &&
        MediaQuery.sizeOf(context).width < 480;
    return Theme(
        data: tight
            ? theme.copyWith(
                dialogTheme: theme.dialogTheme.copyWith(
                    insetPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 24)))
            : theme,
        child: child);
  }
}

/// [child] (a text, or a few texts together) drawn a little smaller when
/// its longest word does not fit the width it gets, so no word breaks
/// inside; otherwise exactly [child]. Works on the finished layout, so it
/// also fits rich text, a chip and a dialog (which asks for intrinsic
/// sizes, where [WholeWordsText] needs a width).
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords({super.key, required Widget super.child});

  @override
  RenderWholeWords createRenderObject(BuildContext context) =>
      RenderWholeWords();
}

/// See [WholeWords].
class RenderWholeWords extends RenderProxyBox {
  double _scale = 1;

  /// How much smaller the words are drawn (1: not).
  double get scale => _scale;

  /// The size factor and the constraints the child gets.
  (double, BoxConstraints) _fit(BoxConstraints box) {
    final width = box.maxWidth;
    if (child == null || !width.isFinite || width <= 0) return (1, box);
    final longest = child!.getMinIntrinsicWidth(double.infinity);
    if (longest <= width) return (1, box);
    // A whole pixel more for the child: rounding must not break the word.
    final room = longest.ceilToDouble() + 1;
    final f = width / room;
    return (
      f,
      BoxConstraints(
        minWidth: min(box.minWidth / f, room),
        maxWidth: room,
        minHeight: box.minHeight / f,
        maxHeight: box.maxHeight / f,
      )
    );
  }

  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

  double _heightAt(double width) {
    if (child == null) return 0;
    final (f, box) = _fit(BoxConstraints(maxWidth: width));
    return child!.getMaxIntrinsicHeight(box.maxWidth) * f;
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    if (child == null) return constraints.smallest;
    final (f, box) = _fit(constraints);
    return constraints.constrain(child!.getDryLayout(box) * f);
  }

  @override
  double? computeDryBaseline(
      covariant BoxConstraints constraints, TextBaseline baseline) {
    final (f, box) = _fit(constraints);
    final b = child?.getDryBaseline(box, baseline);
    return b == null ? null : b * f;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final b = child?.getDistanceToActualBaseline(baseline);
    return b == null ? null : b * _scale;
  }

  @override
  void performLayout() {
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final (f, box) = _fit(constraints);
    _scale = f;
    child!.layout(box, parentUsesSize: true);
    size = constraints.constrain(child!.size * f);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (_scale != 1) transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      _scale == 1
          ? super.hitTestChildren(result, position: position)
          : result.addWithPaintTransform(
              transform: _transform,
              position: position,
              hitTest: (result, position) =>
                  super.hitTestChildren(result, position: position));

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
        needsCompositing, offset, _transform, super.paint,
        oldLayer: layer is TransformLayer ? layer as TransformLayer? : null);
  }
}
