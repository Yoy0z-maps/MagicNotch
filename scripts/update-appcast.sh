#!/bin/bash
# Sparkle 자동 업데이트의 버전 목록(appcast.xml)에 지금 버전을 넣는다. dist.sh가 공증을 마친 뒤 부른다.
#   scripts/update-appcast.sh [DMG] [appcast 경로] [다운로드 주소 앞부분]
#   기본값: dist/MagicNotch-<버전>.dmg, appcast.xml, https://github.com/Yoy0z-maps/MagicNotch/releases/download/v<버전>
#
# - DMG를 키체인의 Sparkle 개인 키로 서명한다 (sign_update, 키는 generate_keys로 한 번 만든다).
# - 같은 빌드 번호(sparkle:version)의 항목이 있으면 바꾸고, 없으면 맨 위에 넣는다.
# - 업데이트 창의 릴리스 노트:
#   RELEASE_NOTES_DIR=<폴더>  언어별 HTML(<언어>.html, 예: docs/release-notes/1.2.0/ko.html).
#       언어마다 <description xml:lang="..">를 넣고, Sparkle이 사용자 언어에 맞는 것을 고른다.
#       en.html은 꼭 있어야 한다(맞는 언어가 없을 때 보인다). 앱이 지원하는 언어가 빠지면 알려 준다.
#   RELEASE_NOTES_HTML=<파일> 한 언어만 (예전 방식).
#   둘 다 없으면 GitHub 릴리스 페이지 링크만 넣는다.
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
if [ -n "${RELEASE_NOTES_DIR:-}" ]; then
    [ -f "$RELEASE_NOTES_DIR/en.html" ] || { echo "❌ $RELEASE_NOTES_DIR/en.html이 없습니다 (맞는 언어가 없을 때 보일 영어 노트)" >&2; exit 1; }
    # 앱이 지원하는 언어 = Localizable.xcstrings의 원본 언어 + 번역된 언어
    APP_LANGS="$(python3 -I -c 'import json, sys
d = json.load(open(sys.argv[1]))
langs = {d["sourceLanguage"]} | {l for v in d["strings"].values() for l in v.get("localizations", {})}
print(" ".join(sorted(langs)))' Resources/Localizable.xcstrings)"
    for lang in $APP_LANGS; do
        [ -f "$RELEASE_NOTES_DIR/$lang.html" ] || echo "⚠️  $lang 릴리스 노트가 없습니다. 이 언어 사용자에게는 영어로 보입니다." >&2
    done
fi
[ -x "$SIGN_UPDATE" ] || swift package resolve >/dev/null
SIGNATURE="$("$SIGN_UPDATE" "$DMG")" || {
    echo "❌ Sparkle 서명 실패. 개인 키가 키체인에 없으면 docs/AUTO_UPDATE.md의 '서명 키'를 보세요." >&2
    exit 1
}

python3 -I - "$APPCAST" "$VERSION" "$BUILD" "$MIN_OS" "$BASE_URL/$(basename "$DMG")" "$SIGNATURE" "${RELEASE_NOTES_HTML:-}" "${RELEASE_NOTES_DIR:-}" <<'EOF'
import re, sys, email.utils
from pathlib import Path
from xml.sax.saxutils import escape

appcast, version, build, min_os, url, signature, notes_path, notes_dir = sys.argv[1:9]
attrs = dict(re.findall(r'(sparkle:edSignature|length)="([^"]+)"', signature))
assert {"sparkle:edSignature", "length"} <= attrs.keys(), signature

repo = "https://github.com/Yoy0z-maps/MagicNotch"
def cdata(text):
    return "<![CDATA[" + text.strip().replace("]]>", "]]]]><![CDATA[>") + "]]>"

# (언어, HTML). 언어가 None이면 xml:lang 없이 하나만 넣는다.
notes = []
if notes_dir:
    files = sorted(Path(notes_dir).glob("*.html"), key=lambda f: (f.stem != "en", f.stem))
    notes = [(f.stem, f.read_text()) for f in files]
elif notes_path:
    notes = [(None, Path(notes_path).read_text())]
lines = [
    "    <item>",
    f"      <title>{escape(version)}</title>",
    f"      <pubDate>{email.utils.formatdate(localtime=False, usegmt=True)}</pubDate>",
    f"      <sparkle:version>{escape(build)}</sparkle:version>",
    f"      <sparkle:shortVersionString>{escape(version)}</sparkle:shortVersionString>",
    f"      <sparkle:minimumSystemVersion>{escape(min_os)}</sparkle:minimumSystemVersion>",
    f"      <sparkle:fullReleaseNotesLink>{repo}/releases</sparkle:fullReleaseNotesLink>",
]
for lang, html in notes:
    attr = f' xml:lang="{escape(lang)}"' if lang else ""
    lines.append(f"      <description{attr}>{cdata(html)}</description>")
if not notes:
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
langs = ", ".join(l for l, _ in notes if l) or ("한 언어" if notes else "링크만")
print(f"✅ {appcast}: {version} ({build}), 항목 {len(items)}개, 릴리스 노트: {langs}")
EOF
