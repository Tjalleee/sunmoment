import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_icon.dart';

/// One row of a [LazyMenu].
typedef LazyMenuRow = DropdownMenuEntry<String>;

/// A [DropdownMenu] with a search field for a long list: the same look and
/// keys, but only the rows in view (and just around it) are built.
/// Flutter's own menu builds every row the moment it opens, about 250
/// countries and 16,000 elements, before the first one is seen.
class LazyMenu extends StatefulWidget {
  final List<LazyMenuRow> rows;

  /// The value of the row chosen now, or null.
  final String? selected;
  final ValueChanged<String> onSelected;

  /// The rows for what is typed.
  final List<LazyMenuRow> Function(List<LazyMenuRow> rows, String typed)
      filter;
  final Widget label;
  final Widget leading;

  /// The greatest height of the open menu.
  final double menuHeight;
  const LazyMenu(
      {super.key,
      required this.rows,
      required this.selected,
      required this.onSelected,
      required this.filter,
      required this.label,
      required this.leading,
      required this.menuHeight});

  @override
  State<LazyMenu> createState() => _LazyMenuState();
}

class _MoveIntent extends Intent {
  final int step;
  const _MoveIntent(this.step);
}

class _LazyMenuState extends State<LazyMenu> {
  /// No row is lower than this ([MenuItemButton]: 48, or 40 in a compact
  /// theme): from it follows how many rows surely fill the menu.
  static const _lowestRow = 40.0;

  /// The room above and below the rows in a menu (Material 3).
  static const _panelPadding = 16.0;

  final _menu = MenuController();
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// The menu closes under a tap in the field itself: what is typed stays.
  bool _keepTyped = false;
  final _fieldKey = GlobalKey();
  final _leadingKey = GlobalKey();

  late List<LazyMenuRow> _shown = widget.rows;
  int? _highlight;

  /// The row tapped last, until the owner of this menu took it or not.
  String? _picked;

  /// The list grows from this row, upwards and downwards: it can start at
  /// the chosen country without building the rows before it.
  int _center = 0;
  ScrollController _scroll = ScrollController();
  var _rowKeys = <int, GlobalKey>{};
  final _highlighted = WidgetStatesController({WidgetState.focused});

  @override
  void initState() {
    super.initState();
    _showSelected();
    _focus.addListener(() {
      if (!_focus.hasFocus && !_menu.isOpen) _showSelected();
    });
  }

  @override
  void didUpdateWidget(LazyMenu old) {
    super.didUpdateWidget(old);
    if (!identical(old.rows, widget.rows)) {
      _shown = widget.rows;
      _highlight = null;
      _startAt(0);
    }
    if (old.selected != widget.selected) {
      _picked = null;
      _showSelected();
    } else if (_picked != null && _picked != widget.selected) {
      // Picked, but the answer after it was no: what stays, stands here.
      _picked = null;
      _showSelected();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    _highlighted.dispose();
    super.dispose();
  }

  int get _selectedIndex =>
      widget.rows.indexWhere((r) => r.value == widget.selected);

  void _showSelected() {
    final i = _selectedIndex;
    if (i >= 0) _write(widget.rows[i].label);
  }

  void _write(String label) => _text.value = TextEditingValue(
      text: label, selection: TextSelection.collapsed(offset: label.length));

  /// How many rows surely fill the menu.
  int get _full => (widget.menuHeight / _lowestRow).ceil();

  /// Lets the list start at row [i], or a little before it: the rows from
  /// there on must fill the menu.
  void _startAt(int i) {
    _center = max(0, min(i, _shown.length - _full));
    _rowKeys = {};
    final old = _scroll;
    _scroll = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final row = _rowKeys[_highlight]?.currentContext;
        if (!mounted || row == null) return;
        Scrollable.maybeOf(row)
            ?.position
            .ensureVisible(row.findRenderObject()!);
      });

  void _toggle() => setState(() {
        if (_menu.isOpen) {
          _highlight = null;
          _keepTyped = true;
          _menu.close();
          return;
        }
        _shown = widget.rows;
        final typed = _text.text.toLowerCase();
        var i = _selectedIndex;
        if (i < 0 || widget.rows[i].label != _text.text) {
          i = typed.isEmpty
              ? -1
              : _shown.indexWhere(
                  (r) => r.label.toLowerCase().contains(typed));
        }
        _highlight = i < 0 ? null : i;
        _startAt(max(0, i));
        _menu.open();
        _reveal();
      });

  void _typed(String text) => setState(() {
        _picked = null;
        _shown = widget.filter(widget.rows, text);
        _highlight = text.isEmpty || _shown.isEmpty ? null : 0;
        _startAt(0);
        _menu.open();
      });

  void _move(_MoveIntent intent) {
    if (!_menu.isOpen || _shown.isEmpty) return;
    setState(() {
      final from = _highlight ?? (intent.step > 0 ? -1 : 0);
      final to = (from + intent.step) % _shown.length;
      _highlight = to;
      if (_rowKeys[to]?.currentContext == null) _startAt(to);
      _write(_shown[to].label);
    });
    _reveal();
  }

  void _submit() {
    final i = _highlight;
    if (i != null && _menu.isOpen) _pick(_shown[i]);
    _menu.close();
  }

  void _pick(LazyMenuRow row) {
    _picked = row.value;
    if (mounted) _write(row.label);
    widget.onSelected(row.value);
  }

  double? _widthOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    return box != null && box.hasSize ? box.size.width : null;
  }

  Widget _row(BuildContext context, int i, double start) {
    final row = _shown[i];
    var style = MenuItemButton.styleFrom(
        padding: EdgeInsetsDirectional.only(start: start, end: 12));
    final on = i == _highlight;
    if (on) {
      // The field keeps the focus; the row looks as if it had it.
      final look = const MenuItemButton().defaultStyleOf(context);
      Color? focused(WidgetStateProperty<Color?>? c) =>
          c?.resolve({WidgetState.focused});
      WidgetStateProperty<Color?> fixed(Color? c) => WidgetStatePropertyAll(c);
      style = style.copyWith(
          backgroundColor: fixed(Theme.of(context)
              .colorScheme
              .onSurface
              .withValues(alpha: 0.12)),
          foregroundColor: fixed(focused(look.foregroundColor)),
          iconColor: fixed(focused(look.iconColor)),
          overlayColor: fixed(focused(look.overlayColor)));
    }
    return ExcludeFocus(
        child: MenuItemButton(
            key: _rowKeys[i] ??= GlobalKey(),
            statesController: on ? _highlighted : null,
            style: style,
            leadingIcon: row.leadingIcon,
            trailingIcon: row.trailingIcon,
            requestFocusOnHover: false,
            onPressed: () => _pick(row),
            child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: row.labelWidget ?? Text(row.label))));
  }

  List<Widget> _rows(BuildContext context, double? width) {
    if (!_menu.isOpen) return const [];
    final start = _widthOf(_leadingKey) ?? 12;
    // A short list may be lower than the menu: it gives its own height.
    if (_shown.length < _full || width == null) {
      return [for (var i = 0; i < _shown.length; i++) _row(context, i, start)];
    }
    final center = ValueKey(('midden', _center));
    return [
      SizedBox(
          width: width,
          height: widget.menuHeight - _panelPadding,
          child: Scrollbar(
              controller: _scroll,
              thumbVisibility: true,
              child: CustomScrollView(
                  key: ObjectKey(_scroll),
                  controller: _scroll,
                  center: center,
                  slivers: [
                    SliverList.builder(
                        itemCount: _center,
                        itemBuilder: (c, i) =>
                            _row(c, _center - 1 - i, start)),
                    SliverList.builder(
                        key: center,
                        itemCount: _shown.length - _center,
                        itemBuilder: (c, i) => _row(c, _center + i, start)),
                  ]))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = MaterialLocalizations.of(context);
    final width = _widthOf(_fieldKey);
    final open = _menu.isOpen;
    return Actions(
        actions: {
          _MoveIntent: CallbackAction<_MoveIntent>(onInvoke: (i) {
            _move(i);
            return null;
          }),
          DismissIntent: DismissMenuAction(controller: _menu),
        },
        child: MenuAnchor(
            controller: _menu,
            crossAxisUnconstrained: false,
            reservedPadding: EdgeInsets.zero,
            onOpen: () => setState(() {}),
            onClose: () {
              if (!mounted) return;
              setState(() {});
              if (!_keepTyped) {
                // Left without a choice: the field says what is chosen
                // again, not the letters typed.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && !_menu.isOpen && _picked == null) {
                    _showSelected();
                  }
                });
              }
              _keepTyped = false;
            },
            style: MenuStyle(
                visualDensity: VisualDensity.standard,
                minimumSize: WidgetStatePropertyAll(Size(width ?? 112, 0)),
                maximumSize: WidgetStatePropertyAll(
                    Size(double.infinity, widget.menuHeight))),
            menuChildren: _rows(context, width),
            builder: (context, menu, _) => Shortcuts(
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.arrowUp):
                      _MoveIntent(-1),
                  SingleActivator(LogicalKeyboardKey.arrowDown):
                      _MoveIntent(1),
                },
                child: Semantics(
                    expanded: open,
                    onExpand: open ? null : _toggle,
                    onCollapse: open ? _toggle : null,
                    child: TextField(
                        key: _fieldKey,
                        controller: _text,
                        focusNode: _focus,
                        // The key picks the row; a name of a country is no
                        // word to correct.
                        textInputAction: TextInputAction.done,
                        autocorrect: false,
                        style: theme.textTheme.bodyLarge,
                        textAlignVertical: TextAlignVertical.center,
                        onTap: _toggle,
                        onChanged: _typed,
                        onSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          label: widget.label,
                          prefixIcon: SizedBox(
                              key: _leadingKey, child: widget.leading),
                          suffixIcon: Padding(
                              padding: const EdgeInsets.all(4),
                              child: IconButton(
                                  isSelected: open,
                                  tooltip: open
                                      ? texts.closeButtonTooltip
                                      : texts.showMenuTooltip,
                                  icon: const AppIcon(Icons.arrow_drop_down),
                                  selectedIcon:
                                      const AppIcon(Icons.arrow_drop_up),
                                  onPressed: _toggle)),
                        ).applyDefaults(DropdownMenuTheme.of(context)
                                .inputDecorationTheme ??
                            const InputDecorationThemeData(
                                border: OutlineInputBorder())))))));
  }
}
