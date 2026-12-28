// EIGEN-PRIJS (21 December 2026): "Je eigen stroomprijs".
//  * UURPRIJS THUIS (27 December 2026): a linked box at home that knows
//    the prices (evcc, an AMS reader): one switch, off until the user
//    turns it on (home_price_section.dart, data/home_prices.dart).
//  * Test builds only ([tibberOn]): log in with your own Tibber account;
//    the plan then uses your own price per quarter hour, all in
//    (data/tibber_prices.dart). From Tibber straight to this phone.
// No server of ours in either.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../config.dart' show kTibberRedirectUri, tibberOn;
import '../core/place_clock.dart';
import '../data/day_prices.dart' show offersDynamicPrices;
import '../data/own_price.dart';
import '../data/settings.dart';
import '../data/tibber_prices.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'home_price_section.dart';
import 'modal_motion.dart';
import 'open_link.dart';
import 'own_price_text.dart';
import 'whole_words.dart';

/// The words for a failed login ([TibberException.fault]): a wrong
/// address, a "no" at Tibber and no answer each in their own words;
/// anything else "log in again".
String tibberFaultText(Object e) => switch (e) {
      TibberException(fault: TibberFault.notOurAddress) =>
        S.eigenPrijsVerkeerdAdres,
      TibberException(fault: TibberFault.denied) => S.eigenPrijsGeweigerd,
      TibberException(fault: TibberFault.unreachable) =>
        S.eigenPrijsNietBereikbaar,
      TibberException(fault: TibberFault.noHome) => S.eigenPrijsGeenHuis,
      _ => S.eigenPrijsFout,
    };

/// What the kept prices say, under "Gekoppeld": how far they go, none
/// yet, or that their currency is not one the app can use here. [nowUtc]
/// for "vandaag" and "morgen".
String tibberStatusText(OwnPriceKept st, Settings s, DateTime nowUtc) {
  final cur = st.currency;
  if (cur != null && !kOwnPriceScale.containsKey(cur)) {
    return S.eigenPrijsMuntNiet(cur);
  }
  if (cur != null && s.currency != null && cur != s.currency) {
    return S.eigenPrijsMuntAnders(cur, s.currency!);
  }
  final until = st.untilUtc;
  if (until == null || !until.isAfter(nowUtc)) return S.eigenPrijsGeenPrijzen;
  return ownPriceKnownText(until, nowUtc);
}

/// The subtitle of "Je eigen stroomprijs" in Settings: the source, or
/// "log in again" when Tibber no longer takes the login.
class TibberSourceText extends StatefulWidget {
  const TibberSourceText({super.key, required this.settings});
  final Settings settings;

  @override
  State<TibberSourceText> createState() => _TibberSourceTextState();
}

class _TibberSourceTextState extends State<TibberSourceText> {
  bool _again = false;

  @override
  void initState() {
    super.initState();
    tibberLoginNeeded().then((v) {
      if (mounted && v) setState(() => _again = true);
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) => Text(
      _again ? S.eigenPrijsOpnieuw : S.eigenPrijsBron,
      key: const ValueKey('eigen_prijs_bron'));
}

/// The way to "Je eigen stroomprijs", in Settings and under the linked
/// devices: with whose price the plan uses, or could use.
class OwnPriceTile extends StatelessWidget {
  const OwnPriceTile(
      {super.key,
      required this.settings,
      required this.save,
      this.padding,
      this.onBack});
  final Settings settings;
  final Future<void> Function() save;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final on = ownPriceSourceOf(settings);
    final boxes = homePriceSources(settings);
    return ListTile(
      contentPadding: padding,
      leading: const AppIcon(Icons.bolt),
      title: Text(S.eigenPrijsTitel),
      // When Tibber no longer takes the login: "log in again".
      subtitle: on == OwnPriceSource.tibber
          ? TibberSourceText(settings: settings)
          : Text(on != null
              ? ownPriceSourceText(on)
              : boxes.isNotEmpty
                  ? S.thuisPrijsNiet(ownPriceBoxName(boxes.first))
                  : S.eigenPrijsNiet),
      trailing: const AppIcon(Icons.chevron_right),
      onTap: () async {
        await Navigator.of(context).push<void>(MaterialPageRoute(
            builder: (_) => OwnPriceScreen(settings: settings, save: save)));
        onBack?.call();
      },
    );
  }
}

/// On Today, when the plan uses the own Tibber price, today has none, and
/// Tibber no longer takes the login: one line that opens "Je eigen
/// stroomprijs". Nothing otherwise.
class TibberLoginLine extends StatefulWidget {
  const TibberLoginLine(
      {super.key, required this.settings, required this.onBack});
  final Settings settings;

  /// After "Je eigen stroomprijs" closed (a new login: a new plan).
  final VoidCallback onBack;

  @override
  State<TibberLoginLine> createState() => _TibberLoginLineState();
}

class _TibberLoginLineState extends State<TibberLoginLine> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    tibberLoginNeeded().then((v) {
      if (mounted && v) setState(() => _show = true);
    }, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_show || !tibberActive(widget.settings)) {
      return const SizedBox.shrink();
    }
    return Card(
      key: const ValueKey('eigen_prijs_opnieuw_vandaag'),
      child: ListTile(
        leading: const AppIcon(Icons.bolt),
        title: Text(S.eigenPrijsOpnieuw),
        trailing: const AppIcon(Icons.chevron_right),
        onTap: () async {
          final s = widget.settings;
          await Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => OwnPriceScreen(settings: s, save: s.save)));
          if (!mounted) return;
          final again = await tibberLoginNeeded().catchError((Object _) => true);
          if (!mounted) return;
          setState(() => _show = again);
          widget.onBack();
        },
      ),
    );
  }
}

class OwnPriceScreen extends StatefulWidget {
  final Settings settings;
  final Future<void> Function() save;
  const OwnPriceScreen(
      {super.key, required this.settings, required this.save});

  @override
  State<OwnPriceScreen> createState() => _OwnPriceScreenState();
}

class _OwnPriceScreenState extends State<OwnPriceScreen> {
  final _pasted = TextEditingController();

  /// The login under way (memory only: the PKCE verifier never leaves it).
  TibberLogin? _login;
  List<TibberHome>? _homes;
  bool _busy = false;
  bool _why = false;
  String? _fault;
  bool _loginNeeded = false;

  /// How far the kept prices go, or their currency (under "Gekoppeld").
  String? _status;

  Settings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    if (s.tibberHomeId != null) {
      tibberLoginNeeded().then((v) {
        if (mounted) setState(() => _loginNeeded = v);
      }, onError: (Object _) {});
      unawaited(_readStatus());
    }
  }

  @override
  void dispose() {
    _pasted.dispose();
    super.dispose();
  }

  Future<void> _readStatus() async {
    try {
      final st = await tibberKeptStatus(s);
      if (mounted) setState(() => _status = tibberStatusText(st, s, utcNow()));
    } catch (_) {
      // Nothing kept to say.
    }
  }

  Future<void> _start() async {
    try {
      final login = await tibberStartLogin();
      if (!mounted) return;
      setState(() {
        _login = login;
        _fault = null;
        _homes = null;
      });
      await openOrCopy(context, login.url.toString());
    } catch (e) {
      // The phone's own cryptography, or the browser: never a secret.
      await logError('tibber.start', e, typeOnly: true);
      if (mounted) setState(() => _fault = S.eigenPrijsFout);
    }
  }

  /// "Plakken": the address from the clipboard; tried at once when it is
  /// the address Tibber sends the browser back to.
  Future<void> _paste() async {
    // Verbeteringen I: a clipboard the phone does not let us read is no
    // crash; the field can still be filled by hand.
    ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (e) {
      await logError('tibber.paste', e, typeOnly: true);
      return;
    }
    final text = data?.text?.trim();
    if (text == null || text.isEmpty || !mounted) return;
    setState(() => _pasted.text = text);
    if (text.startsWith(kTibberRedirectUri)) await _finish();
  }

  Future<void> _finish() async {
    final login = _login;
    if (login == null || _busy) return;
    setState(() {
      _busy = true;
      _fault = null;
    });
    try {
      final code = tibberCodeFrom(_pasted.text, login);
      await tibberFinishLogin(login, code);
      final homes = await tibberHomes();
      if (!mounted) return;
      if (homes.isEmpty) {
        setState(() => _fault = S.eigenPrijsGeenHuis);
      } else if (homes.length == 1) {
        await _choose(homes.single.id);
      } else {
        setState(() => _homes = homes);
      }
    } catch (e) {
      await logError('tibber.login', e, typeOnly: true);
      // The login stays: the same address can be tried again after a
      // wrong paste or no answer.
      if (mounted) setState(() => _fault = tibberFaultText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Verbeteringen I: one choice at a time (a second tap on a home in the
  /// list stored twice and fetched twice); a fetch that fails leaves the
  /// link stored, as the status line then says no prices yet.
  bool _choosing = false;

  Future<void> _choose(String id) async {
    if (_choosing) return;
    _choosing = true;
    try {
      await _chooseNow(id);
    } catch (e) {
      await logError('tibber.choose', e, typeOnly: true);
    } finally {
      _choosing = false;
    }
  }

  Future<void> _chooseNow(String id) async {
    setState(() {
      s.tibberHomeId = id;
      s.homePriceFrom = null;
      if (s.offGrid == null && offersDynamicPrices(s)) {
        s.dynamicContract = true;
      }
      _login = null;
      _homes = null;
      _loginNeeded = false;
      _pasted.clear();
    });
    await widget.save();
    await tibberRefreshPrices(s, force: true);
    await _readStatus();
  }

  Future<void> _unlink() async {
    final go = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        scrollable: true,
        key: const ValueKey('eigen_prijs_ontkoppel_vraag'),
        title: WholeWords(child: Text(S.eigenPrijsOntkoppelTitel)),
        content: Text(S.eigenPrijsOntkoppelVraag),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(S.nietNu),
          ),
          FilledButton(
            key: const ValueKey('eigen_prijs_ontkoppel_ja'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.eigenPrijsOntkoppel),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    // Verbeteringen I: the phone's secure storage can refuse the change;
    // then the link stays and the screen says so, instead of a tap that
    // seems to do nothing.
    try {
      await tibberUnlink();
    } catch (e) {
      await logError('tibber.unlink', e, typeOnly: true);
      if (mounted) setState(() => _fault = S.iOntkoppelenMislukt);
      return;
    }
    if (!mounted) return;
    setState(() {
      s.tibberHomeId = null;
      if (!offersDynamicPrices(s)) s.dynamicContract = false;
      _loginNeeded = false;
      _status = null;
      _fault = null;
    });
    await widget.save();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.eigenPrijsTitel))),
      body: ContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            for (final o in homePriceSources(s))
              HomePriceSection(
                  key: ValueKey('thuis_prijs_${o.name}'),
                  source: o,
                  settings: s,
                  save: widget.save,
                  onChanged: () => setState(() {})),
            // Tibber: only in a build that has it.
            if (tibberOn) ..._tibber(theme),
          ],
        ),
      ),
    );
  }

  List<Widget> _tibber(ThemeData theme) {
    final linked = s.tibberHomeId != null;
    final homes = _homes;
    return [
      Text(S.eigenPrijsUitleg, style: theme.textTheme.bodyMedium),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          expanded: _why,
          child: TextButton(
            key: const ValueKey('eigen_prijs_waarom'),
            onPressed: () => setState(() => _why = !_why),
            child: Text(S.eigenPrijsWaarom),
          ),
        ),
      ),
      if (_why)
        Text(S.eigenPrijsWaaromTekst,
            key: const ValueKey('eigen_prijs_waarom_tekst'),
            style: theme.textTheme.bodyMedium),
      const SizedBox(height: 16),
      if (linked && !_loginNeeded) ...[
        Semantics(
          liveRegion: true,
          child: Text(S.eigenPrijsGekoppeld,
              key: const ValueKey('eigen_prijs_gekoppeld'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
        const SizedBox(height: 4),
        Text(S.eigenPrijsBron, style: theme.textTheme.bodySmall),
        if (_status case final st?) ...[
          const SizedBox(height: 4),
          Text(st,
              key: const ValueKey('eigen_prijs_status'),
              style: theme.textTheme.bodyMedium),
        ],
      ],
      if (linked && _loginNeeded)
        Text(S.eigenPrijsOpnieuw,
            key: const ValueKey('eigen_prijs_opnieuw'),
            style: theme.textTheme.bodyMedium),
      if (!linked || _loginNeeded) ...[
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('eigen_prijs_inloggen'),
          onPressed: _busy ? null : _start,
          child: Text(S.eigenPrijsInloggen),
        ),
      ],
      if (_login != null && homes == null) ...[
        const SizedBox(height: 16),
        Text(S.eigenPrijsPlakUitleg, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('eigen_prijs_adres'),
          controller: _pasted,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          onTapOutside: (_) =>
              FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
            labelText: S.eigenPrijsPlakVeld,
            suffixIcon: IconButton(
              key: const ValueKey('eigen_prijs_plak'),
              tooltip: S.eigenPrijsPlakken,
              icon: const AppIcon(Icons.content_paste),
              onPressed: _busy ? null : () => unawaited(_paste()),
            ),
          ),
          onSubmitted: (_) => _finish(),
        ),
        const SizedBox(height: 8),
        FilledButton(
          key: const ValueKey('eigen_prijs_koppel'),
          onPressed: _busy ? null : _finish,
          child: Text(S.eigenPrijsKoppel),
        ),
      ],
      if (homes != null) ...[
        const SizedBox(height: 16),
        Text(S.eigenPrijsKiesHuis, style: theme.textTheme.titleSmall),
        for (final h in homes)
          ListTile(
            key: ValueKey('eigen_prijs_huis_${h.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(h.name.isEmpty ? h.id : h.name),
            onTap: _busy ? null : () => _choose(h.id),
          ),
      ],
      if (_fault != null) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(_fault!,
              key: const ValueKey('eigen_prijs_fout'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.error)),
        ),
      ],
      if (linked) ...[
        const SizedBox(height: 24),
        OutlinedButton(
          key: const ValueKey('eigen_prijs_ontkoppel'),
          onPressed: _busy ? null : _unlink,
          child: Text(S.eigenPrijsOntkoppel),
        ),
      ],
    ];
  }
}
