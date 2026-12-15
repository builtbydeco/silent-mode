#!/bin/sh
# Builds the download: the app, signed for anyone's Mac (ad hoc, no personal
# certificate), inside a disk image with the drag-to-Applications window.
# Output: site/Silent-Mode.dmg
set -e
cd "$(dirname "$0")/.."
OUT="site/Silent-Mode.dmg"
WORK="build/dmg"
mkdir -p "$WORK"

xcodegen generate --quiet
log=$(xcodebuild -project SilentMode.xcodeproj -scheme SilentMode -configuration Release \
    -derivedDataPath build/dist test \
    BUNDLE_ID=local.silentmode CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= 2>&1) || true
echo "$log" | grep -E "error:|Executed|\*\* TEST" | sort -u
echo "$log" | grep -q "TEST SUCCEEDED" || { echo "FAIL: build or tests"; exit 1; }
BUILT="$PWD/build/dist/Build/Products/Release/Silent Mode.app"

# The build leaves this Mac's folder paths (and so its user name) inside the
# programs. Work on a copy: strip them out, sign again, then prove none is left.
APP="$PWD/$WORK/Silent Mode.app"
rm -rf "$APP"
ditto "$BUILT" "$APP"
EXT="$APP/Contents/PlugIns/SilentControl.appex"
strip -S -x "$EXT/Contents/MacOS/SilentControl" 2>/dev/null
strip -S -x "$APP/Contents/MacOS/Silent Mode" 2>/dev/null
codesign --force --sign - --options runtime --preserve-metadata=entitlements "$EXT"
codesign --force --sign - --options runtime "$APP"
codesign --verify --deep --strict "$APP"
if grep -rqa -e "/Users/" -e "$(id -un)" "$APP"; then
  echo "FAIL: this Mac's paths or user name are still inside the app"; exit 1
fi

swift tools/make-dmg-background.swift "$WORK/bg.png" 1
swift tools/make-dmg-background.swift "$WORK/bg@2x.png" 2
tiffutil -cathidpicheck "$WORK/bg.png" "$WORK/bg@2x.png" -out "$WORK/bg.tiff" >/dev/null

if [ ! -x build/venv/bin/dmgbuild ]; then
  python3 -m venv build/venv
  build/venv/bin/pip install --quiet dmgbuild
fi
rm -f "$OUT"
build/venv/bin/dmgbuild -s tools/dmg-settings.py -D app="$APP" -D background="$PWD/$WORK/bg.tiff" \
    "Silent Mode" "$OUT"
hdiutil verify "$OUT" >/dev/null 2>&1 && echo "PASS: $OUT ($(du -h "$OUT" | cut -f1))"

# Building registers each copy with macOS as an installed app, which shows up
# as extra "Silent Mode" entries. Only the copy in Applications should count.
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSREG" -u "$BUILT" 2>/dev/null || true
"$LSREG" -u "$APP" 2>/dev/null || true
