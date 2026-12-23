#!/bin/bash
# Magic Notch.app 만들기
#   ./build.sh            릴리스 빌드 → build/Magic Notch.app
#   ./build.sh debug      디버그 빌드
#   ./build.sh run        릴리스 빌드 후 실행 (실행 중이면 재시작)
#   배포용(Developer ID 서명·DMG·공증)은 ./dist.sh
#
# 서명: 키체인에 "Developer ID Application" 인증서가 있으면 그걸로(배포판과 권한을 함께 쓰도록),
#   없으면 "Apple Development", 그것도 없으면 ad-hoc.
#   인증서로 서명하면 다시 빌드해도 손쉬운 사용 권한·키체인 접근 허용이 유지된다.
#   SIGN_IDENTITY 환경 변수로 직접 지정할 수도 있다. SIGN_TIMESTAMP=1이면 보안 타임스탬프를 붙인다(공증에 필요).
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

BUNDLE="${BUNDLE_DIR:-$SCRIPT_DIR/build}/$APP_NAME.app"   # BUNDLE_DIR로 다른 폴더에 만들 수 있다

echo "▶ swift build -c $CONFIG"
swift build -c "$CONFIG"
BIN_DIR="$(swift build -c "$CONFIG" --show-bin-path)"

echo "▶ 앱 번들 만들기"
rm -rf "$BUNDLE"
mkdir -p "$(dirname "$BUNDLE")"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
cp "$BIN_DIR/$EXECUTABLE" "$BUNDLE/Contents/MacOS/$EXECUTABLE"
cp Resources/Info.plist "$BUNDLE/Contents/Info.plist"
# 개발 도구(스크린샷·스토어 그림)는 다른 번들 ID로 만들어, 사용자의 실제 설정을 읽거나 쓰지 않게 한다
if [ -n "${BUNDLE_ID_OVERRIDE:-}" ]; then
    /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID_OVERRIDE" "$BUNDLE/Contents/Info.plist"
fi
cp Resources/AppIcon.icns "$BUNDLE/Contents/Resources/AppIcon.icns"

# 자동 업데이트(Sparkle): SwiftPM이 bin 폴더에 풀어 둔 프레임워크를 번들에 넣는다.
#   이 앱은 샌드박스를 쓰지 않으므로 샌드박스용 XPC 서비스는 뺀다 (Sparkle 문서 권장).
mkdir -p "$BUNDLE/Contents/Frameworks"
ditto "$BIN_DIR/Sparkle.framework" "$BUNDLE/Contents/Frameworks/Sparkle.framework"
# 플러그인 API(Kit): 앱과 플러그인이 함께 쓰는 동적 라이브러리. 플러그인은 앱에 든 이 한 벌을 쓴다.
KIT="$BUNDLE/Contents/Frameworks/libMagicNotchKit.dylib"
cp "$BIN_DIR/libMagicNotchKit.dylib" "$KIT"
SPARKLE="$BUNDLE/Contents/Frameworks/Sparkle.framework"
rm -rf "$SPARKLE/Versions/B/XPCServices" "$SPARKLE/XPCServices"
# 미디어 도우미: 시스템 '지금 재생 중'을 읽는 라이브러리. 앱이 /usr/bin/perl로 불러 실행한다
#   (Sources/MagicNotch/Media/NowPlayingBridge.swift). 앱 실행 파일과 같은 아키텍처로 만든다.
MEDIA="$BUNDLE/Contents/Frameworks/libMagicNotchMediaRemote.dylib"
ARCH_FLAGS=()
for ARCH in $(lipo -archs "$BIN_DIR/$EXECUTABLE"); do ARCH_FLAGS+=(-arch "$ARCH"); done
xcrun clang -fobjc-arc -dynamiclib -O2 "${ARCH_FLAGS[@]}" -mmacosx-version-min=26.0 -Wall -Werror \
    -framework Foundation -install_name "@rpath/libMagicNotchMediaRemote.dylib" \
    Helpers/MediaRemote/MediaRemoteBridge.m -o "$MEDIA"

# 지역화: 문자열 카탈로그(.xcstrings)를 언어별 .lproj/*.strings(dict)로 컴파일한다
#   Localizable.xcstrings → 화면 문구, InfoPlist.xcstrings → 권한 안내문
for CATALOG in Resources/Localizable.xcstrings Resources/InfoPlist.xcstrings; do
    xcrun xcstringstool compile "$CATALOG" --output-directory "$BUNDLE/Contents/Resources" >/dev/null
done

if [ -z "${SIGN_IDENTITY:-}" ]; then
    # macOS 권한(손쉬운 사용·화면 기록·자동화)은 서명 인증서에 묶인다. 개발 빌드를 배포판과 같은
    # Developer ID로 서명해야 한쪽에서 허용한 권한이 다른 쪽에서도 그대로 통한다.
    IDENTITIES="$(security find-identity -p codesigning -v 2>/dev/null || true)"
    SIGN_IDENTITY="$(echo "$IDENTITIES" | grep -m1 '"Developer ID Application' | awk '{print $2}' || true)"
    [ -z "$SIGN_IDENTITY" ] && SIGN_IDENTITY="$(echo "$IDENTITIES" | grep -m1 '"Apple Development' | awk '{print $2}' || true)"
fi
if [ -n "$SIGN_IDENTITY" ]; then
    echo "▶ 서명: $SIGN_IDENTITY"
    if [ "${SIGN_TIMESTAMP:-0}" = 1 ]; then TIMESTAMP="--timestamp"; else TIMESTAMP="--timestamp=none"; fi
    # 안쪽부터 서명한다 (--deep 대신): Sparkle의 실행 파일들 → 프레임워크 → 앱
    for NESTED in "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app" "$SPARKLE" "$KIT" "$MEDIA"; do
        codesign --force --options runtime "$TIMESTAMP" --sign "$SIGN_IDENTITY" "$NESTED"
    done
    codesign --force --options runtime "$TIMESTAMP" --entitlements "$SCRIPT_DIR/Resources/MagicNotch.entitlements" --sign "$SIGN_IDENTITY" "$BUNDLE"
else
    echo "▶ 서명: ad-hoc (다시 빌드할 때마다 권한을 다시 허용해야 할 수 있음)"
    for NESTED in "$SPARKLE/Versions/B/Autoupdate" "$SPARKLE/Versions/B/Updater.app" "$SPARKLE" "$KIT" "$MEDIA"; do
        codesign --force --sign - "$NESTED"
    done
    codesign --force --entitlements "$SCRIPT_DIR/Resources/MagicNotch.entitlements" --sign - "$BUNDLE"
fi

echo "✅ $BUNDLE"

if [ "$RUN_AFTER" = 1 ]; then
    pkill -x "$EXECUTABLE" 2>/dev/null && sleep 0.5 || true
    open "$BUNDLE"
fi
