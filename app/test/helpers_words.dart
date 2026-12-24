// Review 6, §1.24 (R6-D2): looks for words that the layout broke in the
// middle ("Be / nachrichtigungen", "Waschmaschi / ne"), on the screen as
// pumped. For tests at large text sizes.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scripts written without spaces: a line may break anywhere there.
final _noSpaces = RegExp(r'[぀-ヿ㐀-鿿豈-﫿＀-￯]');

/// A word as the line breaker sees it: no spaces, and no place where a
/// break is normal (after a hyphen, a slash, a dash).
final _word = RegExp(r'[^\s\-–—/→←·]+');

/// The words on screen that stand on more than one line, each with the
/// text it is in. Empty when every word is whole.
List<String> brokenWords(WidgetTester t) {
  final broken = <String>[];
  final hidden = _closedMenuEntries(t);
  for (final p in t.allRenderObjects.whereType<RenderParagraph>()) {
    if (!p.attached || !p.hasSize || _offstage(p)) continue;
    if (hidden.contains(p)) continue;
    final text = p.text.toPlainText();
    for (final m in _word.allMatches(text)) {
      final w = m.group(0)!;
      if (w.length < 2 || _noSpaces.hasMatch(w)) continue;
      final boxes = p.getBoxesForSelection(
          TextSelection(baseOffset: m.start, extentOffset: m.end));
      if (boxes.isEmpty) continue;
      final tops = {for (final b in boxes) b.top.round()};
      // Boxes of one line can differ a little in height (a bold part).
      final lines = <int>[];
      for (final top in tops.toList()..sort()) {
        if (lines.isEmpty || top - lines.last > 4) lines.add(top);
      }
      if (lines.length > 1) broken.add('"$w" in "$text"');
    }
  }
  return broken;
}

/// Inside something that is not shown (a closed Settings group keeps what
/// is inside it, built but offstage: instellingen-animatie-2026-11.md).
bool _offstage(RenderObject r) {
  for (RenderObject? o = r.parent; o != null; o = o.parent) {
    if (o is RenderOffstage && o.offstage) return true;
  }
  return false;
}


/// The entries of a closed [DropdownMenu]: Flutter lays them all out
/// next to the field to find the menu's width, but paints only the field
/// (the open menu is an overlay of its own, laid out again). Words there
/// are never on the screen (30 Nov 2026: the country list of "Plaats en
/// panelen", seen once the 200% test really opened that group).
Set<RenderObject> _closedMenuEntries(WidgetTester t) {
  final out = <RenderObject>{};
  for (final menu in t.allElements.where(
      (e) => e.widget.runtimeType.toString().startsWith('DropdownMenu<'))) {
    void visit(Element e) {
      // The field itself (label and chosen value) is shown.
      if (e.widget is TextField) return;
      final r = e.renderObject;
      if (e.widget is RichText && r != null) out.add(r);
      e.visitChildren(visit);
    }
    menu.visitChildren(visit);
  }
  return out;
}
