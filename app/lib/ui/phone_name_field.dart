import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../sync/phone_name.dart';
import 'loaded_once.dart';
import 'setup_fields.dart' show LabelAboveWhenLarge;
import 'whole_words.dart';

/// Review 6, §13.4 (R3-F): "Gekoppeld met: Anna, Piet" when every other
/// phone in use gave itself a name, else [fallback] ("Gekoppeld met 2
/// andere telefoons"). Read again whenever [stamp] changes (a sync).
class LinkedTitle extends StatelessWidget {
  final int others;
  final String fallback;
  final Object? stamp;
  final TextStyle? style;
  const LinkedTitle(
      {super.key,
      required this.others,
      required this.fallback,
      this.stamp,
      this.style});

  // Group AG (round 6): read once per [stamp] ([LoadedOnce]), not at
  // every rebuild of the household screen.
  @override
  Widget build(BuildContext context) => LoadedOnce<List<String>>(
      key: ValueKey('gekoppeld_met_$stamp'),
      load: PhoneNames.others,
      builder: (context, snap) {
        final names = snap.data ?? const <String>[];
        return WholeWords(child: Text(
            others > 0 && names.length == others
                ? S.huisGekoppeldMet(names.map(PhoneNames.display).join(S.listSeparator))
                : fallback,
            style: style));
      });
}

/// "Hoe heet deze telefoon?": the name the housemates see for this
/// phone. Kept when the field is left or "done" is tapped; [onSaved] is
/// then called when it changed (the screen syncs).
class PhoneNameField extends StatefulWidget {
  final VoidCallback? onSaved;
  const PhoneNameField({super.key, this.onSaved});

  @override
  State<PhoneNameField> createState() => _PhoneNameFieldState();
}

class _PhoneNameFieldState extends State<PhoneNameField> {
  final _name = TextEditingController();
  final _focus = FocusNode();
  String _stored = '';

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _save();
    });
    PhoneNames.own().then((n) {
      if (!mounted) return;
      _stored = n;
      if (_name.text.isEmpty) _name.text = n;
    });
  }

  Future<void> _save({bool tell = true}) async {
    final n = PhoneNames.clean(_name.text);
    // Group H (round 2): the field shows the name as it is kept and as
    // the housemates see it (spaces at the edges, a line break or a
    // hidden sign taken out), not what was typed.
    if (tell && _name.text != n) _name.text = n;
    if (n == _stored) return;
    _stored = n;
    await PhoneNames.setOwn(n);
    if (tell && mounted) widget.onSaved?.call();
  }

  @override
  void dispose() {
    // Left with the back button while typing: still kept.
    unawaited(_save(tell: false));
    _name.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LabelAboveWhenLarge(
    label: S.huisTelefoonNaam,
    builder: (labelText) => TextField(
        key: const ValueKey('telefoon_naam'),
        controller: _name,
        focusNode: _focus,
        maxLength: PhoneNames.maxLength,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: labelText,
          helperText: S.huisTelefoonNaamUitleg,
          counterText: '',
        ),
        onSubmitted: (_) => _save(),
      ));
}
