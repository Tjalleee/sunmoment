// Group W (improvement round of 25 December 2026): what a picture of a
// screen shows, measured. Broken words, cut texts and the real fonts.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Roboto instead of the test font, whose letters are all as wide as they
/// are high. False when the Flutter cache has no fonts.
Future<bool> loadRoboto() async {
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  final files = [
    for (final n in ['Regular', 'Medium', 'Bold'])
      File('${dir.path}/Roboto-$n.ttf')
  ];
  if (files.any((f) => !f.existsSync())) return false;
  final loader = FontLoader('Roboto');
  for (final f in files) {
    loader.addFont(Future.value(ByteData.view(f.readAsBytesSync().buffer)));
  }
  await loader.load();
  return true;
}

final _letter = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);

final _service =
    InspectorSerializationDelegate(service: WidgetInspectorService.instance);

/// The line of the app's own code that made [e]: "ui/today.dart:12".
String _madeIn(Element e) {
  var place = '?';
  bool look(Element e) {
    final at = e.toDiagnosticsNode().toJsonMap(_service)['creationLocation'];
    if (at is Map && '${at['file']}'.contains('/app/lib/')) {
      place = '${'${at['file']}'.split('/app/lib/').last}:${at['line']}';
      return false;
    }
    return true;
  }

  if (look(e)) e.visitAncestorElements(look);
  return place;
}

/// Every text on the screen with a word cut in two by a line's end:
/// "Waschmasch|ine". Not for Japanese, where a line may end anywhere.
List<String> brokenWords(WidgetTester t) {
  final found = <String>[];
  for (final e in find.byType(RichText, skipOffstage: false).evaluate()) {
    final o = e.renderObject;
    if (o is! RenderParagraph || !o.hasSize || o.size.width <= 0) continue;
    final text = o.text.toPlainText();
    final painter = TextPainter(
        text: o.text,
        textDirection: o.textDirection,
        textAlign: o.textAlign,
        textScaler: o.textScaler,
        maxLines: o.maxLines,
        locale: o.locale)
      ..layout(maxWidth: o.constraints.maxWidth);
    for (var i = 0; i < text.length;) {
      final end = painter.getLineBoundary(TextPosition(offset: i)).end;
      if (end <= i) break;
      if (end < text.length &&
          _letter.hasMatch(text[end - 1]) &&
          _letter.hasMatch(text[end])) {
        found.add('${text.substring(0, end)}|${text.substring(end)}'
            '  (${_madeIn(e)})');
      }
      i = end;
    }
    painter.dispose();
  }
  return found;
}

/// The texts that lost their end ("…") or their last lines.
List<String> cutTexts(WidgetTester t) => [
      for (final e in find.byType(RichText).evaluate())
        if (e.renderObject case final RenderParagraph o when o.hasSize)
          if (o.didExceedMaxLines) o.text.toPlainText(),
    ];
