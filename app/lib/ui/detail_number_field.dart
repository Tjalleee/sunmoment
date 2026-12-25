// R3-B (review 6, §25.7, product decision of 12 November 2026): a detail
// field under "Meer details" for who knows the number. Empty = the app's
// own assumption, which the helper line names.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import 'latin_digits.dart';
import 'while_typing.dart';

/// [v] with at most two decimals and no zeros at the end: "350", "3,6",
/// "0,25" (the user's own numbers, to the watt).
String trimmedDecimal(double v) => S
    .decimal(v, digits: 2)
    .replaceFirst(RegExp(r'0+$'), '')
    .replaceFirst(RegExp(r'[.,٫]$'), '');

/// A number field that may stay empty. [onChanged] gets the number once
/// it lies inside [min]..[max], and null when the field is emptied.
/// Fixer 11 (review r36): a number outside the range says so under the
/// field and counts as empty (null) until it is corrected: typing "3600"
/// in a kW field no longer kept the "3" of part-way through.
class DetailNumberField extends StatefulWidget {
  final String label;
  final String helper;
  final String suffix;
  final double? value;
  final double min, max;

  /// Whole numbers only (watts).
  final bool whole;
  final ValueChanged<double?> onChanged;
  const DetailNumberField({
    super.key,
    required this.label,
    required this.helper,
    required this.suffix,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.whole = false,
  });

  /// [v] as the field writes it: "350", "3,6".
  static String textOf(double? v) => v == null ? '' : trimmedDecimal(v);

  /// Group S (round 4): a bound in the range sentence, grouped as amounts
  /// are from five digits ("150 000 W", "30,000 W"), so a zero more or less
  /// is seen at a glance.
  static String boundText(double v) => S.groupThousands(textOf(v));

  /// The field's text as a number ("3,6" and "3.6"), or null.
  static double? parse(String t) {
    final v = double.tryParse(t.trim().replaceAll(',', '.'));
    return v != null && v.isFinite ? v : null;
  }

  @override
  State<DetailNumberField> createState() => _DetailNumberFieldState();
}

class _DetailNumberFieldState extends State<DetailNumberField> {
  late final _ctrl =
      TextEditingController(text: DetailNumberField.textOf(widget.value));

  /// Whether the text is a number outside the range.
  late bool _out = _outside(_ctrl.text);

  /// Group S (round 4): what this field last told [widget.onChanged].
  /// The parent's rebuild with that value is our own echo, not a change
  /// made elsewhere: before, a number outside the range reported null,
  /// came back as a new value and wiped the field and its error ("36" in
  /// a kW field vanished while typed).
  double? _sent;

  @override
  void initState() {
    super.initState();
    _sent = widget.value;
  }

  /// Under the minimum: perhaps still being typed ([WhileTyping]).
  bool get _tooSmall =>
      (DetailNumberField.parse(_ctrl.text) ?? widget.min) < widget.min;

  bool _outside(String t) {
    if (t.trim().isEmpty) return false;
    final v = DetailNumberField.parse(t);
    return v == null || v < widget.min || v > widget.max;
  }

  // impl3-3: follow a value changed elsewhere (a move, "Ongedaan maken");
  // what the user types stays, as it parses to the value.
  @override
  void didUpdateWidget(DetailNumberField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value &&
        widget.value != _sent &&
        DetailNumberField.parse(_ctrl.text) != widget.value) {
      _ctrl.text = DetailNumberField.textOf(widget.value);
      _out = false;
    }
    _sent = widget.value;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        // 14 Dec 2026: a label that needs two lines ran through the
        // field's frame once it floated ("Je omvormer mag hooguit
        // terugleveren"), and one that did not fit the empty field was
        // cut ("Dein Haus verbraucht immer etwa…"); such a label stands
        // above the field instead. Measured at the resting size, beside
        // the unit.
        final style = Theme.of(context).textTheme.bodyLarge;
        final painter = TextPainter(
          text: TextSpan(text: widget.label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout(maxWidth: c.maxWidth.isFinite ? c.maxWidth - 32 - 48 : 1e9);
        final above = painter.didExceedMaxLines;
        painter.dispose();
        final field = _field(context, above);
        if (!above) return field;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A screen reader hears the label with the field, once.
            ExcludeSemantics(
                child: Text(widget.label,
                    style: Theme.of(context).textTheme.bodyLarge)),
            const SizedBox(height: 8),
            Semantics(label: widget.label, child: field),
          ],
        );
      });

  Widget _field(BuildContext context, bool labelAbove) => WhileTyping(
      builder: (context, typing) => TextField(
        controller: _ctrl,
        keyboardType:
            TextInputType.numberWithOptions(decimal: !widget.whole),
        // The number pad has no "Gereed" key on iOS: "done" gives it one,
        // and a tap beside the field closes the keyboard too, so it does
        // not keep covering the fields below.
        textInputAction: TextInputAction.done,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        inputFormatters: [
          latinDigitsFormatter,
          FilteringTextInputFormatter.allow(
              RegExp(widget.whole ? r'[0-9]' : r'[0-9.,]')),
        ],
        decoration: InputDecoration(
          label: labelAbove
              ? null
              : Text(widget.label, maxLines: 3, softWrap: true),
          helperText: widget.helper,
          suffixText: widget.suffix,
          errorText: _out && !(typing && _tooSmall)
              ? S.detailBereik(DetailNumberField.boundText(widget.min),
                  DetailNumberField.boundText(widget.max), widget.suffix)
              : null,
        ),
        onChanged: (t) {
          final out = _outside(t);
          // Also from too little to too much: that is said at once.
          if (out || _out) setState(() => _out = out);
          if (t.trim().isEmpty || out) {
            widget.onChanged(_sent = null);
            return;
          }
          widget.onChanged(_sent = DetailNumberField.parse(t));
        },
      ));
}
