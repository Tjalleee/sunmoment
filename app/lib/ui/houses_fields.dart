import 'package:flutter/material.dart';

import '../config.dart';
import '../data/measure_log.dart';
import '../data/profiles.dart';
import '../devices/smart_plug.dart' show SmartPlugs, smartPlugAvailable;
import '../l10n/strings.dart';
import '../feedback/error_log.dart';
import 'adaptive.dart';
import 'announce.dart';
import 'icon_scale.dart';
import 'sky_art.dart';
import 'app_icon.dart';
import 'modal_motion.dart';
import 'setup_fields.dart' show LabelAboveWhenLarge;
import 'whole_words.dart';

/// The name of [h] as shown: a house rebuilt without its name (review
/// 17.1.2, a list that could not be read) shows the default name with its
/// number.
String houseName(House h) =>
    h.name.isNotEmpty ? h.name : '${S.huisNaamThuis} ${h.id}';

/// Review 17.1.1: switching or adding did not work; the user stays in
/// the house in use, and hears so.
Future<void> _sayNotSwitched(
    ScaffoldMessengerState messenger, Houses hs, bool rtl) async {
  final now = hs.active;
  showSaidBar(
      messenger,
      S.huisWisselMislukt(isolateOwnName(
          now == null ? S.huisNaamThuis : houseName(now),
          rtl: rtl)),
      duration: const Duration(seconds: 10));
}

/// r4-p (review 4, #54): the houses in Settings. With one house only the
/// tile "Een tweede huis toevoegen" (in the move group, no clutter); with
/// more, the group "Huizen" with this list.
///
/// [beforeSwitch] saves what the screen holds; [onSwitched] starts the
/// app over (the restart path of a file read in).
class HousesFields extends StatefulWidget {
  final Houses houses;
  final Future<void> Function() beforeSwitch;
  final Future<void> Function() onSwitched;
  final ValueChanged<Houses> onChanged;
  const HousesFields(
      {super.key,
      required this.houses,
      required this.beforeSwitch,
      required this.onSwitched,
      required this.onChanged});

  @override
  State<HousesFields> createState() => _HousesFieldsState();
}

class _HousesFieldsState extends State<HousesFields> {
  bool _busy = false;

  Future<void> _switch(House h) async {
    final ok = await askConfirm(context,
        title: houseName(h),
        body: S.huisWisselVraag(houseName(h)),
        no: S.annuleren,
        yes: S.huisWisselen,
        yesKey: const ValueKey('huis_wissel_ok'));
    if (!ok || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    setState(() => _busy = true);
    try {
      await widget.beforeSwitch();
      await MeasureLog.flush();
      await Houses.switchTo(h.id);
      await MeasureLog.reloadFromStore();
      // Review-N3188: the plugs belong to the house (data/profiles.dart).
      if (smartPlugAvailable) await SmartPlugs.load();
      await widget.onSwitched();
    } catch (e) {
      await logError('houses.switch', e, typeOnly: true);
      if (mounted) setState(() => _busy = false);
      await _sayNotSwitched(messenger, widget.houses, rtl);
    }
  }

  Future<void> _rename(House h) async {
    final name = await askHouseName(context,
        title: S.huisHernoemen, initial: h.name);
    if (name == null) return;
    await _change(() => Houses.rename(h.id, name));
  }

  Future<void> _remove(House h) async {
    // Review 5, §7 (r5-c): a loss, in the colour of a loss.
    final ok = await askConfirm(context,
        title: S.huisVerwijderen,
        body: S.huisVerwijderVraag(houseName(h)),
        no: S.annuleren,
        yes: S.huisVerwijderen,
        yesKey: const ValueKey('huis_weg_ok'),
        destructive: true);
    if (!ok) return;
    await _change(() => Houses.remove(h.id));
  }

  /// A new name or a removal that could not be kept (a full phone) is said;
  /// before, the list just stayed as it was.
  Future<void> _change(Future<Houses> Function() change) async {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final now = await change();
      if (mounted) widget.onChanged(now);
    } catch (e) {
      await logError('houses.change', e, typeOnly: true);
      if (messenger.mounted) showSaidBar(messenger, S.bewarenMislukt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hs = widget.houses;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final h in hs.list)
          ListTile(
            key: ValueKey('huis_${h.id}'),
            contentPadding: EdgeInsets.zero,
            leading: AppIcon(h.id == hs.activeId
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked),
            title: Text(houseName(h)),
            subtitle: h.id == hs.activeId ? Text(S.huisInGebruik) : null,
            enabled: !_busy,
            onTap: h.id == hs.activeId ? null : () => _switch(h),
            // 17.8.1 (u2a11y): a node of its own with one label per house,
            // with its name, so two houses do not sound the same. Not
            // [MenuNode]: that hides the tooltip, and this button has only
            // an icon, so the tooltip is its label.
            trailing: Semantics(
              container: true,
              child: PopupMenuButton<int>(
                key: ValueKey('huis_menu_${h.id}'),
                popUpAnimationStyle: stillMenuStyle(context),
                tooltip: S.huisOpties(isolateOwnName(houseName(h),
                    rtl: Directionality.of(context) == TextDirection.rtl)),
                enabled: !_busy,
                onSelected: (v) => v == 0 ? _rename(h) : _remove(h),
                itemBuilder: (_) => [
                  PopupMenuItem(value: 0, child: Text(S.huisHernoemen)),
                  if (h.id != hs.activeId)
                    PopupMenuItem(value: 1, child: Text(S.huisVerwijderen)),
                ],
              ),
            ),
          ),
        AddHouseTile(
            houses: hs,
            beforeSwitch: widget.beforeSwitch,
            onSwitched: widget.onSwitched),
        const SizedBox(height: 4),
        Text(S.huisAppBreed, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

/// "Een tweede huis toevoegen": names this house and the new one, then
/// the app starts over in the new house (a copy of these settings, no
/// logs).
class AddHouseTile extends StatefulWidget {
  final Houses houses;
  final Future<void> Function() beforeSwitch;
  final Future<void> Function() onSwitched;
  const AddHouseTile(
      {super.key,
      required this.houses,
      required this.beforeSwitch,
      required this.onSwitched});

  @override
  State<AddHouseTile> createState() => _AddHouseTileState();
}

class _AddHouseTileState extends State<AddHouseTile> {
  bool _busy = false;

  Future<void> _add() async {
    final hs = widget.houses;
    final names = await showDialog<(String, String)>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (_) => _AddHouseDialog(
          currentName: hs.active?.name.isNotEmpty == true
              ? hs.active!.name
              : S.huisNaamThuis,
          askCurrent: hs.active == null),
    );
    if (names == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    setState(() => _busy = true);
    try {
      await widget.beforeSwitch();
      await MeasureLog.flush();
      await Houses.addHouse(currentName: names.$1, newName: names.$2);
      await MeasureLog.reloadFromStore();
      await widget.onSwitched();
    } catch (e) {
      await logError('houses.add', e, typeOnly: true);
      if (mounted) setState(() => _busy = false);
      // The house in use may have got its name just now.
      var now = hs;
      try {
        now = await Houses.load();
      } catch (_) {}
      await _sayNotSwitched(messenger, now, rtl);
    }
  }

  @override
  Widget build(BuildContext context) => ListTile(
        key: const ValueKey('huis_toevoegen'),
        contentPadding: EdgeInsets.zero,
        leading: const AppIcon(Icons.add_home_outlined),
        // Review 5, §4.6 (r5-c): "Nog een huis" once there are two.
        title: Text(
            widget.houses.several ? S.huisToevoegenNog : S.huisToevoegen),
        subtitle: widget.houses.several ? null : Text(S.huisToevoegenUitleg),
        enabled: !_busy,
        onTap: _add,
      );
}

class _AddHouseDialog extends StatefulWidget {
  final String currentName;
  final bool askCurrent;
  const _AddHouseDialog({required this.currentName, required this.askCurrent});

  @override
  State<_AddHouseDialog> createState() => _AddHouseDialogState();
}

class _AddHouseDialogState extends State<_AddHouseDialog> {
  late final _current = TextEditingController(text: widget.currentName);
  final _new = TextEditingController(text: S.huisNaamVakantie);

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    super.dispose();
  }

  // Group S (round 4): a name as it is kept ([Houses.cleanName]): one of
  // only direction marks or other invisible characters is no name (it
  // let "Toevoegen" through and became an empty house name).
  bool get _ok =>
      (!widget.askCurrent || Houses.cleanName(_current.text).isNotEmpty) &&
      Houses.cleanName(_new.text).isNotEmpty;

  void _add() => Navigator.pop(context,
      (Houses.cleanName(_current.text), Houses.cleanName(_new.text)));

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: WholeWords(child: Text(S.huisToevoegen)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.askCurrent) ...[
              LabelAboveWhenLarge(
    label: S.huisNaamDit,
    builder: (labelText) => TextField(
                key: const ValueKey('huis_naam_dit'),
                controller: _current,
                maxLength: Houses.maxName,
                // GROUP-Y (angle 243): a name starts with a capital, and
                // the key goes to the next name.
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: labelText),
                onChanged: (_) => setState(() {}),
              )),
            ],
            LabelAboveWhenLarge(
    label: S.huisNaamNieuw,
    builder: (labelText) => TextField(
              key: const ValueKey('huis_naam_nieuw'),
              controller: _new,
              maxLength: Houses.maxName,
              textCapitalization: TextCapitalization.sentences,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              // Group S (round 4): the key on the keyboard adds, as the
              // button does, once both names are there.
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (_ok) _add();
              },
              decoration: InputDecoration(labelText: labelText),
              onChanged: (_) => setState(() {}),
            )),
            Text(S.huisNieuwStart,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(S.annuleren)),
          FilledButton(
              key: const ValueKey('huis_toevoegen_ok'),
              onPressed: _ok ? _add : null,
              child: Text(S.huisToevoegenKnop)),
        ],
      );
}

/// A house's name, or null when cancelled.
Future<String?> askHouseName(BuildContext context,
    {required String title, required String initial}) {
  final c = TextEditingController(text: initial);
  void save(BuildContext context) {
    // Group S (round 4): as it is kept ([Houses.cleanName]).
    final t = Houses.cleanName(c.text);
    if (t.isNotEmpty) Navigator.pop(context, t);
  }

  return showDialog<String>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (context) => AlertDialog(
      // With large text and the keyboard up the field stays reachable,
      // as in the other dialogs here.
      scrollable: true,
      title: WholeWords(child: Text(title)),
      content: TextField(
        key: const ValueKey('huis_naam'),
        controller: c,
        autofocus: true,
        maxLength: Houses.maxName,
        // GROUP-Y (angle 243): the key on the keyboard saves, as the
        // button does.
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => save(context),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.annuleren)),
        FilledButton(
            onPressed: () => save(context), child: Text(S.opslaan)),
      ],
    ),
  );
}

/// Review 5, §4.6 (r5-c): the title of Today. With more than one house
/// (and the houses on, [Houses.labelName]) the house in use follows the
/// app's name ("SunMoment · Vakantiehuis"); otherwise the app's name.
class HouseTitle extends StatefulWidget {
  const HouseTitle({super.key});

  @override
  State<HouseTitle> createState() => _HouseTitleState();
}

class _HouseTitleState extends State<HouseTitle> {
  String? _house;

  @override
  void initState() {
    super.initState();
    if (housesEnabled) {
      Houses.load().then((h) {
        if (mounted && h.labelName != null) {
          setState(() => _house = h.labelName);
        }
      }, onError: (Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final house = _house;
    // Tester kHouses, round 2 (30 Nov 2026): at 200 % text the house's
    // name was cut off ("SunMoment · Zuha…"), and the name is what tells
    // the houses apart. When "SunMoment · Thuis" does not fit on one line,
    // the house's name alone (a screen reader still hears both).
    final Widget title = house == null
        ? Text(S.appName, overflow: TextOverflow.ellipsis)
        : LayoutBuilder(builder: (context, box) {
            final full = S.titelMetHuis(S.appName, house);
            final painter = TextPainter(
                text: TextSpan(
                    text: full, style: DefaultTextStyle.of(context).style),
                textDirection: Directionality.of(context),
                // Review (4 Dec 2026): the locale picks the same fallback
                // font (ar/he/ja) as the Text shown, so the width agrees.
                locale: Localizations.maybeLocaleOf(context),
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: 1)
              ..layout();
            final fits = painter.width <= box.maxWidth;
            painter.dispose();
            return Text(fits ? full : house,
                key: const ValueKey('huis_titel'),
                overflow: TextOverflow.ellipsis,
                semanticsLabel: full);
          });
    // Aesthetic round (kNewLook, off for 1.0): the icon's horizon beside
    // the name.
    if (!newLookEnabled) return title;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      BrandMark(size: scaledIconSize(context, 28)),
      const SizedBox(width: 12),
      Flexible(child: title),
    ]);
  }
}
