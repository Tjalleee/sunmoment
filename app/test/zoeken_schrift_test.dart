// Place search in other scripts and without accents (1 November 2026):
// the Japanese and Greek names of Natural Earth (NAME_JA, NAME_EL) as
// search names, and "Zurich" or "Sao Paulo" without their accents.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  List<String> names(String q, {String? cc}) =>
      [for (final p in searchWorldPlaces(q, cc: cc)) '${p.name} ${p.cc}'];

  test('Japanese names find the town', () {
    expect(names('東京').first, 'Tokyo JP');
    expect(names('サンパウロ').first, 'São Paulo BR');
    // Hiragana and the middle dot do not matter.
    expect(foldForSearch('さんぱうろ'), foldForSearch('サンパウロ'));
    expect(foldForSearch('サン・パウロ'), foldForSearch('サンパウロ'));
  });

  test('Greek names find the town, with or without accents', () {
    expect(names('Αθήνα').first, 'Athens GR');
    expect(names('αθηνα').first, 'Athens GR');
    expect(names('ΑΘΗΝΑ').first, 'Athens GR');
    expect(names('Θεσσαλονίκη').first, 'Thessaloniki GR');
  });

  test('every accented letter folds to its own base letter', () {
    expect(foldForSearch('àçďěġìıłñòøřśţùýźž'), 'acdegiilnoorstuyzz');
    expect(foldForSearch('άέήίόύώϊϋΐΰς'), 'αεηιουωιυιυσ');
    expect(foldForSearch('Straße Æbelø Œuvre'), 'strasse aebelo oeuvre');
  });

  test('Latin names without accents', () {
    expect(names('Sao Paulo').first, 'São Paulo BR');
    expect(names('krakow').first, 'Kraków PL');
    expect(names('osaka').first, 'Ōsaka JP');
  });

  test('other-script names are stored only where they differ', () {
    for (final p in placesWorld) {
      final other = p.otherNames ?? const <String>[];
      expect(other, isNot(contains(p.name)), reason: p.name);
      expect(other.toSet(), hasLength(other.length), reason: p.name);
      expect(other.every((n) => n.trim() == n && n.isNotEmpty), isTrue,
          reason: p.name);
    }
  });

  test('the place and country menus ignore accents', () {
    const entries = [
      DropdownMenuEntry(value: 'zh', label: 'Zürich'),
      DropdownMenuEntry(value: 'ge', label: 'Genève'),
      DropdownMenuEntry(value: 'at', label: 'Österreich'),
    ];
    List<String> hits(String q) =>
        [for (final e in foldedFilter(entries, q)) e.value];
    expect(hits('Zurich'), ['zh']);
    expect(hits('zür'), ['zh']);
    expect(hits('geneve'), ['ge']);
    expect(hits('Osterreich'), ['at']);
    expect(hits(''), ['zh', 'ge', 'at']);
    expect(hits('xyz'), isEmpty);
  });
}
