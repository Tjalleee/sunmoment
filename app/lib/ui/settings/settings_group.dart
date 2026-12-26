/// What the Settings groups (settings/*_group.dart) share: the screen's
/// state as [SettingsHost], the base class [SettingsGroup] and the card
/// every group is drawn in. Split from settings_screen.dart (review 4,
/// nr. 53).
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../core/place_clock.dart';
import '../../data/access.dart';
import '../../data/savings.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../../sync/household.dart';
import '../adaptive.dart';
import '../announce.dart';
import '../calm_column.dart';
import '../icon_scale.dart';
import '../theme.dart';
import '../whole_words.dart';
import '../app_icon.dart';
import '../bar_action.dart';

/// The Settings screen's state, as its groups use it: the settings, the
/// state that lives as long as the screen (the price fields, what was
/// loaded) and the actions several groups share.
abstract interface class SettingsHost {
  BuildContext get context;
  bool get mounted;
  void setState(VoidCallback fn);
  Settings get s;

  /// Opened from "Stroomprijs invullen" / "Kies je goedkope uren"
  /// ([SettingsScreen.openTariff], [SettingsScreen.openContract]).
  bool get toContract;
  bool get openTariff;

  /// Fixer 99 (r254): the fold "Meer details" of the panels starts open
  /// ([SettingsScreen.openPanelDetails]).
  bool get openPanelDetails;

  /// Review 6, §12.2 (R3-E): the number of panels before the first step
  /// of − or +, for "Ongedaan maken"; null again once undone.
  abstract int? panelsBeforeSteps;

  /// The planned price that went when the price field was emptied: typed
  /// again while Settings is open, it is back (contract_group.dart).
  abstract PriceChange? droppedPriceChange;

  /// Batch UI (P012-0): the same for the roof parts' counts.
  abstract List<RoofPart>? partsBeforeSteps;
  abstract int? panelsBeforePlugIn;
  abstract bool twoSidedBeforePlugIn;

  /// Batch UI (P008-1): the roof's tilt and direction before "only
  /// plug-in" was chosen; they return when the roof is chosen back.
  abstract double? tiltBeforePlugIn;
  abstract double? azimuthBeforePlugIn;
  double? get yearlyAtOpen;
  double get calibrationAtOpen;

  /// Fixer 12: the place is still the one of when Settings opened (a move
  /// starts the learned correction over).
  bool get placeAsAtOpen;
  Access? get access;
  Household? get household;
  bool get householdLost;
  List<String> get logEntries;
  Future<void> loadAccess();

  TextEditingController get yearlyCtrl;
  OwnTariff? get ownHere;
  TextEditingController get priceCtrl;
  TextEditingController get exportCtrl;
  TextEditingController get costCtrl;
  GlobalKey get tariffKey;
  String amountText(double? v);

  Future<void> save();
  Future<bool> enableNotifications(void Function() apply, void Function() undo);
  Future<void> eveningOnForAway({String? what, VoidCallback? undo});
  void restartWith(Settings imported);

  /// Opens the group "SunMoment volledig" and scrolls to it.
  void openFullGroup();

  /// Update 2 (u2settings, D8): the messages, the widget and the
  /// shortcuts planned again now, when the settings changed since the
  /// last time (a pause must hold at once, not only once Settings closes).
  Future<void> replanNow();
}

/// Group BR: the lock line of a part of Settings that belongs to the full
/// version ("Auto en boiler horen bij de volledige versie.") with the way
/// to it, as the messages group has.
class FullVersionLine extends StatelessWidget {
  const FullVersionLine({super.key, required this.text, required this.onOpen});
  final String text;

  /// Opens "SunMoment volledig" ([SettingsHost.openFullGroup]).
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconLine(
            icon: (size) => AppIcon(Icons.lock_outline,
                size: size,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            child: Text(text),
          ),
          TextButton(
            style: startEdgeLink(),
            onPressed: onOpen,
            child: Text(S.volledigTitel),
          ),
          const SizedBox(height: 4),
        ],
      );
}

/// One group of the Settings screen. Not a widget: [build] is called by
/// the screen's state, so the group's card ([SettingsGroupCard]) sits in
/// the tree where it always did (its key, its open/closed state). The
/// getters pass through to [host], so a group reads as a part of the
/// screen's state.
abstract class SettingsGroup {
  const SettingsGroup(this.host);
  final SettingsHost host;

  Widget build();

  BuildContext get context => host.context;
  bool get mounted => host.mounted;
  void setState(VoidCallback fn) => host.setState(fn);
  Settings get s => host.s;
  bool get toContract => host.toContract;
  bool get openTariff => host.openTariff;

  int? get panelsBeforePlugIn => host.panelsBeforePlugIn;
  set panelsBeforePlugIn(int? v) => host.panelsBeforePlugIn = v;
  bool get twoSidedBeforePlugIn => host.twoSidedBeforePlugIn;
  set twoSidedBeforePlugIn(bool v) => host.twoSidedBeforePlugIn = v;
  double? get tiltBeforePlugIn => host.tiltBeforePlugIn;
  set tiltBeforePlugIn(double? v) => host.tiltBeforePlugIn = v;
  double? get azimuthBeforePlugIn => host.azimuthBeforePlugIn;
  set azimuthBeforePlugIn(double? v) => host.azimuthBeforePlugIn = v;
  double? get yearlyAtOpen => host.yearlyAtOpen;
  double get calibrationAtOpen => host.calibrationAtOpen;
  Access? get access => host.access;
  Household? get household => host.household;
  bool get householdLost => host.householdLost;
  List<String> get logEntries => host.logEntries;
  Future<void> loadAccess() => host.loadAccess();

  TextEditingController get yearlyCtrl => host.yearlyCtrl;
  OwnTariff? get ownHere => host.ownHere;
  TextEditingController get priceCtrl => host.priceCtrl;
  TextEditingController get exportCtrl => host.exportCtrl;
  TextEditingController get costCtrl => host.costCtrl;
  GlobalKey get tariffKey => host.tariffKey;
  String amountText(double? v) => host.amountText(v);

  Future<void> save() => host.save();
  Future<bool> enableNotifications(
          void Function() apply, void Function() undo) =>
      host.enableNotifications(apply, undo);
  Future<void> eveningOnForAway({String? what, VoidCallback? undo}) =>
      host.eveningOnForAway(what: what, undo: undo);
  void restartWith(Settings imported) => host.restartWith(imported);
  Future<void> replanNow() => host.replanNow();
}

/// Review 5, §8.8: how a group widget with explicit inputs changes the
/// settings: the screen applies [change] in its `setState` and saves
/// (`setState(change); save();`, as every group did by hand).
typedef SettingsEdit = void Function(VoidCallback change);

/// "07:05" for an hour and minute of the settings.
String settingsClock(int hour, int minute) =>
    hhmm(DateTime(2000, 1, 1, hour, minute));

/// Space between two questions inside a group.
const settingsGap = SizedBox(height: 24);

/// The title of one part of a card with two ("Stroom en prijs": how you
/// pay, your price; review 4, #22).
class SettingsPartTitle extends StatelessWidget {
  final String text;
  const SettingsPartTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        // Spacing standard (21 Nov 2026): the 24 above comes from the
        // line or the question before it; 8 below.
        padding: const EdgeInsets.only(bottom: 8),
        child: Semantics(
          header: true,
          // 30 Nov 2026: whole words with large letters, as the group
          // titles ("Benachrichtigungen").
          child: WholeWordsText(text,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600)),
        ),
      );
}

/// A small label above a bundle of groups.
class SettingsSectionLabel extends StatelessWidget {
  final String text;
  const SettingsSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Semantics(
        header: true,
        child: Text(text,
            style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant)),
      ),
    );
  }
}

/// Review 6, §12.4 (R3-E): around the groups of Settings. One group is
/// open at a time: opening one closes the other (the screen could grow
/// six screens long). The tapped heading stays put, or, low on the
/// screen, goes to the top in the same motion ([SettingsScrollAnchor]).
/// Without it (a group on its own, in a test) every group opens
/// and closes by itself.
class SettingsAccordion extends InheritedWidget {
  /// The key of the group that is open, or null.
  final ValueNotifier<Key?> open;
  const SettingsAccordion({super.key, required this.open, required super.child});

  /// Tests that look at every group at once (test/helpers_settings.dart)
  /// keep them all open.
  @visibleForTesting
  static bool debugKeepOpen = false;

  /// Tests that go straight to a part of a group: the seven groups
  /// (kernflow A5) start open, so every part is on the screen.
  @visibleForTesting
  static bool debugAllOpen = false;

  static ValueNotifier<Key?>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsAccordion>()?.open;

  @override
  bool updateShouldNotify(SettingsAccordion oldWidget) =>
      open != oldWidget.open;
}

/// Review 6, §12.1 (R3-E): the one message after a change in Settings,
/// "Gewijzigd: … · Ongedaan maken". [undo] puts back what the change
/// took (it runs in the screen's setState, and the settings are saved
/// after it). One at a time: a newer change replaces the message.
///
/// [extra]: one more sentence after "Gewijzigd: …" (batch UI, P029-2:
/// the panels that turned along with a move across the equator).
void settingsChanged(SettingsHost host, String what, VoidCallback undo,
    {String? extra, Object? steps}) {
  final messenger = ScaffoldMessenger.maybeOf(host.context);
  if (messenger == null) return;
  final said = extra == null
      ? S.gewijzigd(what)
      : '${S.gewijzigd(what)}. $extra';
  // The next − or + of a run: the bar stays where it is and only its
  // words change, instead of coming in again at every tap. In its last
  // seconds a new bar comes, so there is always time to undo.
  if (steps != null &&
      stepsUndoShowing(steps) &&
      identical(_stepsHost, host) &&
      _stepsAge.elapsed < const Duration(seconds: 5)) {
    _stepsText.value = said;
    _stepsUndo = undo;
    return;
  }
  // A text and an undo of its own for each bar: one on its way out keeps
  // the words it had.
  final text = _stepsText = ValueNotifier(said);
  _stepsUndo = undo;
  _stepsHost = host;
  _stepsAge
    ..reset()
    ..start();
  messenger
    ..clearSnackBars()
    // Animation pass: swapped in place, one entry, not out-then-in.
    ..removeCurrentSnackBar();
  showSettingsUndo(
      messenger,
      SnackBar(
        key: const ValueKey('gewijzigd'),
        duration: const Duration(seconds: 10),
        // Update 2 (u2settings, D38): with an action a bar persists by
        // default (it never timed out and followed the user to Today).
        persist: keepBar(host.context),
        content: ValueListenableBuilder<String>(
            valueListenable: text, builder: (_, said, _) => Text(said)),
        action: BarAction(
            label: S.ongedaanMaken,
            onPressed: () {
              if (!host.mounted) return;
              host.setState(_stepsUndo ?? undo);
              host.save();
              announce(host.context, S.ongedaanGemaakt);
            }),
      ));
  _stepsBar = steps == null ? null : _undoBar;
  _stepsKind = steps;
}

/// Fixer 12: the bar of the run of − and + steps of kind [_stepsKind]
/// ([settingsChanged] `steps`), while it shows.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _stepsBar;
Object? _stepsKind;
SettingsHost? _stepsHost;
VoidCallback? _stepsUndo;
ValueNotifier<String> _stepsText = ValueNotifier('');
final _stepsAge = Stopwatch();

/// Fixer 12: the "Ongedaan maken" of a run of [kind] steps still shows.
/// Once it timed out or another bar replaced it, the next step starts a
/// new run: the number of before that run's first step is stale.
bool stepsUndoShowing(Object kind) =>
    _undoBar != null && identical(_stepsBar, _undoBar) && _stepsKind == kind;

/// Update 2 (u2settings, D38): the undo bar Settings shows now, if any.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _undoBar;

/// Shows [bar], an "Ongedaan maken" of Settings ([settingsChanged], the
/// country's), remembered so it goes when Settings closes
/// ([hideSettingsUndo]): its undo only works while the screen is there.
void showSettingsUndo(ScaffoldMessengerState messenger, SnackBar bar) {
  final c = messenger.showSnackBar(bar);
  _undoBar = c;
  c.closed.then((_) {
    if (identical(_undoBar, c)) _undoBar = null;
  });
}

/// Lux 11: a message of Settings ("Back-up gemaakt", "Meldingen
/// geweigerd" ...) right away: an open "Gewijzigd" bar (ten seconds, and
/// for good with a screen reader) goes first, as in [settingsChanged],
/// so the outcome of a tap is not held back behind it.
///
/// Group H (round 2): said on iPhone too, as [showSaidBar] does: VoiceOver
/// does not read the bar by itself, so "Meldingen geweigerd" or "Bewaren
/// mislukt" after a tap in Settings went unheard there.
void showSettingsMessage(ScaffoldMessengerState? messenger, SnackBar bar) {
  if (messenger == null) return;
  if (bar.content case Text(:final data?) when messenger.mounted) {
    announce(messenger.context, data, alsoShown: true);
  }
  messenger
    ..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(bar);
}

/// Update 2 (u2settings, D38): Settings closes: its undo bar goes too
/// (on Today its button did nothing).
void hideSettingsUndo() {
  final c = _undoBar;
  _undoBar = null;
  try {
    c?.close();
  } catch (_) {
    // Gone already.
  }
}

/// Review 6, §12.1 (R3-E): before one of the big switches (panels yes or
/// no, the country, the place, the kind of contract): "Je plan verandert.
/// Doorgaan?". True to go on.
Future<bool> confirmPlanChange(BuildContext context, {String? what}) =>
    askConfirm(context,
        title: S.planVerandertVraag,
        body: what,
        no: S.annuleren,
        yes: S.doorgaanKnop,
        yesKey: const ValueKey('plan_verandert_ja'));

/// Kernflow round A, A5 (internal notes §6, 13 November
/// 2026): Settings has six groups, seven since help stands apart (28 Nov
/// 2026). Inside one of them every
/// [SettingsGroupCard] (the thirteen groups of before, with their keys)
/// is drawn flat: its title as the heading of a part, then its fields,
/// always open. [title]: the group's own title; a part with that same
/// title gets no heading of its own.
class SettingsFlat extends InheritedWidget {
  final String title;

  /// The group's summary when it is one part's own (the language, the
  /// trial): that part does not repeat it under its heading.
  final String? summary;
  const SettingsFlat(
      {super.key, required this.title, this.summary, required super.child});

  static SettingsFlat? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFlat>();

  @override
  bool updateShouldNotify(SettingsFlat oldWidget) =>
      title != oldWidget.title || summary != oldWidget.summary;
}

/// One of the seven groups of Settings (kernflow A5, §6): a card that opens
/// on a tap, with [parts] (the groups of before) drawn flat inside it,
/// a line between them. Without [summary]: the parts' summaries, as far
/// as they fit on one line.
SettingsGroupCard settingsMainGroup(
    {required ValueKey<String> key,
    required IconData icon,
    required String title,
    String? summary,
    required List<Widget> parts,
    bool initiallyExpanded = false}) {
  // What two parts both say ("stil t/m 21 nov." under the notifications
  // and under home and away) stands once.
  final lines = <String>[];
  for (final p in parts) {
    if (p is! SettingsGroupCard || p.summary == null) continue;
    for (final piece in p.summary!.split(' · ')) {
      if (!lines.contains(piece)) lines.add(piece);
    }
  }
  final line = summary ?? (lines.isEmpty ? null : lines.join(' · '));
  return SettingsGroupCard(
    key: key,
    icon: icon,
    title: title,
    summary: line,
    initiallyExpanded: initiallyExpanded,
    contains: [for (final p in parts) ?p.key],
    children: [
      SettingsFlat(
        title: title,
        // Only a summary taken from one part ([summary]) is not said
        // again under that part's heading.
        summary: summary,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, p) in parts.indexed) ...[
              if (i > 0) const _PartGap(),
              p,
            ],
          ],
        ),
      ),
    ],
  );
}

/// Between two parts of a group. u2a11y (D90): 48, so 24 on each side of
/// the line, as the questions around it (settingsGap); 40 was off scale.
class _PartGap extends StatelessWidget {
  const _PartGap();

  @override
  Widget build(BuildContext context) => const Divider(height: 48);
}

/// A settings group that opens on a tap, with a one-line summary, so the
/// screen starts as a short list instead of one long page. Each group is a
/// card of its own. Inside one of the seven groups ([SettingsFlat]) it is a
/// part of that group: a heading and its fields.
class SettingsGroupCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? summary;
  final List<Widget> children;

  /// The keys of the parts inside (kernflow A5): opening one of them from
  /// elsewhere ("Ja, ander dak" opens the panels) opens this group.
  final List<Key> contains;
  const SettingsGroupCard(
      {super.key,
      required this.icon,
      required this.title,
      this.summary,
      this.initiallyExpanded = false,
      this.contains = const [],
      required this.children});

  final bool initiallyExpanded;

  @override
  State<SettingsGroupCard> createState() => _SettingsGroupCardState();
}

class _SettingsGroupCardState extends State<SettingsGroupCard>
    with TickerProviderStateMixin {
  ValueNotifier<Key?>? _open;

  /// Open or closed, as the user (or [SettingsAccordion]) last asked.
  late bool _expanded =
      widget.initiallyExpanded || SettingsAccordion.debugAllOpen;

  // lux-4 (the old opening was jerky and too fast): how far the group is open,
  // 0 to 1, already along [kExpandCurve]. An ExpansionTile ran its own
  // controller back from where it was: a group still half open closed in about
  // 120 ms, from the steep middle of the curve, while the tapped one opened in
  // 300 ms. [_setExpanded] always takes the full 300 ms from where the group
  // is, with a soft start and a soft end.
  late final _size = AnimationController(
      vsync: this, value: _expanded ? 1 : 0, duration: kExpandDuration);

  // Owner, 24 Nov 2026 ("nog steeds schokkerig"): runs while this group
  // opens or closes (and the open one above it closes), and drives where
  // the tapped heading is on the screen ([SettingsScrollAnchor]): under
  // the finger, or, low on the screen, up to the top in the same motion.
  // It was a glide to the top after the opening: a second motion, after
  // the heading had already been pushed up by the group that closed.
  late final _settle =
      AnimationController(vsync: this, duration: kExpandDuration);

  // Owner, 24 Nov 2026: what is inside is built once, a frame or so after
  // the screen, and kept while the group is closed: it was built in the
  // frame of the tap (the heaviest frame of all), and a part that reads
  // something first (the backup, the price in the store) grew a moment
  // after the group had opened. One group per frame
  // ([_SettingsGroupWarmUp]).
  bool _keep = false;
  bool _queued = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A part of a group has no open or closed state of its own.
    final flat = SettingsFlat.maybeOf(context) != null;
    if (!flat && !_queued) {
      _queued = true;
      _SettingsGroupWarmUp.add(this);
    }
    final open = flat ? null : SettingsAccordion.maybeOf(context);
    if (open != _open) {
      _open?.removeListener(_otherOpened);
      _open = open?..addListener(_otherOpened);
    }
  }

  @override
  void dispose() {
    _SettingsGroupWarmUp.remove(this);
    _open?.removeListener(_otherOpened);
    _settle.dispose();
    _size.dispose();
    super.dispose();
  }

  /// The fields as last built, shown while the group is closed: a change
  /// anywhere on the screen builds the open group in that frame, and the
  /// closed ones after it, one per frame ([_SettingsGroupWarmUp]). All
  /// seven in one frame made every switch stutter on a slow phone.
  Widget? _held;
  bool _outdated = false;

  @override
  void didUpdateWidget(SettingsGroupCard old) {
    super.didUpdateWidget(old);
    if (_held == null || _expanded || _size.value > 0) return;
    if (!_outdated) _SettingsGroupWarmUp.add(this);
    _outdated = true;
  }

  void _warm() {
    if (mounted && (!_keep || _outdated)) {
      setState(() {
        _keep = true;
        _outdated = false;
      });
    }
  }

  void _otherOpened() {
    if (SettingsAccordion.debugKeepOpen || SettingsAccordion.debugAllOpen) {
      return;
    }
    final open = _open?.value;
    final mine = open == widget.key || widget.contains.contains(open);
    // Not tapped here: [_changed] does not hold this card's heading (the
    // controller calls it too, and the heading to hold is the tapped one).
    _byOther = true;
    try {
      if (open != null && !mine && _expanded) {
        _setExpanded(false);
      }
      // Opened from elsewhere ("Ja, ander dak" opens the panels' group).
      if (open != null && mine && !_expanded) {
        _setExpanded(true);
      }
    } finally {
      _byOther = false;
    }
  }

  bool _byOther = false;

  /// Opens or closes the group: the full [kExpandDuration] along
  /// [kExpandCurve] from where it is now, also halfway; at once with
  /// "less movement".
  void _setExpanded(bool expanded) {
    if (expanded == _expanded) return;
    setState(() => _expanded = expanded);
    final target = expanded ? 1.0 : 0.0;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _size.value = target;
    } else {
      _size.animateTo(target,
          duration: kExpandDuration, curve: kExpandCurve);
    }
    _changed(expanded);
  }

  void _changed(bool expanded) {
    // lux-4: a field in the group that closes lets go, so the keyboard
    // does not stay up over the group that opens (on Android a tap
    // outside a field keeps its focus). Only a field: with a keyboard the
    // focus is on this heading, and stays there.
    final focus = FocusManager.instance.primaryFocus;
    if (focus?.context?.findAncestorWidgetOfExactType<EditableText>() !=
        null) {
      focus!.unfocus();
    }
    final open = _open;
    if (open == null || widget.key == null) return;
    if (SettingsAccordion.debugKeepOpen || SettingsAccordion.debugAllOpen) {
      return;
    }
    // Before the other group starts to close: where the heading is now.
    if (!_byOther) _hold(opening: expanded);
    if (expanded) {
      open.value = widget.key;
    } else if (open.value == widget.key ||
        widget.contains.contains(open.value)) {
      open.value = null;
    }
  }

  /// Keeps this card's heading where it was tapped, while this group and
  /// the one that closes change height ([SettingsScrollAnchor]).
  void _hold({required bool opening}) {
    final anchor =
        context.findAncestorRenderObjectOfType<RenderSettingsScrollAnchor>();
    final card = context.findRenderObject();
    final position = Scrollable.maybeOf(context)?.position;
    if (anchor == null || card is! RenderBox || position == null) return;
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _settle.duration = still ? Duration.zero : kExpandDuration;
    anchor.hold(card, position, _settle,
        opening: opening,
        closedHeight: opening ? null : _headerHeight(card));
    _settle.forward(from: 0);
  }

  /// The card's height once closed: its heading and the space under it.
  double? _headerHeight(RenderBox card) {
    RenderBox? header;
    void visit(Element e) {
      if (header != null) return;
      if (e.widget is ListTile) {
        header = e.findRenderObject() as RenderBox?;
        return;
      }
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
    final h = header;
    if (h == null || !h.hasSize) return null;
    // The 12 below the card ([build]'s Padding).
    return h.size.height + 12;
  }

  /// The heading, as an ExpansionTile draws it: the colours and the
  /// chevron follow how far the group is open, and a screen reader hears
  /// whether it is open.
  Widget _header(
      {required Widget leading,
      required Widget title,
      Widget? subtitle,
      double? titleGap}) {
    final colors = Theme.of(context).colorScheme;
    final l = MaterialLocalizations.of(context);
    final hint = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => _expanded
          ? '${l.collapsedHint}\n ${l.expansionTileExpandedHint}'
          : '${l.expandedHint}\n ${l.expansionTileCollapsedHint}',
      _ => _expanded ? l.collapsedHint : l.expandedHint,
    };
    return Semantics(
      hint: hint,
      onTapHint: _expanded
          ? l.expansionTileExpandedTapHint
          : l.expansionTileCollapsedTapHint,
      child: AnimatedBuilder(
        animation: _size,
        builder: (context, _) => ListTileTheme.merge(
          iconColor: Color.lerp(colors.onSurfaceVariant, colors.primary,
              Curves.easeIn.transform(_size.value)),
          textColor: colors.onSurface,
          child: ListTile(
            onTap: () => _setExpanded(!_expanded),
            contentPadding:
                const EdgeInsetsDirectional.fromSTEB(16, 4, 12, 4),
            horizontalTitleGap: titleGap,
            leading: leading,
            title: title,
            subtitle: subtitle,
            trailing: Transform.rotate(
                angle: _size.value * math.pi,
                child: const AppIcon(Icons.expand_more)),
          ),
        ),
      ),
    );
  }

  /// The fields, clipped to how far the group is open. Built a frame
  /// after the screen and kept while closed ([_keep]): no build in the
  /// frame of the tap, nothing that grows once open.
  Widget _body() {
    final open = _expanded || _size.value > 0;
    if (open) _outdated = false;
    if ((_keep || open) && (!_outdated || _held == null)) {
      _held = Padding(
        // Spacing standard (21 Nov 2026): 12 under the heading, 16
        // at the bottom of the card.
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.children,
        ),
      );
    }
    return AnimatedBuilder(
      animation: _size,
      builder: (context, child) {
        final closed = !_expanded && _size.value == 0;
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: _size.value,
            child: Offstage(
              offstage: closed,
              child: TickerMode(enabled: !closed, child: child!),
            ),
          ),
        );
      },
      child: _held ?? const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final icon = widget.icon;
    final title = widget.title;
    final summary = widget.summary;
    // Kernflow A5: a part of one of the seven groups: a heading (unless
    // it is the group's own title) and the fields, always open.
    if (SettingsFlat.maybeOf(context) case final flat?) {
      // Rows that come and go with a choice open and close calmly.
      return CalmColumn(
        children: [
          if (title != flat.title) ...[
            SettingsPartTitle(title),
            // Its state in one line, as the card's summary was.
            if (summary != null && summary != flat.summary)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: WholeWords(child: Text(summary,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant))),
              ),
          ],
          ...widget.children,
        ],
      );
    }
    final sun = SunColors.of(context);
    final cardTheme = Theme.of(context).cardTheme;
    final big = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    // §14.3: the round mark and its icon grow with large text.
    // Not on a narrow phone: there the title needs that room (its words
    // shrink to fit, and each title then had a size of its own).
    final tight = big && MediaQuery.sizeOf(context).width < 400;
    final mark = tight ? 36.0 : scaledIconSize(context, 36);
    // Drawn as the app's cards, but not a Card: the roof parts inside are
    // the cards of this screen.
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cardTheme.color,
        shape: cardTheme.shape,
        // Refinement 2026-11: the same soft lift as a Card (theme.dart).
        elevation: cardTheme.elevation ?? 0,
        shadowColor: cardTheme.shadowColor,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(
              titleGap: tight ? 8 : null,
              leading: Container(
                width: mark,
                height: mark,
                // Refinement 2026-11: the sun-tinted disc with a hairline
                // ring a shade firmer than its fill, so its edge is crisp
                // on the white card instead of a soft blot.
                decoration: BoxDecoration(
                    color: sun.sun.withValues(alpha: 0.18),
                    border: Border.all(
                        color: sun.sun.withValues(alpha: 0.32), width: 1),
                    shape: BoxShape.circle),
                child: AppIcon(icon, size: mark * 20 / 36, color: sun.sunText),
              ),
              // Review 6, §1.23 and §1.24 (R6-D2): with large letters one
              // line cut the summary off ("Proefperiode: no…"): then up to
              // three lines, and neither the title nor the summary breaks
              // inside a word ("Be / nachrichtigungen").
              title: big ? WholeWordsText(title) : Text(title),
              // Review 7, fix 20: with large letters the group's name only
              // (the summary made the closed list three times as long).
              // P017-5: two lines at normal size, so a long summary is not
              // cut off inside a word as often.
              subtitle: summary == null || big
                  ? null
                  : Text(summary,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            _body(),
          ],
        ),
      ),
    );
  }
}

/// Around the groups: knows whether the screen is still coming in
/// ([_SettingsGroupWarmUp] waits for that). Its own widget, so a change of
/// the route builds nothing else again.
class SettingsArriving extends StatefulWidget {
  final Widget child;
  const SettingsArriving({super.key, required this.child});

  static bool isSo(BuildContext context) {
    final a = context
        .findAncestorStateOfType<_SettingsArrivingState>()
        ?._animation;
    return a != null && a.isAnimating;
  }

  @override
  State<SettingsArriving> createState() => _SettingsArrivingState();
}

class _SettingsArrivingState extends State<SettingsArriving> {
  Animation<double>? _animation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animation = ModalRoute.of(context)?.animation;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Builds what is inside the closed groups, one group per frame, once the
/// screen is up ([_SettingsGroupCardState._keep]).
abstract final class _SettingsGroupWarmUp {
  static final _waiting = <_SettingsGroupCardState>[];
  static bool _planned = false;

  static void add(_SettingsGroupCardState card) {
    _waiting.add(card);
    _plan();
  }

  static void remove(_SettingsGroupCardState card) => _waiting.remove(card);

  static void _plan() {
    if (_planned || _waiting.isEmpty) return;
    _planned = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _planned = false;
      if (_waiting.isEmpty) return;
      // Not while the screen still slides in: seven heavy frames made that
      // motion stutter. A group tapped before is built by the tap.
      if (SettingsArriving.isSo(_waiting.first.context)) {
        _plan();
        return;
      }
      _waiting.removeAt(0)._warm();
      _plan();
      SchedulerBinding.instance.scheduleFrame();
    });
  }
}

/// Owner, 24 November 2026 (internal notes):
/// around everything in the Settings list. While a group opens or closes,
/// the heading that was tapped stays where it is on the screen, even as
/// the open group above it closes: the list's offset is set in the same
/// layout as the heights change, so the heading never jumps, not even for
/// one frame. A heading low on the screen goes up to the top in the same
/// 300 ms, with the same curve: one motion. A group that closes at the end
/// of the list comes down evenly over those 300 ms, not in a snap at the
/// end. Without a group being tapped it does nothing.
class SettingsScrollAnchor extends SingleChildRenderObjectWidget {
  const SettingsScrollAnchor({super.key, super.child});

  @override
  RenderSettingsScrollAnchor createRenderObject(BuildContext context) =>
      RenderSettingsScrollAnchor();
}

class RenderSettingsScrollAnchor extends RenderProxyBox {
  RenderBox? _card;
  ScrollPosition? _position;
  Animation<double>? _time;

  /// Where the card's top is on the screen, as its offset in this box
  /// minus the list's offset: at the tap, and at the end of the motion.
  double _from = 0, _to = 0;

  /// The part of the 300 ms the motion takes: all of it, but less when a
  /// group closes at the end of a list that then fits on the screen (the
  /// heading must be down by the time the list's end comes up).
  double _span = 1;

  /// This box's height at the last layout.
  double? _height;

  /// Below this part of the screen an opened heading goes to the top.
  @visibleForTesting
  static double lowOnScreen = 0.4;

  double _top(RenderBox card) =>
      card.localToGlobal(Offset.zero, ancestor: this).dy;

  /// From now until [time] (0 to 1 over the 300 ms) completes: keep
  /// [card] where it is, or move it as said above. [closedHeight]: the
  /// card's height once closed, when it closes.
  void hold(RenderBox card, ScrollPosition position, Animation<double> time,
      {required bool opening, double? closedHeight}) {
    _release();
    if (!hasSize ||
        !card.attached ||
        !position.hasPixels ||
        !position.hasContentDimensions ||
        !position.hasViewportDimension) {
      return;
    }
    final pixels = position.pixels;
    final min = position.minScrollExtent, max = position.maxScrollExtent;
    _from = _top(card) - pixels;
    _to = _from;
    _span = 1;
    if (opening) {
      // Low on the screen: what opens would be out of sight.
      if (_from > position.viewportDimension * lowOnScreen) _to = 0;
    } else if (closedHeight != null) {
      // Closing at the end of the list: the list gets shorter than the
      // screen below the heading, so the heading must come down.
      final shrink = math.max(0.0, card.size.height - closedHeight);
      final end = math.min(pixels, math.max(min, max - shrink));
      _to = _from + pixels - end;
      // The whole list fits on the screen before the group is closed:
      // down by then, with the same soft start and end.
      if (max - shrink < min && shrink > 0 && pixels > end) {
        final fits = ((max - min) / shrink).clamp(0.0, 1.0);
        var lo = 0.0, hi = 1.0;
        for (var i = 0; i < 24; i++) {
          final mid = (lo + hi) / 2;
          if (kExpandCurve.transform(mid) < fits) {
            lo = mid;
          } else {
            hi = mid;
          }
        }
        _span = math.max(lo, 0.05);
      }
    }
    _card = card;
    _position = position;
    _time = time..addListener(markNeedsLayout);
  }

  void _release() {
    _time?.removeListener(markNeedsLayout);
    _time = null;
    _card = null;
    _position = null;
  }

  @override
  void detach() {
    _release();
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    final card = _card, position = _position, time = _time;
    final before = _height;
    _height = size.height;
    if (card == null || position == null || time == null) return;
    // The card went, or the user took over (a drag): let go.
    if (!card.attached ||
        !position.hasPixels ||
        position.isScrollingNotifier.value) {
      _release();
      return;
    }
    final along = kExpandCurve.transform(math.min(1.0, time.value / _span));
    final want = _top(card) - (_from + (_to - _from) * along);
    final max = math.max(position.minScrollExtent,
        position.maxScrollExtent + size.height - (before ?? size.height));
    final pixels = want.clamp(position.minScrollExtent, max).toDouble();
    if ((pixels - position.pixels).abs() > 0.01) {
      position.correctBy(pixels - position.pixels);
    }
    if (time.isCompleted) _release();
  }
}

/// LUX-3: rows that come and go under a choice change height smoothly
/// ([kExpandDuration], [kExpandCurve], from the top) instead of jumping
/// in one frame. With less motion it is just [child] (a zero-length
/// AnimatedSize trips a layout assert). An empty state is best a
/// `SizedBox(width: double.infinity)`.
Widget settingsGrow(BuildContext context, Widget child) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false
        ? child
        : AnimatedSize(
            duration: kExpandDuration,
            curve: kExpandCurve,
            alignment: Alignment.topCenter,
            child: child);
