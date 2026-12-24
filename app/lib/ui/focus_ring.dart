import 'package:flutter/material.dart';

/// GROUP-AP (round 7): a clear ring around what has the keyboard's focus.
///
/// With a keyboard, a switch or a remote (Tab, arrow keys) Flutter's
/// buttons show focus only as a faint tint: Material 3 lays 10 % of the
/// text colour over a button, and a list row or a chip changes by less.
/// On a white card that is hard to see (WCAG 2.4.7, focus visible). This
/// draws a 3 dp ring in the theme's primary colour around the focused
/// control, over every screen, dialog and sheet; only while Flutter is in
/// keyboard mode (FocusHighlightMode.traditional), never after a touch.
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

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_changed);
    FocusManager.instance.addHighlightModeListener(_modeChanged);
  }

  @override
  void dispose() {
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
      if (mounted) setState(() {});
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
