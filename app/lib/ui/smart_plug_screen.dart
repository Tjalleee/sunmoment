// Afgewezen-C ([kSmartPlugSwitch], off): a Shelly plug's address per
// appliance, on this phone only. Never for an appliance that needs
// someone home (the dryer).
library;

import 'dart:async' show unawaited;

import 'package:flutter/material.dart';

import '../core/day_plan.dart' show Appliance;
import '../devices/lan_input.dart' show normalizeLanInput;
import '../devices/smart_plug.dart';
import '../l10n/strings.dart';
import 'content_width.dart';
import 'whole_words.dart';

class SmartPlugScreen extends StatefulWidget {
  const SmartPlugScreen({super.key, required this.appliances});

  /// The chosen appliances; those that need someone home are left out.
  final List<Appliance> appliances;

  @override
  State<SmartPlugScreen> createState() => _SmartPlugScreenState();
}

class _SmartPlugScreenState extends State<SmartPlugScreen> {
  final _fields = <String, TextEditingController>{};
  final _wrong = <String>{};

  /// Stekker-simulatie (23 Dec 2026): the plug's own password per
  /// appliance, as kept in the secure store ([SmartPlugs.password]).
  final _passwords = <String, TextEditingController>{};
  final _keptPasswords = <String, String>{};

  @override
  void initState() {
    super.initState();
    SmartPlugs.load().then((_) async {
      if (!mounted) return;
      setState(() {
        for (final MapEntry(:key, :value) in SmartPlugs.hosts.value.entries) {
          _fields[key]?.text = value;
        }
      });
      // The passwords after the addresses: a secure store that is slow
      // to answer never holds the addresses back.
      final kept = <String, String>{};
      for (final id in SmartPlugs.hosts.value.keys) {
        final p = await SmartPlugs.password(id);
        if (p != null) kept[id] = p;
      }
      if (!mounted) return;
      setState(() {
        _keptPasswords.addAll(kept);
        for (final MapEntry(:key, :value) in kept.entries) {
          final c = _passwords[key];
          if (c != null && c.text.isEmpty) c.text = value;
        }
      });
    });
  }

  @override
  void dispose() {
    // Group S (round 4): an address typed and left with the back button
    // (no "Gereed", no tap beside the field) was lost; it is saved as
    // those would (an address outside the home is still not kept).
    for (final MapEntry(key: id, value: c) in _fields.entries) {
      if (normalizeLanInput(c.text).$1.trim() !=
          (SmartPlugs.hosts.value[id] ?? '')) {
        unawaited(SmartPlugs.set(id, c.text));
      }
    }
    for (final MapEntry(key: id, value: c) in _passwords.entries) {
      if (c.text != (_keptPasswords[id] ?? '')) {
        unawaited(SmartPlugs.setPassword(id, c.text));
      }
    }
    for (final c in [..._fields.values, ..._passwords.values]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allowed =
        widget.appliances.where(smartPlugAllowedFor).toList();
    // Verbeteringen G (G10): the app's own app bar and width (large text,
    // tablets), and room for the phone's bottom edge.
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.stekkerTitel))),
      body: ContentWidth(
        child: ListView(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          WholeWords(child: Text(S.stekkerUitleg, style: theme.textTheme.bodyLarge)),
          const SizedBox(height: 16),
          for (final a in allowed) ...[
            TextField(
              key: ValueKey('stekker_${a.id}'),
              controller: _fields.putIfAbsent(a.id,
                  () => TextEditingController(text: SmartPlugs.hosts.value[a.id])),
              keyboardType: TextInputType.url,
              autocorrect: false,
              // G10: an address: no word suggestions, "done" on the key.
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: S.stekkerAdres(S.applianceName(a.id)),
                hintText: '192.168.1.40',
                errorText: _wrong.contains(a.id) ? S.koppelGeenThuisAdres : null,
              ),
              onSubmitted: (v) => _save(a.id, v),
              onTapOutside: (_) {
                FocusManager.instance.primaryFocus?.unfocus();
                _save(a.id, _fields[a.id]!.text);
              },
            ),
            const SizedBox(height: 8),
            // Stekker-simulatie: only for a plug with a login set in
            // Shelly's app; kept in the phone's secure store, never shown.
            TextField(
              key: ValueKey('stekker_wachtwoord_${a.id}'),
              controller: _passwords.putIfAbsent(a.id,
                  () => TextEditingController(text: _keptPasswords[a.id])),
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.visiblePassword,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(labelText: S.stekkerWachtwoord),
              onSubmitted: (v) => _savePassword(a.id, v),
              onTapOutside: (_) {
                FocusManager.instance.primaryFocus?.unfocus();
                _savePassword(a.id, _passwords[a.id]!.text);
              },
            ),
            const SizedBox(height: 16),
          ],
        ],
        ),
      ),
    );
  }

  Future<void> _savePassword(String id, String v) async {
    if (v == (_keptPasswords[id] ?? '')) return;
    if (await SmartPlugs.setPassword(id, v)) {
      if (v.isEmpty) {
        _keptPasswords.remove(id);
      } else {
        _keptPasswords[id] = v;
      }
    }
  }

  Future<void> _save(String id, String v) async {
    final ok = await SmartPlugs.set(id, v);
    if (!mounted) return;
    setState(() {
      if (ok) {
        _wrong.remove(id);
        // Verbeteringen G (G8): the address as stored ("http://…/" typed).
        final stored = SmartPlugs.hosts.value[id] ?? '';
        final c = _fields[id];
        if (c != null && c.text != stored) c.text = stored;
        // No plug, no password ([SmartPlugs.set] removed it).
        if (stored.isEmpty) {
          _keptPasswords.remove(id);
          _passwords[id]?.clear();
        }
      } else {
        _wrong.add(id);
      }
    });
  }
}
