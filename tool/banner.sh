#!/bin/sh
# Draws doc/events.png and doc/banner.png. Needs Google Chrome.
set -e
cd "$(dirname "$0")/.."
flutter test tool/render_scenes_test.dart
"${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}" \
  --headless=new --user-data-dir="$(mktemp -d)" --allow-file-access-from-files \
  --hide-scrollbars --default-background-color=00000000 \
  --force-device-scale-factor=1.5 --window-size=1600,716 \
  --virtual-time-budget=8000 --screenshot="$PWD/doc/banner.png" \
  "file://$PWD/tool/banner.html"
