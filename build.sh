#!/bin/bash
# Magic Notch.app 만들기
#   ./build.sh            릴리스 빌드 → build/Magic Notch.app
#   ./build.sh debug      디버그 빌드
#   ./build.sh run        릴리스 빌드 후 실행 (실행 중이면 재시작)
#
# 서명: 키체인에 "Apple Development" 인증서가 있으면 그걸로, 없으면 ad-hoc.
#   인증서로 서명하면 다시 빌드해도 손쉬운 사용 권한·키체인 접근 허용이 유지된다.
#   SIGN_IDENTITY 환경 변수로 직접 지정할 수도 있다.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="Magic Notch"      # 화면에 보이는 앱 이름 (.app 번들 이름)
EXECUTABLE="MagicNotch"     # SwiftPM 실행 파일·프로세스 이름
CONFIG="release"
RUN_AFTER=0
case "${1:-}" in
    debug) CONFIG="debug" ;;
    run) RUN_AFTER=1 ;;
esac

BUNDLE="$SCRIPT_DIR/build/$APP_NAME.app"

echo "▶ swift build -c $CONFIG"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

echo "▶ 앱 번들 만들기"
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
cp "$BIN_DIR/$EXECUTABLE" "$BUNDLE/Contents/MacOS/$EXECUTABLE"
cp Resources/Info.plist "$BUNDLE/Contents/Info.plist"

if [ -z "${SIGN_IDENTITY:-}" ]; then
    SIGN_IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | grep -m1 '"Apple Development' | awk '{print $2}' || true)"
fi
if [ -n "$SIGN_IDENTITY" ]; then
    echo "▶ 서명: $SIGN_IDENTITY"
    codesign --force --options runtime --timestamp=none --entitlements "$SCRIPT_DIR/Resources/MagicNotch.entitlements" --sign "$SIGN_IDENTITY" "$BUNDLE"
else
    echo "▶ 서명: ad-hoc (다시 빌드할 때마다 권한을 다시 허용해야 할 수 있음)"
    codesign --force --entitlements "$SCRIPT_DIR/Resources/MagicNotch.entitlements" --sign - "$BUNDLE"
fi

echo "✅ $BUNDLE"

if [ "$RUN_AFTER" = 1 ]; then
    pkill -x "$EXECUTABLE" 2>/dev/null && sleep 0.5 || true
    open "$BUNDLE"
fi
