# Magic Notch 개발 문서

빌드, 구조, 배포 방법을 정리한 개발용 문서입니다. 설치와 사용법은 [README](README.md)를 보세요.

- 릴리스 순서: [docs/RELEASING.md](docs/RELEASING.md) (플러그인 릴리스 포함)
- 자동 업데이트(Sparkle): [docs/AUTO_UPDATE.md](docs/AUTO_UPDATE.md)
- 라이선스: [MIT](LICENSE)

## 빌드·실행

```bash
./build.sh          # 릴리스 빌드 → "build/Magic Notch.app"
./build.sh run      # 빌드 후 (재)실행
./build.sh debug    # 디버그 빌드
swift test          # 코어 로직 테스트
./plugins.sh        # 플러그인 빌드 → build/plugins/*.mnplugin
swift test --package-path Plugins   # 플러그인 로직 테스트 (창 배치 계산, 스크롤 캡처 이어 붙이기 등)
```

Xcode에서 작업하려면 `Package.swift`를 엽니다.

`build.sh`는 키체인에 `Developer ID Application` 인증서가 있으면 그걸로, 없으면 `Apple Development`, 그것도 없으면 ad-hoc으로 서명합니다. 서명이 고정되어 있으면 다시 빌드해도 손쉬운 사용 권한과 키체인 접근 허용이 유지됩니다.

macOS 권한(손쉬운 사용·화면 기록·자동화)은 서명 인증서에 묶입니다. 개발 빌드를 `Apple Development`로, 배포판을 `Developer ID`로 서명하면 시스템 설정에는 Magic Notch가 켜져 있는데도 한쪽은 권한이 없는 것으로 처리됩니다. 로그에는 `Failed to match existing code requirement`가 남습니다. 그래서 개발 빌드도 Developer ID로 서명합니다. 예전 서명으로 남은 항목은 `tccutil reset All app.magicnotch.MagicNotch`로 지운 뒤 다시 허용합니다.

### 지역화 (10개 언어)

앱 화면은 영어, 한국어, 일본어, 중국어(간체·번체), 스페인어, 프랑스어, 독일어, 포르투갈어(브라질), 러시아어로 나오고, Mac의 언어 설정을 따릅니다. 지원하지 않는 언어에서는 영어가 나옵니다(`CFBundleDevelopmentRegion = en`).

| 파일 | 내용 |
|---|---|
| `Resources/Localizable.xcstrings` | 화면 문구. 키는 한국어 원문입니다 (원본 언어 `ko`) |
| `Resources/InfoPlist.xcstrings` | 권한 요청 안내문 (마이크, 카메라 등) |

- `build.sh`가 두 카탈로그를 `xcstringstool`로 컴파일해 번들의 `<언어>.lproj`에 넣습니다.
- 코드에서 문구는 `Text("…")`, `Button("…")`처럼 SwiftUI에 바로 쓰거나, 문자열이 필요한 곳(메뉴, 알림, enum 제목)에서는 `String(localized: "…")`로 씁니다.
- 한국어로는 같은 글자인데 다른 언어에서 뜻이 갈리는 경우(필터 "고정" = Pinned, 메뉴 "고정" = Pin)는 `String(localized: "menu.pin", defaultValue: "고정")`처럼 키를 따로 둡니다.
- 설정에 저장되는 값(예: `PlacementRegion`의 raw value)은 번역하지 않고, 보이는 이름만 따로 지역화합니다.

**문구를 바꾸거나 추가했을 때:**

```bash
./scripts/update-strings.sh   # 코드에서 문구를 뽑아 카탈로그에 반영 (사라진 문구는 stale 표시)
```

그다음 Xcode에서 `Resources/Localizable.xcstrings`를 열어 번역을 채우거나 JSON을 직접 고칩니다. 번역이 빠진 키를 찾는 방법은 [RELEASING.md](docs/RELEASING.md)에 있습니다.

**언어를 추가할 때:** 두 카탈로그에 그 언어 번역을 넣고, `Info.plist`의 `CFBundleLocalizations`, `scripts/screenshots.sh`의 언어 목록, `docs/i18n/generate.py`, 예시 데이터(`Snapshotter.swift`의 `SampleText`)에 추가합니다.

### README 스크린샷 (10개 언어)

```bash
./scripts/screenshots.sh          # 전부 → docs/screenshots/<언어>/*.jpg
./scripts/screenshots.sh ja en    # 일부만
```

디버그 빌드를 임시 앱 번들로 만들어 `-AppleLanguages`로 언어를 바꿔 가며 `--screenshots` 모드를 실행합니다. 바탕화면과 메뉴 막대 위에 실제 노치 화면을 예시 데이터(가상의 곡, 언어별 예시 클립보드)로 그려 2배 해상도 JPEG로 저장합니다. 실제 클립보드 기록은 쓰지 않습니다.

**사용자 설정과 분리:** 두 스크립트(`screenshots.sh`, `store-art.sh`)는 임시 앱 번들을 `BUNDLE_ID_OVERRIDE=app.magicnotch.MagicNotch.devtools`로 만듭니다(`build.sh`가 번들 ID만 바꿔 서명). 그래서 플러그인이 읽는 `UserDefaults.standard`가 실제 설정(`app.magicnotch.MagicNotch`) 대신 빈 임시 설정이 되고, 끝나면 그 임시 설정을 지웁니다. 실제 번들 ID로 그리면 숨길 앱 목록 같은 개인 설정이 그림에 찍힙니다.

### README (10개 언어)

`README.md`(영어)와 `docs/i18n/README.<언어>.md`는 `docs/i18n/generate.py`가 만듭니다. 내용을 바꿀 때는 md 파일이 아니라 이 스크립트의 문장을 고친 뒤 `python3 docs/i18n/generate.py`를 실행합니다.

README의 플러그인 항목은 플러그인 이름(안내 문서 링크)과 한 줄 소개만 보여 줍니다. 자세한 설명은 플러그인 안내 문서에 있습니다.

README 위쪽의 다운로드 수 배지는 모든 버전의 `MagicNotch.dmg`(README 다운로드 버튼이 받는 파일)를 받은 횟수의 합입니다. 앱 안의 자동 업데이트와 업데이트·플러그인 목록 확인은 세지 않습니다. 같은 사람이 여러 번 받으면 여러 번 셉니다.

### 플러그인 안내 문서 (10개 언어)

`docs/plugins/<언어>/<플러그인 ID>.md`(플러그인마다 하나)와 `docs/plugins/<언어>/README.md`(목록·설치·업데이트·문제 해결)는 `docs/plugins/generate.py`가 만듭니다. 고친 뒤에는 두 스크립트를 모두 실행합니다.

```bash
python3 docs/plugins/generate.py   # 플러그인 안내 60개
python3 docs/i18n/generate.py      # README 10개 (플러그인 이름·한 줄 소개를 같은 자료에서 가져옴)
```

| 내용 | 가져오는 곳 |
|---|---|
| 플러그인 이름 | `Plugins/Bundles/<이름>/InfoPlist.xcstrings`의 `CFBundleDisplayName` |
| 소개 글, 스크린샷과 설명 | `Plugins/Bundles/<이름>/Store/store.json`, `Store/*.jpg` (스토어와 같은 것) |
| 단축키·설정 이름 | `Plugins/Bundles/<이름>/Localizable.xcstrings` (앱 화면과 같은 말) |
| 단축키 목록, 설정 기본값 | `docs/plugins/generate.py`의 `KEYS`, `SETTINGS`. 코드의 기본값을 바꾸면 여기도 고칩니다 |
| 한 줄 소개, 사용법, 권한, 알아 두면 좋은 점 | `docs/plugins/text/<언어>.py` |

- 캡처의 편집기 그림은 스토어 이미지(영어 화면) 대신 언어별 README 스크린샷(`docs/screenshots/<언어>/capture.jpg`)을 씁니다 (`REPLACED_SHOTS`).
- 카탈로그에 없는 문구를 쓰면 스크립트가 어느 키인지 알려 주며 멈춥니다.

플러그인 문구는 각 플러그인의 `Plugins/Bundles/<이름>/Localizable.xcstrings`(화면)와 `InfoPlist.xcstrings`(이름·설명)에 있습니다. 코드에서는 `String(localized:)` 대신 `L("…")`을 씁니다. 플러그인 번들에서 문구를 찾기 때문입니다.

### UI 스냅샷 (디버그 빌드 전용)

```bash
swift build && .build/debug/MagicNotch --snapshot /tmp/magicnotch-shots
```

노치의 각 상태(접힘, 피크, 홈, 클립보드, 검색, 태그 편집, 트레이, 아일랜드)와 온보딩, 설정 화면을 샘플 데이터로 그려 PNG로 저장합니다. 화면 녹화 권한이 필요 없고, 실제 키체인과 데이터 폴더는 건드리지 않습니다. 유리 효과는 이 방식으로는 그려지지 않습니다.

지금 재생 중 표지 처리 점검: `.build/debug/MagicNotch --media-check`. 도우미가 보내는 정보 순서(표지 → 표지가 빠진 같은 곡 정보 → 다음 곡 등)를 흉내 내서, 표지가 앱 아이콘으로 돌아가지 않는지 확인합니다. 실제 도우미나 재생 중인 앱은 건드리지 않습니다.

플러그인 점검 (디버그 빌드 앱):

```bash
"build/Magic Notch.app/Contents/MacOS/MagicNotch" --plugin-check build/plugins /tmp/plugin-shots
"build/Magic Notch.app/Contents/MacOS/MagicNotch" --plugin-install-check "file://$PWD/build/plugins/catalog.json"
```

- `--plugin-check`: 앱과 같은 방식(호환성, 코드 서명, 불러오기, 초기화)으로 각 플러그인을 불러 보고, 설정 화면을 PNG로 그립니다. 플러그인을 켜지는(`start`) 않습니다. 디버그로 빌드한 캡처 플러그인(`PLUGIN_CONFIG=debug ./plugins.sh Capture`)은 편집기, 결과물, 빠른 미리보기 예시 그림도 그립니다.
- `--plugin-install-check`: 임시 폴더와 임시 설정으로 앱의 설치 과정(목록 → 내려받기 → 크기·SHA-256·Ed25519 확인 → 압축 풀기 → 서명 확인 → 불러오기)을 해 보고, 위조한 항목을 거부하는지도 확인합니다. 카탈로그는 `./plugins.sh dev-catalog`로 만듭니다. 플러그인마다 스토어 소개·그림이 들어 있는지, 압축 플러그인의 파일 동작(파일 트레이 메뉴, 다음으로 열기)도 확인합니다.
- `--store-check <catalog.json 주소> <폴더>`: 임시 폴더에서 압축 플러그인을 설치한 상태로 플러그인 스토어 창을 PNG로 그립니다(목록, 검색, 설치됨, 소개 전체). 화면 밖에 띄운 창이라 사이드바 선택 표시와 어두운 모드 창 배경은 그려지지 않으므로 밝은 모드로만 그립니다.

### 플러그인 스토어 그림

```bash
./scripts/store-art.sh            # Plugins/Bundles/<이름>/Store/*.jpg 를 다시 그린다
```

디버그 빌드 앱의 `--store-art`로 플러그인마다 스토어 스크린샷(1600×1000)을 예시 데이터로 그립니다. 사용자 이름이 들어가는 화면(캡처 저장 폴더, 매직의 iPhone·앱 배치)은 그리지 않습니다.

## 앱 아이콘

`Design/AppIcon/AppIcon.png`(1024×1024)가 원본입니다. 바꾼 뒤 `./Design/AppIcon/make-icns.sh`를 실행하면 `Resources/AppIcon.icns`가 새로 만들어집니다.

아이콘은 `Design/AppIcon/IconGenerator.swift`가 SwiftUI로 그립니다. `swiftc -O Design/AppIcon/IconGenerator.swift -o /tmp/icongen && /tmp/icongen Design/AppIcon/candidates`를 실행하면 후보와 비교 이미지를 다시 만듭니다. 후보 폴더는 커밋하지 않습니다.

## 배포 (Developer ID + 공증)

App Store 밖에서 배포합니다. 손쉬운 사용 권한, 이벤트 탭, 다른 앱 자동화를 쓰기 때문에 App Store 샌드박스로는 낼 수 없습니다.

```bash
./dist.sh           # → dist/MagicNotch-<버전>.dmg, dist/MagicNotch.dmg(고정 이름), dist/SHA256SUMS.txt, dist/appcast.xml
```

1. 키체인의 `Developer ID Application` 인증서로 서명합니다. Hardened Runtime과 보안 타임스탬프를 붙입니다.
2. 앱을 공증하고 스테이플합니다.
3. DMG를 만듭니다. 안에는 앱과 응용 프로그램 폴더 바로가기가 들어 있고, 창에 배경 그림과 아이콘 위치를 정해 둡니다(아래 "DMG 창").
4. DMG를 서명, 공증, 스테이플한 뒤 Gatekeeper로 확인합니다.
5. DMG를 Sparkle 키로 서명해 자동 업데이트 목록(`appcast.xml`)에 넣습니다 ([docs/AUTO_UPDATE.md](docs/AUTO_UPDATE.md)).

배포 빌드는 `dist/app/`에 따로 만들어서 개발용 `build/` 앱을 덮어쓰지 않습니다. 둘 다 Developer ID로 서명하므로 권한 허용은 함께 씁니다.

**공증 자격 증명 (한 번만):**

```bash
xcrun notarytool store-credentials "MagicNotch" \
    --apple-id "<Apple ID 이메일>" --team-id "<팀 ID>" --password "<앱 암호>"
```

- 앱 암호는 account.apple.com → 로그인 및 보안 → 앱 암호에서 만듭니다.
- 자격 증명이 없으면 `dist.sh`는 서명한 DMG까지만 만듭니다. 이 DMG는 다른 Mac에서 Gatekeeper에 막힙니다.

**버전 올리기부터 GitHub 릴리스까지의 순서**는 [docs/RELEASING.md](docs/RELEASING.md)에 정리했습니다.

### DMG 창

| 파일 | 내용 |
|---|---|
| `Resources/dmg/settings.py` | 창 크기, 아이콘 크기·위치, 숨긴 도구 막대, `.app` 확장자 숨기기 |
| `Resources/dmg/background.tiff` | 배경 (1x + 2x) |
| `Resources/dmg/requirements.txt` | 버전을 고정한 `dmgbuild` |
| `Design/DMG/BackgroundGenerator.swift` | 배경을 SwiftUI로 그리는 코드 |

- `dist.sh`는 `dmgbuild`로 DMG를 만듭니다. `dmgbuild`는 Finder 창 설정(`.DS_Store`)을 직접 써서 Finder를 자동화하지 않습니다. 처음 실행할 때 `.build/dmgbuild-venv`에 설치합니다.
- 배경을 바꾸려면 `BackgroundGenerator.swift`를 고친 뒤 `./Design/DMG/make-background.sh`를 실행합니다. `Design/DMG/preview-*.png`로 아이콘과 이름이 얹힌 모습을 미리 볼 수 있습니다.
- 아이콘 위치를 바꾸면 `settings.py`의 `icon_locations`와 `BackgroundGenerator.swift`의 `Layout`을 함께 고칩니다.
- Finder는 아이콘 이름을 밝은 모드에서 검정, 어두운 모드에서 흰색으로 씁니다. 배경의 이름 자리에 깐 반투명 띠는 두 색 모두 읽히도록 중간 밝기로 맞춘 것입니다.

## 지금 되는 것 (1단계)

| 영역 | 내용 |
|---|---|
| 노치 | 디스플레이마다 투명 `NSPanel`을 하나씩 띄웁니다. 마우스를 올리면 펼치고, 바깥을 누르면 접습니다. 복사하거나 전원을 연결하면 양옆으로 잠깐 피크를 띄웁니다. 열어 두기 핀이 있습니다. |
| 노치 없는 화면 | 다이내믹 아일랜드 모양으로 표시하고, 설정에서 너비·높이·위쪽 여백을 조절합니다. |
| 홈 | 시계, 배터리(남은 시간 포함), 최근 복사 5개, 트레이 요약 |
| 클립보드 | `⇧⌘V`로 엽니다. 검색 범위는 본문·앱 이름·`#태그`·이미지 속 글자(OCR)입니다. 고정·즐겨찾기·태그와 종류 필터가 있습니다. ↑↓/↩ 또는 `⌘1–9`로 붙여넣고, `⇧↩`는 서식 없이 붙여넣습니다. |
| 캡처 필터 | 비밀번호 관리자·숨김 표시(`org.nspasteboard.ConcealedType` 등), 임시 항목, 제외한 앱, API 키·토큰·개인 키처럼 보이는 글자는 건너뜁니다. 각각 설정에서 켜고 끌 수 있습니다. |
| 파일 트레이 | 파일을 노치로 끌어다 놓으면 위치만 기억합니다. 트레이에서 다른 앱으로 끌어내거나, 열거나, Finder에서 볼 수 있습니다. |
| 설정 | 로그인 시 실행, 호버 지연, 기록 개수·용량, OCR, 바로 붙여넣기(손쉬운 사용 권한), 제외 앱 목록, 기록 지우기 |

## 2단계 + 매직

| 영역 | 내용 |
|---|---|
| 모양 | 설정 → 모양에서 **검정 / 리퀴드 글래스**, 펼친 크기 **Small(500×230) · Medium(580×275) · Max(660×320)**. 유리는 펼쳤을 때만 쓰고, 접힘·피크(복사됨, 볼륨 등 옆으로만 늘어나는 표시)는 노치와 같은 검정 |
| 홈 구성 | 자동(Small은 음악만) / 전체 / 음악만. 음악만 보기는 앨범 아트와 재생 버튼을 크게, 재생 중이 아니면 시계와 Music·Spotify 열기 |
| 미디어 | 곡 정보, 앨범 아트, 진행 막대, 이전/재생/다음. 재생 중이면 접힌 노치 양옆에 앨범 아트와 이퀄라이저. 1.1부터 브라우저(YouTube 등)를 포함해 macOS '지금 재생 중'에 나오는 앱을 모두 지원 (아래 "1.1") |
| HUD | 볼륨·밝기 키를 가로채 노치에 막대로 표시(시스템 HUD 대신). 출력 장치·AirPods 배터리, Wi‑Fi·VPN 변경 표시 |
| 매직 | MacMagic 기능 전부: 이벤트 사운드, 박수·iPhone 근접·손 제스처로 앱 창 배치(`⌃⌥⌘M` 박수 감지 켜기/끄기). 1.0부터는 **매직 플러그인**입니다(아래 "플러그인"). |

## 1.0

| 영역 | 내용 |
|---|---|
| 온보딩 | 처음 실행하면 직접 써 보며 배우는 안내 창을 띄웁니다: 노치 열기 → `⇧⌘V` 클립보드 → 파일 트레이 → 손쉬운 사용 권한 → 플러그인 설치 → 끝. 각 단계는 실제로 해 보면 넘어가고, 단계마다 건너뛰거나 안내 전체를 건너뛸 수 있습니다. 설정 → 정보 → "환영 화면 다시 보기"로 다시 볼 수 있습니다. |
| 플러그인 | 창 정렬, 메뉴 막대 정리, 캡처, 압축, 매직. 앱 업데이트 없이 설치·업데이트합니다. |
| 플러그인 스토어 | 메뉴 막대 → "플러그인 스토어…". 검색, 전체·설치됨·업데이트 필터, 플러그인마다 소개(마크다운)·스크린샷·정보, "확장 프로그램 설치"·켜기·설정 열기·제거 (`PluginStoreView`). |
| 파일 열기 | 앱이 압축 파일 형식(zip, 7z, rar 등)을 `LSHandlerRank` Alternate로 등록합니다. Finder의 "다음으로 열기"로 들어온 파일은 그 형식을 여는 플러그인(`PluginFileOpening`)에 넘기고, 설치된 플러그인이 없으면 그 형식을 여는 플러그인의 스토어 페이지를 엽니다. |
| 메뉴 막대 아이콘 끌기 | 끌기 중에는 끌기 전용 붙여넣기 보드(`NSPasteboard(name: .drag)`)가 바뀌었을 때만, 즉 파일·글자 같은 내용을 끌 때만 노치를 펼칩니다. ⌘를 누른 채 메뉴 막대 아이콘이나 창을 끌 때는 펼쳐지지 않습니다 (`DragContent`). |
| Spotify 앨범 아트 | `artwork url`이 http이거나 비어 있으면 https로 바꾸거나 Spotify oEmbed로 다시 찾습니다(최대 3번). |

## 1.1

| 영역 | 내용 |
|---|---|
| 지금 재생 중 | macOS 15.4부터 일반 앱은 MediaRemote(시스템 '지금 재생 중')를 읽을 수 없습니다. Apple이 서명한 `/usr/bin/perl` 안에서는 아직 읽을 수 있어서, 앱이 perl로 `Contents/Frameworks/libMagicNotchMediaRemote.dylib`(소스 `Helpers/MediaRemote/MediaRemoteBridge.m`, `build.sh`가 clang으로 빌드·서명)를 불러 도우미 프로세스로 실행합니다. 도우미는 재생 정보가 바뀔 때마다 JSON 한 줄(표지는 바뀔 때만 base64)을 보내고, 표준 입력으로 `toggle`·`next`·`previous`·`seek <초>`·`artwork`(표지 다시 보내기)를 받습니다. Spotify·브라우저는 같은 곡인데 표지 데이터만 빠진 정보를 자주 보내므로, 도우미와 앱 모두 이때는 지금 표지를 그대로 둡니다(곡이 바뀔 때만 지움). 앱이 끝나면 표준 입력이 닫혀 함께 끝납니다 (`NowPlayingBridge`). perl이 없거나 도우미가 1분 안에 세 번 끝나면 예전 방식(Music·Spotify 알림 + AppleScript)으로 돌아갑니다. 자동화 권한은 예전 방식에서만 씁니다. |
| 메뉴 막대 정리 1.1 | macOS 27은 메뉴 막대 아이콘을 한 창에 그려서 구분선을 늘려 밀어내는 방법(Hidden Bar 방식)이 듣지 않습니다. 27에서는 `MenuBarClientCore`(비공개)의 허용 목록(`MBAssessmentModeAssertion`)으로 '숨길 앱'의 아이콘을 숨기고, 펼칠 때 허용 목록을 풉니다(Hidden Bar(MIT) 1.11 이후 방식을 참고). 숨길 앱은 설정 목록이나, 숨길 때 손쉬운 사용으로 읽은 아이콘 위치(화살표 왼쪽)로 정합니다. macOS의 « 버튼 왼쪽(넘친 아이콘)과 노치 밑은 위치를 믿을 수 없어 건너뜁니다. 응용 프로그램 폴더 밖에서 실행하면 macOS가 이 앱의 화살표까지 숨겨서 숨기지 않습니다. 26에서는 예전처럼 구분선을 씁니다. |

### 권한

권한은 앱이 요청하지만(번들 ID 하나), 실제로 쓰는 것은 대부분 플러그인입니다. 그래서 `Info.plist`의 마이크·카메라 안내문과 엔타이틀먼트는 앱에 있습니다.

| 권한 | 쓰는 곳 | 없으면 |
|---|---|---|
| 손쉬운 사용 | 바로 붙여넣기, 볼륨·밝기 키 가로채기, 창 정렬(플러그인), 메뉴 막대 정리의 아이콘 위치 읽기(macOS 27), 캡처의 자동 스크롤·키 입력 표시, 매직의 창 배치 | 클립보드에만 올림 / 시스템 HUD와 같이 뜸 / 정렬 안 됨 |
| 자동화(Music·Spotify·System Events) | 매직의 창 배치. 지금 재생 중 도우미를 쓸 수 없을 때만 Music·Spotify의 앨범 아트·재생 제어 | 창 배치 안 됨 / 곡 이름만 표시 |
| 화면 기록 | 캡처 | 캡처 안 됨 (설정에 권한 요청 버튼) |
| 마이크 | 화면 녹화의 마이크(캡처, 켰을 때만), 박수 감지(매직) | 마이크 소리 없이 녹화 / 박수 감지 안 됨 |
| 카메라 | 화면 녹화의 웹캠(캡처, 켰을 때만), 손 제스처(매직) | 웹캠 없이 녹화 / 제스처 안 됨 |
| 블루투스 | iPhone 근접 감지(매직) | 근접 감지 안 됨 |

## 플러그인

앱 업데이트 없이 기능을 더하는 구조입니다. 새 플러그인이나 플러그인 업데이트는 GitHub 릴리스에 올리기만 하면 설치된 앱이 목록에서 찾아 설치합니다.

| 위치 | 내용 |
|---|---|
| `Kit/` | `MagicNotchKit` 동적 라이브러리 (library evolution). `MagicNotchPlugin` 프로토콜, `PluginHost`(노치 피크, 파일 트레이, 설정 열기, 노치 화면 열기, 이벤트 등), `PluginSettingsPane`, 노치 화면(`PluginNotchPanels`), 전역 단축키 `HotKey`. 앱 번들의 `Contents/Frameworks/libMagicNotchKit.dylib`로 들어갑니다. |
| `Plugins/` | 플러그인 SwiftPM 패키지. `WindowSnap`, `MenuBarTidy`, `Capture`, `Compress`, `Magic`과 테스트용 코어(`WindowSnapCore`, `CaptureCore`, `ArchiveCore`) |
| `Plugins/Bundles/<이름>/` | 각 플러그인의 `Info.plist`, 문구 카탈로그, 스토어 소개(`Store/store.json`)와 스크린샷(`Store/*.jpg`) |
| `plugins.sh` | 플러그인 빌드·번들·서명·카탈로그 |
| `Sources/MagicNotch/Plugins/` | `PluginManager`(불러오기, 설치, 업데이트, 안전 모드), 설정 → 플러그인 화면 |
| `Sources/MagicNotchCore/PluginCatalog.swift` | 카탈로그 형식, 버전 비교, 내려받은 파일 확인 |

**번들 (`<id>.mnplugin`)**

- `Contents/MacOS/<이름>`: 플러그인 동적 라이브러리. `@rpath/libMagicNotchKit.dylib`에 링크되고, 불러올 때 앱에 들어 있는 Kit를 씁니다.
- `Contents/Info.plist`: `MNPluginID`, `MNPluginAPIVersion`(지금 1), `MNPluginMinimumAppVersion`, `NSPrincipalClass`, 아이콘(`MNPluginSymbol`), 설명, 필요한 권한, 온보딩에서 "해 보기"로 기다릴 이벤트.
- `Contents/Resources/<언어>.lproj`: 문구.
- 앱은 Hardened Runtime의 라이브러리 확인을 켜 두었으므로 **같은 팀 ID로 서명한 플러그인만** 불러옵니다. 설치할 때도 코드 서명과 팀 ID를 따로 확인합니다.

**설치·업데이트 흐름**

1. 앱 `Info.plist`의 `MNPluginCatalogURL`(= `releases/download/plugins/catalog.json`)에서 목록을 받습니다. 개발 중에는 `defaults write app.magicnotch.MagicNotch pluginCatalogURL file:///…/catalog.json`으로 바꿀 수 있습니다.
2. zip을 내려받아 크기, SHA-256, **Ed25519 서명**(앱 업데이트와 같은 Sparkle 키, `SUPublicEDKey`)을 확인합니다.
3. 압축을 풀고 번들 형식, API 버전, 최소 앱 버전, 코드 서명을 확인한 뒤 `~/Library/Application Support/MagicNotch/Plugins/`로 옮깁니다.
4. 처음 설치한 플러그인은 바로 켭니다. 이미 불러온 플러그인의 업데이트는 파일만 바꿔 두고 다음 실행 때 적용합니다(동적 라이브러리는 내릴 수 없음).
5. 하루 한 번 목록을 확인하고, "플러그인 업데이트를 자동으로 내려받기"가 켜져 있으면 새 빌드를 받아 둡니다.

**스토어 소개 (`Plugins/Bundles/<이름>/Store/store.json`)**

`plugins.sh`가 카탈로그 항목에 합칩니다. 그림은 `<id>-<파일 이름>`으로 `dist/plugins`(또는 `build/plugins`)에 복사되고, 릴리스 모드에서는 `plugins` 릴리스 주소, 개발 모드에서는 `file://` 주소가 됩니다. 모든 필드는 선택이라 예전 앱(0.x~)이나 소개가 없는 플러그인도 그대로 동작합니다.

| 필드 | 내용 |
|---|---|
| `description` | 언어별 마크다운 소개 (`{"ko": "…", "en": "…"}`). 제목(`#`), 글머리표(`-`), 굵게·링크를 그립니다. |
| `screenshots` | `[{"file": "1-window.jpg", "caption": {"ko": "…"}}]` |
| `author`, `homepage`, `categories` | 카테고리 ID: productivity, files, capture, windows, menubar, fun |
| `keywords` | 검색어 (여러 언어, 다른 앱 이름 등). 검색은 이름·요약·소개·키워드에서 대소문자·악센트·전각을 무시하고 모든 단어가 맞는 항목을 찾습니다. |
| `fileExtensions` | 이 플러그인이 여는 확장자. Finder에서 연 파일에 맞는 플러그인을 스토어에서 찾을 때 씁니다. |

**파일을 다루는 플러그인** (`MagicNotchKit`, API 버전 1에 추가)

- `PluginFileOpening`: `openableFileExtensions`, `openFiles(_:)` — Finder의 "다음으로 열기"로 들어온 파일을 받습니다. 새 형식을 받으려면 앱 `Info.plist`의 `CFBundleDocumentTypes`에도 UTI가 있어야 합니다.
- `PluginFileActions`: `fileActions(for:)` — 파일 트레이에서 오른쪽 클릭했을 때 메뉴에 넣을 동작.

**노치에 화면을 두는 플러그인** (`MagicNotchKit`, 앱 1.2.0부터. API 버전은 그대로 1)

- `PluginNotchPanels`: `notchPanels` — 노치 위쪽 막대의 핀 왼쪽에 버튼(`PluginNotchPanel`: id, 이름, SF Symbol)을 두고, 누르면 탭 내용 대신 플러그인 화면을 보여 줍니다. 다시 누르거나 탭을 누르면 돌아갑니다. 마우스를 올려 새로 펼칠 때는 탭으로 시작합니다.
- 화면은 `PluginNotchContext`를 받습니다. `keepsOpen = true`인 동안은 마우스가 나가도 접지 않고(글 입력 중), `collapse()`로 접습니다. 노치가 접히면 앱이 `keepsOpen`을 false로 되돌립니다.
- `PluginHost.toggleNotchPanel(id:)`: 마우스가 있는 화면의 노치를 펼쳐 그 화면을 열고 키 입력을 받게 합니다(단축키용). 이미 열려 있으면 접습니다.
- 플러그인 화면을 보여 주는 동안 노치는 클립보드 단축키(화살표, ⌘1~9 등)를 쓰지 않습니다. Esc는 노치를 접습니다.
- 이 API를 쓰는 플러그인은 `MNPluginMinimumAppVersion`을 1.2.0 이상으로 둡니다. (예전 앱의 Kit에는 이 기호가 없습니다)

**메모 플러그인 (`Memo`, `MemoCore`)**

- 노치 화면(`MemoPanelView`): 위 입력 칸(Return 저장), 아래 목록(마우스를 올리면 복사·고치기·지우기, 두 번 클릭해 고치기, 지운 뒤 5초 동안 되돌리기). 글을 쓰는 중(입력 칸이 비어 있지 않거나 고치는 중)이면 `keepsOpen`.
- 저장(`MemoStore`): `~/Library/Application Support/MagicNotch/Memo/memos.json` (폴더 0700, 파일 0600, 원자적 쓰기). 읽지 못한 파일은 덮어쓰지 않고 `memos.json.broken-<시각>`으로 옮겨 둡니다. 파일은 `start()`에서 읽으므로 켜지 않는 점검·그림 그리기에서는 실제 메모를 읽지 않습니다. 스토어 그림은 `useSamples`(파일에 쓰지 않음)를 씁니다.
- 단축키 ⌃⌥N(`memo.hotKeyEnabled`), 저장하면 노치 닫기(`memo.closeAfterSaving`), 텍스트 파일로 내보내기, 모두 지우기.

**압축 플러그인 (`Compress`, `ArchiveCore`)**

- 압축: zip을 직접 씁니다(`ZipWriter`). 이름은 NFC로 합친 UTF-8(플래그 11)이고, Windows에서 쓸 수 없는 글자(`\/:*?"<>|`, 끝의 점·공백, 예약 이름)는 바꾸며, `.DS_Store`·`__MACOSX`·`._*`·`Icon\r`은 넣지 않습니다. 이미 압축된 형식(jpg, mp4, zip 등)은 저장만 합니다. 4GB가 넘는 파일과 6만 5천 개가 넘는 항목은 ZIP64로 씁니다. 설정에서 예전 Windows용 인코딩(CP949, Shift_JIS, GBK, Big5, CP437)을 고르면 그 인코딩으로 이름을 쓰고, 유니코드 경로(0x7075)도 함께 넣습니다.
- 압축 풀기: `/usr/bin/bsdtar`. zip은 중앙 디렉터리를 먼저 읽어(`ZipDirectory`) UTF-8 플래그와 유니코드 경로가 없으면 이름 바이트로 인코딩을 고르고(`ZipNameEncoding.detect`, Mac 언어 설정을 참고), `--options hdrcharset=<인코딩>`으로 풉니다. 암호가 걸린 zip은 암호를 묻습니다. 최상위 항목이 하나면 그대로, 여럿이면 압축 파일 이름의 폴더에 풉니다. 단일 gz·bz2는 `gunzip`·`bunzip2`, xz는 Compression 프레임워크로 풉니다.
- 깨진 이름 고치기: 압축 해제 유틸리티(ditto)는 UTF-8이 아닌 이름을 Mac Roman으로 읽어 "∫∏∞Ìº≠"처럼 만듭니다. 이름을 Mac Roman(그다음 CP437)으로 되돌린 바이트가 한국어·일본어·중국어·UTF-8로 자연스러우면 그 이름으로 바꿉니다. 자모가 풀린(NFD) 이름은 합칩니다.

**안전장치**

- 불러오는 중 앱이 죽으면(표식 `pluginLoadingMarker`가 남아 있으면) 다음 실행 때 그 플러그인을 끄고 노치에 알립니다.
- ⌥를 누른 채 실행하면 안전 모드: 플러그인을 하나도 불러오지 않습니다.
- 0.x에서 앱에 있던 매직(사운드·앱 배치)을 켜 두었던 사용자에게는 1.0 첫 실행 때 매직 플러그인을 한 번 자동으로 설치합니다(`pluginMigration.magic`). 설정 키는 그대로라 예전 설정이 이어집니다.

**새 플러그인 만들기**

1. `Plugins/Package.swift`에 `.library(type: .dynamic)` 제품과 타깃을 추가합니다 (`MagicNotchKit`에 의존).
2. `@objc(<클래스>) final class …: NSObject, MagicNotchPlugin`을 만들고, `Plugins/Bundles/<이름>/Info.plist`에 `NSPrincipalClass`로 적습니다.
3. `plugins.sh`의 플러그인 목록과 카탈로그 순서에 추가합니다.
4. `Plugins/Bundles/<이름>/Store/store.json`에 스토어 소개를 쓰고, `scripts/store-art.sh`(또는 직접 만든 그림)로 `Store/*.jpg`를 넣습니다.
5. 안내 문서: `docs/plugins/plugindata.py`의 `PLUGINS`에 추가하고, `docs/plugins/generate.py`의 `KEYS`·`SETTINGS`와 `docs/plugins/text/<언어>.py` 10개에 내용을 쓴 뒤 두 생성 스크립트를 실행합니다. README 표에 자동으로 들어갑니다.
6. `./plugins.sh && …/MagicNotch --plugin-check build/plugins`로 확인합니다.

## 구조

```
Kit/                         MagicNotchKit (앱·플러그인 공용 동적 라이브러리)
Plugins/                     플러그인 패키지 (WindowSnap, MenuBarTidy, Capture, Compress, Magic)
Helpers/MediaRemote/         지금 재생 중 도우미 라이브러리 (Objective-C, build.sh가 빌드해 앱 번들에 넣음)
Sources/
  MagicNotchCore/            UI와 무관한 로직 (테스트 대상)
    ClipboardItem.swift       항목·페이로드 모델
    Encryption.swift          AES-256-GCM, 키체인 키 보관
    ClipboardRepository.swift 암호화 파일 저장소
    ClipboardHistory.swift    중복 합치기, 개수 제한, 검색
    CaptureFilter.swift       건너뛰기 규칙, 비밀 문자열 탐지
    PluginCatalog.swift       플러그인 목록 형식, 내려받은 파일 확인
  MagicNotch/
    App/        진입점, AppDelegate(메뉴 막대·단축키), 스냅샷·플러그인 점검 도구
    Onboarding/ 처음 실행 안내
    Plugins/    PluginManager, 플러그인 스토어, 플러그인 설정 화면
    Notch/      NotchPanel, 디스플레이별 컨트롤러, 상태 모델, SwiftUI 화면
    Clipboard/  감시 서비스, NSPasteboard 읽기/쓰기, OCR, 클립보드 탭
    FileTray/   트레이 저장소와 화면
    System/     ⌘V 합성, 배터리, 로그인 항목, CoreAudio 볼륨, 밝기, 미디어 키 탭, 네트워크·VPN (전역 단축키는 Kit)
    Media/      지금 재생 중 도우미(NowPlayingBridge), 재생 정보와 미디어 카드·라이브 액티비티
    HUD/        볼륨·밝기 HUD
    Settings/   설정 값과 설정 창
```

### 노치 창

- `NotchPanel`은 `.borderless + .nonactivatingPanel`입니다. 그래서 노치를 눌러도 쓰던 앱이 비활성화되지 않고, 검색창을 누를 때만 키 창이 됩니다.
- 레벨은 기본 100입니다. 메뉴 막대(24) 위, 팝업 메뉴(101) 아래입니다. `NotchWindowLevel`에 3, 0, -1 단계도 정의해 두었습니다.
- `collectionBehavior`는 `canJoinAllSpaces + fullScreenAuxiliary + stationary`라서 모든 Space와 전체 화면 앱 위에 뜹니다.
- 창 크기는 상태를 따라갑니다. 접힘·피크일 때는 노치 모양 크기에 호버 여백(양옆 12pt, 아래 4pt, 투명)을 더하고, 펼칠 때만 크게 키우고 그 안에서 SwiftUI 모양(`NotchShape`)을 스프링 애니메이션으로 바꿉니다. 접힐 때는 애니메이션이 끝난 뒤 창을 줄입니다.
- `ignoresMouseEvents`는 일부러 설정하지 않습니다. 기본값이면 투명한 픽셀은 클릭이 뒤 앱으로 통과하고, 노치가 그려진 곳만 클릭을 받습니다. (값을 직접 정하면 창 전체가 클릭을 받거나 전부 통과시켜서, 노치를 눌러도 뒤 앱이 클릭되는 문제가 있었습니다.)
- 호버: 노치 창마다 추적 영역(`NSTrackingArea`)을 두어 포인터가 들어오고 나가는 것만 받습니다. 투명한 픽셀 위에서도 동작합니다. 포인터가 노치 근처에 있거나 펼쳐져 있을 때만 `NotchScreenManager`가 전역 마우스 이동 감시를 켜고, 그 밖에는 끕니다. 예전처럼 늘 켜 두면 마우스가 움직일 때마다 앱이 깨어나서, 10초 동안 마우스를 움직였을 때 CPU 0.23초를 썼습니다(지금은 0.01초 미만).
- 파일을 끌어올 때는 추적 영역 알림이 오지 않으므로 끌기(`leftMouseDragged`)만은 늘 전역으로 받습니다. 마우스 이동을 감시하는 데는 권한이 필요 없습니다. 접힌 노치를 클릭해도 펼쳐집니다.
- 노치 크기는 `safeAreaInsets.top`과 `auxiliaryTopLeft/RightArea`로 계산합니다.

### 클립보드 저장

`~/Library/Application Support/MagicNotch/` 아래에 저장합니다.

| 파일 | 내용 | 암호화 |
|---|---|---|
| `clipboard_history.json` | 히스토리 | ✅ |
| `clipboard_history.backup.json` | 직전 저장본(본 파일이 깨지면 여기서 읽음) | ✅ |
| `clipboard_payloads/<id>.bin` | 서식(RTF/HTML)·이미지 원본 | ✅ |
| `clipboard_tags.json` | 태그 | ✅ |
| `clipboard-recognized-text.json` | 이미지 OCR 결과 | ✅ |
| `file_tray.json` | 트레이 파일 경로 | ❌ |

- 파일 형식은 `"MMN1"` 헤더 + AES-GCM(nonce + 암호문 + 태그)입니다. 연관 데이터에 파일 용도를 넣어 두었기 때문에 파일끼리 바꿔 끼우면 열리지 않습니다.
- 256비트 키는 키체인에 보관합니다. 먼저 Data Protection 키체인(`AfterFirstUnlockThisDeviceOnly`)을 시도하고, 그 권한이 없는 개발 빌드는 로그인 키체인에 저장합니다.
- 현재 키로 열 수 없는 기록(다른 Mac에서 옮겨 온 경우 등)은 지우지 않습니다. `locked-<시각>/` 폴더로 옮기고 새로 시작합니다.

### 이름 변경 (MMNotch → Magic Notch)

처음 실행할 때 예전 이름으로 저장된 것을 옮깁니다.

- 설정: `app.mmnotch.MMNotch` → `app.magicnotch.MagicNotch` (없는 값만 복사)
- 데이터 폴더: `Application Support/MMNotch` → `Application Support/MagicNotch`
- 암호화 키: 키체인 `app.mmnotch.clipboard` → `app.magicnotch.clipboard`. 다른 번들 ID가 만든 항목이라 macOS가 한 번 접근 허용을 묻습니다. 거부하면 기록을 덮어쓰지 않고 다음 실행 때 다시 묻습니다.
- 파일 형식 표식 `"MMN1"`은 이미 저장된 기록을 읽기 위해 그대로 둡니다.
- 감지는 0.5초 주기로 `changeCount`를 확인합니다. 앱이 바뀌는 순간에는 한 번 더 확인해서 복사한 앱을 정확히 기록합니다.

## 권한

| 권한 | 용도 | 없으면 |
|---|---|---|
| 손쉬운 사용 | 고른 항목을 앞 앱에 바로 붙여넣기(⌘V 합성) | 클립보드에 올리기만 하고 ⌘V는 직접 눌러야 함 |

전역 단축키(Carbon)와 마우스 감지는 권한 없이 동작합니다. 플러그인이 쓰는 권한은 위 "권한" 표에 있습니다.

## 알려진 한계

- 클립보드는 일반 텍스트, RTF/HTML, 이미지(PNG로 변환), 파일 URL만 저장합니다. 앱 전용 형식(Figma, Xcode 등)은 저장하지 않습니다.
- 파일을 노치로 끌어다 놓는 흐름과 다중 디스플레이 전환은 실제 기기에서 아직 손으로 검증하지 않았습니다.
- 다음 단계는 [ROADMAP.md](ROADMAP.md)에 정리했습니다.
