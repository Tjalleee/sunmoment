import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/age_signal.dart';
import '../background/scheduler/common.dart' show noSunPlan;
import '../config.dart'
    show ageSignalEnabled, chartsEnabled, housesEnabled, kSafePair, shareSettingsChoiceEnabled;
import '../core/place_clock.dart';
import '../data/profiles.dart';
import '../data/settings.dart';
import '../data/settings_registry.dart';
import '../data/start_over.dart';
import '../feedback/system.dart';
import '../l10n/strings.dart';
import '../sync/household.dart';
import '../sync/invite.dart';
import '../sync/phone_name.dart';
import '../sync/shared_settings.dart';
import '../sync/sync.dart';
import 'calm_column.dart';
import 'content_width.dart';
import 'home.dart';
import 'icon_scale.dart';
import 'invite_card.dart';
import 'pair_qr.dart';
import 'phone_name_field.dart';
import 'safe_start_card.dart' show resetGroupName;
import 'theme.dart';
import 'adaptive.dart';
import 'paywall.dart' show purchaseAccountLine;
import '../feedback/error_log.dart';
import 'app_icon.dart';
import 'announce.dart' show announce, keepBarOf, showSaidBar;
import 'setup_fields.dart' show LabelAboveWhenLarge;
import 'bar_action.dart';

/// Saves [back], the settings of before a take-over, as they were.
///
/// SLOT-LOGICA-3: with their own [Settings.contractSince]. Before,
/// [Settings.save] set it to today when the take-over had brought another
/// contract, although the contract is the old one again ("Past je contract
/// bij je?" then counted only the runs since today). As after a move to
/// another phone (data/phone_move.dart).
@visibleForTesting
Future<void> saveSettingsBack(Settings back) async {
  final since = back.contractSince;
  await back.save();
  if (back.contractSince != since) {
    back.contractSince = since;
    await back.save();
  }
}

/// Update 2 (u2house, D39/D79): undoes a take-over. Saves the settings in
/// use now with the house's part of [before] ([restoreHouseFrom]) and
/// puts back the own appliances' keys ([keysBefore]; null: not known,
/// left as they are). Returns what was saved; null when nothing could be.
@visibleForTesting
Future<Settings?> undoTakeOver(
    Settings before, ({String? raw})? keysBefore) async {
  final current = await Settings.load();
  final back =
      current == null ? before : restoreHouseFrom(current, before);
  if (back == null) return null;
  await saveSettingsBack(back);
  if (keysBefore != null) await OwnApplianceKeys.putRaw(keysBefore.raw);
  return back;
}

/// Housemates: link the phones of one household (lib/sync). One phone
/// starts and shares a code; the others enter it. After that it syncs by
/// itself (on opening the app, after "Aangezet", and in the morning run).
/// While the screen is open and no housemate is there yet, it checks after
/// 30 seconds, then 60, then every 2 minutes, for 10 minutes ([pollDelays]),
/// so the first phone sees the second arrive. Not while the app is in the
/// background; back in front it starts again. "Nu bijwerken" is always
/// there.
class HouseholdScreen extends StatefulWidget {
  /// Opened from "Toon mijn code": start a household at once.
  final bool startNow;

  /// Opened from "Ik heb een code": the code field at once.
  final bool enterCode;

  /// r4-m1 (review 4, #36): after "Neem instellingen over van
  /// huisgenoot", with the settings now saved (the app starts over with
  /// them). Null: the button is not offered.
  final void Function(Settings settings)? onSettingsTaken;

  /// Review 6, §13.6 (R4-A): opened from the welcome screen, before this
  /// phone has settings: called once a code linked this phone, instead
  /// of the first sync (which needs settings).
  final Future<void> Function()? onJoined;

  /// update 4 (a50 #32): opened from "Code delen" in Settings: the code,
  /// the QR and the share button open at once, also once linked.
  final bool showCode;
  const HouseholdScreen(
      {super.key,
      this.startNow = false,
      this.enterCode = false,
      this.onSettingsTaken,
      this.onJoined,
      this.showCode = false});

  @override
  State<HouseholdScreen> createState() => _HouseholdScreenState();
}

/// Group AI (round 6): what to say when a sync did not get through for
/// no reason of its own words ([SyncStatus.unreachable], a refused
/// token): that the housemates' runs did come in when only this phone's
/// block failed ([SyncResult.fetched]); that there is no connection when
/// the phone could not reach the server at all ([SyncResult.offline]);
/// else that it is not updated yet (the server did not answer right).
@visibleForTesting
String syncProblemText(SyncResult r) =>
    r.fetched && r.status == SyncStatus.unreachable
    ? S.aiSyncHalf
    : r.offline
        ? S.aiSyncGeenVerbinding
        : S.huisNietBijgewerkt;

/// Group AI (round 6): whether the screen checks for a new housemate now
/// ([pollDelays]): only while the code is on screen for one (not linked
/// with anyone yet, or "Nog een telefoon koppelen" open). Before, every
/// return to the app with the screen open started ten minutes of checks,
/// also when nobody was joining.
@visibleForTesting
bool pollForHousemate(Household? h, {required bool showCode}) =>
    h != null && !h.moved && (h.others == 0 || showCode);

/// Group AI (round 6): whether a note of a new pairing code still waits
/// for the server ([newPairingCode] without a connection): the other
/// phones do not know yet. Never throws.
@visibleForTesting
Future<bool> newCodeNoteWaiting() async {
  try {
    return (await Household.pendingLeaves()).any((p) => p.note != null);
  } catch (_) {
    return false;
  }
}

/// The waits between the checks for a first housemate: 30 s, 60 s, then
/// 2 minutes, until 10 minutes have passed. Before 28 October 2026 it was
/// every 30 seconds for as long as the screen stayed open.
@visibleForTesting
List<Duration> pollDelays() {
  const total = Duration(minutes: 10);
  final out = <Duration>[];
  var next = const Duration(seconds: 30);
  var sum = Duration.zero;
  while (sum + next <= total) {
    out.add(next);
    sum += next;
    if (next < const Duration(minutes: 2)) next *= 2;
  }
  return out;
}

class _HouseholdScreenState extends State<HouseholdScreen> {
  Household? _h;
  bool _loaded = false;

  /// The plan of this phone is on the price ([noSunPlan]): no words about
  /// runs on solar power.
  bool _onPrice = false;
  bool _entering = false;
  final _scroll = ScrollController();
  bool _busy = false;
  // 16.14.2: read at build, so a change of language shows in the new one.
  String Function()? _error;

  /// Not linked because the key did not come back with a restored backup
  /// (iOS, [Household.keyLost]): say so in one line.
  bool _lost = false;

  /// The housemates' shared settings from the last sync (r4-m1, #36).
  List<HousemateSettings> _shared = const [];

  /// The phone name per slot in [_shared], '' when that phone has none.
  Map<String, String> _sharedNames = const {};

  /// Review 5, §2.4 (r5-c): the house the link belongs to, by name, when
  /// there is more than one house; null otherwise.
  String? _linkHouse;

  /// Tester kHouses, round 2 (30 Nov 2026): the house of the link was
  /// removed (houses on); the link waits (sync.dart) and the screen says
  /// so, with what to do ([S.huisKoppelingHuisWeg]).
  bool _linkHouseGone = false;

  // P031-0: the name of the phone that made a new code ('' unknown).
  String _movedBy = '';

  /// How the last sync from this screen went; null: none yet.
  SyncResult? _last;
  Timer? _poll;
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _entering = widget.enterCode;
    if (shareSettingsChoiceEnabled) {
      SettingsSharePref.on().then((on) {
        if (mounted) setState(() => _shareSettings = on);
      });
    }
    if (chartsEnabled) {
      MeasureSharePref.on().then((on) {
        if (mounted) setState(() => _shareMeasure = on);
      });
    }
    _reload().then((_) {
      if (widget.startNow && _h == null && mounted) _start();
    });
    _lifecycle = AppLifecycleListener(
      // In the background: no checks. Back: a new round.
      onPause: () => _poll?.cancel(),
      onResume: () => _startPolling(),
    );
    _startPolling();
  }

  AppLifecycleListener? _lifecycle;

  /// Checks for a first housemate at the [pollDelays], from now on.
  void _startPolling() {
    _poll?.cancel();
    final delays = pollDelays();
    // P031-5: wait for one more phone than there is now (the 3rd and 4th
    // phone too), not only for the first.
    final before = _h?.others ?? 0;
    void next(int i) {
      if (i >= delays.length) return;
      _poll = Timer(delays[i], () {
        final h = _h;
        // A new housemate is there: nothing more to wait for.
        if (h != null && h.others > before) return;
        // Group AI (round 6): no code on screen, nobody to wait for.
        if (!pollForHousemate(h, showCode: _showCode)) return;
        if (!_busy) unawaited(_syncQuiet());
        next(i + 1);
      });
    }

    next(0);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _lifecycle?.dispose();
    _scroll.dispose();
    _code.dispose();
    if (_secured) unawaited(SystemChannel.secureScreen(false));
    super.dispose();
  }

  // Review-001, Review-N1431/N1445 (18 December 2026): the pairing code holds
  // the household key. While it is on screen, Android takes no screenshot
  // or recording of this window (FLAG_SECURE, [SystemChannel.secureScreen]);
  // a screenshot would otherwise land in a photo library that syncs to the
  // cloud. Sharing on purpose still works: copy, "Code delen", and the QR
  // for the other phone's camera. iOS cannot block a screenshot.
  bool _secured = false;

  void _keepCodePrivate(bool on) {
    if (on == _secured) return;
    _secured = on;
    unawaited(SystemChannel.secureScreen(on));
  }

  // R3-F (review 6, §13.5): linked with someone: what is shared, and
  // the code for one more phone, open only when asked for.
  bool _showShared = false;
  // Finding 25 (kShareSettingsChoice): this phone sends its settings.
  bool _shareSettings = true;

  /// "Metingen delen met huisgenoten" ([MeasureSharePref]).
  bool _shareMeasure = true;
  late bool _showCode = widget.showCode;

  // Review 6, §12.3 (R3-E): the settings of before a take-over, for 24
  // hours.
  Settings? _before;

  Future<void> _restoreBefore() async {
    final before = _before;
    if (before == null) return;
    final ok = await askConfirm(context,
        title: S.vorigeInstellingenTerug,
        body: S.vorigeInstellingenUitleg,
        no: S.annuleren,
        yes: S.terugzetten,
        yesKey: const ValueKey('vorige_terug_ja'));
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    await _undoTake(nav, before, await SettingsBefore.ownKeys());
  }

  Future<void> _reload() async {
    final before = await SettingsBefore.load();
    if (mounted) setState(() => _before = before);
    final h = await Household.load();
    final lost = h == null && await Household.keyLost();
    var shared =
        h == null ? const <HousemateSettings>[] : await SharedSettingsStore.load();
    // Review 5, §2.15 (r5-c): the screen is where "Je huisgenoot
    // veranderde iets" leads; seen here, the card on Today goes.
    if (h != null) await SharedSettingsStore.clearChanged();
    final sharedNames = {
      for (final hs in shared) hs.device: await PhoneNames.otherIn(hs.device)
    };
    final movedBy = h != null && h.moved ? await MovedNotice.by() ?? '' : '';
    // Seen here: the card on Today goes.
    if (h != null && h.moved) await MovedNotice.close();
    String? linkHouse;
    var linkHouseGone = false;
    try {
      final houses = await Houses.load();
      // Group C, angle 28: only with the houses on (off in 1.0); a list
      // kept from an earlier build names no other house.
      if (h != null && housesEnabled && houses.several) {
        final id = h.houseId ?? houses.activeId;
        for (final x in houses.list) {
          if (x.id == id) linkHouse = x.name;
        }
      }
      final bound = h?.houseId;
      linkHouseGone = housesEnabled &&
          bound != null &&
          houses.list.isNotEmpty &&
          !houses.list.any((x) => x.id == bound);
      // Tester kHouses (30 Nov 2026): the housemates' settings belong to
      // the house of the link; in another house no "Instellingen
      // overnemen" (it would put them in this house).
      if (h != null && !h.activeIn(houses.activeId)) {
        shared = const <HousemateSettings>[];
      }
    } catch (e) {
      await logError('houses.load', e, typeOnly: true);
    }
    final own = await Settings.load().catchError((Object _) => null);
    if (mounted) {
      setState(() {
        _onPrice = own != null && noSunPlan(own);
        _h = h;
        _shared = shared;
        _sharedNames = sharedNames;
        _linkHouse = linkHouse;
        _linkHouseGone = linkHouseGone;
        _movedBy = movedBy;
        _lost = lost;
        _loaded = true;
      });
    }
  }

  /// Fixer 55 (review 142): a background check while waiting for a first
  /// housemate. Quiet: no buttons off, no spinner, and no red line for a
  /// check the user did not ask for. A success still clears an old line.
  Future<void> _syncQuiet() async {
    final alone = (_h?.others ?? 0) == 0;
    final r = await syncHousehold(force: true);
    if (!mounted || _busy) return;
    await _reload();
    // Group V: the first housemate is there: the code and its QR go away
    // at once; now it also says why.
    if (mounted && alone && _h != null && _h!.others > 0) {
      _say(S.huisWelGekoppeld);
    }
    if (mounted && r != null && r.ok && _last != null) {
      setState(() => _last = r);
    }
  }

  /// Syncs now; returns how it went (null: nothing to do). Group H
  /// (round 2): [tell] (the button "Nu bijwerken", pulling the list
  /// down): a screen reader hears how it went; the new time and the red
  /// line are no live region and were silent.
  Future<SyncResult?> _syncNow({bool tell = false}) async {
    if (mounted) setState(() => _busy = true);
    final r = await syncHousehold(force: true, userAction: true);
    await _reload();
    if (mounted) {
      setState(() {
        _busy = false;
        if (r != null) _last = r;
      });
      final at = _h?.lastSyncUtc;
      if (tell && r != null) {
        if (!r.ok) {
          announce(context, _problem(r));
        } else if (at != null) {
          announce(context, S.huisLaatst(_when(at)));
        }
      }
    }
    return r;
  }

  /// r4-m1 (review 4, #36): takes over the house's settings of [hs],
  /// after the user confirms. Never the purchase, the notifications and
  /// their time, or the household key (shared_settings.dart).
  Future<void> _takeSettings(HousemateSettings hs) async {
    final messenger = ScaffoldMessenger.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // 16.15.1: which of this phone's values change ("Aantal panelen:
    // 12 → 10"), so nobody undoes a change of their own unseen.
    var parts = const <String>[];
    final own = await Settings.load();
    if (!mounted) return;
    if (own != null) {
      final mineData = sharedDataOf(sharedSettingsOf(own));
      if (mineData != null) {
        parts = housemateChangeParts(
            SharedSettingsStore.differencesFrom(mineData, hs.data),
            rtl: rtl);
      }
    }
    final ok = await askConfirm(context,
        title: S.huisInstellingenVraag,
        body: parts.isEmpty
            ? S.huisInstellingenUitleg
            : '${S.huisInstellingenUitleg}\n\n${parts.join('\n')}',
        no: S.annuleren,
        yes: S.huisInstellingenKnop,
        yesKey: const ValueKey('instellingen_overnemen_ja'));
    if (!ok || !mounted) return;
    final nav = Navigator.of(context);
    final mine = await Settings.load();
    // C25 (update 1, u1house): with this phone's tag and keys.
    final taken = mine == null ? null : await takeOverHere(mine, hs.data);
    if (mine == null || taken == null) {
      // P050-2: said on iPhone too.
      showSaidBar(messenger, S.huisInstellingenFout);
      return;
    }
    // Update 2 (u2house, D79): the keys as they were, for an undo.
    final keysBefore = (raw: await OwnApplianceKeys.raw());
    // Review 5, §7 (r5-c): the settings of before stay at hand for a
    // while: "Ongedaan maken" puts them back and starts the app over.
    final before = mine.toJson();
    // Review 6, §12.3 (R3-E): and for 24 hours on this screen ("Vorige
    // instellingen terugzetten"): ten seconds is short. 16.11.1: kept
    // first; without that copy nothing is taken over.
    try {
      await SettingsBefore.store(before, ownKeys: keysBefore);
    } catch (e) {
      await logError('keep.before', e, typeOnly: true);
      showSaidBar(messenger, S.huisInstellingenFout);
      return;
    }
    try {
      await taken.save();
      await OwnApplianceKeys.keep(taken);
    } catch (e) {
      await logError('sync.take', e, typeOnly: true);
      try {
        await mine.save();
      } catch (e) {
        await logError('sync.take', e, typeOnly: true);
      }
      showSaidBar(messenger, S.huisInstellingenFout);
      return;
    }
    if (mounted) setState(() => _before = mine);
    final takenAt = utcNow();
    // Group J (v2): said on iPhone too (VoiceOver skips the bar).
    if (messenger.mounted) {
      announce(messenger.context, S.huisInstellingenKlaar, alsoShown: true);
    }
    messenger.showSnackBar(SnackBar(
      content: Text(S.huisInstellingenKlaar),
      duration: const Duration(seconds: 10),
      // Update 2 (u2settings, D38): ten seconds, not until something
      // replaces it (a bar with an action persists by default).
      persist: keepBarOf(messenger),
      action: BarAction(
        key: const ValueKey('instellingen_terug'),
        label: S.ongedaanMaken,
        // And never after the 24 hours the snapshot is kept for
        // ([SettingsBefore]): it would wipe everything changed since.
        onPressed: () {
          if (utcNow().difference(takenAt) > SettingsBefore.keep) return;
          unawaited(_undoTake(nav, Settings.fromJson(before), keysBefore));
        },
      ),
    ));
    widget.onSettingsTaken?.call(taken);
  }

  /// Puts the house's part of the settings of before a take-over back
  /// ([before]) and starts the app over with them, as the take-over did.
  /// Update 2 (u2house, D39/D79): only the shared keys
  /// ([restoreHouseFrom]); what this phone changed in its own part since
  /// stays. [keysBefore]: the own appliances' keys of before (null: not
  /// known, left as they are).
  static Future<void> _undoTake(NavigatorState nav, Settings before,
      ({String? raw})? keysBefore) async {
    final back = await undoTakeOver(before, keysBefore);
    if (back == null) return;
    try {
      await SettingsBefore.clear();
    } catch (e) {
      await logError('keep.before', e, typeOnly: true);
    }
    useLanguage(back.language);
    useTheme(back.appTheme);
    usePlaceZone(back.tzName);
    if (!nav.mounted) return;
    unawaited(nav.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const SunMomentHome()),
        (_) => false));
  }

  /// What to say when a sync did not get through.
  String _problem(SyncResult r) => switch (r.status) {
        SyncStatus.full => S.huisVol,
        // Review 5, §2.4 (r5-c).
        SyncStatus.otherHouse =>
          _linkHouseGone ? S.huisKoppelingHuisWeg : S.huisAnderHuisAan,
        // C45 (update 1, u1house): its own words.
        SyncStatus.tooBig => S.huisTeGroot,
        // Group H (round 2): the server's brake on new slots (429).
        SyncStatus.busy => busyServerText(syncBusyUntil()),
        _ => syncProblemText(r),
      };

  Future<void> _start() async {
    // 16.3.1: one tap, one household.
    if (_busy) return;
    setState(() => _busy = true);
    // Lux round: the button stays off until the new household shows, so
    // a second tap cannot get through while it reloads.
    try {
      await startHousehold();
      await _reload();
    } catch (e) {
      // Not kept (a full phone): said, instead of a button that seems to do
      // nothing.
      await logError('sync.start', e, typeOnly: true);
      if (mounted) _say(S.bewarenMislukt);
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    unawaited(_syncNow());
    // A new household: a full round of checks for the first housemate.
    _startPolling();
  }

  Future<void> _join() async {
    // SAFE-PAIR: an invite. This phone asks, the linked phone approves.
    if (InviteCode.codeIn(_code.text) case final invite?) {
      await _joinInvite(invite);
      return;
    }
    final own = _h;
    // A code that is no code, or this phone's own code.
    final joined = Household.join(_code.text);
    if (joined == null || (own != null && joined.id == own.id)) {
      _fail(joined == null ? () => S.huisCodeFout : () => S.huisCodeEigen);
      return;
    }
    // Started a household by mistake, nobody else in it yet, or a
    // housemate made a new code: join the other. joinHousehold leaves the
    // old slot itself, and only once the new link is made: a join that
    // fails keeps this phone in its old household.
    setState(() => _busy = true);
    Household? h;
    try {
      h = await joinHousehold(_code.text);
    } catch (e) {
      await logError('sync.join', e, typeOnly: true);
    }
    if (!mounted) return;
    if (h == null) {
      setState(() => _busy = false);
      // The code itself was fine ([Household.join] above): the link did
      // not get through.
      _fail(() => S.huisKoppelenMislukt);
      return;
    }
    // P033-1: the code no longer needs to be on the clipboard (Android).
    unawaited(SystemChannel.clearSecret(h.pairingCode));
    await _joined(h);
  }

  /// SAFE-PAIR: asks with the invite [code] and waits for the linked
  /// phone's approval ([InviteJoinScreen]).
  Future<void> _joinInvite(String code) async {
    setState(() => _error = null);
    final h = await Navigator.of(context).push<Household>(
        MaterialPageRoute(builder: (_) => InviteJoinScreen(code: code)));
    if (!mounted) return;
    unawaited(SystemChannel.clearSecret(code));
    if (h == null) return;
    await _joined(h);
  }

  /// After a join, by an older link code or by an invite.
  Future<void> _joined(Household h) async {
    _code.clear();
    // Lux round: reload first, then leave "busy": the start screen no
    // longer flashes back for a frame before the linked card.
    await _reload();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _entering = false;
      _error = null;
    });
    if (widget.onJoined case final joined?) {
      await joined();
      return;
    }
    final r = await _syncNow();
    if (!mounted) return;
    // update 4 (u4infra, a50 #43): offline the link is made all the same
    // (joinHousehold works on the phone): "Gekoppeld." first, then that
    // the update waits, so nobody enters the code again.
    // 16.8.1: said on iPhone too, so a blind user hears it worked.
    _say(r == null || r.ok
            ? S.huisWelGekoppeld
            : r.status == SyncStatus.unreachable ||
                    r.status == SyncStatus.busy
                ? S.zinnen(S.huisWelGekoppeld, _problem(r))
                : _problem(r));
  }

  /// [text] at the bottom, in place of what was there, and said by a
  /// screen reader (VoiceOver does not read the bar by itself).
  void _say(String text) {
    final m = ScaffoldMessenger.maybeOf(context);
    if (m == null) return;
    m.removeCurrentSnackBar();
    showSaidBar(m, text);
  }

  /// [message] under the code field, and said by a screen reader: an
  /// errorText alone is only read once the field has focus.
  void _fail(String Function() message) {
    setState(() => _error = message);
    announce(context, message());
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final t = data?.text;
    final code =
        t == null ? null : InviteCode.codeIn(t) ?? Household.codeIn(t);
    if (code == null) {
      // No code on the clipboard: leave the field as it is, rather than
      // filling it with whatever was copied last, and say so.
      _fail(() => S.huisGeenCodeOpKlembord);
      return;
    }
    _code.text = code;
    setState(() => _error = null);
    // 16.12.1: a valid code links at once, as a scanned one does.
    await _join();
  }

  /// The camera reads the other phone's QR code; then it links at once.
  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(MaterialPageRoute(
        builder: (_) => const ScanCodeScreen()));
    if (code == null || !mounted) return;
    _code.text = code;
    setState(() => _error = null);
    await _join();
  }

  Future<void> _copy(Household h) async {
    // Group A, angle 9: marked as sensitive where the phone can.
    await copySecretText(h.pairingCode);
    if (!mounted) return;
    _say(S.codeGekopieerd);
  }

  Future<void> _share(Household h) async {
    final shared = await SystemChannel.share(
        subject: S.huisBerichtOnderwerp,
        text: S.huisBericht(
            // Left to right in an Arabic or Hebrew message too (LRI … PDI);
            // [Household.codeIn] still finds the code when it is pasted.
            '\u2066${h.pairingCode}\u2069'));
    // Group V: no share sheet: the code on the clipboard, and said so.
    if (!shared && mounted) await _copy(h);
  }

  Future<void> _leave() async {
    // Review 5, §7 (r5-c): a loss, in the colour of a loss.
    final ok = await askConfirm(context,
        body: S.huisOntkoppelenVraag,
        yes: S.huisOntkoppelen,
        yesKey: const ValueKey('ontkoppelen_ok'),
        destructive: true);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    // Without network it leaves too; the server follows at a later sync.
    // 16.3.2: storage that fails says so, and the buttons come back.
    try {
      final confirmed = await leaveHousehold();
      await _reload();
      if (mounted) {
        // Group H (round 2): the start buttons again, not a code field or
        // an open block of the link that is gone; and said how it went
        // (before, nothing was said: had it worked?).
        setState(() {
          _last = null;
          _entering = false;
          _showCode = false;
          _showShared = false;
        });
        _say(confirmed ? S.hOntkoppeld : S.hOntkoppeldLater);
      }
    } catch (e) {
      await logError('sync.leave', e, typeOnly: true);
      if (mounted) _say(S.huisInstellingenFout);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A new pairing code: the old one stops working everywhere. One
  /// question first, as for leaving.
  Future<void> _newCode() async {
    final ok = await askConfirm(context,
        title: S.huisNieuweCode,
        body: S.huisNieuweCodeVraag,
        yes: S.huisNieuweCodeKnop);
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    // Without network it works too; the note for the others waits.
    // 16.3.2: storage that fails says so, and the buttons come back.
    try {
      await newPairingCode();
      await _reload();
    } catch (e) {
      await logError('sync.newcode', e, typeOnly: true);
      if (mounted) {
        setState(() => _busy = false);
        _say(S.huisInstellingenFout);
      }
      return;
    }
    // Group AI (round 6): without a connection the note for the others
    // waits; say so, as leaving does ([S.hOntkoppeldLater]).
    final waiting = await newCodeNoteWaiting();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _last = null;
    });
    _say(waiting
        ? S.zinnen(S.huisNieuweCodeGemaakt, S.aiNieuweCodeLater)
        : S.huisNieuweCodeGemaakt);
    unawaited(_syncNow());
    _startPolling();
  }

  String _when(DateTime utc) {
    final t = placeTime(utc);
    final now = placeNow();
    // Review (household sync): the month by name, not '4-12' (read as
    // 12 April in the US); the year when it is not this year.
    if (sameDate(t, now)) return hhmm(t);
    final d = t.year == now.year ? S.datumKort(t) : S.datumMetJaar(t);
    return '$d ${hhmm(t)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sun = SunColors.of(context);
    final h = _h;
    const wide = Size.fromHeight(52);
    // A housemate made a new code: ask for it, and enter it here.
    final moved = h != null && h.moved;
    final entering = moved || (_entering && (h == null || h.others == 0));
    // R3-F (review 6, §13.5): linked with at least one other phone.
    final linkedUp = h != null && h.others > 0 && !moved;
    // Review-001 (18 December 2026): the code (and its QR) is on screen
    // exactly when the block below shows it, and this screen is on top.
    _keepCodePrivate(_loaded &&
        h != null &&
        !moved &&
        (!linkedUp || _showCode) &&
        ModalRoute.of(context)?.isCurrent != false);
    return Scaffold(
      appBar: ContentAppBar(AppBar(title: appBarTitle(S.huisTitel))),
      body: ContentWidth(
        child: !_loaded
          // Review-N2454 (19 Dec 2026): a screen reader hears that it loads.
          ? Center(
              child: CircularProgressIndicator(semanticsLabel: S.winkelBezig))
          : RefreshIndicator(
              onRefresh: () async {
                if (_h != null) await _syncNow(tell: true);
              },
              child: ListView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                // Spacing standard (21 Nov 2026): 12 at the top, 12 between
                // blocks, 4 between the muted lines of what is shared.
                padding: EdgeInsets.fromLTRB(
                    16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
                children: [
                  Text(_onPrice ? S.huisUitlegPrijs : S.huisUitleg),
                  const SizedBox(height: 12),
                  if (h == null && _lost) ...[
                    Container(
                      key: const ValueKey('huis_opnieuw'),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(SunRadii.m),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const AppIcon(Icons.info_outline),
                          const SizedBox(width: 12),
                          Expanded(child: Text(S.huisOpnieuwKoppelen)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_before != null) ...[
                    OutlinedButton.icon(
                      key: const ValueKey('vorige_instellingen_terug'),
                      style: OutlinedButton.styleFrom(minimumSize: wide),
                      icon: const AppIcon(Icons.restore),
                      label: Text(S.vorigeInstellingenTerug),
                      onPressed: _busy ? null : _restoreBefore,
                    ),
                    const SizedBox(height: 12),
                  ],
                  // The start buttons and the code field take turns in one
                  // calm movement; each line its own node, as in the list.
                  if (h == null || entering)
                    NotUnderThirteen(
                        child: Semantics(
                        container: true,
                        explicitChildNodes: true,
                        child: CalmColumn(
                            key: const ValueKey('huis_beginnen'),
                            children: [
                  // Linking works on consent, from the age of 16 (GDPR
                  // art. 8). Comes with the store's age signal.
                  if (ageSignalEnabled) ...[
                    Text(S.huisOnder16, key: const ValueKey('huis_onder_16')),
                    const SizedBox(height: 12),
                  ],
                  if (h == null && !_entering) ...[
                    // Before linking, not only after: what else goes to
                    // the housemates once the code is made or entered.
                    Text(S.huisInstellingenDelen,
                        key: const ValueKey('huis_delen_vooraf'),
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: wide),
                      icon: const AppIcon(Icons.group_add_outlined),
                      label: Text(S.huisStart),
                      onPressed: _busy ? null : _start,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: wide),
                      onPressed: () => setState(() => _entering = true),
                      child: Text(S.huisHebCode),
                    ),
                  ],
                  if (entering) ...[
                    if (moved) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(SunRadii.m),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppIcon(Icons.info_outline),
                            const SizedBox(width: 12),
                            Expanded(
                                child: Text(_movedBy.isEmpty
                                    ? S.huisVerhuisd
                                    : S.huisVerhuisdDoor(PhoneNames.display(_movedBy)))),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    // Side by side: the camera reads the code (asks for the
                    // camera only now). Pasting or typing stays below.
                    FilledButton.icon(
                      key: const ValueKey('huis_scan'),
                      style: FilledButton.styleFrom(minimumSize: wide),
                      icon: const AppIcon(Icons.qr_code_scanner),
                      label: Text(S.huisScan),
                      onPressed: _busy ? null : _scan,
                    ),
                    const SizedBox(height: 12),
                    LabelAboveWhenLarge(
    label: S.huisCodeVeld,
    builder: (labelText) => TextField(
                      // The number pad has no return key on iOS, and Flutter does not
                      // close the keyboard on a tap beside a field on phones: do so here.
                      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
                      controller: _code,
                      // GROUP-Y (angle 243): letters and digits without
                      // suggestions; the key on the keyboard links, as
                      // the button below does.
                      keyboardType: TextInputType.visiblePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) {
                        if (!_busy) unawaited(_join());
                      },
                      autocorrect: false,
                      enableSuggestions: false,
                      // The code holds the household key: the keyboard must
                      // not learn it (Gboard's incognito flag).
                      enableIMEPersonalizedLearning: false,
                      decoration: InputDecoration(
                        labelText: labelText,
                        errorText: _error?.call(),
                        // Group V: the whole sentence; it was cut off
                        // after one line, before what to do.
                      ),
                      onChanged: (_) => setState(() => _error = null),
                    )),
                    const SizedBox(height: 12),
                    // Fixer 54 (r138): the code from a message is pasted,
                    // not typed; a button with the word, not only the icon.
                    OutlinedButton.icon(
                      key: const ValueKey('huis_plakken'),
                      style: OutlinedButton.styleFrom(minimumSize: wide),
                      icon: const AppIcon(Icons.content_paste),
                      label: Text(S.huisPlakken),
                      onPressed: _busy ? null : _paste,
                    ),
                    const SizedBox(height: 12),
                    // 16.12.1: outlined, so "Scan" is the one filled button.
                    OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: wide),
                        onPressed: _busy ? null : _join,
                        child: Text(S.huisKoppelen)),
                    // Group V: back to the choice; "Ik heb een code" tapped
                    // by mistake left only the way out of the screen. Not
                    // when the household moved: then a code is what it needs.
                    if (!moved)
                      TextButton(
                        key: const ValueKey('huis_code_annuleren'),
                        style: TextButton.styleFrom(minimumSize: wide),
                        onPressed: _busy
                            ? null
                            : () {
                                FocusManager.instance.primaryFocus?.unfocus();
                                setState(() {
                                  _entering = false;
                                  _error = null;
                                });
                              },
                        child: Text(S.annuleren),
                      ),
                    if (h != null) const SizedBox(height: 12),
                  ],
                  ]))),
                  if (h != null) ...[
                    // How it stands: linked or not yet, when last updated.
                    Card(
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              // The title says the same in words: the dot
                              // is decoration only. On its first line.
                              ExcludeSemantics(
                                  child: LineIcon(
                                      Container(
                                        width: 12,
                                        height: 12,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: h.others > 0
                                              ? sun.good
                                              : sun.cloud,
                                        ),
                                      ),
                                      theme.textTheme.titleMedium)),
                              const SizedBox(width: 12),
                              Expanded(
                                  // R3-F (review 6, §13.4): by name when
                                  // the other phones gave one.
                                  child: LinkedTitle(
                                      others: h.others,
                                      // Update 2 (u2house, D40): not
                                      // "share the code" when moved.
                                      fallback: moved && h.others == 0
                                          ? S.huisNietGekoppeld
                                          : S.huisGekoppeld(h.others),
                                      stamp: h.lastSyncUtc,
                                      style: theme.textTheme.titleMedium)),
                              // Animation round (implementer 4): the
                              // spinner's place is kept, so a long title
                              // does not rewrap while it syncs.
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 8),
                                child: SizedBox.square(
                                    dimension: 18,
                                    child: _busy
                                        // A screen reader hears that it
                                        // syncs, also when it starts.
                                        ? Semantics(
                                            liveRegion: true,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                semanticsLabel: S.huisBezigBijwerken))
                                        : null),
                              ),
                            ]),
                            if (h.lastSyncUtc != null) ...[
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: 24),
                                child: Text(
                                    S.huisLaatst(_when(h.lastSyncUtc!)),
                                    style: theme.textTheme.bodySmall),
                              ),
                            ],
                            // Tester kHouses, round 2: a removed house's
                            // link says so at once, not only after a sync.
                            if (_linkHouseGone ||
                                _last != null && !_last!.ok) ...[
                              const SizedBox(height: 4),
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: 24),
                                // Not by colour alone: a warning icon too.
                                child: IconLine(
                                  size: 16,
                                  gap: 4,
                                  icon: (size) => AppIcon(Icons.warning_amber,
                                      size: size, color: sun.bad),
                                  style: theme.textTheme.bodySmall,
                                      child: Text(
                                          _linkHouseGone
                                              ? S.huisKoppelingHuisWeg
                                              : _problem(_last!),
                                          key: const ValueKey('huis_probleem'),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(color: sun.bad)),
                                ),
                              ),
                            ],
                            Padding(
                              padding: const EdgeInsetsDirectional.only(start: 8),
                              child: TextButton.icon(
                                icon: const AppIcon(Icons.sync),
                                label: Text(S.huisNuBijwerken),
                                onPressed:
                                    _busy ? null : () => _syncNow(tell: true),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // r4-m1 (review 4, #36): the settings of a housemate,
                    // one button per phone that shared them.
                    // Review 5, §7 (r5-c): named by phone, not by town
                    // (housemates share one town).
                    if (widget.onSettingsTaken != null)
                      for (final (i, hs) in _shared.indexed) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: ValueKey('instellingen_${hs.device}'),
                          style: OutlinedButton.styleFrom(minimumSize: wide),
                          icon: const AppIcon(Icons.download_outlined),
                          label: Text(_shared.length == 1
                              ? S.huisInstellingenOvernemen
                              : (_sharedNames[hs.device] ?? '').isNotEmpty
                                  ? S.huisInstellingenVanNaam(
                                      _sharedNames[hs.device]!)
                                  : S.huisInstellingenVanTelefoon(i + 1)),
                          onPressed: _busy ? null : () => _takeSettings(hs),
                        ),
                      ],
                    // R3-F (review 6, §13.4): this phone's name for the
                    // housemates; a change goes out with a sync.
                    const SizedBox(height: 12),
                    PhoneNameField(onSaved: () {
                      if (!_busy) _syncNow();
                    }),
                    // R3-F (review 6, §13.5): once linked, the status and
                    // the buttons come first; what is shared and the code
                    // for one more phone wait behind a row each.
                    if (linkedUp)
                      _MoreRow(
                          key: const ValueKey('huis_wat_gedeeld'),
                          label: S.huisWatGedeeld,
                          open: _showShared,
                          // Lux round: one block open at a time; the other
                          // closes in the same calm movement.
                          onTap: () => setState(() {
                                _showShared = !_showShared;
                                if (_showShared) _showCode = false;
                              })),
                    growSmooth(
                        context,
                        // Each line its own node for a screen reader, as
                        // when the lines stood in the list itself.
                        Semantics(
                          container: true,
                          explicitChildNodes: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!linkedUp || _showShared) ...[
                    const SizedBox(height: 8),
                    Text(S.huisInstellingenDelen,
                        style: theme.textTheme.bodySmall),
                    if (shareSettingsChoiceEnabled)
                      SwitchListTile.adaptive(
                        key: const ValueKey('huis_instellingen_delen'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(S.huisInstellingenDelenAan),
                        value: _shareSettings,
                        onChanged: _busy
                            ? null
                            : (on) async {
                                setState(() => _shareSettings = on);
                                await SettingsSharePref.set(on);
                                // Read back: a choice that was not kept
                                // must not look kept (the settings would
                                // still go out with the switch off).
                                final kept = await SettingsSharePref.on();
                                if (kept != on) {
                                  if (!mounted) return;
                                  setState(() => _shareSettings = kept);
                                  _say(S.bewarenMislukt);
                                  return;
                                }
                                if (mounted && !_busy) unawaited(_syncNow());
                              },
                      ),
                    // Grafieken (owner, 21 Dec 2026): what this phone
                    // measured goes to the housemates unless turned off
                    // here, per phone.
                    if (chartsEnabled)
                      SwitchListTile.adaptive(
                        key: const ValueKey('huis_metingen_delen'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(S.huisMetingenDelenAan),
                        value: _shareMeasure,
                        onChanged: _busy
                            ? null
                            : (on) async {
                                setState(() => _shareMeasure = on);
                                await MeasureSharePref.set(on);
                                final kept = await MeasureSharePref.on();
                                if (kept != on) {
                                  if (!mounted) return;
                                  setState(() => _shareMeasure = kept);
                                  _say(S.bewarenMislukt);
                                  return;
                                }
                                if (mounted && !_busy) unawaited(_syncNow());
                              },
                      ),
                    // Review 5, §3.4 (r5-c): what counts, and what is
                    // shared of a run that did not.
                    const SizedBox(height: 4),
                    Text(_onPrice ? S.huisAlleenZonPrijs : S.huisAlleenZon,
                        key: const ValueKey('huis_alleen_zon'),
                        style: theme.textTheme.bodySmall),
                    // Review 5, §2.4 (r5-c): the link belongs to one house.
                    if (_linkHouse case final house?) ...[
                      const SizedBox(height: 4),
                      Text(S.huisKoppelingHuis(house),
                          key: const ValueKey('huis_koppeling_huis'),
                          style: theme.textTheme.bodySmall),
                    ],
                    ],
                            ]))),
                    if (linkedUp)
                      NotUnderThirteen(
                          child: _MoreRow(
                          key: const ValueKey('huis_nog_een_telefoon'),
                          label: S.huisNogEenTelefoon,
                          open: _showCode,
                          onTap: () {
                            setState(() {
                              _showCode = !_showCode;
                              if (_showCode) _showShared = false;
                            });
                            // P031-5: the code is shown: look for the
                            // next phone that scans it.
                            if (_showCode) _startPolling();
                          })),
                    // Update 2 (u2house, D40): never the old code once a
                    // housemate made a new one: it counts as given away.
                    NotUnderThirteen(
                        child: growSmooth(
                        context,
                        // Each line its own node for a screen reader, as
                        // when the lines stood in the list itself.
                        Semantics(
                          container: true,
                          explicitChildNodes: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!moved && (!linkedUp || _showCode)) ...[
                    // SAFE-PAIR: an invite of 10 minutes, once, approved
                    // here with the number the new phone shows.
                    if (kSafePair && inviteUrl.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      InviteCard(
                          household: h,
                          onLinked: () {
                            unawaited(_syncNow());
                            _startPolling();
                          }),
                    ] else ...[
                    const SizedBox(height: 12),
                    Text(S.huisCodeUitleg),
                    const SizedBox(height: 12),
                    // The code in a box of its own, copied with one tap.
                    Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(SunRadii.m),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            // Review 15 A8: the code may wrap (no
                            // ellipsis): every character must be readable.
                            // Left to right also in Arabic and Hebrew,
                            // as on the price strip.
                            // 16.8.3: not read out sign by sign.
                            child: Semantics(
                                label: S.huisCodeLabel,
                                excludeSemantics: true,
                                child: Text(h.pairingCode,
                                    textDirection: TextDirection.ltr,
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(
                                            fontFamily: 'monospace',
                                            fontFamilyFallback:
                                                monospaceFallback))),
                          ),
                          IconButton(
                            icon: const AppIcon(Icons.copy),
                            tooltip: MaterialLocalizations.of(context)
                                .copyButtonLabel,
                            onPressed: () => _copy(h),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: wide),
                      icon: AppIcon(shareIcon),
                      label: Text(S.huisCodeDelen),
                      onPressed: () => _share(h),
                    ),
                    // Side by side: the other phone scans this.
                    const SizedBox(height: 12),
                    Center(child: PairQr(code: h.pairingCode)),
                    const SizedBox(height: 8),
                    Text(S.huisQrUitleg, textAlign: TextAlign.center),
                    ],
                    // Started here by mistake: the other phone's code still
                    // works, as long as nobody joined this one.
                    if (h.others == 0 && !entering) ...[
                      const SizedBox(height: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(minimumSize: wide),
                        // The field opens at the top of the page.
                        onPressed: () {
                          setState(() => _entering = true);
                          if (_scroll.hasClients) {
                            final d = SunMotion.of(context, kExpandDuration);
                            if (d == Duration.zero) {
                              _scroll.jumpTo(0);
                            } else {
                              _scroll.animateTo(0,
                                  duration: d, curve: kExpandCurve);
                            }
                          }
                        },
                        child: Text(S.huisHebCode),
                      ),
                    ],
                    // Someone has the code who should not (an old phone, a
                    // message sent to the wrong person): a new one.
                    if (!moved) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: startEdgeLink(),
                          icon: const AppIcon(Icons.autorenew),
                          label: Text(S.huisNieuweCode),
                          onPressed: _busy ? null : _newCode,
                        ),
                      ),
                    ],
                    ],
                            ])))),
                    // Leaving: apart, at the bottom, in the colour of a loss.
                    const Divider(height: 48),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        style: startEdgeLink(
                            TextButton.styleFrom(foregroundColor: sun.bad)),
                        icon: const AppIcon(Icons.link_off),
                        label: Text(S.huisOntkoppelen),
                        onPressed: _busy ? null : _leave,
                      ),
                    ),
                  ],
                  // R6-E (review 6, §11.6): linking shares the runs, not
                  // the purchase (owner: one purchase per phone for 1.0).
                  const SizedBox(height: 12),
                  Text(purchaseAccountLine(),
                      key: const ValueKey('huis_per_telefoon'),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
      ),
    );
  }
}

/// R3-F (review 6, §13.5): one row that opens or closes a part of the
/// household screen ("Wat wordt er gedeeld?", "Nog een telefoon koppelen").
class _MoreRow extends StatelessWidget {
  final String label;
  final bool open;
  final VoidCallback onTap;
  const _MoreRow(
      {super.key, required this.label, required this.open, required this.onTap});

  @override
  Widget build(BuildContext context) => MergeSemantics(
          child: Semantics(
        // Open or closed, said by a screen reader; the chevron as an
        // ExpansionTile's (chevron_right reads as "another screen").
        expanded: open,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(label),
          // Lux round: one chevron that turns, as an ExpansionTile's.
          trailing: AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: SunMotion.of(context, kExpandDuration),
              curve: kExpandCurve,
              child: const AppIcon(Icons.expand_more)),
          onTap: onTap,
        ),
      ));
}

/// Review 5, §2.15 (r5-c): "Je huisgenoot veranderde iets. Overnemen?",
/// once, in the one-notice place on Today (ui/top10_cards.dart), when a
/// housemate's shared settings changed since the sync before
/// ([SharedSettingsStore.changedKey]). "Bekijken" opens the household
/// screen, where the user takes them over or not; nothing is copied by
/// itself. "Niet nu" closes it until the housemate changes something
/// again.
class HousemateChangedCard extends StatefulWidget {
  const HousemateChangedCard({super.key});

  @override
  State<HousemateChangedCard> createState() => _HousemateChangedCardState();
}

/// Review 6, §13.3 (R4-A): what a housemate changed, as short parts for
/// the card: "Aantal panelen: 10 → 12", "Plaats: Utrecht → Zeist", and
/// for everything else the name of its part of Settings ("Stroom en
/// prijs"), each once. At most three; "…" when there is more. [changes]:
/// [SharedSettingsStore.changedWhat]. [rtl]: the arrow points the other
/// way.
List<String> housemateChangeParts(Map<String, List<Object?>> changes,
    {bool rtl = false}) {
  final arrow = rtl ? '←' : '→';
  final parts = <String>[];
  final covered = <String>{};
  final panels = changes['panels'];
  if (panels != null && panels[0] is int && panels[1] is int) {
    parts.add(S.veld(S.aantalPanelen, '${panels[0]} $arrow ${panels[1]}'));
    covered.add('panels');
  }
  final place = changes['placeName'];
  if (place != null && place[0] is String && place[1] is String) {
    // Batch 22.15.1: each name in its own isolate, so the arrow keeps
    // pointing to the new place in either direction.
    parts.add(S.veld(S.grpPlaats,
        '\u2068${place[0]}\u2069 $arrow \u2068${place[1]}\u2069'));
    covered.addAll([
      for (final k in changes.keys)
        if (settingsKeyInfo[k]?.group == ResetGroup.place) k
    ]);
  }
  for (final k in changes.keys) {
    if (covered.contains(k)) continue;
    final name = resetGroupName(k);
    if (name != null && !parts.contains(name)) parts.add(name);
  }
  return parts.length <= 3 ? parts : [...parts.take(3), '…'];
}

class _HousemateChangedCardState extends State<HousemateChangedCard> {
  bool _closed = false;

  // Review 6, §13.3 (R4-A): who changed what.
  String _name = '';
  Map<String, List<Object?>> _what = const {};
  // 25.15.1: what only differs from this phone (not changed by them).
  Map<String, List<Object?>> _here = const {};

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final all = await SharedSettingsStore.changedWhat();
    final them = await SharedSettingsStore.changedByThem();
    final what = them == null
        ? all
        : {
            for (final e in all.entries)
              if (them.contains(e.key)) e.key: e.value
          };
    final here = them == null
        ? const <String, List<Object?>>{}
        : {
            for (final e in all.entries)
              if (!them.contains(e.key)) e.key: e.value
          };
    final slot = await SharedSettingsStore.changedDevice();
    final name = slot == null ? '' : await PhoneNames.otherIn(slot);
    if (mounted) {
      setState(() {
        _what = what;
        _here = here;
        _name = name;
      });
    }
  }

  Future<void> _close() async {
    setState(() => _closed = true);
    await SharedSettingsStore.clearChanged();
  }

  Future<void> _look() async {
    final nav = Navigator.of(context);
    setState(() => _closed = true);
    await nav.push(MaterialPageRoute<void>(
        builder: (_) => HouseholdScreen(onSettingsTaken: (s) {
              useLanguage(s.language);
              useTheme(s.appTheme);
              usePlaceZone(s.tzName);
              nav.pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                      builder: (_) => const SunMomentHome()),
                  (_) => false);
            })));
    await SharedSettingsStore.clearChanged();
  }

  @override
  Widget build(BuildContext context) {
    if (_closed) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('huisgenoot_veranderd'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          // Spacing standard (21 Nov 2026): 16 at the top, title to
          // line 4.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.group_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.huisgenootVeranderd,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              // Review 6, §13.3 (R4-A): what changed, and whose phone.
              if (housemateChangeParts(_what,
                      rtl: Directionality.of(context) == TextDirection.rtl)
                  case final parts when parts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                    '${_name.isEmpty ? '' : '${PhoneNames.display(_name)}: '}${parts.join(' · ')}',
                    key: const ValueKey('huisgenoot_veranderd_wat'),
                    style: theme.textTheme.bodyMedium),
              ],
              // 25.15.1: what differs, but was not changed by them.
              if (housemateChangeParts(_here,
                      rtl: Directionality.of(context) == TextDirection.rtl)
                  case final parts when parts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(S.huisgenootEigenAnders(parts.join(' · ')),
                    key: const ValueKey('huisgenoot_veranderd_hier'),
                    style: theme.textTheme.bodyMedium),
              ],
              EndButtons(
                children: [
                  TextButton(
                      key: const ValueKey('huisgenoot_veranderd_niet'),
                      onPressed: _close,
                      child: Text(S.nietNu)),
                  TextButton(
                      key: const ValueKey('huisgenoot_veranderd_bekijk'),
                      onPressed: _look,
                      child: Text(S.huisgenootBekijken)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// P031-0: once on Today after a housemate made a new pairing code: who
/// made it (when that phone has a name) and the way to fill it in. Without
/// it the household quietly splits: this phone keeps writing into the old
/// one.
class HouseholdMovedCard extends StatelessWidget {
  /// The name of the phone that made the new code; '' when it had none.
  final String by;
  final VoidCallback onClose;
  const HouseholdMovedCard(
      {super.key, required this.by, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('huis_nieuwe_code_kaart'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.group_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.huisNieuweCodeTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(S.huisNieuweCodeKaart(by.isEmpty ? by : PhoneNames.display(by)),
                  style: theme.textTheme.bodyMedium),
              EndButtons(
                children: [
                  TextButton(
                      key: const ValueKey('huis_nieuwe_code_niet'),
                      onPressed: () {
                        onClose();
                        MovedNotice.close();
                      },
                      child: Text(S.nietNu)),
                  TextButton(
                      key: const ValueKey('huis_nieuwe_code_invullen'),
                      onPressed: () {
                        onClose();
                        MovedNotice.close();
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) =>
                                const HouseholdScreen(enterCode: true)));
                      },
                      child: Text(S.huisCodeInvullen)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
