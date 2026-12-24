// Cycle 2, round 6 (16 November 2026): numbers typed with other digits.
//
// The app writes its numbers with 0–9 in every language (also Arabic,
// strings_ar.dart `decimal`). A phone keyboard does not always: an iPhone
// set to Arabic shows "٠١٢٣٤٥٦٧٨٩" and "٫" on the number pad, a Persian
// keyboard "۰۱۲…", a Japanese one can give full-width "１２３". Before
// this, those were filtered away (the fields that allow only 0–9) or not
// read as a number ("٢٫٥" gave "Dat is geen bedrag").
library;

import 'package:flutter/services.dart';

/// [text] with every other decimal digit as 0–9 and the Arabic and
/// full-width decimal signs as the plain ones: "٢٫٥" → "2,5" (the comma,
/// which every number field reads as the decimal sign), "١٬٢٠٠" →
/// "1.200" (the Arabic thousands sign as the dot, as written in nl/de),
/// "１２．５" → "12.5". Everything else stays.
String latinDigits(String text) {
  if (text.isEmpty) return text;
  final out = StringBuffer();
  var changed = false;
  for (final r in text.runes) {
    // Group S (round 4): direction marks and invisible spaces that a
    // number copied from an Arabic or Hebrew text, a bill or a web page
    // brings along ("\u200F٢٫٥"): they made it "no number".
    if (_invisible(r)) {
      changed = true;
      continue;
    }
    final mapped = _latin(r);
    if (mapped != r) changed = true;
    out.writeCharCode(mapped);
  }
  return changed ? out.toString() : text;
}

/// A direction mark, isolate or embedding, a zero-width space or joiner,
/// or a byte order mark: nothing a number field can show.
bool _invisible(int r) =>
    r == 0x061C ||
    (r >= 0x200B && r <= 0x200F) ||
    (r >= 0x202A && r <= 0x202E) ||
    (r >= 0x2066 && r <= 0x2069) ||
    r == 0xFEFF;

int _latin(int r) {
  // Arabic-Indic, Extended Arabic-Indic (Persian, Urdu), Devanagari,
  // Bengali, full-width: each a run of ten from zero.
  for (final zero in const [0x0660, 0x06F0, 0x0966, 0x09E6, 0xFF10]) {
    if (r >= zero && r < zero + 10) return 0x30 + r - zero;
  }
  return switch (r) {
    0x066B => 0x2C, // ٫ Arabic decimal separator → ,
    0x066C => 0x2E, // ٬ Arabic thousands separator → .
    0xFF0C => 0x2C, // ， full-width comma
    0xFF0E => 0x2E, // ． full-width full stop
    _ => r,
  };
}

/// For every number field, before any filter: turns what the keyboard
/// typed into 0–9 ([latinDigits]), so the field shows and reads it.
class LatinDigitsFormatter extends TextInputFormatter {
  const LatinDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = latinDigits(newValue.text);
    if (identical(text, newValue.text)) return newValue;
    // Every mapping is one UTF-16 unit to one (all are in the BMP), so the
    // selection and composing range stay where they were; a removed mark
    // moves what lies after it one place back.
    if (text.length == newValue.text.length) {
      return newValue.copyWith(text: text);
    }
    int at(int offset) {
      if (offset < 0) return offset;
      var removed = 0;
      final end = offset.clamp(0, newValue.text.length);
      for (var i = 0; i < end; i++) {
        if (_invisible(newValue.text.codeUnitAt(i))) removed++;
      }
      return offset - removed;
    }

    final sel = newValue.selection;
    return TextEditingValue(
      text: text,
      selection: sel.copyWith(
          baseOffset: at(sel.baseOffset), extentOffset: at(sel.extentOffset)),
    );
  }
}

/// The first formatter of every number field.
const latinDigitsFormatter = LatinDigitsFormatter();
