#!/bin/bash
# 플러그인 스토어 그림을 만든다 → Plugins/Bundles/<이름>/Store/*.jpg (1600×1000, 영어 화면)
#   ./scripts/store-art.sh            모든 플러그인
#   ./scripts/store-art.sh memo stopwatch …   이 ID의 플러그인 그림만 바꾼다
# 디버그 빌드 앱의 --store-art 모드가 디버그 빌드 플러그인을 불러와 예시 그림·설정 화면·설명 그림을 그린다.
# 실제 화면·사용자 데이터는 쓰지 않는다. 그림 설명(캡션)과 소개 글은 Plugins/Bundles/<이름>/Store/store.json에 있다.
set -euo pipefail
cd "$(dirname "$0")/.."

WORK="$(mktemp -d)"
# 다른 번들 ID로 만들어 실제 설정(app.magicnotch.MagicNotch)과 분리하고, 끝나면 임시 설정을 지운다
DEV_ID="app.magicnotch.MagicNotch.devtools"
# 노치 그림이 쓰는 임시 설정(app.magicnotch.snapshot)도 지운다
trap 'rm -rf "$WORK"; for D in "$DEV_ID" app.magicnotch.snapshot; do defaults delete "$D" >/dev/null 2>&1 || true; rm -f "$HOME/Library/Preferences/$D.plist"; done' EXIT
BUNDLE_ID_OVERRIDE="$DEV_ID" BUNDLE_DIR="$WORK" ./build.sh debug >/dev/null
PLUGIN_CONFIG=debug PLUGIN_OUT="$WORK/plugins" ./plugins.sh >/dev/null
APP="$WORK/Magic Notch.app/Contents/MacOS/MagicNotch"
"$APP" -AppleLanguages "(en)" --store-art "$WORK/plugins" "$WORK/art"

for FOLDER in "$WORK"/art/*/; do
    ID="$(basename "$FOLDER")"
    [ "$ID" = "_samples" ] && continue
    if [ $# -gt 0 ] && [[ " $* " != *" $ID "* ]]; then continue; fi
    NAME=""
    for BUNDLE in Plugins/Bundles/*/; do
        if [ "$(/usr/libexec/PlistBuddy -c 'Print :MNPluginID' "$BUNDLE/Info.plist")" = "$ID" ]; then NAME="$(basename "$BUNDLE")"; fi
    done
    [ -n "$NAME" ] || { echo "❌ $ID 플러그인 폴더를 찾지 못함" >&2; exit 1; }
    DEST="Plugins/Bundles/$NAME/Store"
    mkdir -p "$DEST"
    find "$DEST" -name '*.jpg' -delete
    for PNG in "$FOLDER"*.png; do
        sips -Z 1600 -s format jpeg -s formatOptions 80 "$PNG" --out "$DEST/$(basename "$PNG" .png).jpg" >/dev/null
    done
    echo "✅ $DEST ($(ls "$DEST"/*.jpg | wc -l | tr -d ' ')장, $(du -ch "$DEST"/*.jpg | tail -1 | cut -f1))"
done
