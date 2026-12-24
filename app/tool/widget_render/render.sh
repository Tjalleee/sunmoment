#!/usr/bin/env bash
# Renders the widget (real layouts, RemoteViews, layoutlib) at the usual
# sizes with long texts, light/dark and font scale 1.0/1.3, and puts
# contact sheets in build/board_*.png. See README.md.
# WIDGET_THEMES=auto,light,dark also renders the app's forced themes.
# WIDGET_SCALES=1.0,1.3,2.0 also renders larger letters (default 1.0,1.3).
set -euo pipefail
cd "$(dirname "$0")"
export ANDROID_HOME="${ANDROID_HOME:-/opt/android-sdk}"
echo "sdk.dir=$ANDROID_HOME" > local.properties
rm -rf src/test/snapshots
GRADLE="${GRADLE:-$(ls -d "$HOME"/.gradle/wrapper/dists/gradle-9.3.1-all/*/gradle-9.3.1 | head -1)/bin/gradle}"
"$GRADLE" -q recordPaparazziDebug
python3 board.py src/test/snapshots/images app.sunmoment_WidgetRenderTest_board build/board.png \
  nl,de,fi,hu,el,ja,de-low,de-lock \
  2x1,3x1,4x1-short,4x1,4x1-tall,5x1,2x2,4x2-short,3x2,4x2,2x3,4x3 \
  light_1.0,light_1.3,dark_1.0,dark_1.3 0.4
