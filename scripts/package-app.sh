#!/bin/bash
# Builds a Novrin Mac app into dist/: the .app and a .dmg.
#   scripts/package-app.sh ../novrin-solar/macos [--app-only]
# The folder holds Package.swift, app.env and, optionally, Info.extra.plist and app.entitlements; VERSION is in it or its parent.
set -euo pipefail
cd "${1:?usage: package-app.sh <app folder> [--app-only]}"
only_app="${2:-}"
NAME='' EXECUTABLE='' BUNDLE_ID='' CATEGORY='' MENU_BAR=no SLUG=''
# shellcheck disable=SC1091
source ./app.env
: "${NAME:?}" "${EXECUTABLE:?}" "${BUNDLE_ID:?}" "${CATEGORY:?}" "${SLUG:?}"
version=$(cat VERSION 2>/dev/null || cat ../VERSION)

swift build -c release --product "$EXECUTABLE"
bin=$(swift build -c release --show-bin-path)
work=$(mktemp -d "${TMPDIR:-/tmp}/novrin-package.XXXXXX")
trap 'rm -r "$work"' EXIT
app="$work/$NAME.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$work/icon.iconset"
cp "$bin/$EXECUTABLE" "$app/Contents/MacOS/$EXECUTABLE"

"$app/Contents/MacOS/$EXECUTABLE" --export-icon "$work/icon.png"
for size in 16 32 128 256 512; do
  sips -z $size $size "$work/icon.png" --out "$work/icon.iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$work/icon.png" --out "$work/icon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$work/icon.iconset" -o "$app/Contents/Resources/AppIcon.icns"

plist="$app/Contents/Info.plist"
set_plist() { /usr/libexec/PlistBuddy -c "Add :$1 $2 $3" "$plist" >/dev/null; }
set_plist CFBundleName string "$NAME"
set_plist CFBundleDisplayName string "$NAME"
set_plist CFBundleIdentifier string "$BUNDLE_ID"
set_plist CFBundleExecutable string "$EXECUTABLE"
set_plist CFBundleIconFile string AppIcon
set_plist CFBundlePackageType string APPL
set_plist CFBundleShortVersionString string "$version"
set_plist CFBundleVersion string "$version"
set_plist LSMinimumSystemVersion string 14.0
set_plist LSApplicationCategoryType string "$CATEGORY"
set_plist NSHighResolutionCapable bool true
set_plist NSHumanReadableCopyright string "Copyright © 2026 Bamidele Efunnuga. MIT licence."
if [ "$MENU_BAR" = yes ]; then set_plist LSUIElement bool true; fi
if [ -f Info.extra.plist ]; then /usr/libexec/PlistBuddy -c "Merge Info.extra.plist" "$plist" >/dev/null; fi
plutil -lint -s "$plist"

# Signed for this Mac only. Without a paid Apple Developer account, other Macs ask once, in Privacy & Security.
if [ -f app.entitlements ]; then
  codesign --force --sign - --options runtime --entitlements app.entitlements "$app"
else
  codesign --force --sign - --options runtime "$app"
fi
codesign --verify --strict "$app"

mkdir -p dist
if [ -d "dist/$NAME.app" ]; then rm -r "dist/$NAME.app"; fi
ditto "$app" "dist/$NAME.app"
if [ "$only_app" != --app-only ]; then
  mkdir "$work/dmg"
  ditto "$app" "$work/dmg/$NAME.app"
  ln -s /Applications "$work/dmg/Applications"
  hdiutil create -quiet -ov -volname "$NAME" -srcfolder "$work/dmg" -format UDZO "dist/$SLUG-$version-$(uname -m).dmg"
fi
ls -d "$PWD"/dist/*
