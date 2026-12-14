#!/bin/sh
# Builds, tests, then puts Silent Mode in /Applications. An older copy there
# goes to the Trash, never deleted outright.
set -e
cd "$(dirname "$0")"
./check.sh
BUILT="$PWD/build/Build/Products/Release/Silent Mode.app"
DEST="/Applications/Silent Mode.app"
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
pkill -x "Silent Mode" 2>/dev/null || true
if [ -e "$DEST" ]; then mv "$DEST" "$HOME/.Trash/Silent Mode $(date +%Y%m%d-%H%M%S).app"; fi
ditto "$BUILT" "$DEST"
# Only the installed copy should answer the control.
"$LSREG" -u "$BUILT" 2>/dev/null || true
# Must be registered as trusted. Without it macOS refuses the control's
# action ("not trusted for binding") and the button does nothing; this was
# this makes the button dead.
"$LSREG" -f -R -trusted "$DEST"
echo "Installed: $DEST"
