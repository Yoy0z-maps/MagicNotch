#!/bin/bash
# DMG 배경 다시 만들기 → Resources/dmg/background.tiff (1x + 2x를 한 파일에)
set -euo pipefail
cd "$(dirname "$0")/../.."
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
swiftc -O Design/DMG/BackgroundGenerator.swift -o "$TMP/gen"
"$TMP/gen" Design/DMG
tiffutil -cathidpicheck Design/DMG/background.png Design/DMG/background@2x.png -out Resources/dmg/background.tiff
echo "✅ Resources/dmg/background.tiff"
