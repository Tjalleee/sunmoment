import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/night_meter.dart';
import '../data/settings.dart' show Settings;
import '../l10n/strings.dart';
import 'detail_number_field.dart' show DetailNumberField;
import 'latin_digits.dart';
import 'modal_motion.dart';
import 'whole_words.dart';

/// What the house always uses, from two readings of the electricity
/// meter: in the evening and in the morning. Whole watts, or null when
/// closed without an answer. The readings themselves are not kept.
Future<int?> askNightMeter(BuildContext context) => showDialog<int>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (_) => const NightMeterDialog(),
    );

class NightMeterDialog extends StatefulWidget {
  const NightMeterDialog({super.key});

  @override
  State<NightMeterDialog> createState() => _NightMeterDialogState();
}

class _NightMeterDialogState extends State<NightMeterDialog> {
  final _before = TextEditingController();
  final _after = TextEditingController();
  final _hours = TextEditingController(text: '8');

  @override
  void dispose() {
    _before.dispose();
    _after.dispose();
    _hours.dispose();
    super.dispose();
  }

  bool get _filled => [_before, _after, _hours]
      .every((c) => DetailNumberField.parse(c.text) != null);

  /// Whether the morning's reading is still being typed: fewer whole
  /// digits than the evening's, or its first part. Then nothing is wrong
  /// yet.
  bool get _typing {
    final before = _before.text, after = _after.text;
    int whole(String t) => t.split(RegExp('[.,]')).first.length;
    return whole(after) < whole(before) ||
        after.length < before.length && before.startsWith(after);
  }

  int? get _watts => !_filled
      ? null
      : wattsBetweenReadings(
          DetailNumberField.parse(_before.text)!,
          DetailNumberField.parse(_after.text)!,
          DetailNumberField.parse(_hours.text)!,
          min: Settings.minBaseLoadW,
          max: Settings.maxBaseLoadW);

  Widget _field(
          String key, String label, TextEditingController c, String suffix,
          {bool last = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Above the field: a long label never cuts off. A screen
            // reader hears it with the field, once.
            ExcludeSemantics(child: Text(label)),
            const SizedBox(height: 4),
            Semantics(
              label: label,
              child: TextField(
                key: ValueKey(key),
                controller: c,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction:
                    last ? TextInputAction.done : TextInputAction.next,
                inputFormatters: [
                  latinDigitsFormatter,
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                ],
                decoration: InputDecoration(suffixText: suffix),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final watts = _watts;
    return AlertDialog(
      scrollable: true,
      title:
          WholeWordsText(S.nachtMeten, maxWidth: dialogTitleWidth(context)),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(S.nachtMetenUitleg),
          const SizedBox(height: 16),
          _field('nacht_avond', S.nachtStandAvond, _before, 'kWh'),
          _field('nacht_ochtend', S.nachtStandOchtend, _after, 'kWh'),
          _field('nacht_uren', S.nachtUren, _hours, S.uurEenheid, last: true),
          if (watts != null || _filled && !_typing)
            Semantics(
              liveRegion: true,
              child: Text(
                watts == null
                    ? S.nachtKanNiet
                    : S.nachtUitkomst(S.watt(watts)),
                key: const ValueKey('nacht_uitkomst'),
                style: watts == null
                    ? theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.error)
                    : theme.textTheme.titleMedium,
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.annuleren),
        ),
        FilledButton(
          key: const ValueKey('nacht_opslaan'),
          onPressed:
              watts == null ? null : () => Navigator.pop(context, watts),
          child: Text(S.opslaan),
        ),
      ],
    );
  }
}
