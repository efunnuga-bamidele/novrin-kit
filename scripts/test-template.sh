#!/bin/bash
# Makes an app from the template, packages it and checks the result.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/novrin-template.XXXXXX")
trap 'rm -r "$work"' EXIT
"$here/new-app.sh" "Test Weather" "$work/app" >/dev/null
if grep -rq "__[A-Z]*__" "$work/app"; then echo "FAIL: a placeholder is left" >&2; exit 1; fi
"$here/package-app.sh" "$work/app" --app-only
app="$work/app/dist/Novrin Test Weather.app"
[ "$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")" = org.novrin.testweather.mac ]
[ -s "$app/Contents/Resources/AppIcon.icns" ]
if "$here/new-app.sh" 'Bad|Name' "$work/bad" 2>/dev/null; then echo "FAIL: accepted a bad title" >&2; exit 1; fi
echo "template ok"
