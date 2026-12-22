# 릴리스 절차

새 버전을 GitHub Releases에 올리는 순서입니다. 빌드·공증·업데이트 목록은 `dist.sh`가 한 번에 하고, 사람이 할 일은 버전 올리기, 확인, 올리기입니다. 0.3.0부터 앱이 릴리스를 보고 스스로 업데이트하므로, 올리는 순간 사용자에게 알림이 갑니다. 자동 업데이트 구조는 [AUTO_UPDATE.md](AUTO_UPDATE.md)를 보세요.

## 한 번만 준비

| 준비물 | 확인 방법 |
|---|---|
| `Developer ID Application` 인증서 (키체인) | `security find-identity -v -p codesigning \| grep "Developer ID Application"` |
| 공증 자격 증명 `MagicNotch` (키체인) | `xcrun notarytool history --keychain-profile MagicNotch` 가 오류 없이 끝나면 됨 |
| GitHub CLI 로그인 | `gh auth status` |
| Sparkle 개인 키 (로그인 키체인) | `.build/artifacts/sparkle/Sparkle/bin/generate_keys -p`가 `Info.plist`의 `SUPublicEDKey`와 같은 값을 출력하면 됨 |

공증 자격 증명이 없거나 앱 암호를 지웠다면 다시 등록합니다. 앱 암호는 account.apple.com → 로그인 및 보안 → 앱 암호에서 만들고, 아래 명령이 입력 창에서 물어봅니다.

```bash
xcrun notarytool store-credentials "MagicNotch" --apple-id "<Apple ID 이메일>" --team-id GQM6B63P8T
```

## 1. 버전 올리기

`Resources/Info.plist`의 두 값을 올립니다.

| 키 | 뜻 | 규칙 |
|---|---|---|
| `CFBundleShortVersionString` | 사용자에게 보이는 버전 | 버그 수정만이면 `0.3.1`, 기능 추가면 `0.4.0` |
| `CFBundleVersion` | 빌드 번호 | 릴리스마다 1씩 올리는 정수. 자동 업데이트가 이 값으로 새 버전을 판단하므로 절대 줄이거나 재사용하면 안 됩니다 |

```bash
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 0.3.1" Resources/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion 4" Resources/Info.plist
```

## 2. 올리기 전 확인

```bash
swift test                     # 코어 로직 테스트
./build.sh run                 # 개발 빌드로 직접 써 보기
```

화면 문구나 모습을 바꿨다면 아래도 합니다.

```bash
./scripts/update-strings.sh    # 새 문구를 Resources/Localizable.xcstrings에 넣는다 → 번역을 채운다
./scripts/screenshots.sh       # README 스크린샷 (10개 언어)
python3 docs/i18n/generate.py  # README 10개
```

번역이 빠진 문구가 있으면 그 언어에서는 한국어가 그대로 보입니다. 빠진 키는 이렇게 찾습니다.

```bash
python3 - <<'EOF'
import json
langs = ["en", "ja", "zh-Hans", "zh-Hant", "es", "fr", "de", "pt-BR", "ru"]
for key, v in json.load(open("Resources/Localizable.xcstrings"))["strings"].items():
    if v.get("shouldTranslate") is False: continue
    missing = [l for l in langs if l not in v.get("localizations", {})]
    if missing: print(repr(key), missing)
EOF
```

## 3. 배포 빌드

```bash
./dist.sh
# Sparkle 업데이트 창에 짧은 릴리스 노트를 보이려면:
RELEASE_NOTES_HTML=release-notes.html ./dist.sh
```

공증을 두 번(앱, DMG) 기다리느라 몇 분 걸립니다. 처음 실행할 때는 DMG를 꾸미는 도구(`dmgbuild`)를 `.build/dmgbuild-venv`에 설치합니다. 릴리스 노트 HTML이 없으면 업데이트 창은 GitHub 릴리스 페이지를 보여 줍니다.

**성공하면:**

- 로그에 `status: Accepted`가 두 번 나옵니다.
- 마지막 Gatekeeper 확인에서 `source=Notarized Developer ID`가 나옵니다.
- 마지막에 `✅ appcast.xml: <버전> (<빌드>)`가 나옵니다. 저장소의 `appcast.xml`도 이때 바뀝니다.
- `dist/`에 파일 네 개가 생깁니다.

| 파일 | 용도 |
|---|---|
| `MagicNotch-<버전>.dmg` | 버전이 붙은 원본. 자동 업데이트가 내려받는 파일 |
| `MagicNotch.dmg` | 같은 파일의 고정 이름 사본. README 다운로드 버튼이 가리킵니다 |
| `SHA256SUMS.txt` | 두 DMG의 체크섬 |
| `appcast.xml` | 자동 업데이트 목록. 앱이 최신 릴리스의 이 파일을 읽습니다 |

`open dist/MagicNotch.dmg`로 열어 창 모양(배경, 아이콘 위치)도 한 번 봅니다.

## 4. 커밋과 태그

```bash
git add Resources/Info.plist appcast.xml        # 그 밖에 바뀐 파일도
git commit -m "release: 0.3.1"
git tag v0.3.1
git push origin main --tags
```

## 5. GitHub 릴리스 만들기

릴리스 노트를 파일로 쓴 뒤 `dist/`의 파일 네 개를 모두 올립니다.

- **`MagicNotch.dmg`**가 없으면 README의 다운로드 링크(`releases/latest/download/MagicNotch.dmg`)가 404가 됩니다.
- **`appcast.xml`**이 없으면 설치된 앱들의 업데이트 확인이 실패합니다.

```bash
gh release create v0.3.1 \
    --title "Magic Notch 0.3.1" \
    --notes-file release-notes.md \
    dist/MagicNotch.dmg dist/MagicNotch-0.3.1.dmg dist/SHA256SUMS.txt dist/appcast.xml
```

릴리스 노트 틀:

````markdown
## What's new
- …

## Fixes
- …

## Install
Download **MagicNotch.dmg** below, open it and drag Magic Notch into Applications.
Signed with a Developer ID and notarized by Apple. Requires macOS 26 or later on Apple silicon.

## SHA-256
```
<SHA256SUMS.txt 내용>
```
````

## 6. 올린 뒤 확인

README의 다운로드 링크로 실제로 받아, 인터넷에서 받은 파일처럼 표시를 붙인 뒤 Gatekeeper가 통과시키는지 봅니다.

```bash
T="$(mktemp -d)"
curl -sL -o "$T/MagicNotch.dmg" https://github.com/Yoy0z-maps/MagicNotch/releases/latest/download/MagicNotch.dmg
shasum -a 256 "$T/MagicNotch.dmg"                     # SHA256SUMS.txt와 같아야 함
xattr -w com.apple.quarantine "0081;$(printf %x "$(date +%s)");Safari;" "$T/MagicNotch.dmg"
spctl --assess --type open --context context:primary-signature -vv "$T/MagicNotch.dmg"   # accepted, Notarized Developer ID
rm -rf "$T"

# 자동 업데이트 목록: 새 버전이 맨 위에 있어야 함
curl -sL https://github.com/Yoy0z-maps/MagicNotch/releases/latest/download/appcast.xml | grep -m1 shortVersionString
```

이전 버전을 설치해 둔 Mac이 있으면 메뉴 **업데이트 확인…**으로 실제로 업데이트되는지도 봅니다.

## 문제가 생겼을 때

| 상황 | 할 일 |
|---|---|
| 공증이 `Invalid`로 끝남 | `dist.sh`가 공증 로그를 출력합니다. 서명 안 된 파일, Hardened Runtime 누락, 타임스탬프 누락이 흔한 원인입니다 |
| `공증 자격 증명 "MagicNotch"이 없습니다` | 위 "한 번만 준비"의 등록 명령을 다시 실행합니다. 앱 암호를 지우면 생깁니다 |
| `❌ Sparkle 서명 실패` | 개인 키가 키체인에 없습니다. 백업에서 `generate_keys -f <파일>`로 가져옵니다 ([AUTO_UPDATE.md](AUTO_UPDATE.md)) |
| 같은 버전의 파일을 다시 올려야 함 | `gh release upload v0.3.1 dist/MagicNotch.dmg dist/MagicNotch-0.3.1.dmg dist/SHA256SUMS.txt dist/appcast.xml --clobber`. DMG가 바뀌었으면 `dist.sh`가 서명도 새로 했으므로 appcast도 꼭 같이 올립니다 |
| 문제 있는 버전을 내려야 함 | `gh release edit v0.3.0 --latest`로 이전 버전을 "최신"으로 되돌린 뒤, 문제 버전은 `gh release delete v0.3.1`로 지웁니다. 태그는 `git push origin :refs/tags/v0.3.1`로 지웁니다. 이미 업데이트한 사용자는 자동으로 되돌아가지 않으므로, 고친 버전을 더 높은 빌드 번호로 빨리 올리는 편이 낫습니다 |

## 하지 말 것

- `.env`, 인증서, 앱 암호, 공증 자격 증명, Sparkle 개인 키를 커밋하지 않습니다. 모두 키체인에만 둡니다.
- 이미 올린 버전의 `CFBundleVersion`을 재사용하지 않습니다.
- 시험용 빌드를 "최신" 릴리스로 올리지 않습니다. 올리는 순간 모든 사용자에게 업데이트 알림이 갑니다. 시험은 프리릴리스(`--prerelease`)나 로컬 서버로 합니다.
