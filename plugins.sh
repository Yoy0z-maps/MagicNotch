#!/bin/bash
# 플러그인(.mnplugin) 만들기
#   ./plugins.sh                       모든 플러그인을 build/plugins/에 만든다 (Apple Development 서명)
#   ./plugins.sh install [이름…]       만든 뒤 이 Mac의 플러그인 폴더에 설치한다 (개발용, 앱을 다시 시작하면 적용)
#   ./plugins.sh release [이름…]       Developer ID 서명·공증 → dist/plugins/<ID>-<버전>.zip과 catalog.json
#   ./plugins.sh dev-catalog [이름…]   build/plugins/에 file:// 주소를 쓴 시험용 catalog.json을 만든다
#                                      (defaults write app.magicnotch.MagicNotch pluginCatalogURL file:///…/catalog.json)
#   이름: WindowSnap MenuBarTidy Magic Capture Compress Memo KeepAwake Stopwatch SystemMonitor Buddy Battery Convert KeyClean EventSounds Workspace Proximity (생략하면 모두)
#
# 플러그인 하나 = Plugins/Package.swift의 동적 라이브러리 제품 하나 + Plugins/Bundles/<이름>/
#   (Info.plist, Localizable.xcstrings, InfoPlist.xcstrings)
# 앱은 앱과 같은 Team ID로 서명한 플러그인만 불러온다. catalog.json의 zip은 Sparkle과 같은 Ed25519 키로 서명한다.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$SCRIPT_DIR"

ALL=(WindowSnap MenuBarTidy Magic Capture Compress Memo KeepAwake Stopwatch SystemMonitor Buddy Battery Convert KeyClean EventSounds Workspace Proximity)
MODE="build"
case "${1:-}" in
    install|release|dev-catalog) MODE="$1"; shift ;;
esac
if [ $# -gt 0 ]; then NAMES=("$@"); else NAMES=("${ALL[@]}"); fi

REPO_URL="https://github.com/Yoy0z-maps/MagicNotch"
# 플러그인 zip과 catalog.json을 올리는 릴리스 태그 (앱 릴리스와 따로, 항상 "최신"이 아닌 시험판으로 둔다)
PLUGIN_TAG="plugins"
PLIST="/usr/libexec/PlistBuddy"

# PLUGIN_CONFIG=debug면 디버그 빌드 (개발용 예시 그림 기능 포함, 배포 금지)
CONFIG="${PLUGIN_CONFIG:-release}"
[ "$MODE" = "release" ] && CONFIG="release"
if [ "$MODE" = "release" ]; then
    OUT="$SCRIPT_DIR/dist/plugins"
    IDENTITY_KIND="Developer ID Application"
    TIMESTAMP="--timestamp"
else
    OUT="${PLUGIN_OUT:-$SCRIPT_DIR/build/plugins}"
    IDENTITY_KIND="Apple Development"
    TIMESTAMP="--timestamp=none"
fi
if [ -z "${SIGN_IDENTITY:-}" ]; then
    SIGN_IDENTITY="$(security find-identity -p codesigning -v 2>/dev/null | grep -m1 "\"$IDENTITY_KIND" | awk '{print $2}' || true)"
fi
if [ -z "$SIGN_IDENTITY" ]; then
    echo "❌ \"$IDENTITY_KIND\" 인증서가 없습니다. 앱과 같은 Team ID의 인증서로 서명해야 앱이 불러옵니다." >&2
    exit 1
fi

echo "▶ swift build (Plugins, $CONFIG)"
swift build --package-path Plugins -c "$CONFIG"
BIN_DIR="$(swift build --package-path Plugins -c "$CONFIG" --show-bin-path)"

mkdir -p "$OUT"
BUILT=()
for NAME in "${NAMES[@]}"; do
    SRC="Plugins/Bundles/$NAME"
    [ -f "$SRC/Info.plist" ] || { echo "❌ $SRC/Info.plist가 없습니다" >&2; exit 1; }
    ID="$($PLIST -c 'Print :MNPluginID' "$SRC/Info.plist")"
    BUNDLE="$OUT/$ID.mnplugin"
    echo "▶ $NAME → $(basename "$BUNDLE")"
    rm -rf "$BUNDLE"
    mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
    cp "$SRC/Info.plist" "$BUNDLE/Contents/Info.plist"
    cp "$BIN_DIR/lib$NAME.dylib" "$BUNDLE/Contents/MacOS/$NAME"
    for CATALOG in Localizable InfoPlist; do
        xcrun xcstringstool compile "$SRC/$CATALOG.xcstrings" --output-directory "$BUNDLE/Contents/Resources" >/dev/null
    done
    codesign --force --options runtime "$TIMESTAMP" --sign "$SIGN_IDENTITY" "$BUNDLE"
    codesign --verify --strict "$BUNDLE"
    BUILT+=("$BUNDLE")
done

case "$MODE" in
build)
    echo "✅ ${BUILT[*]}"
    ;;

install)
    DEST="$HOME/Library/Application Support/MagicNotch/Plugins"
    mkdir -p "$DEST"
    for BUNDLE in "${BUILT[@]}"; do
        rm -rf "$DEST/$(basename "$BUNDLE")"
        ditto "$BUNDLE" "$DEST/$(basename "$BUNDLE")"
        echo "  설치: $DEST/$(basename "$BUNDLE")"
    done
    echo "✅ 앱을 다시 시작하면 적용됩니다"
    ;;

release|dev-catalog)
    SIGN_UPDATE="$SCRIPT_DIR/.build/artifacts/sparkle/Sparkle/bin/sign_update"
    if [ ! -x "$SIGN_UPDATE" ]; then
        echo "▶ Sparkle 도구 받기 (swift package resolve)"
        swift package resolve >/dev/null
    fi
    PROFILE="${NOTARY_PROFILE:-MagicNotch}"
    ENTRIES="$OUT/entries"
    mkdir -p "$ENTRIES"
    NEW_FILES=()
    for BUNDLE in "${BUILT[@]}"; do
        ID="$(basename "$BUNDLE" .mnplugin)"
        VERSION="$($PLIST -c 'Print :CFBundleShortVersionString' "$BUNDLE/Contents/Info.plist")"
        ZIP="$OUT/$ID-$VERSION.zip"
        rm -f "$ZIP"
        ditto -c -k --keepParent "$BUNDLE" "$ZIP"
        if [ "$MODE" = "release" ]; then
            echo "▶ 공증: $(basename "$ZIP") (몇 분 걸립니다)"
            RESULT="$(xcrun notarytool submit "$ZIP" --keychain-profile "$PROFILE" --wait 2>&1)" || true
            echo "$RESULT" | sed 's/^/    /'
            echo "$RESULT" | grep -q "status: Accepted" || { echo "❌ 공증 실패" >&2; exit 1; }
            # 번들에 공증 표를 붙일 수 있으면 붙이고 다시 묶는다 (못 붙여도 Apple 서버에서 확인할 수 있다)
            if xcrun stapler staple "$BUNDLE" >/dev/null 2>&1; then
                rm -f "$ZIP"
                ditto -c -k --keepParent "$BUNDLE" "$ZIP"
            fi
            URL="$REPO_URL/releases/download/$PLUGIN_TAG/$(basename "$ZIP")"
        else
            URL="file://$ZIP"
        fi
        SIG_LINE="$("$SIGN_UPDATE" "$ZIP")"
        ED="$(echo "$SIG_LINE" | sed -E 's/.*sparkle:edSignature="([^"]+)".*/\1/')"
        LENGTH="$(stat -f%z "$ZIP")"
        SHA="$(shasum -a 256 "$ZIP" | awk '{print $1}')"
        if [ "$MODE" = "release" ]; then
            ASSET_BASE="$REPO_URL/releases/download/$PLUGIN_TAG"
        else
            ASSET_BASE="file://$OUT"
        fi
        python3 -I - "$BUNDLE" "Plugins/Bundles/$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$BUNDLE/Contents/Info.plist")" \
            "$URL" "$LENGTH" "$SHA" "$ED" "$ENTRIES/$ID.json" "$OUT" "$ASSET_BASE" <<'PY'
import json, plistlib, shutil, sys
from pathlib import Path
bundle, src, url, length, sha, ed, out, folder, asset_base = sys.argv[1:10]
info = plistlib.load(open(f"{bundle}/Contents/Info.plist", "rb"))
strings = json.load(open(f"{src}/InfoPlist.xcstrings"))["strings"]
def texts(key):
    entry = strings.get(key, {}).get("localizations", {})
    values = {lang: v["stringUnit"]["value"] for lang, v in entry.items()}
    values.setdefault("ko", info.get(key, ""))
    return values
# 스토어 소개 (Plugins/Bundles/<이름>/Store/store.json + 그림). 그림은 <ID>-<파일 이름>으로 함께 올린다.
def store():
    path = Path(src) / "Store" / "store.json"
    if not path.exists():
        return {}
    data = json.loads(path.read_text())
    shots = []
    for shot in data.pop("screenshots", []):
        name = f"{info['MNPluginID']}-{shot['file']}"
        shutil.copyfile(path.parent / shot["file"], Path(folder) / name)
        shots.append({"url": f"{asset_base}/{name}", "caption": shot.get("caption")})
    if shots:
        data["screenshots"] = shots
    return data
json.dump({
    "id": info["MNPluginID"],
    "bundleIdentifier": info["CFBundleIdentifier"],
    "version": info["CFBundleShortVersionString"],
    "build": int(info["CFBundleVersion"]),
    "minimumAppVersion": info["MNPluginMinimumAppVersion"],
    "apiVersion": int(info["MNPluginAPIVersion"]),
    "symbol": info.get("MNPluginSymbol", "puzzlepiece.extension"),
    "name": texts("CFBundleDisplayName"),
    "summary": texts("MNPluginSummary"),
    "permissions": info.get("MNPluginPermissions", []),
    "url": url,
    "length": int(length),
    "sha256": sha,
    "edSignature": ed,
    **store(),
}, open(out, "w"), ensure_ascii=False, indent=2)
PY
        echo "  $(basename "$ZIP") · $LENGTH bytes"
        NEW_FILES+=("$ZIP")
        for JPG in "$OUT/$ID"-*.jpg; do [ -f "$JPG" ] && NEW_FILES+=("$JPG"); done
    done
    # 릴리스: 지금 올라가 있는 목록도 받아, 예전 앱이 아직 쓰는 옛 버전 항목을 함께 남긴다
    LIVE="$OUT/live-catalog.json"
    rm -f "$LIVE"
    if [ "$MODE" = "release" ] && [ -z "${NO_LIVE_CATALOG:-}" ]; then
        if curl -fsSL "$REPO_URL/releases/download/$PLUGIN_TAG/catalog.json" -o "$LIVE"; then
            echo "  지금 올라가 있는 catalog.json을 받아 옛 버전 항목을 합칩니다"
        else
            echo "❌ 지금 올라가 있는 catalog.json을 받지 못했습니다 (처음 올리는 거라면 NO_LIVE_CATALOG=1)" >&2
            exit 1
        fi
    fi
    # 목록: 이번에 만든 것 + 예전에 만든 것(entries/에 남아 있는 것) + 예전 앱용 옛 버전, 이름순
    python3 -I - "$ENTRIES" "$OUT/catalog.json" "$LIVE" <<'PY'
import json, sys
from pathlib import Path
entries = [json.loads(p.read_text()) for p in sorted(Path(sys.argv[1]).glob("*.json"))]

def ver(text):
    return tuple(int("".join(c for c in part if c.isdigit()) or 0) for part in text.split("."))

def key(e):
    return (ver(e["version"]), e["build"])

# 앱 1.0~1.2는 자기가 쓸 수 있는 항목만 고른다. 새 버전이 더 높은 앱 버전을 요구하면,
# 예전 앱을 위해 옛 버전 항목을 남긴다 (zip은 릴리스에 그대로 있다).
# 다른 항목이 버전도 같거나 높고 요구하는 앱 버전도 같거나 낮으면 그 항목은 필요 없다.
live = Path(sys.argv[3])
if live.exists() and live.stat().st_size:
    kept = 0
    for old in json.loads(live.read_text())["plugins"]:
        same = [e for e in entries if e["id"] == old["id"]]
        if any(key(e) == key(old) for e in same):
            continue
        if any(key(e) >= key(old) and ver(e["minimumAppVersion"]) <= ver(old["minimumAppVersion"])
               and e["apiVersion"] == old["apiVersion"] for e in same):
            continue
        entries.append(old)
        kept += 1
        print(f"  예전 앱용으로 남김: {old['id']} {old['version']} (앱 {old['minimumAppVersion']}+)")
# magic은 앱 1.0~1.2용 (1.3부터는 eventsounds·workspace·proximity로 나뉘었고 앱이 목록에서 숨긴다)
order = ["windowsnap", "menubartidy", "capture", "compress", "memo", "keepawake", "stopwatch", "systemmonitor", "buddy", "battery", "convert", "keyclean", "workspace", "proximity", "eventsounds", "magic"]
entries.sort(key=lambda e: (order.index(e["id"]) if e["id"] in order else 99, e["id"], ver(e["version"])))
Path(sys.argv[2]).write_text(json.dumps({"formatVersion": 1, "plugins": entries}, ensure_ascii=False, indent=2) + "\n")
print(f"  catalog.json: {len(entries)}개")
PY
    echo "✅ $OUT/catalog.json"
    if [ "$MODE" = "release" ]; then
        # 이번에 만든 파일만 올린다. 예전 zip을 다시 올리면 목록에 남긴 옛 항목의 해시와 달라질 수 있다.
        echo "   올리기: gh release upload $PLUGIN_TAG ${NEW_FILES[*]} $OUT/catalog.json --clobber"
        echo "   (처음이면: gh release create $PLUGIN_TAG --prerelease --latest=false --title \"Magic Notch Plugins\" --notes …)"
    fi
    ;;
esac
