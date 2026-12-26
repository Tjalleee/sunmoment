/// A column whose rows come and go calmly, and a scroll position that keeps
/// what is on the screen where it is.
library;

import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'theme.dart' show kExpandCurve, kExpandDuration;

/// A [Column] in which a row that appears opens, and the place of a row that
/// goes closes, in [kExpandDuration]: what stands below glides instead of
/// jumping in one frame.
///
/// Only rows that come or go move. A row that changes its own height (a
/// fold, an AnimatedSize) is followed at once, so its own motion is never
/// slowed down a second time. The first build, a hidden column and "less
/// movement" show everything at once.
///
/// Inside a [CalmScrollController] a change above the top of the screen
/// moves the scroll position along: what the user looks at stays put.
class CalmColumn extends StatefulWidget {
  final List<Widget> children;

  /// Every row as wide as the column; else as wide as it is, at the start.
  final bool stretch;
  const CalmColumn({super.key, this.stretch = true, required this.children});

  @override
  State<CalmColumn> createState() => _CalmColumnState();
}

class _CalmColumnState extends State<CalmColumn>
    with SingleTickerProviderStateMixin {
  late final _time =
      AnimationController(vsync: this, duration: kExpandDuration, value: 1);

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = Scrollable.maybeOf(context)?.position;
    return _CalmColumn(
      time: _time,
      moves: !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
          TickerMode.valuesOf(context).enabled,
      stretch: widget.stretch,
      textDirection: Directionality.of(context),
      position: position is CalmScrollPosition ? position : null,
      children: widget.children,
    );
  }
}

class _CalmColumn extends MultiChildRenderObjectWidget {
  final AnimationController time;
  final bool moves;
  final bool stretch;
  final TextDirection textDirection;
  final CalmScrollPosition? position;
  const _CalmColumn(
      {required this.time,
      required this.moves,
      required this.stretch,
      required this.textDirection,
      required this.position,
      required super.children});

  @override
  RenderCalmColumn createRenderObject(BuildContext context) =>
      RenderCalmColumn(time, moves, stretch, textDirection, position);

  @override
  void updateRenderObject(BuildContext context, RenderCalmColumn box) => box
    ..moves = moves
    ..stretch = stretch
    ..textDirection = textDirection
    ..position = position;
}

class _RowData extends ContainerBoxParentData<RenderBox> {
  /// Not laid out in this column before.
  bool fresh = true;

  /// The height it opened from, while it opens; null once it is open.
  double? from;

  /// The height it has now: less than its own while it opens.
  double shown = 0;

  /// Above it: the place of rows that went, still closing.
  double gapFrom = 0;
  double gap = 0;
}

class RenderCalmColumn extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowData> {
  RenderCalmColumn(this._time, this.moves, this._stretch, this._textDirection,
      this.position) {
    _time.addListener(markNeedsLayout);
  }

  final AnimationController _time;
  bool moves;
  CalmScrollPosition? position;

  bool _stretch;
  set stretch(bool v) {
    if (v == _stretch) return;
    _stretch = v;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsLayout();
  }

  /// Rows came or went since the last layout.
  bool _changed = false;

  /// The place of rows that went at the end.
  double _tailFrom = 0, _tail = 0;

  bool _laidOut = false;

  @override
  void dispose() {
    _time.removeListener(markNeedsLayout);
    super.dispose();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowData) child.parentData = _RowData();
  }

  @override
  void insert(RenderBox child, {RenderBox? after}) {
    super.insert(child, after: after);
    _changed = true;
  }

  @override
  void remove(RenderBox child) {
    super.remove(child);
    _changed = true;
  }

  /// The rows at the last layout, in their order then, with their place:
  /// the rows that stay move in the list before the others leave it.
  final _rows = <(RenderBox, double)>[];

  /// The place of a row that went is now above the next one that stayed.
  void _closeUp() {
    final here = <RenderBox>{};
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      here.add(c);
    }
    var left = 0.0;
    for (final (row, place) in _rows) {
      if (!here.contains(row)) {
        left += place;
      } else if (left > 0) {
        (row.parentData! as _RowData).gap += left;
        left = 0;
      }
    }
    _tail += left;
  }

  /// The rows that came take the place of those that went right there: a
  /// card that is replaced starts at the height of the old one, and never
  /// opens from nothing.
  void _takeOver() {
    var run = <_RowData>[];
    double take(double gap) {
      for (final d in run) {
        final t = math.min(gap, d.shown);
        d.from = d.from! + t;
        d.shown -= t;
        gap -= t;
      }
      return gap;
    }

    // [shown] holds what a fresh row still misses.
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      final d = c.parentData! as _RowData;
      if (d.fresh) {
        d.from = 0;
        d.shown = c.size.height;
        run.add(d);
        d.gap = take(d.gap);
      } else {
        d.gap = take(d.gap);
        run = [];
      }
    }
    _tail = take(_tail);
  }

  BoxConstraints _rowConstraints(BoxConstraints c) =>
      _stretch && c.hasBoundedWidth
          ? BoxConstraints.tightFor(width: c.maxWidth)
          : BoxConstraints(maxWidth: c.maxWidth);

  @override
  void performLayout() {
    final seen = _beforeLayout();
    final inner = _rowConstraints(constraints);
    var width = constraints.minWidth;
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      c.layout(inner, parentUsesSize: true);
      width = math.max(width, c.size.width);
    }
    if (_changed) {
      _changed = false;
      if (_laidOut && moves) {
        // What still opens or closes goes on from where it is.
        _closeUp();
        _takeOver();
        var any = _tail > 0;
        for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
          final d = c.parentData! as _RowData;
          if (!d.fresh && d.from != null) d.from = d.shown;
          d.gapFrom = d.gap;
          any = any || d.gap > 0 || (d.from ?? c.size.height) < c.size.height;
        }
        _tailFrom = _tail;
        if (any) {
          // Not from inside this layout: the time tells this box to lay
          // out again.
          _time.removeListener(markNeedsLayout);
          _time.forward(from: 0);
          _time.addListener(markNeedsLayout);
        }
      }
    }
    final done = !moves || !_laidOut || _time.isCompleted;
    final t = done ? 1.0 : kExpandCurve.transform(_time.value);
    var y = 0.0;
    _rows.clear();
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      final d = c.parentData! as _RowData;
      final h = c.size.height;
      if (done) {
        d.from = null;
        d.gapFrom = 0;
      }
      d.fresh = false;
      d.gap = d.gapFrom * (1 - t);
      final from = d.from;
      d.shown = from == null ? h : from + (h - from) * t;
      y += d.gap;
      final room = width - c.size.width;
      d.offset = Offset(
          _textDirection == TextDirection.rtl && !_stretch ? room : 0, y);
      y += d.shown;
      _rows.add((c, d.gap + d.shown));
    }
    if (done) _tailFrom = 0;
    _tail = _tailFrom * (1 - t);
    size = constraints.constrain(Size(width, y + _tail));
    _laidOut = true;
    _afterLayout(seen);
  }

  /// Before the rows move: which of them is the first on the screen, and
  /// where. Null when nothing has to be kept in place.
  ({RenderBox? row, double at, bool above})? _beforeLayout() {
    if (!_laidOut || position == null || !attached) return null;
    final view = RenderAbstractViewport.maybeOf(this);
    if (view == null) return null;
    final top = -_topIn(this, view);
    if (top <= 0.5) return null;
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      final d = c.parentData! as _RowData;
      if (!d.fresh && d.offset.dy + d.shown > top + 0.5) {
        return (row: c, at: d.offset.dy, above: false);
      }
    }
    // All of it is above the screen: one that stands in another such
    // column leaves that to the outer one.
    for (RenderObject? p = parent; p != null; p = p.parent) {
      if (p is RenderCalmColumn) return null;
      if (p == view) break;
    }
    return size.height <= top + 0.5
        ? (row: null, at: size.height, above: true)
        : null;
  }

  void _afterLayout(({RenderBox? row, double at, bool above})? seen) {
    if (seen == null) return;
    final now = seen.above
        ? size.height
        : (seen.row!.parentData! as _RowData).offset.dy;
    if ((now - seen.at).abs() > 0.01) position?._shift(now - seen.at);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final inner = _rowConstraints(constraints);
    var w = constraints.minWidth, h = 0.0;
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      final s = c.getDryLayout(inner);
      w = math.max(w, s.width);
      h += s.height;
    }
    return constraints.constrain(Size(w, h));
  }

  double _sum(double Function(RenderBox) of) {
    var v = 0.0;
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      v += of(c);
    }
    return v;
  }

  double _most(double Function(RenderBox) of) {
    var v = 0.0;
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      v = math.max(v, of(c));
    }
    return v;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _most((c) => c.getMinIntrinsicWidth(double.infinity));
  @override
  double computeMaxIntrinsicWidth(double height) =>
      _most((c) => c.getMaxIntrinsicWidth(double.infinity));
  @override
  double computeMinIntrinsicHeight(double width) =>
      _sum((c) => c.getMinIntrinsicHeight(width));
  @override
  double computeMaxIntrinsicHeight(double width) =>
      _sum((c) => c.getMaxIntrinsicHeight(width));

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  bool _opening(RenderBox c) =>
      (c.parentData! as _RowData).shown < c.size.height - 0.01;

  Rect _slot(RenderBox c) {
    final d = c.parentData! as _RowData;
    return Rect.fromLTWH(0, d.offset.dy, size.width, d.shown);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (RenderBox? c = firstChild; c != null; c = childAfter(c)) {
      final row = c;
      final at = (row.parentData! as _RowData).offset;
      if (_opening(row)) {
        context.pushClipRect(needsCompositing, offset, _slot(row),
            (context, offset) => context.paintChild(row, offset + at));
      } else {
        context.paintChild(row, offset + at);
      }
    }
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      child is RenderBox && _opening(child) ? _slot(child) : null;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (RenderBox? c = lastChild; c != null; c = childBefore(c)) {
      final row = c;
      if (_opening(row) && !_slot(row).contains(position)) continue;
      final hit = result.addWithPaintOffset(
          offset: (row.parentData! as _RowData).offset,
          position: position,
          hitTest: (result, at) => row.hitTest(result, position: at));
      if (hit) return true;
    }
    return false;
  }
}

/// The day part's fade and 8 dp slide (animation pass, 27 Nov).
/// Area 26 (performance): AnimatedSwitcher calls this on every build of
/// Today (each minute's tick). A new CurvedAnimation here added a status
/// listener to the switcher's controller each time, never removed; a
/// curve through [Animation.drive] adds none.
Widget dayPartTransition(Widget child, Animation<double> a) {
  final t = a.drive(CurveTween(curve: Curves.easeOutCubic));
  return FadeTransition(
    opacity: t.drive(Tween(begin: 0.35, end: 1.0)),
    child: AnimatedBuilder(
      animation: t,
      child: child,
      builder: (_, c) =>
          Transform.translate(offset: Offset(0, 8 * (1 - t.value)), child: c),
    ),
  );
}

/// Makes [CalmScrollPosition]s.
class CalmScrollController extends ScrollController {
  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics,
          ScrollContext context, ScrollPosition? oldPosition) =>
      CalmScrollPosition(
          physics: physics,
          context: context,
          initialPixels: initialScrollOffset,
          keepScrollOffset: keepScrollOffset,
          oldPosition: oldPosition);

  /// What follows (another day, a card that goes) may make the page too
  /// short for where it is now: it stays there all the same.
  void stay() {
    for (final p in positions) {
      if (p is CalmScrollPosition) p.stay();
    }
  }
}

/// Follows what [CalmColumn]s above the screen do, in the same frame, and
/// can stay where it is on a page that got shorter ([stay]).
class CalmScrollPosition extends ScrollPositionWithSingleContext {
  CalmScrollPosition(
      {required super.physics,
      required super.context,
      super.initialPixels,
      super.keepScrollOffset,
      super.oldPosition});

  double _shiftBy = 0;
  double? _floor;

  void _shift(double by) => _shiftBy += by;

  void stay() => _floor = hasPixels ? pixels : null;

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    var moved = false;
    final by = _shiftBy;
    _shiftBy = 0;
    if (by != 0) {
      final to = math.max(minScrollExtent, pixels + by);
      if (to != pixels) {
        correctPixels(to);
        moved = true;
      }
    }
    // The room below only shrinks: going up gives it back.
    if (_floor case final floor?) {
      final keep = math.min(floor, pixels);
      _floor = keep <= maxScrollExtent ? null : keep;
      maxScrollExtent = math.max(maxScrollExtent, keep);
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent) &&
        !moved;
  }
}

/// Around a page that scrolls: what was tapped last stays under the finger
/// while a choice changes the height of what stands above it (a summary
/// that takes a second line, a card that gets shorter). Only as long as
/// that place is on the screen, and as far as the page can scroll.
class HoldTapped extends SingleChildRenderObjectWidget {
  const HoldTapped({super.key, super.child});

  @override
  RenderHoldTapped createRenderObject(BuildContext context) =>
      RenderHoldTapped(Scrollable.maybeOf(context)?.position);

  @override
  void updateRenderObject(BuildContext context, RenderHoldTapped renderObject) =>
      renderObject.position = Scrollable.maybeOf(context)?.position;
}

class RenderHoldTapped extends RenderProxyBox {
  RenderHoldTapped(this.position);

  ScrollPosition? position;

  /// What was hit, the innermost first: a mark or a word can be replaced by
  /// the tap itself, then the one around it counts.
  List<RenderBox> _hit = const [];
  List<(RenderBox, double top, double height)> _tapped = const [];

  double? _height;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final before = result.path.length;
    final hit = super.hitTestChildren(result, position: position);
    if (hit) {
      _hit = [
        for (final e in result.path.skip(before))
          if (e.target case final RenderBox b) b
      ];
    }
    return hit;
  }

  @override
  void handleEvent(PointerEvent event, covariant BoxHitTestEntry entry) {
    if (event is! PointerDownEvent) return;
    _tapped = [
      for (final b in _hit)
        if (_topOf(b) case final top?) (b, top, b.size.height)
    ];
    _hit = const [];
  }

  /// Where [b] is in this box; null once it is gone.
  double? _topOf(RenderBox b) {
    if (!b.attached) return null;
    for (RenderObject? p = b; p != null; p = p.parent) {
      if (p == this) {
        return _topIn(b, this);
      }
    }
    return null;
  }

  @override
  void detach() {
    _tapped = const [];
    _hit = const [];
    super.detach();
  }

  @override
  void performLayout() {
    final p = position;
    final calm = p is CalmScrollPosition ? p : null;
    final shifted = calm?._shiftBy ?? 0;
    // Before the rows move: where this page is on the screen.
    double? at;
    var room = 0.0;
    if (_tapped.isNotEmpty && p != null && p.hasPixels) {
      final view = RenderAbstractViewport.maybeOf(this);
      if (view != null && p.hasViewportDimension) {
        at = _topIn(this, view);
        room = p.viewportDimension;
      }
    }
    super.performLayout();
    final before = _height;
    _height = size.height;
    if (at == null || p == null) return;
    double? by;
    final now = <(RenderBox, double, double)>[];
    for (final (b, was, height) in _tapped) {
      final top = _topOf(b);
      if (top == null) continue;
      now.add((b, top, height));
      // Only the innermost that is left says how far it moved.
      if (by != null) continue;
      if (at + was > room || at + was + height < 0) {
        _tapped = const [];
        return;
      }
      by = top - was;
    }
    _tapped = now;
    if (by == null || by.abs() < 0.01) return;
    if (calm != null) {
      // Instead of what the columns inside asked for: this is all of it.
      calm._shiftBy = shifted + by;
    } else if (p.hasContentDimensions) {
      final max = math.max(p.minScrollExtent,
          p.maxScrollExtent + size.height - (before ?? size.height));
      final to = (p.pixels + by).clamp(p.minScrollExtent, max).toDouble();
      if ((to - p.pixels).abs() > 0.01) p.correctBy(to - p.pixels);
    }
  }
}

/// How far the top of [box] is under the top of [ancestor], by where the
/// layout put them. Safe to ask in the middle of a layout: a turned or
/// mirrored box on the way (an arrow, a page that slides in) counts as
/// standing still, where [RenderObject.getTransformTo] would ask its size.
double _topIn(RenderObject box, RenderObject ancestor) {
  var y = 0.0;
  for (RenderObject c = box; c != ancestor;) {
    final parent = c.parent!;
    if (parent is! RenderTransform &&
        parent is! RenderFractionalTranslation &&
        parent is! RenderFittedBox) {
      final m = Matrix4.identity();
      parent.applyPaintTransform(c, m);
      y += MatrixUtils.transformPoint(m, Offset.zero).dy;
    }
    c = parent;
  }
  return y;
}
