import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'hands_free.dart' show nextPlace;

/// GROUP-AP (round 7): a clear ring around what has the keyboard's focus.
///
/// With a keyboard, a switch or a remote (Tab, arrow keys) Flutter's
/// buttons show focus only as a faint tint: Material 3 lays 10 % of the
/// text colour over a button, and a list row or a chip changes by less.
/// On a white card that is hard to see (WCAG 2.4.7, focus visible). This
/// draws a 3 dp ring in the theme's primary colour around the focused
/// control, over every screen, dialog and sheet; only while Flutter is in
/// keyboard mode (FocusHighlightMode.traditional), never after a touch.
///
/// It also keeps the keyboard's place. A press can take its own button
/// away (a card that closes, "Wijzig" that becomes two fields) or switch
/// it off ("−" at the lowest value, a button that is busy). Flutter then
/// gives the focus to the button used before it, often far up the screen.
/// Here it goes to what stands there now, and back to the button itself
/// once it can be pressed again.
class KeyboardFocusRing extends StatefulWidget {
  final Widget child;
  const KeyboardFocusRing({super.key, required this.child});

  @override
  State<KeyboardFocusRing> createState() => KeyboardFocusRingState();
}

class KeyboardFocusRingState extends State<KeyboardFocusRing> {
  final _box = GlobalKey();

  /// The ring's rectangle (in this widget's coordinates), or null when no
  /// ring is drawn. For tests.
  @visibleForTesting
  Rect? get ringRect => _ring();

  /// Where the keyboard's focus was: its node, its scope (a page, a
  /// dialog) and its place on the screen when a key was last pressed.
  FocusNode? _was;
  FocusScopeNode? _wasIn;
  Rect _wasAt = Rect.zero;

  /// A button switched off by its own press, and what stands in for it.
  FocusNode? _off;
  FocusNode? _standIn;

  Rect? _place(FocusNode n) {
    final o = n.context == null || !n.context!.mounted
        ? null
        : n.context!.findRenderObject();
    return o is RenderBox && o.attached && o.hasSize
        ? o.localToGlobal(Offset.zero) & o.size
        : null;
  }

  void _remember() {
    final n = FocusManager.instance.primaryFocus;
    final at = n == null || n is FocusScopeNode ? null : _place(n);
    if (at == null) return;
    _was = n;
    _wasIn = n!.enclosingScope;
    _wasAt = at;
  }

  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent) {
      _dropOff();
      _remember();
    }
    return false;
  }

  void _dropOff() {
    _off?.removeListener(_backOn);
    _off = null;
    _standIn = null;
  }

  /// The button that was switched off can be pressed again.
  void _backOn() {
    final off = _off;
    if (off == null || !off.canRequestFocus) return;
    final stands = _standIn;
    _dropOff();
    if (off.context == null ||
        FocusManager.instance.primaryFocus != stands) {
      return;
    }
    off.requestFocus();
  }

  /// Whether the focus just left [_was] because that went away or was
  /// switched off; then it goes to what stands there now.
  void _keepPlace() {
    final was = _was, scope = _wasIn;
    if (was == null || scope == null) return;
    if (FocusManager.instance.highlightMode !=
        FocusHighlightMode.traditional) {
      return;
    }
    final now = FocusManager.instance.primaryFocus;
    if (now == was) return;
    final gone = was.context == null || !was.context!.mounted;
    if (!gone && was.canRequestFocus) return;
    // Another page or dialog, or this one closed: not our business.
    if (scope.context == null ||
        !scope.context!.mounted ||
        now == null ||
        (now != scope && now.enclosingScope != scope)) {
      return;
    }
    _was = null;
    final near = [
      for (final n in scope.traversalDescendants)
        if (n.canRequestFocus && n != was) n
    ];
    final at = [for (final n in near) _place(n) ?? Rect.zero];
    final shown = [
      for (final (i, r) in at.indexed)
        if (!r.isEmpty) i
    ];
    final k = nextPlace(_wasAt, [for (final i in shown) at[i]]);
    if (k == null) return;
    final next = near[shown[k]];
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(next,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
    if (!gone) {
      _dropOff();
      _off = was..addListener(_backOn);
      _standIn = next;
    }
  }

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    FocusManager.instance.addListener(_changed);
    FocusManager.instance.addHighlightModeListener(_modeChanged);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _dropOff();
    FocusManager.instance.removeListener(_changed);
    FocusManager.instance.removeHighlightModeListener(_modeChanged);
    super.dispose();
  }

  void _modeChanged(FocusHighlightMode _) => _changed();

  void _changed() {
    if (!mounted) return;
    // After the frame that moved the focus: the focused control is laid
    // out (scrolled into view) by then.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _keepPlace();
      _remember();
      setState(() {});
    });
  }

  Rect? _ring() {
    if (FocusManager.instance.highlightMode !=
        FocusHighlightMode.traditional) {
      return null;
    }
    final node = FocusManager.instance.primaryFocus;
    final box = _box.currentContext?.findRenderObject();
    if (node == null ||
        node is FocusScopeNode ||
        node.context == null ||
        box is! RenderBox ||
        !box.attached ||
        !box.hasSize) {
      return null;
    }
    final target = node.context!.findRenderObject();
    if (target is! RenderBox || !target.attached || !target.hasSize) {
      return null;
    }
    final topLeft = box.globalToLocal(target.localToGlobal(Offset.zero));
    final r = (topLeft & target.size).inflate(2);
    // A whole screen or page (a scope's own node) needs no ring.
    if (r.width >= box.size.width && r.height >= box.size.height * 0.9) {
      return null;
    }
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return NotificationListener<ScrollNotification>(
      // The ring moves with a scrolled control.
      onNotification: (_) {
        _changed();
        return false;
      },
      child: CustomPaint(
        key: _box,
        foregroundPainter: _RingPainter(_ring(), color),
        child: widget.child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Rect? rect;
  final Color color;
  const _RingPainter(this.rect, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = rect;
    if (r == null) return;
    canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.rect != rect || old.color != color;
}
