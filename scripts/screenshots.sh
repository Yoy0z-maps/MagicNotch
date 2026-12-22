#!/bin/bash
# README 스크린샷을 언어별로 만든다 → docs/screenshots/<언어>/*.jpg
#   ./scripts/screenshots.sh            10개 언어 전부
#   ./scripts/screenshots.sh ja en      일부만
# 디버그 빌드의 --screenshots 모드를 앱 번들 안에서 -AppleLanguages로 실행한다.
# (지역화 문구는 번들의 .lproj에서 읽으므로 번들 밖 실행 파일로는 한국어 키만 나온다)
# 실제 클립보드 기록·키체인은 쓰지 않는다.
set -euo pipefail
cd "$(dirname "$0")/.."

LANGS=("$@")
[ ${#LANGS[@]} -gt 0 ] || LANGS=(en ko ja zh-Hans zh-Hant es fr de pt-BR ru)

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
BUNDLE_DIR="$WORK" ./build.sh debug >/dev/null
APP="$WORK/Magic Notch.app/Contents/MacOS/MagicNotch"
# 캡처 편집기 그림: 디버그 빌드 캡처 플러그인의 예시 그림 기능을 쓴다 (예시 이미지, 실제 화면은 찍지 않음)
PLUGIN_CONFIG=debug PLUGIN_OUT="$WORK/plugins" ./plugins.sh Capture >/dev/null

for LANG_CODE in "${LANGS[@]}"; do
    OUT="docs/screenshots/$LANG_CODE"
    rm -rf "$OUT"
    "$APP" -AppleLanguages "($LANG_CODE)" --screenshots "$OUT"
    "$APP" -AppleLanguages "($LANG_CODE)" --plugin-check "$WORK/plugins" "$WORK/capture-$LANG_CODE" >/dev/null
    sips -s format jpeg -s formatOptions 82 "$WORK/capture-$LANG_CODE/capture-editor.png" --out "$OUT/capture.jpg" >/dev/null
    echo "✅ $OUT ($(ls "$OUT" | wc -l | tr -d ' ')장)"
done
