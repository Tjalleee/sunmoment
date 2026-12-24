// A passphrase for the backup of device keys (data/backup_secrets.dart):
// a suggested one of five random words, and a rough strength estimate for
// one the user types (security review of 23 December 2026, §2.1: "give a
// passphrase by default ... allow your own only with a strength meter,
// at least ~50 bits estimated").
//
// The suggestion: [backupPassphraseWords] words of the EFF Large Wordlist
// (data/eff_large_wordlist.dart, CC BY; source and licence there), drawn
// with the system's secure random source (the one door of
// sync/crypto.dart, as the salt), without bias (rejection sampling),
// joined by "-". Five of about 7,770 words (the four with a hyphen and the
// few very common ones left out): 5 × log2(7770) ≈ 64.6 bits. Always English words: one list for every
// language, as the review allows; a list per language would need one with
// a clear licence for each of the 23.
//
// The estimate ([passphraseBits]) is a small zxcvbn-like model without a
// dependency: the text is cut into the cheapest pieces for a guesser who
// knows the usual tricks, and their bits add up:
//   - a word of the EFF list: 12.9 bits; one of [_common] (the passwords
//     everybody tries, also with 0→o, 1→i, 3→e, 4→a, 5→s, 7→t, @→a, $→s):
//     1 bit; +1 when it has capitals;
//   - any run of letters (a word of some language, a name): 4 + 2 bits a
//     letter (a dictionary of 100,000 words of 8 letters is about 17
//     bits: about 2 a letter), +1 with capitals;
//   - a row of one sign ("aaaa"), a run up or down ("abcd", "4321") or
//     along a keyboard row ("qwerty", "azerty"): 4 bits + log2(length);
//   - a part already typed before ("Zon!Zon!"): 3 bits + log2(length);
//   - a year 1900-2099: 7 bits; a separator (space - _ . , / +): 1 bit;
//   - any other sign alone: 3.3 bits a digit, 4.7 a letter, 5 a symbol,
//     6.6 any other character (an emoji, a sign of another script).
// It errs on the low side for random letters (so a long random string
// passes, a short one not) and cannot know every dictionary: it is a
// floor against the obvious, not a promise. The suggested passphrase
// always passes ([suggestBackupPassphrase] draws again in the rare case
// the model finds a pattern in it).
library;

import 'dart:math' as math;
import 'dart:typed_data';

import '../sync/crypto.dart' show SyncCrypto;
import 'eff_large_wordlist.dart';

/// Words in a suggested passphrase.
const backupPassphraseWords = 5;

/// The least estimated strength of a passphrase the user types (bits).
const backupPassphraseMinBits = 50.0;

/// The words a suggestion is drawn from: the EFF Large Wordlist without
/// the four that hold a hyphen (they would blur the separator) and the
/// few in [_common] (a guesser tries them first; [passphraseBits] counts
/// them so).
final List<String> backupPassphraseWordlist = List.unmodifiable(
    effLargeWordlist.where((w) => !w.contains('-') && !_common.contains(w)));

/// A new suggested passphrase: [backupPassphraseWords] different random
/// words of [backupPassphraseWordlist], joined by "-". [random] gives
/// secure random bytes (the system's, by default).
Future<String> suggestBackupPassphrase(
    {Future<Uint8List> Function(int count)? random}) async {
  final bytes = random ?? SyncCrypto.instance.randomBytes;
  final list = backupPassphraseWordlist;
  final n = list.length;
  // The largest multiple of n below 2^16: a value at or above it is drawn
  // again, so every word is exactly as likely.
  final limit = 65536 - 65536 % n;
  for (;;) {
    final words = <String>[];
    while (words.length < backupPassphraseWords) {
      final b = await bytes(2 * backupPassphraseWords);
      for (var i = 0; i + 1 < b.length; i += 2) {
        final v = b[i] << 8 | b[i + 1];
        if (v >= limit) continue;
        final w = list[v % n];
        if (!words.contains(w)) words.add(w);
        if (words.length == backupPassphraseWords) break;
      }
    }
    final phrase = words.join('-');
    if (passphraseBits(phrase) >= backupPassphraseMinBits) return phrase;
  }
}

final Set<String> _eff = {for (final w in effLargeWordlist) w};

/// The passwords and words every guesser tries first (lower case, after
/// the substitutions of [_leet]). Not a list of 10,000: the model above
/// charges every word of letters anyway; this only catches the very
/// common ones that would otherwise look like a word of some length.
const _common = {
  'password', 'passwort', 'wachtwoord', 'motdepasse', 'contrasena',
  'contrasenya', 'senha', 'haslo', 'salasana', 'losenord', 'passord',
  'adgangskode', 'jelszo', 'parola', 'parool', 'sifre', 'heslo',
  'qwerty', 'qwertz', 'azerty', 'letmein', 'welcome', 'welkom',
  'willkommen', 'bienvenue', 'iloveyou', 'admin', 'administrator',
  'secret', 'geheim', 'login', 'master', 'monkey', 'dragon', 'football',
  'baseball', 'princess', 'sunshine', 'shadow', 'superman', 'batman',
  'trustno1', 'starwars', 'pokemon', 'hello', 'hallo', 'test', 'guest',
  'sunmoment', 'zonnu', 'solar', 'zonnepaneel', 'zonnepanelen',
  'solarpanel', 'homeassistant', 'fritzbox', 'homewizard', 'backup',
};

const _leet = {
  '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '@': 'a',
  r'$': 's', '!': 'i', '|': 'l',
};

const _rows = [
  'qwertyuiop', 'asdfghjkl', 'zxcvbnm', 'azertyuiop', 'qsdfghjklm',
  'wxcvbn', 'qwertzuiop', 'yxcvbnm', '1234567890', '0987654321',
  'poiuytrewq', 'lkjhgfdsa', 'mnbvcxz',
];

final _letter = RegExp(r'\p{L}', unicode: true);
final _upper = RegExp(r'\p{Lu}', unicode: true);
const _separators = ' -_.,/+';

double _log2(num x) => math.log(x) / math.ln2;

/// The bits of one sign on its own.
double _signBits(String c) {
  if (_separators.contains(c)) return 1;
  final u = c.codeUnitAt(0);
  if (u >= 0x30 && u <= 0x39) return _log2(10);
  if ((u >= 0x61 && u <= 0x7a) || (u >= 0x41 && u <= 0x5a)) return _log2(26);
  if (u < 0x7f) return _log2(33);
  return _log2(100);
}

bool _isSequence(List<String> s) {
  if (s.length < 3) return false;
  final low = s.join().toLowerCase();
  for (final row in _rows) {
    if (row.contains(low)) return true;
  }
  if (s.any((c) => c.runes.length != 1)) return false;
  final d = s[1].runes.first - s[0].runes.first;
  if (d != 1 && d != -1) return false;
  for (var i = 2; i < s.length; i++) {
    if (s[i].runes.first - s[i - 1].runes.first != d) return false;
  }
  return true;
}

/// A rough estimate of how many bits of guessing [passphrase] (as used:
/// without spaces at its ends) takes; see the top of this file.
double passphraseBits(String passphrase) {
  // Characters, not UTF-16 units: an emoji is one sign. Past
  // [_maxLooked] signs (a pasted text), each further one counts 1 bit:
  // the model's work grows fast with the length, and such a text is long
  // enough anyway.
  final all = [
    for (final r in passphrase.trim().runes) String.fromCharCode(r)
  ];
  final s = all.length > _maxLooked ? all.sublist(0, _maxLooked) : all;
  final extra = (all.length - s.length).toDouble();
  final n = s.length;
  if (n == 0) return 0;
  final lower = [for (final c in s) c.toLowerCase()];
  final plain = [for (final c in lower) _leet[c] ?? c];
  final best = List<double>.filled(n + 1, double.infinity);
  best[0] = 0;
  for (var i = 0; i < n; i++) {
    final at = best[i];
    if (at == double.infinity) continue;
    void offer(int end, double bits) {
      if (at + bits < best[end]) best[end] = at + bits;
    }

    offer(i + 1, _signBits(s[i]));
    // Words of the lists, as typed or with the substitutions.
    for (var j = i + 3; j <= n && j <= i + 14; j++) {
      final cap = s.sublist(i, j).any(_upper.hasMatch) ? 1.0 : 0.0;
      final w = lower.sublist(i, j).join();
      final u = plain.sublist(i, j).join();
      if (_common.contains(w) || _common.contains(u)) {
        offer(j, 1 + cap);
      }
      if (_eff.contains(w) || _eff.contains(u)) offer(j, _log2(7776) + cap);
    }
    // A run of letters.
    if (_letter.hasMatch(s[i])) {
      var j = i;
      var cap = 0.0;
      while (j < n && _letter.hasMatch(s[j])) {
        if (j > i && _upper.hasMatch(s[j])) cap = 1;
        j++;
        offer(j, 4 + 2.0 * (j - i) + cap + (_upper.hasMatch(s[i]) ? 1 : 0));
      }
    }
    // One sign over and over.
    var r = i + 1;
    while (r < n && lower[r] == lower[i]) {
      r++;
      if (r - i >= 3) offer(r, 4 + _log2(r - i));
    }
    // Up, down or along a keyboard row.
    for (var j = i + 3; j <= n; j++) {
      if (!_isSequence(lower.sublist(i, j))) break;
      offer(j, 4 + _log2(j - i));
    }
    // A part typed before.
    for (var len = 3; i + len <= n && len <= i; len++) {
      final part = lower.sublist(i, i + len).join();
      if (lower.sublist(0, i).join().contains(part)) {
        offer(i + len, 3 + _log2(len));
      }
    }
    // A year.
    if (i + 4 <= n) {
      final y = int.tryParse(s.sublist(i, i + 4).join());
      if (y != null && y >= 1900 && y <= 2099 &&
          !s.sublist(i, i + 4).join().contains(RegExp(r'\D'))) {
        offer(i + 4, 7);
      }
    }
  }
  return best[n] + extra;
}

/// The signs [passphraseBits] looks at; the rest count 1 bit each.
const _maxLooked = 128;
