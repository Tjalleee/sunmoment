// WITGOED (21 December 2026): the screens of the Home Connect link
// (devices/home_connect.dart), only with config.dart homeConnectOn (a
// client id and a test version):
//
// - [HomeConnectCard] in "Koppel je meter of omvormer" opens
//   [HomeConnectScreen]: link (Device Flow: the code, Home Connect's own
//   page in the system browser), pick which machine is which when the
//   account has several, unlink.
// - [HomeConnectPanel] on "Bij de machine": what the machine itself says
//   ("Klaar om 14:10 (volgens je machine)"), next to the advice, and the
//   one button that sets the end time, after a confirm.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../config.dart' show homeConnectOn;
import '../core/appliance_spec.dart';
import '../core/home_connect_logic.dart';
import '../core/place_clock.dart';
import '../data/settings.dart';
import '../devices/device_secrets.dart' show DeviceSecretsUnreadable;
import '../devices/home_connect.dart';
import '../l10n/strings.dart';
import 'app_icon.dart';
import 'content_width.dart';
import 'modal_motion.dart';
import 'open_link.dart';
import 'settings/settings_group.dart' show SettingsEdit;
import 'whole_words.dart';
import 'announce.dart' show announce, barTime;

/// How often the panel reads the machine again while it is on screen
/// (Home Connect: "Polling … shall be limited to a minimum").
const hcPanelPoll = Duration(minutes: 3);

/// The plain words for what stops "Zet eindtijd".
String hcBlockText(HcBlock b) => switch (b) {
      HcBlock.notInAccount => S.hcNietInAccount,
      HcBlock.notConnected => S.hcNietVerbonden,
      HcBlock.remoteControlOff => S.hcBedieningUit,
      HcBlock.remoteStartOff => S.hcStartUit,
      HcBlock.localControl => S.hcLokaalBezig,
      HcBlock.notReady => S.hcNietKlaar,
      HcBlock.noProgram => S.hcGeenProgramma,
    };

/// The words for a failure of the link ("Home Connect meldt: …" only
/// with words after it).
String hcFailureText(Object e) => switch (e) {
      HcError(:final text) when text.trim().isNotEmpty => S.hcFout(text),
      HcLinkGone() => S.hcOpnieuwKoppelen,
      _ => S.hcNietBereikbaar,
    };

/// What the machine says after "Zet eindtijd": waiting or running in
/// plain words; null for any other state (never the API's raw token).
String? hcStateText(String? state) => switch (state) {
      'DelayedStart' => S.hcStaatWacht,
      'Run' => S.hcStaatDraait,
      _ => null,
    };

/// The outcome of "Zet eindtijd" in words: what the machine says now
/// ([hcStateText]; still "Ready": the delay did not take), and when the
/// time the API took ([HcSetResult.seconds], from [sentUtc]) is 5 minutes
/// or more from [targetUtc] the user confirmed, the machine's own time
/// against the advice ([adviceUtc]).
String hcSetText(HcSetResult r,
    {required bool setsEnd,
    required DateTime sentUtc,
    required DateTime targetUtc,
    required DateTime adviceUtc}) {
  if (!r.sent) return r.blocks.map(hcBlockText).join(S.zinTussen);
  if (r.state == 'Ready') return S.hcGeenStarttijd;
  final s = r.seconds;
  final at = s == null ? null : sentUtc.add(Duration(seconds: s));
  return [
    S.hcGelukt,
    ?hcStateText(r.state),
    if (at != null && at.difference(targetUtc).inMinutes.abs() >= 5) ...[
      setsEnd ? S.hcKlaarOm(clockAt(at)) : S.hcStartOm(clockAt(at)),
      hcCompareText(at, adviceUtc),
    ],
  ].join(S.zinTussen);
}

/// "Dat is 40 min na het advies." for the machine's [machineUtc] against
/// the advice's [adviceUtc]; within 5 minutes "precies het advies".
String hcCompareText(DateTime machineUtc, DateTime adviceUtc) {
  final min = (machineUtc.difference(adviceUtc).inSeconds / 60).round();
  if (min.abs() < 5) return S.hcZoalsAdvies;
  return min > 0 ? S.hcNaAdvies(S.duurKort(min)) : S.hcVoorAdvies(S.duurKort(-min));
}

/// The row in the devices screen.
class HomeConnectCard extends StatelessWidget {
  const HomeConnectCard({super.key, required this.s, required this.edit});
  final Settings s;
  final SettingsEdit edit;

  @override
  Widget build(BuildContext context) {
    if (!homeConnectOn) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        key: const ValueKey('hc_rij'),
        leading: const AppIcon(Icons.local_laundry_service_outlined),
        title: Text(S.hcTitel),
        subtitle: Text(S.hcUitleg),
        trailing: const AppIcon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => HomeConnectScreen(s: s, edit: edit))),
      ),
    );
  }
}

class HomeConnectScreen extends StatefulWidget {
  const HomeConnectScreen({super.key, required this.s, required this.edit});

  /// Where the appliances and the picks are kept (settings_v1
  /// `homeConnect`, in the backup); the tokens are not in there.
  final Settings s;
  final SettingsEdit edit;

  @override
  State<HomeConnectScreen> createState() => _HomeConnectScreenState();
}

class _HomeConnectScreenState extends State<HomeConnectScreen> {
  final HomeConnectService _hc = makeHomeConnectService();
  bool? _linked;
  HcDeviceAuth? _auth;
  bool _busy = false;
  String? _message;

  /// The phone's secure store could not be read: "probeer opnieuw".
  bool _storeLocked = false;
  HomeConnectConfig get _config => widget.s.homeConnect;
  List<HcAppliance> get _list => _config.appliances;
  Map<String, String> get _chosen => _config.chosen;

  void _keep(HomeConnectConfig c) =>
      widget.edit(() => widget.s.homeConnect = c);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _auth = null; // stops the polling
    super.dispose();
  }

  Future<void> _load() async {
    if (_storeLocked) {
      setState(() {
        _storeLocked = false;
        _message = null;
      });
    }
    try {
      final link = await _hc.store.load();
      if (!mounted) return;
      setState(() => _linked = link != null);
      if (link != null) await _refreshList();
    } on DeviceSecretsUnreadable {
      // The phone's own store (locked after a restart), not Home Connect.
      if (mounted) {
        setState(() {
          _message = S.hcOpslagSlot;
          _storeLocked = true;
        });
      }
    }
  }

  Future<void> _refreshList() async {
    try {
      final list = await _hc.appliances(force: true);
      if (!mounted) return;
      // A pick of a machine that left the account goes too.
      final ids = {for (final x in list) x.haId};
      _keep(_config.copyWith(appliances: list, chosen: {
        for (final e in _chosen.entries)
          if (ids.contains(e.value)) e.key: e.value,
      }));
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = hcFailureText(e);
        if (e is HcLinkGone) _linked = false;
      });
    }
  }

  /// Opens Home Connect's login page. An address that is not on Home
  /// Connect's own domain is copied, never opened by the app.
  Future<void> _openLogin(HcDeviceAuth auth) {
    final page = auth.loginPage;
    return openOrCopy(context, page ?? auth.verificationUriComplete,
        open: page != null);
  }

  Future<void> _startLink() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final auth = await _hc.startLogin();
      if (!mounted) return;
      setState(() => _auth = auth);
      await _openLogin(auth);
      final r = await _hc.waitForLogin(auth,
          cancelled: () => !mounted || _auth != auth);
      if (!mounted || _auth != auth) return;
      setState(() {
        _auth = null;
        switch (r.kind) {
          case HcPollKind.done:
            _linked = true;
            _message = S.hcGekoppeld;
          case HcPollKind.denied:
            _message = S.hcGeweigerd;
          case HcPollKind.expired:
            _message = S.hcVerlopen;
          default:
            final text = r.text;
            _message = text != null && text.trim().isNotEmpty
                ? S.hcFout(text)
                : S.hcNietBereikbaar;
        }
      });
      if (r.kind == HcPollKind.done) await _refreshList();
    } catch (e) {
      if (mounted) setState(() => _message = hcFailureText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick(ApplianceId a, List<HcAppliance> candidates) async {
    final picked = await showDialog<String>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => SimpleDialog(
        key: const ValueKey('hc_kies'),
        title: Text(S.hcKiesMachine),
        children: [
          for (final x in candidates)
            SimpleDialogOption(
              key: ValueKey('hc_kies_${x.haId}'),
              onPressed: () => Navigator.of(c).pop(x.haId),
              child: Text(x.label.isEmpty ? x.type.apiName : x.label),
            ),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    _keep(_config.copyWith(chosen: {..._chosen, a.id: picked}));
    setState(() {});
  }

  Future<void> _confirmUnlink() async {
    final go = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        scrollable: true,
        key: const ValueKey('hc_ontkoppel_vraag'),
        title: WholeWords(child: Text(S.hcOntkoppelTitel)),
        content: Text(S.hcOntkoppelVraag),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(S.nietNu),
          ),
          FilledButton(
            key: const ValueKey('hc_ontkoppel_ja'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.koppelOntkoppel),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    await _hc.unlink();
    _keep(HomeConnectConfig.empty);
    if (mounted) {
      setState(() {
        _linked = false;
        _message = null;
      });
    }
  }

  /// Stops a login under way: the polling ends at its next turn.
  void _stopLink() => setState(() {
        _auth = null;
        _busy = false;
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = _auth;
    final mine = [
      for (final a in ApplianceId.values)
        if (widget.s.applianceIds.contains(a.id) &&
            hcCandidates(_list, a).isNotEmpty)
          a,
    ];
    // The account's machines the user has not added in the app yet.
    final missing = [
      for (final a in ApplianceId.values)
        if (!widget.s.applianceIds.contains(a.id) &&
            hcCandidates(_list, a).isNotEmpty)
          S.applianceName(a.id),
    ];
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.hcTitel))),
      body: ContentWidth(
        child: ListView(
          key: const ValueKey('hc_lijst'),
          padding: EdgeInsets.fromLTRB(
              16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
          children: [
            Text(S.hcUitleg, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 12),
            Semantics(
                header: true,
                child: Text(S.waarom, style: theme.textTheme.titleMedium)),
            const SizedBox(height: 4),
            WholeWordsText(S.hcWaarom,
                textKey: const ValueKey('hc_waarom'),
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (_message case final m?) ...[
              Semantics(
                  liveRegion: true,
                  child: Text(m,
                      key: const ValueKey('hc_melding'),
                      style: theme.textTheme.bodyLarge)),
              const SizedBox(height: 12),
            ],
            if (_storeLocked) ...[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey('hc_opnieuw'),
                  onPressed: () => unawaited(_load()),
                  child: Text(S.opnieuw),
                ),
              ),
            ] else if (_linked == null && _message == null && auth == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator.adaptive(
                      key: const ValueKey('hc_laden'),
                      semanticsLabel: S.winkelBezig,
                      strokeWidth: 2),
                ),
              ),
            if (auth != null) ...[
              Text(S.hcCodeUitleg, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 8),
              // Read out one character at a time, not as one word.
              Semantics(
                label: auth.userCode.split('').join(', '),
                excludeSemantics: true,
                child: SelectableText(auth.userCode,
                    key: const ValueKey('hc_code'),
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton(
                  key: const ValueKey('hc_open'),
                  onPressed: () => unawaited(_openLogin(auth)),
                  child: Text(S.hcOpenPagina),
                ),
                OutlinedButton(
                  key: const ValueKey('hc_kopieer'),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(ClipboardData(text: auth.userCode));
                    // Group J (v2): said on iPhone too (VoiceOver skips the bar).
                    if (messenger.mounted) {
                      announce(messenger.context, S.codeGekopieerd,
                          alsoShown: true);
                    }
                    messenger.showSnackBar(
                        SnackBar(
            duration: barTime(S.codeGekopieerd),
            content: Text(S.codeGekopieerd)));
                  },
                  child: Text(S.hcKopieerCode),
                ),
                TextButton(
                  key: const ValueKey('hc_stop'),
                  onPressed: _stopLink,
                  child: Text(S.annuleren),
                ),
              ]),
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(S.hcWachten)),
            ] else if (_linked == false)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton(
                  key: const ValueKey('hc_koppel'),
                  onPressed: _busy ? null : _startLink,
                  child: Text(S.hcKoppel),
                ),
              )
            else if (_linked == true) ...[
              if (mine.isEmpty && missing.isNotEmpty)
                WholeWordsText(S.hcVoegEerstToe(S.joinNames(missing)),
                    textKey: const ValueKey('hc_voeg_toe'))
              else if (mine.isEmpty)
                Text(S.hcGeenMachines, key: const ValueKey('hc_geen')),
              for (final a in mine)
                Builder(builder: (context) {
                  final c = hcCandidates(_list, a);
                  final x = hcApplianceFor(_list, _chosen, a);
                  return ListTile(
                    key: ValueKey('hc_machine_${a.id}'),
                    contentPadding: EdgeInsets.zero,
                    leading: const AppIcon(Icons.local_laundry_service_outlined),
                    title: Text(S.applianceName(a.id)),
                    subtitle: Text(x == null
                        ? S.hcNietGekozen
                        : (x.label.isEmpty ? x.type.apiName : x.label)),
                    trailing: c.length > 1 ? const AppIcon(Icons.edit_outlined) : null,
                    onTap: c.length > 1 ? () => _pick(a, c) : null,
                  );
                }),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  key: const ValueKey('hc_ontkoppel'),
                  onPressed: _confirmUnlink,
                  child: Text(S.koppelOntkoppel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// On "Bij de machine": what the linked machine says, and "Zet eindtijd".
/// Nothing at all without Home Connect, a link or a machine for
/// [applianceId]; with a link whose first read fails, the failure and
/// "Opnieuw lezen".
class HomeConnectPanel extends StatefulWidget {
  const HomeConnectPanel(
      {super.key,
      required this.applianceId,
      required this.config,
      required this.adviceStartUtc,
      required this.adviceReadyUtc,
      this.onSet,
      this.onRelink});

  final String applianceId;

  /// The kept appliances and picks (settings_v1 `homeConnect`).
  final HomeConnectConfig config;

  /// The advice: when to start, and when it is done.
  final DateTime adviceStartUtc, adviceReadyUtc;

  /// After "Zet eindtijd" worked (the machine waits or runs): the run is
  /// logged as "Timer gezet", as a tap on the row's button.
  final VoidCallback? onSet;

  /// When the link no longer works: opens the link screen; no button
  /// without it.
  final VoidCallback? onRelink;

  @override
  State<HomeConnectPanel> createState() => _HomeConnectPanelState();
}

class _HomeConnectPanelState extends State<HomeConnectPanel> {
  HomeConnectService? _hc;
  HcAppliance? _machine;
  HcState? _state;
  String? _message;

  /// A failed read while linked, shown when there is nothing else yet.
  Object? _error;
  bool _busy = false;
  bool _reading = false;
  Timer? _poll;
  AppLifecycleListener? _life;

  ApplianceId? get _id => ApplianceId.tryParse(widget.applianceId);

  @override
  void initState() {
    super.initState();
    if (homeConnectOn && _id != null) {
      _hc = makeHomeConnectService();
      unawaited(_read());
      _poll = Timer.periodic(hcPanelPoll, (_) {
        final s = WidgetsBinding.instance.lifecycleState;
        if (s == null || s == AppLifecycleState.resumed) unawaited(_read());
      });
      // Back from the machine (a program set by hand): read at once;
      // hcReadGap still keeps the API calm.
      _life = AppLifecycleListener(onResume: () => unawaited(_read()));
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _life?.dispose();
    super.dispose();
  }

  Future<void> _read({bool force = false}) async {
    final hc = _hc;
    if (hc == null || _busy || _reading) return;
    if (force && mounted) setState(() => _reading = true);
    try {
      if (await hc.store.load() == null) return;
      final x = await hc.applianceFor(_id!, widget.config);
      if (x == null) return;
      final s = await hc.read(x, force: force);
      if (!mounted) return;
      setState(() {
        _machine = x;
        _state = s;
        _error = null;
      });
    } on DeviceSecretsUnreadable {
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        if (_machine != null) _message = hcFailureText(e);
      });
    } finally {
      if (force) {
        _reading = false;
        if (mounted) setState(() {});
      }
    }
  }

  bool get _setsEnd => _machine?.type.setsEnd ?? true;

  /// What the button sets: for a machine that sets its end, the advised
  /// start plus the selected program's own length when the machine gives
  /// it ([hcProgramLength]), else the advised end; for a dishwasher the
  /// advised start.
  DateTime get _target {
    if (!_setsEnd) return widget.adviceStartUtc;
    final length = hcProgramLength(_state?.program);
    return length == null
        ? widget.adviceReadyUtc
        : widget.adviceStartUtc.add(length);
  }

  Future<void> _set() async {
    final x = _machine, hc = _hc;
    if (x == null || hc == null) return;
    final target = _target;
    final go = await showDialog<bool>(
      context: context,
      animationStyle: stillDialogStyle(context),
      builder: (c) => AlertDialog(
        scrollable: true,
        key: const ValueKey('hc_bevestig'),
        title: WholeWords(child: Text(S.hcBevestigTitel)),
        content: Text(x.type.setsEnd
            ? S.hcBevestigEind(clockAt(target))
            : S.hcBevestigStart(clockAt(target))),
        actions: [
          TextButton(
            key: const ValueKey('hc_bevestig_nee'),
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(S.annuleren),
          ),
          FilledButton(
            key: const ValueKey('hc_bevestig_ja'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(S.hcInstellen),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    String message;
    var done = false;
    try {
      final sent = utcNow();
      final r = await hc.setTime(x, target, startUtc: widget.adviceStartUtc);
      done = r.sent && (r.state == 'DelayedStart' || r.state == 'Run');
      message = hcSetText(r,
          setsEnd: x.type.setsEnd,
          sentUtc: sent,
          targetUtc: target,
          adviceUtc:
              x.type.setsEnd ? widget.adviceReadyUtc : widget.adviceStartUtc);
    } catch (e) {
      message = hcFailureText(e);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
    if (done) widget.onSet?.call();
    await _read();
  }

  /// The card while the link is there but the first read failed.
  Widget _failed(ThemeData theme, Object e) => Card(
        key: const ValueKey('hc_paneel'),
        margin: const EdgeInsets.only(top: 24),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.hcTitel, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Semantics(
                  liveRegion: true,
                  child: WholeWordsText(hcFailureText(e),
                      textKey: const ValueKey('hc_uitkomst'),
                      style: theme.textTheme.bodyMedium)),
              Wrap(spacing: 8, children: [
                TextButton(
                  key: const ValueKey('hc_vernieuw'),
                  onPressed:
                      _reading ? null : () => unawaited(_read(force: true)),
                  child: Text(S.hcVernieuw),
                ),
                if (e is HcLinkGone && widget.onRelink != null)
                  TextButton(
                    key: const ValueKey('hc_opnieuw_koppelen'),
                    onPressed: widget.onRelink,
                    child: Text(S.hcKoppel),
                  ),
              ]),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final x = _machine, s = _state;
    if (_hc == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    if (x == null || s == null) {
      final e = _error;
      return e == null ? const SizedBox.shrink() : _failed(theme, e);
    }
    final times = s.times;
    final lines = <String>[
      if (times?.endUtc case final end?) ...[
        S.hcKlaarOm(clockAt(end)),
        hcCompareText(end, widget.adviceReadyUtc),
      ] else if (times?.startUtc case final start?) ...[
        S.hcStartOm(clockAt(start)),
        hcCompareText(start, widget.adviceStartUtc),
      ] else
        S.hcGeenEindtijd,
    ];
    final target = _target;
    final canSet = times == null &&
        target.isAfter(utcNow().add(const Duration(minutes: 1)));
    final blocks = s.blocks;
    return Card(
      key: const ValueKey('hc_paneel'),
      margin: const EdgeInsets.only(top: 24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.hcTitel, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: WholeWordsText(lines.join('\n'),
                  textKey: const ValueKey('hc_tijden'),
                  style: theme.textTheme.titleMedium),
            ),
            if (canSet && blocks.isNotEmpty) ...[
              const SizedBox(height: 8),
              WholeWordsText(blocks.map(hcBlockText).join('\n'),
                  textKey: const ValueKey('hc_voorwaarden'),
                  style: theme.textTheme.bodyMedium),
            ],
            if (canSet) ...[
              const SizedBox(height: 12),
              FilledButton(
                key: const ValueKey('hc_zet'),
                onPressed: _busy || blocks.isNotEmpty ? null : _set,
                child: Text(x.type.setsEnd
                    ? S.hcZetEindtijd(clockAt(target))
                    : S.hcZetStarttijd(clockAt(target))),
              ),
            ],
            if (_message case final m?) ...[
              const SizedBox(height: 8),
              Semantics(
                  liveRegion: true,
                  child: WholeWordsText(m,
                      textKey: const ValueKey('hc_uitkomst'),
                      style: theme.textTheme.bodyMedium)),
            ],
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const ValueKey('hc_vernieuw'),
                onPressed: _busy || _reading
                    ? null
                    : () => unawaited(_read(force: true)),
                child: _reading
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator.adaptive(
                            semanticsLabel: S.winkelBezig, strokeWidth: 2))
                    : Text(S.hcVernieuw),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
