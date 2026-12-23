# 릴리스 절차

새 버전을 GitHub Releases에 올리는 순서입니다. 빌드·공증·업데이트 목록은 `dist.sh`가 한 번에 하고, 사람이 할 일은 버전 올리기, 확인, 올리기입니다. 0.3.0부터 앱이 릴리스를 보고 스스로 업데이트하므로, 올리는 순간 사용자에게 알림이 갑니다. 자동 업데이트 구조는 [AUTO_UPDATE.md](AUTO_UPDATE.md)를 보세요.

플러그인은 앱과 따로 올립니다. 아래 ["플러그인 릴리스"](#플러그인-릴리스)를 보세요. 앱만 고쳤으면 플러그인은 건드리지 않아도 되고, 플러그인만 고쳤으면 앱을 올리지 않아도 됩니다.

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
| `CFBundleShortVersionString` | 사용자에게 보이는 버전 | 버그 수정만이면 `1.0.1`, 기능 추가면 `1.1.0` |
| `CFBundleVersion` | 빌드 번호 | 릴리스마다 1씩 올리는 정수. 자동 업데이트가 이 값으로 새 버전을 판단하므로 절대 줄이거나 재사용하면 안 됩니다 |

```bash
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString 1.0.1" Resources/Info.plist
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion 5" Resources/Info.plist
```

## 2. 올리기 전 확인

```bash
swift test                     # 코어 로직 테스트
swift test --package-path Plugins   # 플러그인 로직 테스트
./build.sh run                 # 개발 빌드로 직접 써 보기
```

플러그인 API(`Kit/`)를 바꿨다면 [플러그인 릴리스](#플러그인-릴리스)의 "API를 바꿀 때"도 봅니다.

화면 문구나 모습을 바꿨다면 아래도 합니다.

```bash
./scripts/update-strings.sh    # 새 문구를 Resources/Localizable.xcstrings에 넣는다 → 번역을 채운다
./scripts/screenshots.sh       # README 스크린샷 (10개 언어)
python3 docs/plugins/generate.py  # 플러그인 안내 (설정 기본값·단축키를 바꿨다면 먼저 generate.py를 고친다)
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
# 업데이트 창에 보일 언어별 릴리스 노트를 먼저 씁니다 (docs/release-notes/<버전>/<언어>.html)
RELEASE_NOTES_DIR=docs/release-notes/0.3.1 ./dist.sh
```

공증을 두 번(앱, DMG) 기다리느라 몇 분 걸립니다. 처음 실행할 때는 DMG를 꾸미는 도구(`dmgbuild`)를 `.build/dmgbuild-venv`에 설치합니다.

**업데이트 창의 릴리스 노트:** 사용자 언어로 보이도록 앱이 지원하는 10개 언어로 씁니다. 파일 이름, 고르는 방식, 빠진 언어 처리는 [AUTO_UPDATE.md의 "릴리스 노트"](AUTO_UPDATE.md#릴리스-노트)를 보세요. `en.html`이 없으면 `dist.sh`가 멈추고, 다른 언어가 빠지면 경고합니다. 노트 폴더를 주지 않으면 업데이트 창은 GitHub 릴리스 페이지를 보여 줍니다.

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
git add Resources/Info.plist appcast.xml docs/release-notes/0.3.1   # 그 밖에 바뀐 파일도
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

GitHub 릴리스 노트는 영어로 쓰고, 맨 아래에 한국어 요약을 붙입니다(업데이트 창의 언어별 노트와는 따로입니다). 틀:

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

## 플러그인 릴리스

플러그인 zip과 목록(`catalog.json`)은 앱 릴리스와 다른 **`plugins` 태그**의 릴리스에 모아 둡니다. 앱은 `releases/download/plugins/catalog.json`을 읽습니다. 이 릴리스는 늘 **시험판(prerelease)이고 "최신"이 아니어야** 합니다. "최신"이 되면 README 다운로드 링크와 앱 자동 업데이트(`releases/latest/download/…`)가 이 릴리스를 가리켜 깨집니다.

**1. 버전 올리기:** 바꾼 플러그인의 `Plugins/Bundles/<이름>/Info.plist`에서 `CFBundleShortVersionString`과 `CFBundleVersion`을 올립니다. 앱은 `CFBundleVersion`(정수)이 더 큰 것을 업데이트로 봅니다. 새 앱 기능(새 Kit API 포함)이 필요하면 `MNPluginMinimumAppVersion`도 올립니다. 그보다 낮은 앱에서는 그 버전이 목록에 보이지 않고, 아래처럼 남겨 둔 옛 버전이 보입니다. 스토어 소개를 바꿨다면 `Plugins/Bundles/<이름>/Store/store.json`을, 화면이 바뀌었다면 `./scripts/store-art.sh`로 스크린샷도 다시 만듭니다.

**2. 빌드·공증·목록:**

```bash
./plugins.sh release              # 모두
./plugins.sh release Capture      # 일부만 (목록에는 dist/plugins/entries/의 나머지 항목이 그대로 남습니다)
```

- Developer ID로 서명하고 플러그인마다 공증합니다(몇 분씩).
- `dist/plugins/<id>-<버전>.zip`을 만들고 Sparkle 키로 서명해 `dist/plugins/catalog.json`에 넣습니다.
- 스토어 소개(`Store/store.json`)를 목록 항목에 합치고, 스크린샷을 `dist/plugins/<id>-<파일 이름>.jpg`로 복사합니다. 목록에는 `plugins` 릴리스 주소로 들어갑니다.
- **예전 앱용 옛 버전:** 지금 올라가 있는 `catalog.json`을 받아, 새 버전보다 낮은 앱 버전에서 도는 옛 항목을 목록에 함께 남깁니다(예: 캡처 1.1.0은 앱 1.3이 필요하므로, 앱 1.0~1.2를 위해 캡처 1.0.1 항목을 남김). 버전도 같거나 높고 요구하는 앱 버전도 같거나 낮은 항목이 있으면 옛 항목은 뺍니다. 앱 1.3부터는 플러그인마다 쓸 수 있는 가장 새 버전 하나만 고르고, 1.0~1.2 앱은 자기가 쓸 수 있는 항목만 봅니다. 처음 올릴 때처럼 받을 목록이 없으면 `NO_LIVE_CATALOG=1`을 붙입니다.

**3. 올리기:**

```bash
# 처음 한 번
gh release create plugins --prerelease --latest=false --title "Magic Notch Plugins" \
    --notes "Plugins for Magic Notch. Install them from the Plugin Store in the app." \
    dist/plugins/*.zip dist/plugins/*.jpg dist/plugins/catalog.json
# 그다음부터: plugins.sh가 마지막에 출력하는 명령 (이번에 만든 zip·그림과 catalog.json만)
gh release upload plugins dist/plugins/capture-1.1.0.zip dist/plugins/capture-*.jpg … dist/plugins/catalog.json --clobber
```

**예전 zip은 다시 올리지 않습니다.** 목록에 남긴 옛 항목은 지금 릴리스에 있는 zip의 해시를 가리키므로, `dist/plugins/*.zip`을 통째로 `--clobber`하면 다시 묶인 zip과 해시가 달라져 예전 앱에서 설치가 실패할 수 있습니다. zip 이름에 버전이 들어 있으므로 예전 zip은 그대로 남고, 새로 올린 `catalog.json`이 새 zip과 옛 zip을 함께 가리킵니다. 스크린샷(`*.jpg`)은 이름에 버전이 없어서 새 그림으로 바뀝니다. **스크린샷을 빠뜨리면 스토어에 그림이 비어 보입니다.**

**4. 확인:**

```bash
gh release view plugins --json isPrerelease,isLatest     # true, false 여야 함
curl -sL https://github.com/Yoy0z-maps/MagicNotch/releases/download/plugins/catalog.json | head -20
curl -sIL https://github.com/Yoy0z-maps/MagicNotch/releases/download/plugins/compress-1-window.jpg | grep -i "^http/"   # 200
"build/Magic Notch.app/Contents/MacOS/MagicNotch" --plugin-install-check https://github.com/Yoy0z-maps/MagicNotch/releases/download/plugins/catalog.json   # 디버그 빌드
```

설치된 앱은 하루 한 번 목록을 확인해 새 빌드를 받아 두고, 다음 실행 때 적용합니다. 설정 → 플러그인의 "목록 새로 고침"으로 바로 확인할 수도 있습니다.

**앱과 함께 올릴 때** (예: 1.0.0): 플러그인을 먼저 올린 뒤 앱을 올립니다. 1.0에서는 0.x의 매직 기능을 쓰던 사용자에게 매직 플러그인을 자동으로 설치하는데, 그때 목록이 있어야 합니다(없으면 다음 실행 때 다시 시도합니다). 1.3.0도 같습니다: 매직을 쓰던 사용자에게 작업 공간·iPhone 근접 감지·이벤트 사운드를 자동으로 설치하므로, 이 세 플러그인이 목록에 먼저 올라가 있어야 합니다. 매직(`magic`)은 1.0~1.2 앱을 위해 목록에서 지우지 않습니다(1.3 앱은 스스로 숨깁니다).

**API를 바꿀 때:** `Kit/`의 공개 API는 library evolution으로 빌드되므로, 기존 선언을 지우거나 바꾸지 않고 **추가만** 하면 예전 플러그인이 새 앱에서 그대로 돕니다. 호환되지 않게 바꿔야 하면 `MagicNotchKit.apiVersion`을 올리고, 플러그인 `Info.plist`의 `MNPluginAPIVersion`도 맞춰 다시 올립니다. 앱은 API 버전이 다른 플러그인을 목록에서 숨기고 불러오지 않습니다.

## 하지 말 것

- `.env`, 인증서, 앱 암호, 공증 자격 증명, Sparkle 개인 키를 커밋하지 않습니다. 모두 키체인에만 둡니다.
- 이미 올린 버전의 `CFBundleVersion`을 재사용하지 않습니다.
- 시험용 빌드를 "최신" 릴리스로 올리지 않습니다. 올리는 순간 모든 사용자에게 업데이트 알림이 갑니다. 시험은 프리릴리스(`--prerelease`)나 로컬 서버로 합니다.
- `plugins` 릴리스를 "최신"으로 바꾸지 않습니다.
- 디버그로 빌드한 플러그인(`PLUGIN_CONFIG=debug`)을 올리지 않습니다. `./plugins.sh release`는 항상 릴리스로 빌드합니다.
