#!/bin/bash
#
# Builds the distributable disk image.
#
# Usage: Tools/make-dmg.sh <Georg mcal.app> <out.dmg>
#
# A zip drops a loose .app into the reader's Downloads folder and leaves them to
# work out where it goes. A disk image opens a window that shows them, which is
# what every other Mac app does.

set -euo pipefail

APP_PATH="${1:?usage: make-dmg.sh <Georg mcal.app> <out.dmg>}"
OUT="${2:?usage: make-dmg.sh <Georg mcal.app> <out.dmg>}"
HERE="$(cd "$(dirname "$0")" && pwd)"

APP_NAME="$(basename "$APP_PATH")"
VOLUME="Georg mcal"
STAGING="$(mktemp -d)"
TEMP_DMG="$(mktemp -u).dmg"
MOUNTED=""

cleanup() {
    [ -n "$MOUNTED" ] && hdiutil detach "$MOUNTED" -force >/dev/null 2>&1 || true
    rm -rf "$STAGING" "$TEMP_DMG"
}
trap cleanup EXIT

[ -d "$APP_PATH" ] || { echo "no app at $APP_PATH" >&2; exit 1; }

# A leftover mount from an interrupted run would make this one land on "Georg mcal 1".
hdiutil detach "/Volumes/$VOLUME" -force >/dev/null 2>&1 || true

echo "staging…"
cp -R "$APP_PATH" "$STAGING/"
ln -s /Applications "$STAGING/Applications"
mkdir -p "$STAGING/.background"
swift "$HERE/make-dmg-background.swift" "$STAGING/.background/background.png" >/dev/null

# HFS+ read/write first: the layout below has to be written into the volume, and
# only afterwards is it compressed into the read-only image that ships.
SIZE_KB=$(( $(du -sk "$STAGING" | cut -f1) + 20000 ))
echo "creating image (${SIZE_KB}k)…"
hdiutil create -srcfolder "$STAGING" -volname "$VOLUME" -fs HFS+ \
    -format UDRW -size "${SIZE_KB}k" "$TEMP_DMG" >/dev/null

hdiutil attach "$TEMP_DMG" -readwrite -noverify -noautoopen >/dev/null
MOUNTED="/Volumes/$VOLUME"
[ -d "$MOUNTED" ] || { echo "volume did not mount at $MOUNTED" >&2; exit 1; }

echo "laying out the window…"
osascript <<APPLESCRIPT >/dev/null
tell application "Finder"
    tell disk "$VOLUME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 140, 860, 540}
        set options to the icon view options of container window
        set arrangement of options to not arranged
        set icon size of options to 128
        set text size of options to 12
        set background picture of options to file ".background:background.png"
        set position of item "$APP_NAME" of container window to {165, 195}
        set position of item "Applications" of container window to {495, 195}
        update without registering applications
        delay 2
        close
    end tell
end tell
APPLESCRIPT

# The volume icon goes in *after* the layout: Finder removes a .VolumeIcon.icns
# that is already there when it rewrites the window, so staging it earlier loses it.
if [ -f "$APP_PATH/Contents/Resources/AppIcon.icns" ]; then
    cp "$APP_PATH/Contents/Resources/AppIcon.icns" "$MOUNTED/.VolumeIcon.icns"
    { SetFile -a C "$MOUNTED" || xcrun SetFile -a C "$MOUNTED"; } >/dev/null 2>&1 || \
        echo "  (SetFile unavailable: the volume keeps the default icon)"
fi

sync
hdiutil detach "$MOUNTED" >/dev/null
MOUNTED=""

echo "compressing…"
rm -f "$OUT"
hdiutil convert "$TEMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$OUT" >/dev/null

# Check the artefact rather than the staging folder: the layout pass and the
# conversion both rewrite the volume, and a missing piece is silent otherwise.
echo "verifying…"
hdiutil attach "$OUT" -noverify -noautoopen -mountpoint "$STAGING/verify" >/dev/null
MOUNTED="$STAGING/verify"
missing=0
for item in "$APP_NAME" "Applications" ".background/background.png" ".VolumeIcon.icns" ".DS_Store"; do
    if [ -e "$MOUNTED/$item" ]; then
        echo "  ok      $item"
    else
        echo "  MISSING $item"
        missing=$((missing + 1))
    fi
done
codesign --verify --deep --strict "$MOUNTED/$APP_NAME" 2>/dev/null \
    && echo "  ok      signature survives the image" \
    || { echo "  BROKEN  signature"; missing=$((missing + 1)); }
hdiutil detach "$MOUNTED" >/dev/null
MOUNTED=""
[ "$missing" -eq 0 ] || { echo "$missing problem(s) in $OUT" >&2; exit 1; }

echo "→ $OUT ($(du -h "$OUT" | cut -f1))"
