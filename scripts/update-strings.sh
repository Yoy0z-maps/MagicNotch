#!/bin/bash
# 코드의 지역화 문구를 Resources/Localizable.xcstrings에 반영한다.
#   ./scripts/update-strings.sh
# 컴파일러가 Text("…"), String(localized: "…") 등에서 뽑은 키를 카탈로그에 넣고,
# 코드에서 사라진 키는 stale로 표시한다. 번역은 Xcode에서 카탈로그를 열어 채우거나 JSON을 직접 고친다.
set -euo pipefail
cd "$(dirname "$0")/.."

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 증분 빌드는 바뀐 파일만 다시 컴파일해 키가 빠지므로, 매번 빈 폴더에서 빌드한다.
# 릴리스 구성이라 디버그 전용 코드(스크린샷 모드)의 문구는 들어가지 않는다.
echo "▶ 문구 추출 (빌드)"
swift build -c release --scratch-path "$WORK/build" \
    -Xswiftc -emit-localized-strings -Xswiftc -emit-localized-strings-path -Xswiftc "$WORK/strings" >/dev/null

CATALOG="Resources/Localizable.xcstrings"
[ -f "$CATALOG" ] || printf '{\n  "sourceLanguage" : "ko",\n  "strings" : {\n\n  },\n  "version" : "1.0"\n}\n' > "$CATALOG"

echo "▶ 카탈로그 동기화"
xcrun xcstringstool sync "$CATALOG" --stringsdata "$WORK"/strings/*.stringsdata
echo "✅ $CATALOG ($(xcrun xcstringstool print "$CATALOG" 2>/dev/null | grep -c . || true)개 키)"
