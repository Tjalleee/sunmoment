#!/usr/bin/env bash
# Rekenregels openbaar (review 4, #57): puts the app's sun model, the
# planner's honest saving, the "Waarom?" figures and their tests together
# in one folder: the contents of the public repository
# github.com/Tjalleee/sunmoment-rekenregels (MIT, Gala Apps; owner
# decision 9 November 2026). The script publishes nothing itself: it
# makes no repository and sends nothing. Updating the public repository
# is a manual step: run this, check the folder, commit it there.
#
#   app/tool/export_rekenregels.sh            # into dist/rekenregels
#   app/tool/export_rekenregels.sh /some/dir  # elsewhere
#
# What lands there:
#   lib/   the sun model (core/pv_model.dart, core/pv_system.dart), the
#          core files they import and those the copied tests need (the
#          planner day_plan.dart with sun_gain.dart and their imports): a
#          Dart package that compiles and tests on its own (dart pub get
#          && dart test). flutter/foundation becomes package:meta.
#          core/appliance_spec.dart loses its two screen fields (icon,
#          name), which lean on Flutter and the app's texts.
#          lib/config.dart: a small shim with only the app's switches
#          that these files read (`import '../config.dart' show …`), each
#          at its release value; the real app/lib/config.dart leans on
#          Flutter and holds every switch of the app.
#   test/  the app's tests of these rules that need only app/lib/core
#          (no widgets), imports rewritten.
#   lees/  core/why.dart and its tests, to read: they lean on the app's
#          prices and settings, so they are not compiled here.
#   README.md (from internal notes, links rewritten), LICENSE (MIT),
#   pubspec.yaml, analysis_options.yaml, .gitignore.
# Every .dart file gets an SPDX header (MIT, Gala Apps).
set -euo pipefail
app="$(cd "$(dirname "$0")/.." && pwd)"
repo="$(cd "$app/.." && pwd)"
out="${1:-$repo/dist/rekenregels}"
pkg=sunmoment_rekenregels

rm -rf "$out"
mkdir -p "$out/lib" "$out/test" "$out/lees/test"
# Never into the app's git by accident: the folder is made again on
# every run.
if [ "$out" = "$repo/dist/rekenregels" ]; then
  printf '*\n' > "$repo/dist/.gitignore"
fi

header='// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gala Apps
// From the SunMoment app (app/lib/core), made by
// app/tool/export_rekenregels.sh: only the package imports are rewritten.
'

# src FILE: a core file as it goes into the package. appliance_spec.dart
# without its screen fields (the icon and the name in the app's
# language), which need Flutter and the app's texts; the rest unchanged.
src() {
  if [ "$(basename "$1")" = appliance_spec.dart ]; then
    printf '%s\n' '// Left out here: the fields icon and name (screen only).'
    perl -0pe '
      s{^import \x27package:flutter/widgets\.dart\x27[^\n]*\n}{}m;
      s{^import \x27package:material_symbols_icons/[^\n]*\n}{}m;
      s{^import \x27\.\./l10n/strings\.dart\x27[^\n]*\n}{}m;
      s{^(?:    //[^\n]*\n)*    icon: Symbols\.\w+,\n}{}mg;
      s{^    name: _\w+Name,\n}{}mg;
      s{^String _\w+Name\(Strings s\) => [^\n]*\n}{}mg;
      s{\n  /// The icon, [^\n]*\n  final IconData icon;\n}{}m;
      s{\n(?:  ///[^\n]*\n)*  final String Function\(Strings s\) name;\n}{}m;
      s{^    required this\.(?:icon|name),\n}{}mg;
    ' "$1"
  else
    cat "$1"
  fi
}

copy() { # copy SRC DEST: the header, then the file with package imports
  { printf '%s\n' "$header"
    src "$1" | sed \
        -e "s#^import '\.\./config\.dart'#import 'config.dart'#" \
        -e "s#package:sunmoment/core/#package:$pkg/#g" \
        -e "s#package:flutter_test/flutter_test.dart#package:test/test.dart#g" \
        -e "s#package:flutter/foundation.dart#package:meta/meta.dart#g"
  } > "$2"
}

# The core files a set of files needs, by their relative imports:
# collect FILE... fills $need (core file names); fails when one reaches
# outside lib/core (the app's settings, screens or texts).
need=" "
collect() {
  local todo=("$@") f dep
  while [ ${#todo[@]} -gt 0 ]; do
    f="${todo[0]}"; todo=("${todo[@]:1}")
    case "$need" in *" $f "*) continue ;; esac
    case "$f" in */*|"") return 1 ;; esac
    [ -f "$app/lib/core/$f" ] || return 1
    need="$need$f "
    while read -r dep; do
      case "$dep" in
        dart:*|package:clock/*|package:timezone/*) ;;
        package:flutter/foundation.dart*) ;; # visibleForTesting only
        ../config.dart) ;; # the app's switches: a shim (config_shim below)
        package:*) return 1 ;;
        *) todo+=("$dep") ;;
      esac
    done < <(src "$app/lib/core/$f" | sed -n "s/^import '\([^']*\)'.*/\1/p")
  done
}

# The sun model and every core file it imports.
if ! collect pv_model.dart pv_system.dart; then
  echo "Het zonnemodel leunt op meer dan app/lib/core; stop." >&2
  exit 1
fi

# Tests of the sun model and the planner's saving that need only core
# files (with the core files they need): plain test(), no widgets.
tests=()
for t in "$app"/test/*_test.dart; do
  grep -q "package:sunmoment/core/\(pv_model\|pv_system\|solar_position\|day_plan\|sun_gain\)" \
    "$t" || continue
  grep -q "testWidgets\|WidgetTester" "$t" && continue
  wants=() ok=1
  while read -r imp; do
    case "$imp" in
      dart:*|package:flutter_test/flutter_test.dart|package:clock/*) ;;
      package:sunmoment/core/*) wants+=("${imp#package:sunmoment/core/}") ;;
      *) ok=0 ;;
    esac
  done < <(sed -n "s/^import '\([^']*\)'.*/\1/p" "$t")
  [ "$ok" = 1 ] || continue
  before="$need"
  if collect "${wants[@]}"; then
    tests+=("$t")
  else
    need="$before"
  fi
done
if [ ${#tests[@]} -eq 0 ]; then
  echo "Geen enkele test past in het pakket (core_test.dart leunt op meer" \
    "dan app/lib/core?); stop." >&2
  exit 1
fi

for f in $need; do copy "$app/lib/core/$f" "$out/lib/$f"; done
for t in "${tests[@]}"; do copy "$t" "$out/test/$(basename "$t")"; done

# lib/config.dart: only the switches of app/lib/config.dart that the
# copied files import ("import 'config.dart' show …"), each with its
# release value (the k… constant the app's getter reads in a release
# build), so the package computes what the app in the store computes.
# A switch stays settable, as in the app's tests. Fails on a switch this
# cannot read (not a plain true/false).
names="$(cat "$out"/lib/*.dart |
  perl -0ne 'while (/^import \x27config\.dart\x27\s+show\s+([^;]+);/mg) { print "$_\n" for split /\s*,\s*/, $1 }' |
  sort -u | tr '\n' ' ')"
if [ -n "${names// /}" ]; then
  { printf '%s\n' '// SPDX-License-Identifier: MIT
// Copyright (c) 2026 Gala Apps
// Made by app/tool/export_rekenregels.sh: the switches of the SunMoment
// app (app/lib/config.dart) that these files read, with their value in
// the app as released. In the app each is a switch for a feature that is
// not yet on, or already on; here it only fixes which rule is used.
'
    NAMES="$names" perl -0e '
      local $/; my $c = <STDIN>;
      for my $n (split " ", $ENV{NAMES}) {
        if ($c =~ /^const \Q$n\E = (true|false);/m) { print "const $n = $1;\n\n"; next }
        $c =~ /^bool get \Q$n\E =>\s*(.*?);/ms or die "config.dart: $n niet gevonden\n";
        my $e = $1;
        $e =~ /kReleaseBuild\s*\?\s*(k\w+)\s*:/ or die "config.dart: $n: geen kReleaseBuild ? k… : …\n";
        my $k = $1;
        $c =~ /^const \Q$k\E = (true|false);/m or die "config.dart: $k is geen true/false\n";
        print "/// In the app: $k (app/lib/config.dart).\n",
              "bool get $n => _$n;\nset $n(bool on) => _$n = on;\nbool _$n = $1;\n\n";
      }
    ' < "$app/lib/config.dart"
  } > "$out/lib/config.dart" || { echo "config.dart: shim mislukt; stop." >&2; exit 1; }
fi

# The stripped appliance file must not still lean on the screens.
if [ -f "$out/lib/appliance_spec.dart" ] &&
   grep -n "IconData\|Symbols\.\|Strings s\|package:flutter/" \
     "$out/lib/appliance_spec.dart" >&2; then
  echo "appliance_spec.dart: schermvelden niet weg; pas src() aan." >&2
  exit 1
fi

# "Waarom?": to read, with the tests that call it.
copy "$app/lib/core/why.dart" "$out/lees/why.dart"
for t in "$app"/test/*_test.dart; do
  grep -q "package:sunmoment/core/why.dart" "$t" &&
    copy "$t" "$out/lees/test/$(basename "$t")"
done

# README: links into the app's repository become links into this folder
# (lib/, lees/), or plain names for files that stay in the app.
readme="$(cat "$repo/docs/rekenregels/README.md")"
while read -r link; do
  name="${link##*/}"
  if [ -f "$out/lib/$name" ]; then to="(lib/$name)"
  elif [ -f "$out/lees/$name" ]; then to="(lees/$name)"
  elif [ "$link" = "../../app/test/" ]; then to="(test/)"
  else to=""
  fi
  readme="${readme//"]($link)"/"]$to"}"
done < <(grep -o '](\.\./\.\./[^)]*)' "$repo/docs/rekenregels/README.md" |
         sed 's/^](\(.*\))$/\1/' | sort -u)
# A link that became a plain name loses its brackets: [`x`] -> `x`.
printf '%s\n' "$readme" |
  perl -pe 's{\[(`[^`]+`)\](?!\()}{$1}g' > "$out/README.md"
# Which app version these rules are from, so a reader can see whether the
# public copy is current (the newest line of app/versies.txt).
app_v="$(grep -v '^#' "$app/versies.txt" | grep . | tail -1 | awk '{print $3 " (" $2 ")"}')"
stamp="Stand: SunMoment ${app_v:-?}, geëxporteerd op $(date +%Y-%m-%d). / State: SunMoment ${app_v:-?}, exported on $(date +%Y-%m-%d)."
perl -i -pe 'if ($. == 1) { $_ .= "\n*'"$stamp"'*\n" }' "$out/README.md"

clock_v="$(sed -n 's/^  clock: *\(.*\)/\1/p' "$app/pubspec.yaml")"
tz_v="$(sed -n 's/^  timezone: *\(.*\)/\1/p' "$app/pubspec.yaml")"
sdk_v="$(sed -n 's/^  sdk: *\(\^.*\)/\1/p' "$app/pubspec.yaml" | head -1)"
cat > "$out/pubspec.yaml" <<EOF
name: $pkg
description: >-
  The maths of the SunMoment app (solar position, irradiance on a tilted
  roof, power of the panels, the planner's honest saving), with its tests.
publish_to: none
version: 0.1.0

environment:
  sdk: ${sdk_v:-^3.5.0}

dependencies:
  clock: ${clock_v:-^1.1.0}
  meta: ^1.15.0
  timezone: ${tz_v:-^0.11.0}

dev_dependencies:
  test: ^1.25.0
EOF

# lees/ leans on the app: not analysed here.
printf 'analyzer:\n  exclude:\n    - lees/**\n' > "$out/analysis_options.yaml"

cat > "$out/.gitignore" <<'EOF'
# Build artefacts of `dart pub get` and `dart test`.
.dart_tool/
build/
pubspec.lock
EOF

cat > "$out/LICENSE" <<'EOF'
MIT License

Copyright (c) 2026 Gala Apps

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

echo "Klaar: $out"
echo "  lib:  $(ls "$out/lib" | tr '\n' ' ')"
echo "  test: $(ls "$out/test" | tr '\n' ' ')"
echo "  lees: $(cd "$out/lees" && find . -name '*.dart' | sort | tr '\n' ' ')"
echo "Niets is gepubliceerd. Controle: cd \"$out\" && dart pub get &&" \
  "dart analyze && dart test"
