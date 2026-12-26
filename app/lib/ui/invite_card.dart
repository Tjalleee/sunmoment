// SAFE-PAIR (19 December 2026): the screens of linking with an invite
// (lib/sync/invite.dart). On the linked phone: the code (10 minutes, once)
// with its QR, and the question "who asks, which number is on that
// phone?". On the new phone: the number to show, and waiting for the tap.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../config.dart' show siteHomeUrl, syncUrl;
import '../core/place_clock.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/household.dart';
import '../sync/invite.dart';
import '../sync/phone_name.dart';
import '../sync/sync.dart';
import 'announce.dart' show announce, showSaidBar;
import 'app_icon.dart';
import 'content_width.dart';
import 'icon_scale.dart';
import 'pair_qr.dart';
import 'theme.dart';

/// Tests: the sync server the invite screens use (the client:
/// [debugInviteClient] in lib/sync/invite.dart).
@visibleForTesting
String? debugInviteUrl;

String get inviteUrl => debugInviteUrl ?? syncUrl;

enum _HostStep {
  making,
  failed,
  open,
  request,
  sending,

  /// The household was sent: waiting until the new phone took it.
  handing,
  linked,
  ended
}

/// How many polls in a row without the server before a line says so.
const _offlineSaid = 3;

/// How many polls the host waits for the new phone to take the gift
/// (40 × [kInvitePoll]: two minutes).
const _handPolls = 40;

/// Group H (round 2): the screen with the invite was left (a back tap,
/// another screen) while the new phone was taking the household. Before,
/// leaving closed the invite at once and that phone, a moment from
/// linking, was told the code had ended. Now the invite stays for the
/// rest of the [polls] (of the two minutes) and is closed as soon as the
/// new phone took the household or said it could not.
/// Group H (round 2): what to say on the server's brake on new slots
/// (HTTP 429): the wait it named ([until], UTC, from its Retry-After) in
/// whole minutes rounded up, at least one; "in an hour" when it named
/// none.
String busyServerText(DateTime? until) {
  if (until == null) return S.hTeVaakGeprobeerd;
  final left = until.difference(utcNow());
  // Group AI (round 6): the wait it named is over (the screen still
  // showed "over 1 minuut" an hour later): say it can be tried now.
  if (left <= Duration.zero) return S.aiWachttijdVoorbij;
  final minutes = (left.inSeconds / 60).ceil().clamp(1, 60);
  return S.hTeVaakOver(minutes);
}

/// Group AG (round 6): whether the inviting phone asks the server for a
/// request in app state [state] (null: not known, as in tests): only
/// while the app is in front ([AppLifecycleState.resumed]) or inactive
/// for a moment (a dialog, the notification shade pulled down).
@visibleForTesting
bool inviteHostAwake(AppLifecycleState? state) =>
    state == null ||
    state == AppLifecycleState.resumed ||
    state == AppLifecycleState.inactive;

@visibleForTesting
Future<void> closeInviteWhenTaken(InviteHost host, InviteRequest r,
    {int polls = _handPolls, Duration every = kInvitePoll}) async {
  try {
    for (var i = 0; i < polls; i++) {
      final g = await host.giftState(r);
      if (g == GiftState.taken || g == GiftState.failed) break;
      await Future<void>.delayed(every);
    }
  } finally {
    await host.close();
  }
}

/// The linked phone's part: makes an invite and answers the phone that asks.
class InviteCard extends StatefulWidget {
  final Household household;

  /// A phone joined: the screen syncs and reloads.
  final VoidCallback onLinked;
  const InviteCard(
      {super.key, required this.household, required this.onLinked});

  @override
  State<InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<InviteCard> {
  _HostStep _step = _HostStep.making;
  InviteHost? _host;
  InviteRequest? _request;
  // Why it ended, read at build (a change of language shows).
  String Function()? _ended;
  Timer? _timer;
  bool _checking = false;

  /// Polls in a row that could not reach the server.
  int _offline = 0;

  /// Group H (round 2): the invite could not be made because of the
  /// server's brake on new slots (429), not for want of a connection.
  bool _busyServer = false;

  /// How many polls of [_handPolls] the hand-over used so far.
  int _handPolled = 0;

  @override
  void initState() {
    super.initState();
    _make();
  }

  @override
  void dispose() {
    _timer?.cancel();
    final h = _host, r = _request;
    if (h != null) {
      unawaited(_step == _HostStep.handing && r != null
          ? closeInviteWhenTaken(h, r, polls: _handPolls - _handPolled)
          : h.close());
    }
    super.dispose();
  }

  Future<void> _make() async {
    _timer?.cancel();
    final old = _host;
    _host = null;
    if (old != null) unawaited(old.close());
    setState(() {
      _step = _HostStep.making;
      _request = null;
      _ended = null;
      _offline = 0;
    });
    String name = '';
    try {
      name = await PhoneNames.own();
    } catch (_) {
      // No name: the other phone says "a phone".
    }
    final (host, busy) = await InviteHost.tryCreate(
        url: inviteUrl, name: name);
    if (!mounted) {
      if (host != null) unawaited(host.close());
      return;
    }
    setState(() {
      _host = host;
      _busyServer = busy;
      _step = host == null ? _HostStep.failed : _HostStep.open;
    });
    if (host != null) {
      _timer = Timer.periodic(kInvitePoll, (_) => _check());
    }
  }

  Future<void> _check() async {
    final host = _host;
    if (host == null || _checking) return;
    if (_step != _HostStep.open && _step != _HostStep.request) return;
    // Group AG (round 6): not while the app is in the background (the
    // code shared through another app, the phone locked): a request
    // waits for a tap here anyway, and the next tick after the return
    // looks at once. It asked the server every 3 s for up to 10 minutes
    // behind the screen. The hand-over (the new phone takes the
    // household) keeps going: that one has a deadline.
    if (!inviteHostAwake(WidgetsBinding.instance.lifecycleState)) return;
    _checking = true;
    try {
      final c = await host.check();
      if (!mounted || _host != host) return;
      _setOffline(c.state == HostState.offline);
      switch (c.state) {
        case HostState.waiting:
        case HostState.offline:
          break;
        case HostState.request:
          if (_request?.slot != c.request!.slot) {
            setState(() {
              _step = _HostStep.request;
              _request = c.request;
            });
            announce(context, _askText(c.request!));
          }
        case HostState.tooMany:
          _end(() => S.uitnodigingTeVeel);
        case HostState.expired:
          _end(() => S.uitnodigingVerlopen);
      }
    } finally {
      _checking = false;
    }
  }

  void _setOffline(bool offline) {
    final n = offline ? _offline + 1 : 0;
    if (n == _offline) return;
    final said = n >= _offlineSaid;
    setState(() => _offline = n);
    if (said && n == _offlineSaid) announce(context, S.uitnodigingBlijvenProberen);
  }

  void _end(String Function() why) {
    _timer?.cancel();
    setState(() {
      _step = _HostStep.ended;
      _ended = why;
      _request = null;
    });
    announce(context, why());
  }

  String _askText(InviteRequest r) => r.name.isEmpty
      ? S.uitnodigingVerzoekZonderNaam
      : S.uitnodigingVerzoek(PhoneNames.display(r.name));

  Future<void> _answer(int number) async {
    final host = _host, r = _request;
    if (host == null || r == null) return;
    setState(() => _step = _HostStep.sending);
    final ok = await host.answer(r, number, widget.household);
    if (!mounted) return;
    if (!ok) {
      _end(number == r.number ? () => S.uitnodigingMislukt : () => S.uitnodigingFoutGetal);
      return;
    }
    // "Gekoppeld" only once the new phone took it (its block is gone):
    // until then it may have been closed or lost its network.
    _timer?.cancel();
    setState(() {
      _step = _HostStep.handing;
      _offline = 0;
      _handPolled = 0;
    });
    announce(context, S.uitnodigingWachtOvername);
    var busy = false;
    _timer = Timer.periodic(kInvitePoll, (timer) async {
      if (busy) return;
      busy = true;
      try {
        final g = await host.giftState(r);
        // Left the screen: dispose closed it.
        if (!mounted || _host != host) return timer.cancel();
        _setOffline(g == GiftState.offline);
        if (g == GiftState.taken) {
          timer.cancel();
          await host.close();
          if (!mounted) return;
          setState(() => _step = _HostStep.linked);
          announce(context, S.uitnodigingKlaar);
          widget.onLinked();
        } else if (g == GiftState.failed) {
          await host.close();
          if (mounted) _end(() => S.uitnodigingMislukt);
        } else if (++_handPolled >= _handPolls) {
          await host.close();
          if (mounted) _end(() => S.uitnodigingNietOvergenomen);
        }
      } finally {
        busy = false;
      }
    });
  }

  Future<void> _refuse() async {
    await _host?.refuse();
    if (mounted) _end(() => S.uitnodigingGeweigerd);
  }

  Future<void> _copy(InviteHost h) async {
    await copySecretText(h.code.text);
    if (!mounted) return;
    // Group V: seen too, as on the other code of this screen; it was only
    // spoken.
    final m = ScaffoldMessenger.maybeOf(context);
    if (m == null) return announce(context, S.codeGekopieerd);
    m.removeCurrentSnackBar();
    showSaidBar(m, S.codeGekopieerd);
  }

  Future<void> _share(InviteHost h) async {
    final shared = await SystemChannel.share(
        subject: S.huisBerichtOnderwerp,
        text: S.uitnodigingBericht('\u2066${h.code.text}\u2069',
            appSite: siteHomeUrl(appLanguage.value.name)));
    // Group V: no share sheet: the code on the clipboard, and said so; the
    // tap did nothing.
    if (!shared && mounted) await _copy(h);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const wide = Size.fromHeight(52);
    final host = _host;
    final newCode = OutlinedButton.icon(
      key: const ValueKey('uitnodiging_nieuw'),
      style: OutlinedButton.styleFrom(minimumSize: wide),
      icon: const AppIcon(Icons.autorenew),
      label: Text(S.uitnodigingNieuw),
      onPressed: _make,
    );
    return Column(
      key: const ValueKey('uitnodiging'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        switch (_step) {
          _HostStep.making => Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                  child: CircularProgressIndicator(
                      semanticsLabel: S.uitnodigingMaken))),
          _HostStep.failed => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                    _busyServer
                        ? busyServerText(inviteBusyUntil)
                        : S.uitnodigingGeenVerbinding,
                    key: const ValueKey('uitnodiging_mislukt')),
                const SizedBox(height: 12),
                OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: wide),
                    onPressed: _make,
                    child: Text(S.opnieuw)),
              ],
            ),
          _HostStep.open => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(S.uitnodigingUitleg),
                const SizedBox(height: 8),
                Text(S.uitnodigingEerstApp,
                    key: const ValueKey('uitnodiging_eerst_app'),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(SunRadii.m),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Semantics(
                          label: S.huisCodeLabel,
                          excludeSemantics: true,
                          child: Text(host!.code.text,
                              key: const ValueKey('uitnodiging_code'),
                              textDirection: TextDirection.ltr,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                  fontFamily: 'monospace',
                                  fontFamilyFallback: monospaceFallback))),
                    ),
                    IconButton(
                      icon: const AppIcon(Icons.copy),
                      tooltip:
                          MaterialLocalizations.of(context).copyButtonLabel,
                      onPressed: () => _copy(host),
                    ),
                  ]),
                ),
                const SizedBox(height: 4),
                Text(S.uitnodigingGeldigTot(hhmm(placeTime(host.expiresUtc))),
                    key: const ValueKey('uitnodiging_tot'),
                    style: theme.textTheme.bodySmall),
                if (_offline >= _offlineSaid) ...[
                  const SizedBox(height: 4),
                  Text(S.uitnodigingBlijvenProberen,
                      key: const ValueKey('uitnodiging_offline'),
                      style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: wide),
                  icon: AppIcon(shareIcon),
                  label: Text(S.huisCodeDelen),
                  onPressed: () => _share(host),
                ),
                const SizedBox(height: 12),
                Center(child: PairQr(code: host.code.text)),
                const SizedBox(height: 8),
                Text(S.huisQrUitleg, textAlign: TextAlign.center),
              ],
            ),
          _HostStep.request || _HostStep.sending => Column(
              key: const ValueKey('uitnodiging_verzoek'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_askText(_request!), style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                // Only someone with the code may be asking: the number
                // must be on the other phone first.
                Text(S.uitnodigingGeenGetal,
                    key: const ValueKey('uitnodiging_geen_getal'),
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                Row(children: [
                  for (final (i, n) in _request!.choices.indexed) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonal(
                        key: ValueKey('uitnodiging_getal_$n'),
                        style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(64)),
                        onPressed: _step == _HostStep.sending
                            ? null
                            : () => _answer(n),
                        child: Text('$n',
                            style: theme.textTheme.headlineSmall),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 12),
                OutlinedButton(
                  key: const ValueKey('uitnodiging_weigeren'),
                  style: OutlinedButton.styleFrom(minimumSize: wide),
                  onPressed: _step == _HostStep.sending ? null : _refuse,
                  child: Text(S.uitnodigingWeigerKnop),
                ),
              ],
            ),
          _HostStep.handing => Column(
              key: const ValueKey('uitnodiging_overgeven'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(S.uitnodigingWachtOvername)),
                ]),
                if (_offline >= _offlineSaid) ...[
                  const SizedBox(height: 4),
                  Text(S.uitnodigingBlijvenProberen,
                      style: theme.textTheme.bodySmall),
                ],
              ],
            ),
          _HostStep.linked => Text(S.uitnodigingKlaar,
              key: const ValueKey('uitnodiging_klaar')),
          _HostStep.ended => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_ended?.call() ?? S.uitnodigingVerlopen,
                    key: const ValueKey('uitnodiging_einde')),
                const SizedBox(height: 12),
                newCode,
              ],
            ),
        },
      ],
    );
  }
}

/// The new phone's part: asks with [code], shows the number, waits for the
/// tap on the linked phone, and joins. Pops with the household joined, or
/// null.
class InviteJoinScreen extends StatefulWidget {
  final String code;
  const InviteJoinScreen({super.key, required this.code});

  @override
  State<InviteJoinScreen> createState() => _InviteJoinScreenState();
}

class _InviteJoinScreenState extends State<InviteJoinScreen> {
  InviteGuest? _guest;
  bool _starting = true;
  String Function()? _ended;
  Timer? _timer;
  bool _checking = false;
  bool _done = false;

  /// Polls in a row that could not reach the server.
  int _offline = 0;

  /// Group H (round 2): the start failed for want of a connection: "Opnieuw"
  /// asks again with the same code (it lives 10 minutes), instead of
  /// only "Sluiten" and scanning once more.
  bool _canRetry = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _retry() {
    setState(() {
      _starting = true;
      _ended = null;
      _canRetry = false;
      _offline = 0;
    });
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    final g = _guest;
    if (g != null && !_done) unawaited(g.close());
    super.dispose();
  }

  Future<void> _start() async {
    String name = '';
    try {
      name = await PhoneNames.own();
    } catch (_) {
      // No name: the other phone says "a phone".
    }
    final (g, fault) = await InviteGuest.start(widget.code,
        url: inviteUrl, name: name);
    if (!mounted) {
      if (g != null) unawaited(g.close());
      return;
    }
    setState(() {
      _starting = false;
      _guest = g;
      _canRetry = fault == GuestStartFault.offline;
      _ended = switch (fault) {
        null => null,
        GuestStartFault.badCode => () => S.huisCodeFout,
        GuestStartFault.ended => () => S.uitnodigingAfgelopen,
        GuestStartFault.offline => () => S.uitnodigingGeenVerbinding,
        GuestStartFault.busy => () => busyServerText(inviteBusyUntil),
      };
    });
    if (g != null) {
      announce(context, S.uitnodigingGetalUitleg('${g.number}'));
      _timer = Timer.periodic(kInvitePoll, (_) => _check());
    } else {
      announce(context, _ended!());
    }
  }

  Future<void> _check() async {
    final g = _guest;
    if (g == null || _checking || _done) return;
    _checking = true;
    try {
      final c = await g.check();
      if (!mounted) return;
      final off = c.state == GuestState.offline ? _offline + 1 : 0;
      if (off != _offline) {
        setState(() => _offline = off);
        if (off == _offlineSaid) {
          announce(context, S.uitnodigingBlijvenProberen);
        }
      }
      switch (c.state) {
        case GuestState.waiting:
        case GuestState.offline:
          break;
        case GuestState.ended:
          _timer?.cancel();
          setState(() => _ended = () => S.uitnodigingAfgelopen);
          announce(context, S.uitnodigingAfgelopen);
        case GuestState.joined:
          _timer?.cancel();
          _done = true;
          final Household h;
          try {
            h = await joinHouseholdWith(c.household!, url: inviteUrl);
          } catch (e) {
            // The phone's storage would not keep it: said here, and told
            // the other phone, which then does not say "linked".
            await logError('invite.join', e, typeOnly: true);
            await g.fail();
            _done = false;
            if (!mounted) return;
            setState(() => _ended = () => S.uitnodigingGastMislukt);
            announce(context, S.uitnodigingGastMislukt);
            return;
          }
          await g.close();
          if (mounted) Navigator.of(context).pop(h);
      }
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final g = _guest;
    return Scaffold(
      appBar: AppBar(title: Text(S.huisTitel)),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_starting)
              Center(
                  child: CircularProgressIndicator(
                      semanticsLabel: S.uitnodigingMaken))
            else if (_ended != null) ...[
              Text(_ended!(), key: const ValueKey('uitnodiging_gast_einde')),
              const SizedBox(height: 12),
              if (_canRetry) ...[
                FilledButton(
                    key: const ValueKey('uitnodiging_gast_opnieuw'),
                    style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52)),
                    onPressed: _retry,
                    child: Text(S.opnieuw)),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(MaterialLocalizations.of(context).closeButtonLabel)),
            ] else if (g != null) ...[
              Text(S.uitnodigingGetalTitel, style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),
              Center(
                child: Text('${g.number}',
                    key: const ValueKey('uitnodiging_getal'),
                    style: theme.textTheme.displayLarge
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 16),
              Text(g.hostName.isEmpty
                  ? S.uitnodigingWachten
                  : S.uitnodigingWachtenOp(PhoneNames.display(g.hostName))),
              if (_offline >= _offlineSaid) ...[
                const SizedBox(height: 4),
                Text(S.uitnodigingBlijvenProberen,
                    key: const ValueKey('uitnodiging_gast_offline'),
                    style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 24),
              OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(S.annuleren)),
            ],
          ],
        ),
      ),
    );
  }
}
