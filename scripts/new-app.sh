#!/bin/bash
# Starts a new Mac app from the template.
#   scripts/new-app.sh Weather ../novrin-weather/macos
set -euo pipefail
kit=$(cd "$(dirname "$0")/.." && pwd)
title="${1:?usage: new-app.sh <Title> <folder>}"
target="${2:?usage: new-app.sh <Title> <folder>}"
[[ "$title" =~ ^[A-Z][A-Za-z0-9\ ]*$ ]] || { echo "The title starts with a capital and has only letters, digits and spaces." >&2; exit 1; }
if [ -e "$target" ]; then echo "$target already exists." >&2; exit 1; fi
word="${title// /}"
slug="novrin-$(tr '[:upper:] ' '[:lower:]-' <<<"$title")"
id=$(tr '[:upper:]' '[:lower:]' <<<"$word")
mkdir -p "$(dirname "$target")"
cp -R "$kit/Template" "$target"
target=$(cd "$target" && pwd)
mv "$target/gitignore" "$target/.gitignore"
mv "$target/Sources/__EXECUTABLE__" "$target/Sources/Novrin$word"
kit_path=$(python3 -c 'import os,sys; print(os.path.relpath(os.path.realpath(sys.argv[1]), os.path.realpath(sys.argv[2])))' "$kit" "$target")
for file in Package.swift app.env "Sources/Novrin$word/main.swift"; do
  sed -i '' -e "s|__KIT__|$kit_path|g" -e "s|__NAME__|Novrin $title|g" -e "s|__TITLE__|$title|g" -e "s|__SLUG__|$slug|g" \
    -e "s|__EXECUTABLE__|Novrin$word|g" -e "s|__BUNDLE__|org.novrin.$id.mac|g" "$target/$file"
done
echo "Created $target"
echo "Run it:      (cd \"$target\" && swift run)"
echo "Package it:  \"$kit/scripts/package-app.sh\" \"$target\""
