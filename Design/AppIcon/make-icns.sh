#!/bin/bash
# Design/AppIcon/AppIcon.png(1024×1024)로 Resources/AppIcon.icns를 만든다.
#   ./Design/AppIcon/make-icns.sh
set -euo pipefail
cd "$(dirname "$0")"
SRC="AppIcon.png"
SET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$SET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$SRC" --out "$SET/icon_${size}x${size}.png" >/dev/null
    double=$((size * 2))
    sips -z $double $double "$SRC" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o ../../Resources/AppIcon.icns
rm -rf "$(dirname "$SET")"
echo "✅ Resources/AppIcon.icns"
