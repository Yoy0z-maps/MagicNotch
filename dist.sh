#!/bin/bash
# 배포용 빌드: Developer ID 서명 → 앱 공증·스테이플 → DMG → DMG 서명·공증·스테이플
#   ./dist.sh
#
# 필요한 것
#   1. 키체인의 "Developer ID Application" 인증서 (SIGN_IDENTITY로 직접 지정 가능)
#   2. 공증 자격 증명 (한 번만 등록):
#        xcrun notarytool store-credentials "MagicNotch" \
#            --apple-id "<Apple ID 이메일>" --team-id "<팀 ID>" --password "<앱 암호>"
#      앱 암호는 account.apple.com → 로그인 및 보안 → 앱 암호에서 만든다.
#      다른 이름으로 등록했다면 NOTARY_PROFILE 환경 변수로 지정.
#
# 결과: dist/MagicNotch-<버전>.dmg, dist/MagicNotch.dmg(같은 파일, 고정 이름), dist/SHA256SUMS.txt,
#       dist/appcast.xml(자동 업데이트 목록, 저장소의 appcast.xml도 함께 고친다)
#   업데이트 창의 릴리스 노트: RELEASE_NOTES_DIR=docs/release-notes/<버전> (언어별 <언어>.html, scripts/update-appcast.sh).
#   한 언어만 넣으려면 RELEASE_NOTES_HTML=<html 파일>.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

APP_NAME="Magic Notch"
PROFILE="${NOTARY_PROFILE:-MagicNotch}"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
DIST_DIR="$SCRIPT_DIR/dist"
DMG="$DIST_DIR/MagicNotch-$VERSION.dmg"
# 개발용 build/와 따로 둔다 (서명이 달라 개발 빌드의 권한 허용이 풀리지 않게)
APP="$DIST_DIR/app/$APP_NAME.app"

if [ -z "${SIGN_IDENTITY:-}" ]; then
    SIGN_IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | grep -m1 '"Developer ID Application' | awk '{print $2}' || true)"
fi
if [ -z "$SIGN_IDENTITY" ]; then
    echo "❌ Developer ID Application 인증서가 없습니다. developer.apple.com에서 만들어 키체인에 설치하세요." >&2
    exit 1
fi

NOTARIZE=1
if ! xcrun notarytool history --keychain-profile "$PROFILE" >/dev/null 2>&1; then
    NOTARIZE=0
    echo "⚠️  공증 자격 증명 \"$PROFILE\"이 없습니다. 서명된 DMG까지만 만듭니다 (공증 안 됨)."
    echo "    등록 방법은 이 스크립트 맨 위 주석을 보세요."
fi

notarize() {   # $1: 제출할 파일 (zip 또는 dmg)
    echo "▶ 공증 제출: $(basename "$1") (몇 분 걸립니다)"
    local out
    out="$(xcrun notarytool submit "$1" --keychain-profile "$PROFILE" --wait 2>&1)" || true
    echo "$out" | sed 's/^/    /'
    if ! echo "$out" | grep -q "status: Accepted"; then
        local id
        id="$(echo "$out" | awk '/^  id:/{print $2; exit}')"
        [ -n "$id" ] && xcrun notarytool log "$id" --keychain-profile "$PROFILE" || true
        echo "❌ 공증 실패" >&2
        exit 1
    fi
}

echo "▶ 버전 $VERSION, 서명 $SIGN_IDENTITY"
# 앱 결과물만 지운다. dist/plugins/(플러그인 릴리스, 일부만 다시 올릴 때 목록 항목을 이어 씀)는 그대로 둔다.
rm -rf "$DIST_DIR/app"
rm -f "$DIST_DIR"/MagicNotch*.dmg "$DIST_DIR/SHA256SUMS.txt" "$DIST_DIR/appcast.xml" "$DIST_DIR/app-for-notary.zip"
mkdir -p "$DIST_DIR"
SIGN_IDENTITY="$SIGN_IDENTITY" SIGN_TIMESTAMP=1 BUNDLE_DIR="$DIST_DIR/app" ./build.sh

echo "▶ 서명 확인"
codesign --verify --deep --strict --verbose=2 "$APP"
codesign -dv "$APP" 2>&1 | grep -E "flags=.*runtime" >/dev/null || { echo "❌ Hardened Runtime이 꺼져 있습니다" >&2; exit 1; }

if [ "$NOTARIZE" = 1 ]; then
    ZIP="$DIST_DIR/app-for-notary.zip"
    ditto -c -k --keepParent "$APP" "$ZIP"
    notarize "$ZIP"
    rm -f "$ZIP"
    xcrun stapler staple "$APP"
fi

echo "▶ DMG 만들기"
# 꾸민 DMG 창(배경·아이콘 위치·숨은 확장자)은 dmgbuild가 .DS_Store를 직접 써서 만든다 (Finder 자동화 불필요).
# 버전을 고정한 dmgbuild를 .build/dmgbuild-venv에 한 번 설치해 쓴다 (dist/ 밖에 둔다).
VENV="$SCRIPT_DIR/.build/dmgbuild-venv"
if ! "$VENV/bin/dmgbuild" --version >/dev/null 2>&1; then
    echo "▶ dmgbuild 설치 (처음 한 번)"
    python3 -m venv "$VENV"
    "$VENV/bin/pip" install --quiet --disable-pip-version-check -r Resources/dmg/requirements.txt
fi
rm -f "$DMG"
"$VENV/bin/dmgbuild" -s Resources/dmg/settings.py \
    -D app="$APP" -D background="$SCRIPT_DIR/Resources/dmg/background.tiff" -D icon="$SCRIPT_DIR/Resources/AppIcon.icns" \
    "$APP_NAME" "$DMG" >/dev/null
codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG"

if [ "$NOTARIZE" = 1 ]; then
    notarize "$DMG"
    xcrun stapler staple "$DMG"
    echo "▶ Gatekeeper 확인"
    spctl --assess --type open --context context:primary-signature --verbose=2 "$DMG"
    spctl --assess --type execute --verbose=2 "$APP"
fi

# 릴리스에 함께 올릴 고정 이름 사본: README의 다운로드 링크(releases/latest/download/MagicNotch.dmg)가 항상 최신을 가리킨다
cp "$DMG" "$DIST_DIR/MagicNotch.dmg"
(cd "$DIST_DIR" && shasum -a 256 "$(basename "$DMG")" MagicNotch.dmg | tee SHA256SUMS.txt)

# 자동 업데이트 목록: 공증을 마친 DMG를 Sparkle 키로 서명해 appcast.xml에 넣는다.
# 저장소의 appcast.xml을 고치고(커밋한다), 릴리스에 올릴 사본을 dist/에 둔다. 앱은 최신 릴리스의 사본을 읽는다.
if [ "$NOTARIZE" = 1 ]; then
    echo "▶ appcast.xml"
    ./scripts/update-appcast.sh "$DMG" appcast.xml
    cp appcast.xml "$DIST_DIR/appcast.xml"
else
    echo "⚠️  공증하지 않은 빌드라 appcast.xml은 고치지 않습니다."
fi
echo "✅ $DMG"
