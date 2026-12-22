# 자동 업데이트

아직 구현하지 않았습니다. 이 문서는 선택지를 비교하고, 권장안(Sparkle 2)을 붙일 때의 작업 순서와 주의할 점을 정리합니다. 릴리스 자체의 순서는 [RELEASING.md](RELEASING.md)를 보세요.

## 지금 상태

- 앱은 새 버전을 확인하지 않습니다. 사용자가 README나 Releases에서 새 DMG를 받아 응용 프로그램 폴더의 앱을 바꿉니다.
- 바꿔도 설정, 클립보드 기록, 권한(손쉬운 사용 등), 키체인 접근이 유지됩니다. 번들 ID(`app.magicnotch.MagicNotch`)와 Developer ID 서명이 같기 때문입니다.
- 이 앱의 네트워크 요청은 Spotify 앨범 아트를 받는 것 하나뿐입니다. README의 개인정보 항목도 그렇게 적혀 있습니다.

## 선택지

| | Sparkle 2 (권장) | 새 버전 알림만 | Homebrew Cask |
|---|---|---|---|
| 사용자 경험 | 앱 안에서 확인 → 내려받기 → 설치 → 재시작까지 자동 | "새 버전이 있습니다"만 알려 주고 릴리스 페이지를 엶. 설치는 직접 | 터미널에서 `brew upgrade` |
| 작업량 | 1일 정도 | 반나절 | 반나절 (탭 저장소 하나) |
| 외부 코드 | Sparkle 프레임워크 (맥 앱 업데이트의 사실상 표준, MIT) | 없음 | 없음 (Homebrew 쪽 설정 파일만) |
| 보안 | 업데이트 파일을 EdDSA 키로 서명해, 서버가 털려도 가짜 업데이트를 막음 | 다운로드는 사용자가 하므로 Gatekeeper·공증에 의존 | Homebrew가 SHA-256을 확인 |
| 대상 | 모든 사용자 | 모든 사용자 | Homebrew를 쓰는 사용자 |

**권장:** Sparkle 2를 붙이고, 원하면 Homebrew 탭을 함께 둡니다. 둘은 겹치지 않습니다. Cask에 `auto_updates true`를 적으면 Homebrew가 앱 자체 업데이트에 맡깁니다.

## 권장안: Sparkle 2 + GitHub Releases

### 동작 구조

```
앱(Sparkle) ──하루 한 번──▶ appcast.xml (버전 목록, 각 DMG의 주소·크기·EdDSA 서명)
                                │
                                └─ 새 버전 ▶ GitHub Releases의 DMG 내려받기 ▶ 서명 확인 ▶ 교체·재시작
```

- **appcast.xml:** 저장소 `main` 브랜치 루트에 두고 릴리스마다 항목을 하나씩 추가해 커밋합니다. 앱은 `https://raw.githubusercontent.com/Yoy0z-maps/MagicNotch/main/appcast.xml`을 읽습니다.
- **업데이트 파일:** 지금처럼 공증한 `MagicNotch-<버전>.dmg`를 그대로 씁니다. Sparkle은 DMG 업데이트를 지원합니다.

### 1. 서명 키 만들기 (한 번만)

```bash
# Sparkle 패키지를 받은 뒤 (아래 2단계) 도구 위치
SPARKLE_BIN=.build/artifacts/sparkle/Sparkle/bin
$SPARKLE_BIN/generate_keys            # 개인 키는 로그인 키체인에 저장, 공개 키를 출력
$SPARKLE_BIN/generate_keys -x sparkle-private-key.txt   # 백업용으로 내보내기 → 안전한 곳에 보관 후 파일 삭제
```

- 출력된 **공개 키**는 `Info.plist`의 `SUPublicEDKey`에 넣습니다.
- **개인 키는 절대 커밋하지 않습니다.** 잃어버리면 이미 설치된 앱들에 업데이트를 보낼 수 없게 되므로 백업을 꼭 해 둡니다(비밀번호 관리자 등).

### 2. 앱에 넣기

**Package.swift**

```swift
dependencies: [
    .package(url: "https://github.com/sparkle-project/Sparkle", from: "2.0.0"),   // 실제로는 최신 2.x로 고정
],
// MagicNotch 타깃
dependencies: ["MagicNotchCore", .product(name: "Sparkle", package: "Sparkle")],
linkerSettings: [.unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])],
```

**Info.plist**

| 키 | 값 |
|---|---|
| `SUFeedURL` | `https://raw.githubusercontent.com/Yoy0z-maps/MagicNotch/main/appcast.xml` |
| `SUPublicEDKey` | `generate_keys`가 출력한 공개 키 |
| `SUEnableAutomaticChecks` | `true` (처음 실행 때 사용자에게 묻지 않고 켬) |
| `SUScheduledCheckInterval` | `86400` (하루) |

**코드**

- `AppDelegate`에 `SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)`를 하나 둡니다.
- 메뉴 막대 메뉴에 "업데이트 확인…"(`checkForUpdates(_:)`)을 넣습니다.
- 설정 → 일반에 "자동으로 업데이트 확인" 토글(`updater.automaticallyChecksForUpdates`)을 넣습니다.
- 새 문구는 `./scripts/update-strings.sh`로 카탈로그에 넣고 번역합니다. Sparkle 자체 화면은 Sparkle이 여러 언어를 내장하고 있습니다.

**build.sh (번들 만들기)**

SwiftPM은 실행 파일만 만들기 때문에 프레임워크를 직접 번들에 넣고, 안쪽부터 서명해야 합니다(`--deep` 대신).

```bash
mkdir -p "$BUNDLE/Contents/Frameworks"
ditto "$BIN_DIR/Sparkle.framework" "$BUNDLE/Contents/Frameworks/Sparkle.framework"
# 안쪽 실행 파일부터 같은 인증서·Hardened Runtime으로 서명한 뒤 마지막에 앱을 서명
for item in \
    "Sparkle.framework/Versions/B/XPCServices/Installer.xpc" \
    "Sparkle.framework/Versions/B/XPCServices/Downloader.xpc" \
    "Sparkle.framework/Versions/B/Autoupdate" \
    "Sparkle.framework/Versions/B/Updater.app" \
    "Sparkle.framework"; do
    codesign --force --options runtime $TIMESTAMP --sign "$SIGN_IDENTITY" "$BUNDLE/Contents/Frameworks/$item"
done
```

- 이 앱은 샌드박스를 쓰지 않으므로 XPC 서비스는 없어도 됩니다. 남겨 둘 거면 위처럼 서명합니다.
- 공증은 지금처럼 앱 전체를 제출하면 프레임워크까지 검사합니다.

### 3. 릴리스 흐름에 추가할 것

[RELEASING.md](RELEASING.md)의 3단계(`./dist.sh`) 뒤에 appcast 항목을 만들어 커밋합니다.

```bash
$SPARKLE_BIN/sign_update dist/MagicNotch-0.2.0.dmg
# → sparkle:edSignature="…" length="…"  (키체인의 개인 키로 서명)
```

`appcast.xml`의 `<channel>` 맨 위에 항목을 추가합니다. 이 과정은 `scripts/add-appcast-item.sh` 같은 스크립트로 자동화하는 것을 권장합니다.

```xml
<item>
  <title>0.2.0</title>
  <pubDate>Mon, 05 Jan 2027 12:00:00 +0900</pubDate>
  <sparkle:version>2</sparkle:version>                       <!-- CFBundleVersion -->
  <sparkle:shortVersionString>0.2.0</sparkle:shortVersionString>
  <sparkle:minimumSystemVersion>26.0</sparkle:minimumSystemVersion>
  <sparkle:releaseNotesLink>https://github.com/Yoy0z-maps/MagicNotch/releases/tag/v0.2.0</sparkle:releaseNotesLink>
  <enclosure url="https://github.com/Yoy0z-maps/MagicNotch/releases/download/v0.2.0/MagicNotch-0.2.0.dmg"
             type="application/octet-stream" sparkle:edSignature="…" length="…"/>
</item>
```

- `enclosure`는 고정 이름 `MagicNotch.dmg`가 아니라 **버전이 붙은 DMG**를 가리켜야 합니다. 고정 이름은 다음 릴리스에서 바뀌기 때문입니다.
- 순서: GitHub 릴리스를 먼저 올리고(파일이 있어야 하므로) → `appcast.xml`을 커밋·푸시합니다. 반대로 하면 사용자가 아직 없는 파일을 받으려다 실패합니다.

### 4. 시험하는 법

1. `CFBundleVersion`이 낮은 빌드(예: 1)를 응용 프로그램 폴더에 설치합니다.
2. 로컬 `appcast.xml`을 만들고 `python3 -m http.server`로 띄운 뒤, 시험 빌드의 `SUFeedURL`을 `http://localhost:8000/appcast.xml`로 바꿉니다.
3. "업데이트 확인…" → 내려받기 → 설치 → 재시작까지 되는지 봅니다.
4. 재시작한 앱에서 손쉬운 사용 권한, 클립보드 기록, 설정이 그대로인지 확인합니다.

### 주의할 점

- **같은 서명:** 업데이트도 같은 Developer ID와 번들 ID로 서명해야 합니다. 다르면 Sparkle이 설치를 거부하고, 통과하더라도 권한과 키체인 접근이 풀립니다.
- **0.1.0 사용자:** Sparkle이 들어가기 전 버전이라 한 번은 직접 내려받아야 합니다. 다음 릴리스 노트에 적어 둡니다.
- **DMG에서 바로 실행:** 응용 프로그램 폴더로 옮기지 않고 DMG 안에서 실행하면 업데이트할 수 없습니다. 처음 실행 때 옮기기를 권하는 안내를 함께 넣는 것을 권장합니다.
- **개인정보 문구:** 업데이트 확인은 GitHub로 가는 네트워크 요청이므로, README의 개인정보 항목("유일한 네트워크 요청은 Spotify 앨범 아트")을 함께 고쳐야 합니다. Sparkle의 시스템 정보 보내기(`SUEnableSystemProfiling`)는 켜지 않습니다.
- **빌드 번호:** Sparkle은 `CFBundleVersion`(= `sparkle:version`)으로 새 버전인지 판단합니다. 릴리스마다 반드시 올립니다.

## 대안 1: 새 버전 알림만

Sparkle 없이 하루 한 번 GitHub API로 최신 릴리스를 확인하고, 새 버전이면 노치 옆 알림과 메뉴에 "업데이트 있음"을 띄워 릴리스 페이지를 엽니다.

- 요청: `GET https://api.github.com/repos/Yoy0z-maps/MagicNotch/releases/latest` → `tag_name`(예: `v0.2.0`)을 `CFBundleShortVersionString`과 비교
- 로그인 없는 GitHub API 한도는 IP당 시간당 60회라 하루 한 번이면 충분합니다.
- 설치는 사용자가 직접 하므로 서명 키 관리가 필요 없습니다. 대신 "알아서 업데이트"는 되지 않습니다.

## 대안 2: Homebrew Cask (자체 탭)

공식 `homebrew/cask`는 일정 수준의 인지도(스타 수 등)를 요구하므로, 먼저 자체 탭으로 시작합니다.

1. GitHub에 `Yoy0z-maps/homebrew-tap` 저장소를 만듭니다.
2. `Casks/magic-notch.rb`를 추가합니다.

```ruby
cask "magic-notch" do
  version "0.2.0"
  sha256 "<MagicNotch-0.2.0.dmg의 SHA-256>"

  url "https://github.com/Yoy0z-maps/MagicNotch/releases/download/v#{version}/MagicNotch-#{version}.dmg"
  name "Magic Notch"
  desc "Notch utility with now playing, clipboard history and file tray"
  homepage "https://github.com/Yoy0z-maps/MagicNotch"

  depends_on macos: ">= :tahoe"
  depends_on arch: :arm64
  auto_updates true     # Sparkle을 붙인 뒤에만

  app "Magic Notch.app"

  zap trash: [
    "~/Library/Application Support/MagicNotch",
    "~/Library/Preferences/app.magicnotch.MagicNotch.plist",
  ]
end
```

3. 사용자는 `brew install --cask yoy0z-maps/tap/magic-notch`로 설치합니다.
4. 릴리스마다 `version`과 `sha256`을 고칩니다(GitHub Actions로 자동화 가능).

## 정하면 바로 할 수 있는 것

- [ ] Sparkle 2 붙이기 (앱 코드, build.sh, Info.plist, 메뉴·설정, 번역)
- [ ] `scripts/add-appcast-item.sh`와 첫 `appcast.xml`
- [ ] RELEASING.md에 appcast 단계 추가, README 개인정보 문구 수정
- [ ] (선택) Homebrew 탭
