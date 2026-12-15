#!/bin/sh
# One command: build the app and its control, run the tests, print pass or fail.
set -e
cd "$(dirname "$0")"
xcodegen generate --quiet
out=$(xcodebuild -project SilentMode.xcodeproj -scheme SilentMode -configuration Release \
    -derivedDataPath build test 2>&1) || true
echo "$out" | grep -E "error:|Executed|\*\* TEST" | sort -u
if echo "$out" | grep -q "TEST SUCCEEDED" && \
   [ -d "build/Build/Products/Release/Silent Mode.app/Contents/PlugIns/SilentControl.appex" ]; then
  # Keep the build copy from showing up as a second installed "Silent Mode".
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$PWD/build/Build/Products/Release/Silent Mode.app" 2>/dev/null || true
  echo "PASS: app at build/Build/Products/Release/Silent Mode.app"
else
  echo "FAIL"; exit 1
fi
