import 'dart:math';

import 'package:flutter/material.dart';

import 'theme.dart' show kDialogMaxWidth;

// r5-b (review 5, §2.14): with large letters a title must never break
// inside a word ("Wasmachin-e", "ochtendmeldin-g"). Flutter breaks a word
// that is wider than the line by its letters; this text instead shrinks
// its font until its longest word fits the line.

/// Words without spaces between them (Japanese, Chinese): the line may
/// break anywhere there, so they never shrink the text.
final _noSpaces = RegExp(r'[぀-ヿ㐀-鿿豈-﫿＀-￯]');

/// The font size for [text] in [style] so that its longest word fits
/// [maxWidth], or [style]'s own size when it fits already.
double? wholeWordsFontSize(String text, TextStyle style, double maxWidth,
    {required TextScaler scaler, required TextDirection direction}) {
  final size = style.fontSize;
  if (size == null || !maxWidth.isFinite || maxWidth <= 0) return size;
  var widest = 0.0;
  for (final w in text.split(RegExp(r'\s+'))) {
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
/// dialog's inset (40 a side) and the title's padding (24 a side), at
/// most the dialog's own width ([kDialogMaxWidth]) less that padding.
double dialogTitleWidth(BuildContext context) =>
    min(MediaQuery.sizeOf(context).width - 2 * 40, kDialogMaxWidth) - 2 * 24;
