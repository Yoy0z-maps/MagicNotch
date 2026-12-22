#!/bin/bash
# Sparkle 자동 업데이트의 버전 목록(appcast.xml)에 지금 버전을 넣는다. dist.sh가 공증을 마친 뒤 부른다.
#   scripts/update-appcast.sh [DMG] [appcast 경로] [다운로드 주소 앞부분]
#   기본값: dist/MagicNotch-<버전>.dmg, appcast.xml, https://github.com/Yoy0z-maps/MagicNotch/releases/download/v<버전>
#
# - DMG를 키체인의 Sparkle 개인 키로 서명한다 (sign_update, 키는 generate_keys로 한 번 만든다).
# - 같은 빌드 번호(sparkle:version)의 항목이 있으면 바꾸고, 없으면 맨 위에 넣는다.
# - 릴리스 노트 HTML(RELEASE_NOTES_HTML 환경 변수로 파일 지정)이 있으면 Sparkle 창에 그대로 보인다.
#   없으면 GitHub 릴리스 페이지 링크만 넣는다.
set -euo pipefail
cd "$(dirname "$0")/.."

PLIST="${INFO_PLIST:-Resources/Info.plist}"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")"
BUILD="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PLIST")"
MIN_OS="$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$PLIST")"
DMG="${1:-dist/MagicNotch-$VERSION.dmg}"
APPCAST="${2:-appcast.xml}"
BASE_URL="${3:-https://github.com/Yoy0z-maps/MagicNotch/releases/download/v$VERSION}"
SIGN_UPDATE=".build/artifacts/sparkle/Sparkle/bin/sign_update"

[ -f "$DMG" ] || { echo "❌ DMG가 없습니다: $DMG" >&2; exit 1; }
[ -x "$SIGN_UPDATE" ] || swift package resolve >/dev/null
SIGNATURE="$("$SIGN_UPDATE" "$DMG")" || {
    echo "❌ Sparkle 서명 실패. 개인 키가 키체인에 없으면 docs/AUTO_UPDATE.md의 '서명 키'를 보세요." >&2
    exit 1
}

python3 -I - "$APPCAST" "$VERSION" "$BUILD" "$MIN_OS" "$BASE_URL/$(basename "$DMG")" "$SIGNATURE" "${RELEASE_NOTES_HTML:-}" <<'EOF'
import re, sys, email.utils
from pathlib import Path
from xml.sax.saxutils import escape

appcast, version, build, min_os, url, signature, notes_path = sys.argv[1:8]
attrs = dict(re.findall(r'(sparkle:edSignature|length)="([^"]+)"', signature))
assert {"sparkle:edSignature", "length"} <= attrs.keys(), signature

repo = "https://github.com/Yoy0z-maps/MagicNotch"
notes = Path(notes_path).read_text().strip() if notes_path else ""
lines = [
    "    <item>",
    f"      <title>{escape(version)}</title>",
    f"      <pubDate>{email.utils.formatdate(localtime=False, usegmt=True)}</pubDate>",
    f"      <sparkle:version>{escape(build)}</sparkle:version>",
    f"      <sparkle:shortVersionString>{escape(version)}</sparkle:shortVersionString>",
    f"      <sparkle:minimumSystemVersion>{escape(min_os)}</sparkle:minimumSystemVersion>",
    f"      <sparkle:fullReleaseNotesLink>{repo}/releases</sparkle:fullReleaseNotesLink>",
]
if notes:
    lines.append(f"      <description><![CDATA[{notes}]]></description>")
else:
    lines.append(f"      <sparkle:releaseNotesLink>{repo}/releases/tag/v{escape(version)}</sparkle:releaseNotesLink>")
lines += [
    f'      <enclosure url="{escape(url)}" length="{attrs["length"]}" type="application/octet-stream"',
    f'                 sparkle:edSignature="{attrs["sparkle:edSignature"]}"/>',
    "    </item>",
]
item = "\n".join(lines)

path = Path(appcast)
items = []
if path.exists():
    items = re.findall(r"    <item>.*?</item>", path.read_text(), flags=re.S)
    items = [i for i in items if f"<sparkle:version>{build}</sparkle:version>" not in i]
items.insert(0, item)

path.write_text("\n".join([
    '<?xml version="1.0" encoding="utf-8"?>',
    '<!-- Sparkle 자동 업데이트 목록. scripts/update-appcast.sh가 만든다. 앱은 GitHub 최신 릴리스에 올린 사본을 읽는다. -->',
    '<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">',
    "  <channel>",
    "    <title>Magic Notch</title>",
    f"    <link>{repo}</link>",
    "    <description>Magic Notch updates</description>",
    "    <language>en</language>",
    *items,
    "  </channel>",
    "</rss>",
    "",
]))
print(f"✅ {appcast}: {version} ({build}), 항목 {len(items)}개")
EOF
