/// Keeps what stands under a field in place while the user types in it.
library;

import 'dart:math' show max;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// While a field inside has the focus, [child] keeps the largest height it
/// had: lines that come and go with an emptied field no longer pull the
/// page (and the field) up and down. The space closes when the focus goes.
class KeepHeight extends StatefulWidget {
  final Widget child;
  const KeepHeight({super.key, required this.child});

  @override
  State<KeepHeight> createState() => _KeepHeightState();
}

class _KeepHeightState extends State<KeepHeight> {
  bool _hold = false;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: (on) {
          if (mounted && on != _hold) setState(() => _hold = on);
        },
        child: _Keep(hold: _hold, child: widget.child),
      );
}

class _Keep extends SingleChildRenderObjectWidget {
  final bool hold;
  const _Keep({required this.hold, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderKeep(hold);

  @override
  void updateRenderObject(BuildContext context, _RenderKeep renderObject) =>
      renderObject.hold = hold;
}

class _RenderKeep extends RenderProxyBox {
  _RenderKeep(this._hold);

  bool _hold;
  double _kept = 0;

  set hold(bool v) {
    if (v == _hold) return;
    _hold = v;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final c = child!;
    c.layout(constraints, parentUsesSize: true);
    _kept = _hold ? max(_kept, c.size.height) : c.size.height;
    size = constraints.constrain(Size(c.size.width, _kept));
  }
}
