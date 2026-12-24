import 'package:flutter/material.dart';

import '../core/place_clock.dart' show stepTip;
import 'announce.dart' show announce;
import 'app_icon.dart';

/// Cycle 3, group K (angle 102, gloves and cold hands): a slider with a
/// − and a + of 48 dp on either side, one step of the slider each. A
/// slider alone asks for a precise drag (the battery's voltage moves in
/// steps of 6 dp); with gloves, cold or shaking hands a tap on a big
/// button works. The slider stays for whoever likes to drag. The icons
/// grow with large text as every icon button does (icon_scale.dart); the
/// buttons are at least 48 dp.
///
/// [id] names the slider (`ValueKey(id)`) and its buttons
/// (`ValueKey('${id}_min')`, `ValueKey('${id}_plus')`). [minusTip] and
/// [plusTip] say one step ("−5 %"), as the tips of ValueStepper (setup_fields.dart) do.
class SteppedSlider extends StatelessWidget {
  final String id;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String? label;
  final String minusTip;
  final String plusTip;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// What a screen reader says for a value (u2a11y, D65): required, since
  /// Flutter's default speaks the position as a percentage of the range
  /// ("50 %, 38%" for a usable 50 % on 20..100).
  final SemanticFormatterCallback semanticFormatterCallback;

  const SteppedSlider({
    super.key,
    required this.id,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.minusTip,
    required this.plusTip,
    required this.onChanged,
    this.onChangeEnd,
    this.label,
    required this.semanticFormatterCallback,
  });

  double get _step => (max - min) / divisions;

  void _go(BuildContext context, int dir) {
    // On the slider's own grid, also when [value] lies between two steps.
    final i = ((value - min) / _step).round() + dir;
    final v = (min + i * _step).clamp(min, max).toDouble();
    onChanged(v);
    onChangeEnd?.call(v);
    // fixer 76: a tap on − or + speaks the new value, as ValueStepper does.
    announce(context, semanticFormatterCallback(v));
  }

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(min, max).toDouble();
    return Row(
      children: [
        IconButton(
          key: ValueKey('${id}_min'),
          // update 4 (a50 #37): sign and unit in one LTR isolate in ar/he.
          tooltip: stepTip(minusTip),
          icon: const AppIcon(Icons.remove),
          onPressed: v <= min + _step / 2 ? null : () => _go(context, -1),
        ),
        Expanded(
          child: Slider(
            key: ValueKey(id),
            value: v,
            min: min,
            max: max,
            divisions: divisions,
            label: label,
            semanticFormatterCallback: semanticFormatterCallback,
            onChanged: onChanged,
            onChangeEnd: onChangeEnd,
          ),
        ),
        IconButton(
          key: ValueKey('${id}_plus'),
          tooltip: stepTip(plusTip),
          icon: const AppIcon(Icons.add),
          onPressed: v >= max - _step / 2 ? null : () => _go(context, 1),
        ),
      ],
    );
  }
}
