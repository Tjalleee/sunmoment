import 'package:flutter/gestures.dart' show GestureBinding, PointerDownEvent;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

/// Whether the last thing the person did came from a keyboard, a switch,
/// a voice command or a screen reader, not from a finger or a mouse.
///
/// Android tells an app about a screen reader
/// (MediaQuery.accessibleNavigation), but not about Switch Access, Voice
/// Access or a keyboard. All of those need more time to reach a button,
/// and all of them lose their place when the button they pressed goes
/// away.
bool get handsFree => _handsFree;
bool _handsFree = false;
bool _watching = false;

/// Starts watching what the person uses; called once from main().
void watchInput() {
  HardwareKeyboard.instance
    ..removeHandler(_onKey)
    ..addHandler(_onKey);
  if (_watching) return;
  _watching = true;
  GestureBinding.instance.pointerRouter.addGlobalRoute((e) {
    if (e is PointerDownEvent) {
      _handsFree = false;
      _SpokenPlace.forget();
    }
  });
  SemanticsBinding.instance.addSemanticsActionListener((e) {
    if (e.type == SemanticsAction.tap) {
      _handsFree = true;
      _SpokenPlace.pressed(e.nodeId);
    } else if (e.type == SemanticsAction.increase ||
        e.type == SemanticsAction.decrease ||
        e.type == SemanticsAction.customAction) {
      _handsFree = true;
      _SpokenPlace.forget();
    } else if (e.type == SemanticsAction.didGainAccessibilityFocus) {
      // The person moved on.
      if (e.nodeId != _SpokenPlace.nodeId) _SpokenPlace.forget();
    }
  });
}

bool _onKey(KeyEvent e) {
  if (e is KeyDownEvent) _handsFree = true;
  return false;
}

@visibleForTesting
set debugHandsFree(bool on) => _handsFree = on;

/// Something was said aloud after the press: the person hears what
/// happened, so the reader's focus is not moved (that would cut it off).
void saidAloud() => _SpokenPlace.forget();

/// Of [boxes], the one to go on from when what stood at [old] is gone:
/// in the same place or on the same line, else the first below it, else
/// the last above it. Null when there are none.
int? nextPlace(Rect old, List<Rect> boxes) {
  int? line, below, above;
  for (final (i, r) in boxes.indexed) {
    final overlap = r.center.dy >= old.top && r.center.dy <= old.bottom ||
        old.center.dy >= r.top && old.center.dy <= r.bottom;
    if (overlap) {
      double far(int k) => (boxes[k].center.dx - old.center.dx).abs();
      if (line == null || far(i) < far(line)) line = i;
    } else if (r.top >= old.top) {
      if (below == null || r.top < boxes[below].top) below = i;
    } else {
      if (above == null || r.bottom > boxes[above].bottom) above = i;
    }
  }
  return line ?? below ?? above;
}

/// The place of a screen reader or a switch after a press.
///
/// A press that swaps the pressed button for something else ("Wijzig"
/// becomes two fields) takes the node the reader stands on out of the
/// tree. It then starts again at the top of the screen. When nothing was
/// said and no page or dialog opened, the reader is sent to what stands
/// there now.
abstract final class _SpokenPlace {
  static SemanticsNode? _node;
  static int? get nodeId => _node?.id;
  static Rect _at = Rect.zero;
  static List<int> _pages = const [];
  static DateTime _when = DateTime(0);
  static SemanticsOwner? _owner;

  static void forget() {
    _node = null;
    _owner?.removeListener(_changed);
    _owner = null;
  }

  static void pressed(int id) {
    forget();
    for (final view in RendererBinding.instance.renderViews) {
      final owner = view.owner?.semanticsOwner;
      final root = owner?.rootSemanticsNode;
      if (root == null) continue;
      final nodes = _read(root);
      final mine = nodes.where((n) => n.node.id == id).firstOrNull;
      if (mine == null) continue;
      _node = mine.node;
      _at = mine.at;
      _pages = _pagesOf(nodes);
      _when = DateTime.now();
      _owner = owner!..addListener(_changed);
      return;
    }
  }

  static void _changed() {
    final node = _node;
    final root = _owner?.rootSemanticsNode;
    if (node == null ||
        root == null ||
        DateTime.now().difference(_when) > const Duration(seconds: 3)) {
      forget();
      return;
    }
    if (node.attached) return;
    final nodes = _read(root);
    final pages = _pagesOf(nodes);
    final same = pages.length == _pages.length &&
        !pages.indexed.any((p) => _pages[p.$1] != p.$2);
    final at = _at;
    forget();
    // Another page or dialog: the phone puts the focus there itself.
    if (!same) return;
    final stops = [
      for (final n in nodes)
        if (n.spoken) n
    ];
    final i = nextPlace(at, [for (final n in stops) n.at]);
    if (i != null) stops[i].node.sendEvent(const FocusSemanticEvent());
  }

  static List<int> _pagesOf(List<_Spot> nodes) => [
        for (final n in nodes)
          if (n.page) n.node.id
      ];

  static List<_Spot> _read(SemanticsNode root) {
    final out = <_Spot>[];
    void visit(SemanticsNode n, Matrix4 to) {
      final m = n.transform == null ? to : to.multiplied(n.transform!);
      final d = n.getSemanticsData();
      out.add((
        node: n,
        at: MatrixUtils.transformRect(m, n.rect),
        page: d.flagsCollection.scopesRoute,
        spoken: !n.isInvisible &&
            !d.flagsCollection.isHidden &&
            !d.flagsCollection.isAccessibilityFocusBlocked &&
            (d.label.isNotEmpty || d.value.isNotEmpty),
      ));
      if (n.mergeAllDescendantsIntoThisNode) return;
      n.visitChildren((c) {
        visit(c, m);
        return true;
      });
    }

    visit(root, Matrix4.identity());
    return out;
  }
}

typedef _Spot = ({SemanticsNode node, Rect at, bool page, bool spoken});
