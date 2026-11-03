#!/bin/bash
# Builds a disk image others can open: signed with a Developer ID, hardened
# runtime, notarized and stapled.
#
#   UNSWITCH_SIGN_IDENTITY  "Developer ID Application: Name (TEAMID)", or "-"
#                           for an ad hoc build that only opens on this Mac.
#   UNSWITCH_NOTARY_PROFILE keychain profile stored once with
#                           `xcrun notarytool store-credentials`; without it
#                           nothing is notarized.
#
# Run from the repository root: make release
set -euo pipefail

identity="${UNSWITCH_SIGN_IDENTITY:?Set UNSWITCH_SIGN_IDENTITY (see tool/release.sh)}"
profile="${UNSWITCH_NOTARY_PROFILE:-}"
app="app/build/macos/Build/Products/Release/Unswitch.app"
version="$(sed -n 's/^version: *\([^+]*\).*/\1/p' app/pubspec.yaml)"
out="build/release"
dmg="$out/Unswitch-$version.dmg"

# The hardened runtime is for notarization only. Ad hoc signatures carry no
# Team ID, so under it the app's library validation refuses its own
# frameworks (checked 2026-10-28): an ad hoc build goes without.
sign() {
  if [ "$identity" = "-" ]; then
    codesign --force --sign - "$@"
  else
    codesign --force --options runtime --timestamp --sign "$identity" "$@"
  fi
}

notarize() {
  [ -n "$profile" ] || return 0
  xcrun notarytool submit "$1" --keychain-profile "$profile" --wait
}

make app
mkdir -p "$out"

# Every binary must run on the macOS the app declares, or an older Mac
# gets a vague launch failure (error -10810) instead of a clear message.
declared="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$app/Contents/Info.plist")"
for binary in "$app/Contents/MacOS/Unswitch" "$app/Contents/Helpers/unswitch" \
  "$app"/Contents/Frameworks/*.framework/Versions/A/*; do
  [ -f "$binary" ] && [ -x "$binary" ] || continue
  needed="$(otool -arch arm64 -l "$binary" | awk '/LC_BUILD_VERSION/{f=1} f&&/minos/{print $2; exit}')"
  [ -z "$needed" ] && continue
  if [ "$(printf '%s\n%s\n' "$declared" "$needed" | sort -V | tail -1)" != "$declared" ]; then
    echo "$binary needs macOS $needed, but the app declares $declared" >&2
    exit 1
  fi
done

# Inside out: nested code first, the app last. No --deep (Apple advises
# signing each piece).
sign --entitlements tool/helper.entitlements "$app/Contents/Helpers/unswitch"
for framework in "$app"/Contents/Frameworks/*; do
  sign "$framework"
done
sign --entitlements app/macos/Runner/Release.entitlements "$app"
codesign --verify --strict --deep "$app"

if [ -n "$profile" ]; then
  ditto -c -k --keepParent "$app" "$out/Unswitch.zip"
  notarize "$out/Unswitch.zip"
  xcrun stapler staple "$app"
  rm "$out/Unswitch.zip"
fi

staging="$out/dmg"
rm -rf "$staging" "$dmg"
mkdir -p "$staging"
cp -R "$app" "$staging/"
ln -s /Applications "$staging/Applications"
hdiutil create -volname Unswitch -srcfolder "$staging" -ov -format UDZO "$dmg"
rm -rf "$staging"
if [ "$identity" != "-" ]; then
  codesign --force --timestamp --sign "$identity" "$dmg"
fi
if [ -n "$profile" ]; then
  notarize "$dmg"
  xcrun stapler staple "$dmg"
  spctl --assess --type open --context context:primary-signature -v "$dmg"
fi
echo "$dmg"
