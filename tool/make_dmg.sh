#!/bin/bash
# Builds the disk image others open: the app and an Applications shortcut on
# a background that says what to do, big icons, no toolbar. Finder keeps
# the layout in the image's .DS_Store, set here through AppleScript (macOS
# may ask once to let this terminal control Finder).
#
#   tool/make_dmg.sh <Unswitch.app> <out.dmg>
set -euo pipefail

app="$1"
dmg="$2"
name="Unswitch"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/stage/.background"
cp -R "$app" "$work/stage/"
ln -s /Applications "$work/stage/Applications"
swift tool/make_dmg_background.swift "$work"
tiffutil -cathidpicheck "$work/background.png" "$work/background@2x.png" \
  -out "$work/stage/.background/background.tiff" >/dev/null

# Mounted at its own path, so Finder is pointed at it whatever other
# "Unswitch" volumes are open.
mount="/Volumes/$name-layout-$$"
# HFS+: Finder writes the layout reliably there, less so on APFS images.
hdiutil create -volname "$name" -srcfolder "$work/stage" -fs HFS+ -ov -format UDRW \
  "$work/rw.dmg" >/dev/null
hdiutil attach -readwrite -noverify -noautoopen -mountpoint "$mount" "$work/rw.dmg" >/dev/null
detach() { hdiutil detach "$mount" >/dev/null 2>&1 || hdiutil detach -force "$mount" >/dev/null 2>&1 || true; }
trap 'detach; rm -rf "$work"' EXIT
sleep 2

osascript <<APPLESCRIPT
tell application "Finder"
  tell folder (POSIX file "$mount" as alias)
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set pathbar visible of container window to false
    set bounds of container window to {200, 120, 840, 560}
    set options to the icon view options of container window
    set arrangement of options to not arranged
    set icon size of options to 128
    set text size of options to 13
    set background picture of options to (POSIX file "$mount/.background/background.tiff" as alias)
    set position of item "$name.app" of container window to {170, 200}
    set position of item "Applications" of container window to {470, 200}
    -- Out of sight for those whose Finder shows hidden files.
    set position of item ".background" of container window to {900, 900}
    close
    open
    -- Set again once reopened: recent Finders keep the bars otherwise.
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set pathbar visible of container window to false
    set bounds of container window to {200, 120, 840, 560}
    update without registering applications
    delay 1
    close
  end tell
end tell
APPLESCRIPT

# Finder writes .DS_Store on its own time: wait for it before closing.
for _ in $(seq 1 20); do
  [ -f "$mount/.DS_Store" ] && break
  sleep 0.5
done
[ -f "$mount/.DS_Store" ] || { echo "Finder did not save the layout." >&2; exit 1; }
rm -rf "$mount/.fseventsd"
sync
detach
rm -f "$dmg"
hdiutil convert "$work/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$dmg" >/dev/null
echo "$dmg"
