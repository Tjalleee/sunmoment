import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/off_grid.dart';
import '../l10n/strings.dart';
import 'calm_column.dart';
import 'choice_mark.dart';
import 'detail_number_field.dart';
import 'setup_fields.dart' show LabelAboveWhenLarge, PlainSliders;
import 'stepped_slider.dart';
import 'icon_scale.dart';
import 'latin_digits.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'theme.dart';
import 'section_heading.dart';
import 'whole_words.dart';
import 'while_typing.dart';

/// A number as typed: "2,5", "2.5" or "2,5 kWh". Null when it is not a
/// number. With [whole] (watts, kWh a year: no fractions there) "1.200"
/// and "1,200" are thousands (1200), as the export field reads them.
double? parseOffGridNumber(String text, {bool whole = false}) {
  // Group S (round 4): only a unit after the number goes ("2,5 kWh",
  // "430W"); letters inside it made "1e3" read as 13.
  var t = text
      .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '')
      .replaceFirst(RegExp(r'[a-zA-Z/]+$'), '');
  if (whole && RegExp(r'^\d{1,3}([.,]\d{3})+$').hasMatch(t)) {
    t = t.replaceAll(RegExp('[.,]'), '');
  }
  t = t.replaceAll(',', '.');
  if (!RegExp(r'^\d*\.?\d+$|^\d+\.$').hasMatch(t)) return null;
  final v = double.tryParse(t);
  return v != null && v.isFinite && v >= 0 ? v : null;
}

/// A value for a field: no decimals when whole ("5"), else up to two
/// ("2,4", "2,75").
String _fieldText(double v) =>
    // Group S (round 4): as typed, to two decimals; one decimal showed a
    // saved 2,75 kWh battery as "2,8" after a reopen.
    v == v.roundToDouble() ? '${v.round()}' : trimmedDecimal(v);

/// Core batch (P009-1): a battery above this many kWh gets a check under
/// its field: an off-grid battery label gives Ah ("200 Ah"), and 200 kWh
/// is far more than such a system has.
const kAhCheckKwh = 30.0;

/// "Geen aansluiting op het net (off-grid)" and, when on, the battery:
/// its size, kind and usable share, the daily use without the big
/// appliances (with a helper to estimate it) and the inverter's power.
/// The same fields in the setup and in Settings ([showWarn] there).
class OffGridFields extends StatefulWidget {
  final OffGrid? value;
  final ValueChanged<OffGrid?> onChanged;

  /// The switch for the evening message before a tight day.
  final bool showWarn;

  /// Update 3 (u3msg): every message is off. The warning is an evening
  /// message and stays away then (`offGridWarns`), so the switch is
  /// greyed out with a short note instead of looking as if it works.
  final bool messagesOff;

  /// fixer 41 (r114): after the trial without buying no message is sent
  /// (`offGridEveningWarning`): the switch is greyed out with a note too.
  final bool locked;

  /// The setup asks it as an answer to "Heb je zonnepanelen?": then only
  /// the explanation, no switch of its own.
  final bool withSwitch;

  /// Settings: off-grid is chosen at "Heb je zonnepanelen?"; here every
  /// battery field is open, without the explanation or a switch.
  final bool allDetails;
  const OffGridFields(
      {super.key,
      required this.value,
      required this.onChanged,
      this.showWarn = false,
      this.messagesOff = false,
      this.locked = false,
      this.withSwitch = true,
      this.allDetails = false});

  @override
  State<OffGridFields> createState() => _OffGridFieldsState();
}

class _OffGridFieldsState extends State<OffGridFields> {
  /// The setup's one question. Its size starts empty with "Weet ik niet"
  /// chosen: a number already in the field reads as something the app
  /// knows about this battery.
  bool get _setup => !widget.withSwitch && !widget.allDetails;
  late final _kwh = TextEditingController(
      text: _setup &&
              (widget.value?.batteryKwh ?? OffGrid.defaultBatteryKwh) ==
                  OffGrid.defaultBatteryKwh
          ? ''
          : _fieldText(
              widget.value?.batteryKwh ?? OffGrid.defaultBatteryKwh));
  late final _base = TextEditingController(
      text: _fieldText(widget.value?.baseKwhPerDay ?? OffGrid.defaultBaseKwh));
  late final _inverter =
      TextEditingController(text: widget.value?.inverterW?.toString() ?? '');

  /// Numbers changed elsewhere (another answer undone, a file read in):
  /// the fields follow. What the user types stays: it reads as the value.
  @override
  void didUpdateWidget(OffGridFields old) {
    super.didUpdateWidget(old);
    final og = widget.value, was = old.value;
    if (og == null || identical(og, was)) return;
    if (og.batteryKwh != was?.batteryKwh &&
        parseOffGridNumber(_kwh.text) != og.batteryKwh &&
        !(_setup &&
            _kwh.text.trim().isEmpty &&
            og.batteryKwh == OffGrid.defaultBatteryKwh)) {
      _kwh.text = _fieldText(og.batteryKwh);
    }
    // The least the plan takes counts for a smaller number typed; that
    // number stays in the field with its error.
    final base = parseOffGridNumber(_base.text)
        ?.clamp(OffGrid.minBaseKwh, OffGrid.maxBaseKwh);
    if (og.baseKwhPerDay != was?.baseKwhPerDay && base != og.baseKwhPerDay) {
      _base.text = _fieldText(og.baseKwhPerDay);
    }
    if (og.inverterW != was?.inverterW &&
        int.tryParse(_inverter.text) != og.inverterW) {
      _inverter.text = og.inverterW?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _kwh.dispose();
    _base.dispose();
    _inverter.dispose();
    super.dispose();
  }

  OffGrid? get _og => widget.value;

  static String get _defaultSize =>
      '${S.decimalShort(OffGrid.defaultBatteryKwh)}\u00A0kWh';

  void _set(OffGrid og) => widget.onChanged(og);

  Future<void> _estimate() async {
    final kwh = await showDialog<double>(
        context: context,
        animationStyle: stillDialogStyle(context),
        builder: (_) => const _BaseEstimateDialog());
    if (kwh == null || !mounted || _og == null) return;
    // Verbeteringen I: the field shows what counts. An estimate above the
    // largest daily use the plan takes ([OffGrid.maxBaseKwh]) put the
    // estimate in the field while the plan used the maximum.
    final v = ((kwh * 10 - 1e-9).ceilToDouble() / 10)
        .clamp(OffGrid.minBaseKwh, OffGrid.maxBaseKwh)
        .toDouble();
    _base.text = _fieldText(v);
    setState(() {});
    _set(_og!.copyWith(baseKwhPerDay: v));
  }

  /// Kind, usable share, daily use and inverter.
  List<Widget> _details(OffGrid og, ThemeData theme, TextStyle? note,
          List<TextInputFormatter> decimal) =>
      [
          const SizedBox(height: 16),
          SectionHeading(child: Text(S.ogSoort, style: theme.textTheme.titleSmall)),
          const SizedBox(height: 8),
          SegmentedButton<BatteryChem>(
            key: const ValueKey('offgrid_soort'),
            // Animation round (implementer 4): no check mark pushed in, so
            // the label does not slide; the theme's edge and tint mark the
            // choice.
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                  value: BatteryChem.lithium, label: WholeWords(child: Text(S.ogLithium))),
              ButtonSegment(
                  value: BatteryChem.leadAcid, label: WholeWords(child: Text(S.ogLood))),
            ],
            selected: {og.chem},
            onSelectionChanged: (v) => _set(og.copyWith(
                chem: v.first, usablePct: v.first.defaultUsablePct)),
          ),
          const SizedBox(height: 12),
          Text(S.ogBruikbaar(og.usablePct)),
          // Group K (angle 102, gloves): − and + beside the slider.
          PlainSliders(
            child: SteppedSlider(
            id: 'offgrid_bruikbaar',
            value: og.usablePct.toDouble(),
            min: OffGrid.minUsablePct.toDouble(),
            max: OffGrid.maxUsablePct.toDouble(),
            divisions: (OffGrid.maxUsablePct - OffGrid.minUsablePct) ~/ 5,
            label: S.percent(og.usablePct),
            minusTip: '−${S.percent(5)}',
            plusTip: '+${S.percent(5)}',
            semanticFormatterCallback: (v) => S.percent(v.round()),
            onChanged: (v) => _set(og.copyWith(usablePct: v.round())),
          ),
          ),
          if (og.chem == BatteryChem.leadAcid)
            Text(S.ogBruikbaarUitleg, style: note),
          // Spacing standard (21 Nov 2026): 12 between fields.
          const SizedBox(height: 12),
          LabelAboveWhenLarge(
    label: S.ogVerbruik,
    builder: (labelText) => TextField(
            textInputAction: TextInputAction.done,
            // The number pad has no return key on iOS, and Flutter does not
            // close the keyboard on a tap beside a field on phones: do so here.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            key: const ValueKey('offgrid_verbruik'),
            controller: _base,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimal,
            decoration: InputDecoration(
              labelText: labelText,
              helperText: S.ogVerbruikUitleg,
              suffixText: 'kWh',
              errorText: _outOfRange(_base.text, OffGrid.minBaseKwh,
                  OffGrid.maxBaseKwh, 'kWh'),
            ),
            onChanged: (t) {
              setState(() {});
              final v = parseOffGridNumber(t);
              // Verbeteringen I: a number past the range says so under
              // the field and is not used (it was cut to 50 kWh without
              // a word, so the plan counted with another number).
              if (v == null || v > OffGrid.maxBaseKwh) return;
              _set(og.copyWith(
                  baseKwhPerDay:
                      v.clamp(OffGrid.minBaseKwh, OffGrid.maxBaseKwh)));
            },
          )),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: startEdgeLink(),
              key: const ValueKey('offgrid_schatten'),
              icon: const AppIcon(Icons.calculate_outlined),
              label: Text(S.ogSchatten),
              onPressed: _estimate,
            ),
          ),
          // R3-B (review 6, §9.4, E-42): the fixed use while away ("Ik
          // ben weg"); empty = a quarter of the fixed use.
          const SizedBox(height: 8),
          DetailNumberField(
            // The assumption follows the fixed use: a fresh helper line.
            key: const ValueKey('offgrid_weg'),
            label: S.ogWegVerbruik,
            helper: S.leegIsAanname(S.withKwh(trimmedDecimal(
                og.baseKwhPerDay * OffGrid.awayBaseShare))),
            suffix: 'kWh',
            value: og.awayBaseKwh,
            min: OffGrid.minBaseKwh,
            max: OffGrid.maxBaseKwh,
            onChanged: (v) => _set(v == null
                ? og.copyWith(clearAwayBase: true)
                : og.copyWith(awayBaseKwh: v)),
          ),
          // Spacing standard (21 Nov 2026): 12 between fields.
          const SizedBox(height: 12),
          LabelAboveWhenLarge(
    label: S.ogOmvormer,
    builder: (labelText) => WhileTyping(
        builder: (context, typing) => TextField(
            textInputAction: TextInputAction.done,
            // The number pad has no return key on iOS, and Flutter does not
            // close the keyboard on a tap beside a field on phones: do so here.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            key: const ValueKey('offgrid_omvormer'),
            controller: _inverter,
            keyboardType: TextInputType.number,
            inputFormatters: [
              latinDigitsFormatter,
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(
              labelText: labelText,
              helperText: S.ogOmvormerUitleg,
              suffixText: 'W',
              errorText: typing &&
                      (int.tryParse(_inverter.text) ?? OffGrid.minInverterW) <
                          OffGrid.minInverterW
                  ? null
                  : _outOfRange(
                  _inverter.text,
                  OffGrid.minInverterW.toDouble(),
                  OffGrid.maxInverterW.toDouble(),
                  'W'),
            ),
            onChanged: (t) {
              setState(() {});
              final w = int.tryParse(t);
              if (t.trim().isEmpty) {
                _set(og.copyWith(clearInverter: true));
              } else if (w != null &&
                  w >= OffGrid.minInverterW &&
                  w <= OffGrid.maxInverterW) {
                _set(og.copyWith(
                    inverterW: w.clamp(
                        OffGrid.minInverterW, OffGrid.maxInverterW)));
              }
            },
          ))),
      ];

  /// Verbeteringen I: "Kies een getal van 0,2 tot 1000 kWh." under a
  /// field whose number lies outside [min]..[max] (the number is then not
  /// used; before, a battery below the minimum was ignored without a word
  /// and a daily use above the maximum was cut to it). Null otherwise, also
  /// while the field is empty or holds no number yet.
  static String? _outOfRange(
      String text, double min, double max, String unit) {
    if (text.trim().isEmpty) return null;
    final v = parseOffGridNumber(text, whole: unit == 'W');
    if (v == null || (v >= min && v <= max)) return null;
    return S.detailBereik(DetailNumberField.boundText(min),
        DetailNumberField.boundText(max), unit);
  }

  /// [v] when it lies in [min]..[max], else null.
  static double? _inRange(double? v, double min, double max) =>
      v != null && v >= min && v <= max ? v : null;

  /// Core batch (P009-1): above [kAhCheckKwh] the number is probably the
  /// Ah from the battery's label: say what that is in kWh, at the
  /// system's voltage (12 V when not known). Null below it.
  String? _ahCheck(OffGrid og) {
    final v = parseOffGridNumber(_kwh.text);
    if (v == null || v <= kAhCheckKwh) return null;
    String kwh(int volt) => S.decimalShort(v * volt / 1000, digits: 1);
    final volt = og.systemVolt;
    // Fixer 43 (r117): without a known voltage, never assume 12 V (a
    // 48 V battery would count four times too small): give all three.
    if (volt == null) {
      return S.ogBatterijCheckAlle(
          S.decimalShort(v, digits: 0), kwh(12), kwh(24), kwh(48));
    }
    return S.ogBatterijCheck(S.decimalShort(v, digits: 0), volt, kwh(volt));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final og = _og;
    final note = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final decimal = [
      latinDigitsFormatter,
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];
    return CalmColumn(
      children: [
        if (widget.allDetails)
          const SizedBox.shrink()
        else if (!widget.withSwitch)
          Text('${S.ogVraagUitleg}${S.zinTussen}${S.ogOnderweg}', style: note)
        else
        SunSwitchTile(
          key: const ValueKey('offgrid_aan'),
          contentPadding: EdgeInsets.zero,
          title: Text(S.ogVraag),
          subtitle: Text('${S.ogVraagUitleg}${S.zinTussen}${S.ogOnderweg}'),
          value: og != null,
          // Group S (round 4): a number the field marks as outside its
          // range is not used here either (it was cut to the range
          // without a word, as typing it would not do).
          onChanged: (v) => widget.onChanged(v
              ? OffGrid(
                  batteryKwh: _inRange(parseOffGridNumber(_kwh.text),
                          OffGrid.minBatteryKwh, OffGrid.maxBatteryKwh) ??
                      OffGrid.defaultBatteryKwh,
                  baseKwhPerDay: _inRange(parseOffGridNumber(_base.text),
                          OffGrid.minBaseKwh, OffGrid.maxBaseKwh) ??
                      OffGrid.defaultBaseKwh,
                  inverterW: _inRange(
                          parseOffGridNumber(_inverter.text, whole: true),
                          OffGrid.minInverterW.toDouble(),
                          OffGrid.maxInverterW.toDouble())
                      ?.round())
              : null),
        ),
        if (og != null) ...[
          // The setup: room for the field's label under the explanation.
          SizedBox(height: widget.withSwitch ? 8 : 16),
          LabelAboveWhenLarge(
    label: S.ogBatterijKwh,
    builder: (labelText) => TextField(
            textInputAction: TextInputAction.done,
            // The number pad has no return key on iOS, and Flutter does not
            // close the keyboard on a tap beside a field on phones: do so here.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            key: const ValueKey('offgrid_kwh'),
            controller: _kwh,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimal,
            decoration: InputDecoration(
              labelText: labelText,
              helperText: _ahCheck(og) ?? S.ogBatterijKwhHint,
              suffixText: 'kWh',
              // Past the range the Ah sum stays in view with the error.
              errorText: switch (_outOfRange(_kwh.text,
                  OffGrid.minBatteryKwh, OffGrid.maxBatteryKwh, 'kWh')) {
                final range? => [range, ?_ahCheck(og)].join(S.zinTussen),
                null => null,
              },
            ),
            onChanged: (t) {
              setState(() {});
              if (_setup && t.trim().isEmpty) {
                _set(og.copyWith(batteryKwh: OffGrid.defaultBatteryKwh));
                return;
              }
              final v = parseOffGridNumber(t);
              if (v == null ||
                  v < OffGrid.minBatteryKwh ||
                  v > OffGrid.maxBatteryKwh) {
                return;
              }
              _set(og.copyWith(
                  batteryKwh: v.clamp(
                      OffGrid.minBatteryKwh, OffGrid.maxBatteryKwh)));
            },
          )),
          if (_setup) ...[
            const SizedBox(height: 8),
            Center(
              child: ChoiceChip(
                key: const ValueKey('offgrid_weet_niet'),
                label: Text(S.tariefWeetNiet),
                avatar: ChoiceMark(selected: _kwh.text.trim().isEmpty),
                selected: _kwh.text.trim().isEmpty,
                onSelected: (_) {
                  setState(_kwh.clear);
                  _set(og.copyWith(batteryKwh: OffGrid.defaultBatteryKwh));
                },
              ),
            ),
            if (_kwh.text.trim().isEmpty) ...[
              const SizedBox(height: 8),
              Text(
                  // The amount reads left to right in Arabic and Hebrew.
                  S.panelenGeschat(Directionality.of(context) ==
                          TextDirection.rtl
                      ? '\u2066$_defaultSize\u2069'
                      : _defaultSize),
                  key: const ValueKey('offgrid_geschat_start'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium),
            ],
          ],
          // The setup: only the battery's size up front; the rest has a
          // default and sits under "Meer details", as the roof does
          // (design §0: few questions at the start).
          if (widget.withSwitch || widget.allDetails)
            ..._details(og, theme, note, decimal)
          else
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: FoldInView(
              builder: (opened) => ExpansionTile(
                onExpansionChanged: opened,
                key: const ValueKey('offgrid_details'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                title: Text(S.meerDetails, style: theme.textTheme.titleSmall),
                subtitle: Text(
                    '${og.chem == BatteryChem.lithium ? S.ogLithium : S.ogLood} · ${S.percent(og.usablePct)} · ${S.ogPerDag(S.decimalShort(og.baseKwhPerDay))}'),
                children: _details(og, theme, note, decimal),
              )),
            ),
          if (widget.showWarn) ...[
            const SizedBox(height: 8),
            SunSwitchTile(
              key: const ValueKey('offgrid_waarschuw'),
              contentPadding: EdgeInsets.zero,
              title: Text(S.ogWaarschuw),
              subtitle: widget.messagesOff
                  ? Text(S.ogWaarschuwAlsMeldingenAan)
                  : widget.locked
                      ? Text(
                          '${S.meldingenVolledig} (${S.volledigTitel})')
                      : null,
              value: og.warnEvening,
              onChanged: widget.messagesOff || widget.locked
                  ? null
                  : (v) => _set(og.copyWith(warnEvening: v)),
            ),
          ],
        ],
      ],
    );
  }
}

/// "Help me schatten": the fridge's kWh per year (energy label) and up to
/// three other things as watts × hours a day.
class _BaseEstimateDialog extends StatefulWidget {
  const _BaseEstimateDialog();

  @override
  State<_BaseEstimateDialog> createState() => _BaseEstimateDialogState();
}

class _BaseEstimateDialogState extends State<_BaseEstimateDialog> {
  final _fridge = TextEditingController();
  final _watts = List.generate(3, (_) => TextEditingController());
  final _hours = List.generate(3, (_) => TextEditingController());

  @override
  void dispose() {
    for (final c in [_fridge, ..._watts, ..._hours]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _kwh {
    // Fixer 42 (r110/r116): the energy label's kWh per year, as Wh a day.
    var wh = (parseOffGridNumber(_fridge.text, whole: true) ?? 0) * 1000 / 365;
    for (var i = 0; i < 3; i++) {
      final w = parseOffGridNumber(_watts[i].text, whole: true) ?? 0;
      final h = (parseOffGridNumber(_hours[i].text) ?? 0).clamp(0.0, 24.0);
      wh += w * h;
    }
    return wh / 1000;
  }

  @override
  Widget build(BuildContext context) {
    final digits = [
      latinDigitsFormatter,
      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
    ];
    // GROUP-Y (angles 243–244): seven numbers in a row: the key on the
    // keyboard goes to the next one, and closes it after the last.
    Widget field(TextEditingController c, String label, Key key) => TextField(
          // The number pad has no return key on iOS, and Flutter does not
          // close the keyboard on a tap beside a field on phones: do so here.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          key: key,
          controller: c,
          textInputAction: identical(c, _hours.last)
              ? TextInputAction.done
              : TextInputAction.next,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: digits,
          decoration: InputDecoration(
              labelText: label,
              // Group S (round 4): more than 24 hours a day counts as 24;
              // say so instead of changing the sum without a word.
              errorText: _hours.contains(c) &&
                      (parseOffGridNumber(c.text) ?? 0) > 24
                  ? S.detailBereik('0', '24', S.uurEenheid)
                  : null),
          onChanged: (_) => setState(() {}),
        );
    final kwh = _kwh;
    final stacked = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(10) > 13;
    return AlertDialog(
      title: WholeWords(child: Text(S.ogSchatten)),
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          field(_fridge, S.ogKoelkastJaar, const ValueKey('schat_koelkast')),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: 12),
            Text(S.ogApparaat(i + 1),
                style: Theme.of(context).textTheme.titleSmall),
            // Side by side; under each other in a narrow dialog or with
            // large text, so a long label ("Tuntia päivässä") is not cut.
            // (No LayoutBuilder: the dialog measures its content.)
            if (stacked) ...[
              field(_watts[i], S.ogWatt, ValueKey('schat_w$i')),
              const SizedBox(height: 8),
              field(_hours[i], S.ogUren, ValueKey('schat_h$i')),
            ] else
              Row(children: [
                Expanded(
                    child: field(_watts[i], S.ogWatt, ValueKey('schat_w$i'))),
                const SizedBox(width: 12),
                Expanded(
                    child: field(_hours[i], S.ogUren, ValueKey('schat_h$i'))),
              ]),
          ],
          const SizedBox(height: 16),
          // Update 1 (u1money, low of dim 28): the figure Save puts in
          // the field (rounded up to 0,1: the careful side).
          Text(S.ogSchatting(S.decimal((kwh * 10 - 1e-9).ceilToDouble() / 10)),
              key: const ValueKey('schat_totaal'),
              style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.annuleren)),
        FilledButton(
            key: const ValueKey('schat_opslaan'),
            onPressed: kwh > 0 ? () => Navigator.pop(context, kwh) : null,
            child: Text(S.opslaan)),
      ],
    );
  }
}
