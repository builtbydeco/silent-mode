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
  echo "PASS: app at build/Build/Products/Release/Silent Mode.app"
else
  echo "FAIL"; exit 1
fi
