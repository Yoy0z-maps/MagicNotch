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

앱 화면은 영어, 한국어, 일본어, 중국어(간체·번체), 스페인어, 프랑스어, 독일어, 포르투갈어(브라질), 러시아어로 나오고, Mac의 언어 설정을 따릅니다. 설정 → 일반 → 언어에서 고르면 macOS의 앱별 언어(`AppleLanguages`)에 저장하고 다시 시작할 때 적용하므로 플러그인과 업데이트 창도 함께 바뀝니다(`AppLanguage`). 지원하지 않는 언어에서는 영어가 나옵니다(`CFBundleDevelopmentRegion = en`).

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
- `--shortcut-check`: 임시 설정으로 단축키 저장·끄기·처음대로·겹침 검사를 해 보고, macOS 단축키 표와 이름(앱 언어)을 읽는지 확인합니다. 등록해 보는 조합은 아무도 쓰지 않는 ⌃⌥⇧⌘F18·F19뿐입니다. `-AppleLanguages "(ko)"`처럼 언어를 줄 수 있습니다.
- `--store-check <catalog.json 주소> <폴더>`: 임시 폴더에서 압축 플러그인을 설치한 상태로 플러그인 스토어 창을 PNG로 그립니다(목록, 검색, 설치됨, 소개 전체). 화면 밖에 띄운 창이라 사이드바 선택 표시와 어두운 모드 창 배경은 그려지지 않으므로 밝은 모드로만 그립니다.

### 플러그인 스토어 그림

```bash
./scripts/store-art.sh                # Plugins/Bundles/<이름>/Store/*.jpg 를 모두 다시 그린다
./scripts/store-art.sh memo battery   # 고른 플러그인 ID만 다시 그린다
```

노치 화면을 Small·Medium·Max 세 크기로 모두 그려 보려면 `MN_PANEL_SIZES=1`을 붙여 `--store-art`를 실행합니다(스토어 그림은 그리지 않고 `<출력 폴더>/<플러그인 ID>/size-<크기>.png`만 만듭니다). 스톱워치는 `MN_DEBUG_MODE=stopwatch|pomodoro|timer`로 모드를 고릅니다. 플러그인 노치 화면은 펼친 노치의 내용 영역을 가득 채우도록 만들고(`frame(maxWidth: .infinity, maxHeight: .infinity)`), Small에서는 덜 중요한 줄을 빼서 넘치지 않게 합니다.

디버그 빌드 앱의 `--store-art`로 플러그인마다 스토어 스크린샷(1600×1000)을 예시 데이터로 그립니다. 사용자 이름이 들어가는 화면(캡처 저장 폴더, iPhone 이름, 앱 배치)은 그리지 않습니다. 플러그인에 `debugRenderSamples:`(DEBUG 전용)가 있으면 그림 전에 불러 예시 상태를 넣습니다. 작업 공간은 이 Mac에 저장된 앱 배치 대신 Safari·메모·캘린더를, iPhone 근접 감지는 예시 iPhone을 보입니다(블루투스는 켜지 않습니다).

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
| 매직 | MacMagic 기능 전부: 이벤트 사운드, 박수·iPhone 근접·손 제스처로 앱 창 배치(`⌃⌥⌘M` 박수 감지 켜기/끄기). 1.0부터는 **매직 플러그인**, 1.3부터는 **작업 공간·iPhone 근접 감지·이벤트 사운드** 플러그인입니다(아래 "1.3"). |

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

## 1.3

| 영역 | 내용 |
|---|---|
| 마법봉 클릭 | 메뉴 막대의 마법봉을 누르면 마우스가 있는 화면의 노치를 펼치거나 접고(홈 탭), 오른쪽 클릭이나 ⌃-클릭하면 메뉴(설정…, 플러그인 스토어…, 업데이트 확인… 등)를 띄웁니다. 노치 위쪽 막대의 톱니 버튼은 없앴습니다. |
| 위쪽 막대 버튼 | 핀 왼쪽에 플러그인 화면 버튼과 Mac 앱 바로 가기를 둡니다. 설정 → 모양 → "위쪽 막대 버튼"에서 넣고 빼고 순서를 바꿉니다. 키 목록은 `notchHeaderItems`(`plugin:<ID>`, `app:<번들 ID>`)에 저장합니다. 처음 보는 플러그인 화면은 막대 끝에 저절로 들어가고(`notchHeaderKnownPanels`로 한 번만), 사용자가 뺀 것은 다시 넣지 않습니다. 노치 폭에 다 들어가지 않으면 마지막 자리가 ⋯ 메뉴가 됩니다(`HeaderEntry.capacity`). 버튼을 오른쪽 클릭하면 "위쪽 막대에서 빼기". |
| 접힌 노치 옆 표시 | 플러그인이 `setLiveActivity`로 접힌 노치 양옆에 아이콘과 짧은 글·흐르는 시간을 계속 띄웁니다. 재생 중인 음악보다 앞서고, 여러 개면 가장 나중 것이 보입니다. 누르면 `panelID`의 플러그인 화면이 열립니다. |
| 새 플러그인 | 잠자기 방지, 스톱워치, 시스템 모니터, 배터리, 파일 변환, 키보드 청소 (아래 "플러그인"). 메모 1.1.0에 받아쓰기. 모두 앱 1.3.0 이상. 압축·창 정렬 1.0.1은 설정 안내 문구만 "마법봉 오른쪽 클릭"으로 바꿨습니다. |
| 매직 나누기 | 매직 플러그인을 **작업 공간**(`workspace`: 앱 묶음 열기·배치, 박수·손 제스처), **iPhone 근접 감지**(`proximity`), **이벤트 사운드**(`eventsounds`)로 나눴습니다. "앱 배치"가 창 정렬과 헷갈려 이름을 "작업 공간"으로 바꿨습니다. 설정 키(`macmagic.layoutProfile`, 사운드 키)는 그대로 읽습니다. 앱 1.3은 처음 실행할 때 한 번(`pluginMigration.magicSplit`) 매직에서 켜 두었던 기능의 플러그인만 조용히 설치하고 매직을 지웁니다(`PluginManager.migrateBuiltInFeatures`). 하나라도 실패하면 새로 넣은 것을 지우고 매직을 다시 켠 뒤 다음 실행 때 다시 해 봅니다. 꺼 둔 매직은 지우기만 하고 노치로 알립니다. 1.3 스토어는 매직을 숨깁니다(`retiredPluginIDs`). 매직 플러그인은 1.0~1.2 앱을 위해 목록에 남겨 둡니다. |
| iPhone 근접 감지 고친 점 | 판단은 `ProximityCore`의 `ProximityTracker`(테스트 11개)가 합니다. 감시를 시작할 때 이미 옆에 있던 iPhone은 도착으로 치지 않고(시작 후 15초 유예), 약해진 뒤 60초가 지나야 '떠남', 한 번 동작하면 10분 쉼, 가까움·멂 사이에 10 dBm 여유를 둡니다. 예전에는 앱을 켤 때마다, 설정을 바꿀 때마다, 신호가 -75 근처에서 흔들릴 때마다 화면 깨우기 + 앱 배치가 다시 돌았습니다. 화면이 잠겨 있으면 화면만 깨우고 잠금이 풀린 뒤(3분 안) 작업 공간을 엽니다(`com.apple.screenIsUnlocked`). 설정의 근접 스위치가 실제로는 앱 배치 스위치에 묶여 있던 것, 설정 화면을 닫아도 스캔이 계속되던 것, 블루투스가 꺼졌거나 권한이 없을 때 아무 안내가 없던 것, 주변 기기 목록이 이름 없는 기기로 넘치던 것(이름 있는 기기·Apple 기기, -85 dBm보다 센 것만)을 고쳤습니다. iPhone이 블루투스 주소를 바꾸면 이름(사용자가 붙인 이름일 때만)으로 다시 찾습니다. |
| 이벤트 사운드 충전음 | macOS 기본 충전음 끄기는 플러그인이 켜져 있는 동안만 적용하고, 이번 실행에서 이 플러그인이 끈 것만 되돌립니다(켜진 적 없이 멈추거나 지울 때는 시스템 설정을 건드리지 않습니다). |
| macOS 스크린샷 → 클립보드 기록 | 설정 → 클립보드 "macOS 스크린샷도 기록에 넣기"(`importScreenshots`, 기본 끔). `ScreenshotImporter`가 `com.apple.screencapture location`(없으면 데스크탑) 폴더를 `DispatchSource` vnode로 지켜보다가, 켠 뒤 새로 생긴 이미지 중 `com.apple.metadata:kMDItemIsScreenCapture` 속성이 있는 것만 PNG로 읽어 기록에 넣습니다(출처: 스크린샷 `com.apple.screenshot.launcher`). 기록 일시정지 중에는 넣지 않습니다. 폴더를 못 읽으면(파일 및 폴더 권한) 설정에 안내합니다. 캡처 플러그인의 "클립보드에 복사"는 원래 기록에 들어갑니다. 점검: 디버그 빌드 `--clipboard-check`(임시 폴더·임시 키). |
| 노치가 사각형으로 남던 문제 | 펼친 화면을 SwiftUI 사라짐 효과(`transition`)로 빼면 가끔 효과가 멈춰, 접힌 노치 크기 안에 펼친 화면 가운데(클립보드 목록 등)가 사각형으로 남았습니다. 이제 펼친 화면은 `expandedContentMounted`로 붙여 두고 투명도·크기로만 숨기며, 접힌 뒤 0.8초에 애니메이션 없이 뗍니다(`NotchWindowController.unmountExpandedContentLater`). |
| 손쉬운 사용 권한 요청 | macOS는 손쉬운 사용 안내 창을 앱마다 한 번만 띄웁니다. 그 뒤로는 `AXIsProcessTrustedWithOptions(prompt)`가 아무것도 하지 않아, "권한 허용"을 눌러도 어디서 허용하는지 보이지 않았습니다. 이제 요청 후 0.9초 안에 안내 창(`universalAccessAuthWarn`)이 보이지 않으면 시스템 설정의 손쉬운 사용을 엽니다(`PasteSimulator.requestTrustOrOpenSettings`). 메뉴 막대 정리 1.1.1은 같은 처리를 플러그인 안에 갖고 있어 앱 1.0~1.2에서도 동작합니다. |
| 단축키 설정 | 설정 → 단축키(`SettingsPane.shortcuts`). `ShortcutCenter`가 앱 단축키(`app.clipboard` ⇧⌘V, `app.notch`·`app.tray`·`app.pause`·`app.settings`는 처음엔 없음)와 플러그인이 맡긴 단축키를 등록합니다. 바꾼 조합은 `shortcuts`(ID → [키 코드, Carbon 수정키], 끈 것은 빈 배열)에 저장합니다. 고를 때 `ShortcutRules`(테스트 3개)로 수정키 없는 조합·⌘Q 같은 macOS 고정 단축키를 막고, 같은 앱 안에서 겹치면 거부합니다. 등록은 먼저 독점(`kEventHotKeyExclusive`)으로 해 보고, 다른 앱이 독점으로 쓰고 있으면(`eventHotKeyExistsErr`) 알립니다. 독점이 아닌 다른 앱의 단축키는 macOS가 알려 주지 않아 찾을 수 없습니다. macOS 단축키와 겹치는지는 `SystemShortcuts`가 `CopySymbolicHotKeys`(지금 켜진 조합)로 보고, 이름은 키보드 설정 확장의 `DefaultShortcutsTable.xml`·`.loctable`(앱 언어)에서 찾습니다. 겹치면 이름·분류와 시스템 설정 경로를 보여 주고 `x-apple.systempreferences:com.apple.Keyboard-Settings.extension?Shortcuts`를 엽니다. 이 화면을 보는 동안 2초마다 다시 확인하고, 실행 후 겹치는 게 새로 생기면 노치에 한 번 알립니다(`shortcutConflictNotice`). 새 조합을 받는 동안에는 등록을 내려서 지금 단축키도 기록할 수 있습니다. |

### 권한

권한은 앱이 요청하지만(번들 ID 하나), 실제로 쓰는 것은 대부분 플러그인입니다. 그래서 `Info.plist`의 마이크·카메라 안내문과 엔타이틀먼트는 앱에 있습니다.

| 권한 | 쓰는 곳 | 없으면 |
|---|---|---|
| 손쉬운 사용 | 바로 붙여넣기, 볼륨·밝기 키 가로채기, 창 정렬(플러그인), 메뉴 막대 정리의 아이콘 위치 읽기(macOS 27), 캡처의 자동 스크롤·키 입력 표시, 작업 공간의 창 배치, 키보드 청소의 키 입력 막기 | 클립보드에만 올림 / 시스템 HUD와 같이 뜸 / 정렬 안 됨 / 청소 시작 안 됨 |
| 자동화(Music·Spotify·System Events) | 작업 공간의 앱 열기·창 배치. 지금 재생 중 도우미를 쓸 수 없을 때만 Music·Spotify의 앨범 아트·재생 제어 | 창 배치 안 됨 / 곡 이름만 표시 |
| 화면 기록 | 캡처 | 캡처 안 됨 (설정에 권한 요청 버튼) |
| 마이크 | 화면 녹화의 마이크(캡처, 켰을 때만), 박수 감지(작업 공간), 받아쓰기(메모) | 마이크 소리 없이 녹화 / 박수 감지 안 됨 / 받아쓰기 안 됨 |
| 음성 인식 | 받아쓰기(메모). `NSSpeechRecognitionUsageDescription` | 받아쓰기 안 됨 |
| 카메라 | 화면 녹화의 웹캠(캡처, 켰을 때만), 손 제스처(작업 공간) | 웹캠 없이 녹화 / 제스처 안 됨 |
| 블루투스 | iPhone 근접 감지(플러그인) | 근접 감지 안 됨 |
| 파일 및 폴더(데스크탑 등) | macOS 스크린샷을 기록에 넣기(켰을 때만, 스크린샷 저장 폴더 읽기) | 설정에 안내, 스크린샷은 기록에 안 들어감 |

## 플러그인

앱 업데이트 없이 기능을 더하는 구조입니다. 새 플러그인이나 플러그인 업데이트는 GitHub 릴리스에 올리기만 하면 설치된 앱이 목록에서 찾아 설치합니다.

| 위치 | 내용 |
|---|---|
| `Kit/` | `MagicNotchKit` 동적 라이브러리 (library evolution). `MagicNotchPlugin` 프로토콜, `PluginHost`(노치 피크, 파일 트레이, 설정 열기, 노치 화면 열기, 단축키 맡기기, 이벤트 등), `PluginSettingsPane`, 노치 화면(`PluginNotchPanels`), 전역 단축키 `HotKey`·`KeyCombo`. 앱 번들의 `Contents/Frameworks/libMagicNotchKit.dylib`로 들어갑니다. |
| `Plugins/` | 플러그인 SwiftPM 패키지. `WindowSnap`, `MenuBarTidy`, `Capture`, `Compress`, `Memo`, `KeepAwake`, `Stopwatch`, `SystemMonitor`, `Buddy`, `Battery`, `Convert`, `KeyClean`, `Magic`과 테스트용 코어(`WindowSnapCore`, `CaptureCore`, `ArchiveCore`, `MemoCore`, `KeepAwakeCore`, `StopwatchCore`, `SystemMonitorCore`, `BuddyCore`, `BatteryCore`, `ConvertCore`), 읽기 전용 SMC 도우미(`SMCRead`, C) |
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
| `author`, `homepage`, `categories` | 카테고리 ID: productivity, files, capture, windows, menubar, system, fun |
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

**단축키를 앱에 맡기기** (`MagicNotchKit`, 앱 1.3.0부터)

- `PluginHost.registerShortcut(_:action:)`: `PluginShortcut`(ID, 이름, 처음 조합 `KeyCombo`)를 앱에 맡깁니다. 사용자는 설정 → 단축키에서 플러그인 이름 아래에 보이는 이 단축키를 바꾸거나 끕니다. ID는 "<플러그인 ID>."으로 시작해야 플러그인을 끄거나 지울 때 함께 내려갑니다.
- `unregisterShortcut(id:)`로 내리고, `currentShortcut(id:)`로 지금 조합(끄면 `nil`)을 읽어 화면에 보여 줍니다. 조합이 바뀌면 `ShortcutEvents.didChange` 알림이 옵니다. `openShortcutSettings()`는 설정 → 단축키를 엽니다.
- `PluginShortcuts`(Kit 도우미): 플러그인이 맡긴 ID를 모아 두고 `unregisterAll()`로 한꺼번에 내리며, `apply(_:to:)`로 메뉴 항목에 지금 조합을 보여 줍니다(`KeyCombo.menuKeyEquivalent`). `isRegistered(_:)`가 false면(플러그인을 켜기 전이거나 단축키를 끔) 설정 화면에는 처음 조합을 흐리게 보여 줍니다.
- 앱 1.3 플러그인은 모두 이 방식입니다: 캡처 7개(`capture.<동작>` ⌥⇧3~9), 창 정렬 19개(`windowsnap.<동작>` ⌃⌥), 메모(`memo.open` ⌃⌥N), 작업 공간(`workspace.clap` ⌃⌥⌘M, `workspace.run`), 그리고 처음에는 없는 메뉴 막대 정리·압축·잠자기 방지·스톱워치(2개)·시스템 모니터·배터리·파일 변환·키보드 청소. iPhone 근접 감지와 이벤트 사운드는 일이 생길 때 반응하는 기능이라 단축키가 없습니다.
- 캡처·창 정렬의 "키보드 단축키 사용"을 끄면 단축키를 내려서 설정 → 단축키에서도 사라집니다.
- 앱은 플러그인 설정 화면 아래에 그 플러그인의 단축키와 "단축키 설정…" 버튼(`PluginShortcutBar`)을 붙입니다. 플러그인이 따로 그릴 필요가 없습니다.
- 여러 단축키를 잇달아 맡겨도 `ShortcutCenter`는 다음 실행 루프에서 한 번만 다시 등록합니다.
- 기본 구현이 있어서 예전 앱(1.2 이하)에서는 아무 일도 하지 않습니다. 이 API를 쓰는 플러그인은 `MNPluginMinimumAppVersion`을 1.3.0 이상으로 둡니다.

**메뉴 막대 그림 바꾸기** (`MagicNotchKit`, 앱 1.4.0부터)

- `PluginHost.setMenuBarIcon(_:id:)`: 마법봉 자리에 보일 `NSImage`(높이 18pt 이하)를 주고, `nil`로 되돌립니다. 움직이는 그림은 프레임마다 다시 부릅니다. 너비는 그림에 맞춰지고 클릭 동작은 그대로입니다. 플러그인을 끄면 앱이 되돌립니다.
- 이 API를 쓰는 플러그인은 `MNPluginMinimumAppVersion`을 1.4.0 이상으로 둡니다.

**접힌 노치 옆 표시** (`MagicNotchKit`, 앱 1.3.0부터)

- `PluginHost.setLiveActivity(_:id:)`: `PluginLiveActivity`(SF Symbol, 색, 짧은 글, `timerInterval`과 `countsDown`, 진행 고리 `progress`, 누르면 열 `panelID`)를 켜고, `nil`로 끕니다. `id`는 플러그인 ID이거나 "<플러그인 ID>."으로 시작해야 하고, 플러그인을 끄면 앱이 지웁니다.
- `timerInterval`이 있으면 앱이 흐르는 시간을 직접 그리므로 매초 다시 보낼 필요가 없습니다.
- 이 API를 쓰는 플러그인은 `MNPluginMinimumAppVersion`을 1.3.0 이상으로 둡니다.

**메모 플러그인 (`Memo`, `MemoCore`)**

- 노치 화면(`MemoPanelView`): 위 입력 칸(Return 저장), 아래 목록(마우스를 올리면 복사·고치기·지우기, 두 번 클릭해 고치기, 지운 뒤 5초 동안 되돌리기). 글을 쓰는 중(입력 칸이 비어 있지 않거나 고치는 중)이면 `keepsOpen`.
- 저장(`MemoStore`): `~/Library/Application Support/MagicNotch/Memo/memos.json` (폴더 0700, 파일 0600, 원자적 쓰기). 읽지 못한 파일은 덮어쓰지 않고 `memos.json.broken-<시각>`으로 옮겨 둡니다. 파일은 `start()`에서 읽으므로 켜지 않는 점검·그림 그리기에서는 실제 메모를 읽지 않습니다. 스토어 그림은 `useSamples`(파일에 쓰지 않음)를 씁니다.
- 단축키 ⌃⌥N(`memo.hotKeyEnabled`), 저장하면 노치 닫기(`memo.closeAfterSaving`), 텍스트 파일로 내보내기, 모두 지우기.
- 받아쓰기(1.1.0, `MemoDictation`): Speech 프레임워크의 `SpeechAnalyzer` + `DictationTranscriber`(`.progressiveShortDictation`)로 이 Mac 안에서 글로 바꿉니다. 언어 모델이 없으면 `AssetInventory`로 내려받고 진행률을 보여 줍니다. 한 번에 2분까지. 마이크·음성 인식 권한은 처음 누를 때만 묻습니다. 언어는 `memo.dictationLocale`(비우면 Mac 언어 설정).

**잠자기 방지 (`KeepAwake`, `KeepAwakeCore`)**

- `IOPMAssertionCreateWithName`으로 `PreventUserIdleSystemSleep`(화면도 켜 두려면 `PreventUserIdleDisplaySleep`)을 잡고, 끄거나 시간이 지나면 놓습니다. 덮개를 닫거나 직접 잠자기를 고르면 막지 않습니다.
- 앱 조건: `NSWorkspace` 실행·종료·활성화 알림으로 고른 앱이 실행 중(또는 맨 앞)인지 보고 켜고 끕니다. 배터리 하한과 "전원에 연결돼 있을 때만"은 `IOPSCopyPowerSourcesInfo`로 확인합니다.

**스톱워치 (`Stopwatch`, `StopwatchCore`)**

- 스톱워치(랩), 포모도로(집중·짧은 휴식·긴 휴식, 횟수, 자동 시작), 타이머. 시간 계산은 `StopwatchCore`의 순수 상태 기계라 테스트합니다. 흐르는 동안 접힌 노치 옆에 시간을 띄웁니다.

**시스템 모니터 (`SystemMonitor`, `SystemMonitorCore`)**

- CPU `host_processor_info`, 메모리·스왑 `host_statistics64`·`vm.swapusage`, 메모리 압박 `kern.memorystatus_vm_pressure_level`, GPU `IOAccelerator`의 `PerformanceStatistics`, 디스크 `IOBlockStorageDriver` 통계, 네트워크 `getifaddrs`, 앱 목록 `proc_listallpids` + `proc_pid_rusage`.
- 노치 화면을 보고 있을 때만 잽니다. 접힌 노치 옆 표시를 켜면 2초마다 잽니다.

**메뉴 막대 친구 (`Buddy`, `BuddyCore`)**

- CPU 사용률(`CPUTicks.now()`, `SystemMonitorCore`)을 2초마다 재서 메뉴 막대 그림의 속도(초당 5~25장)와 이펙트 단계(20%·45%·75%)를 바꿉니다. 속도와 단계 계산은 `BuddyCore`의 `BuddyPace`·`BuddyTier`라 테스트합니다.
- 캐릭터는 이미지 파일 없이 `BuddyCharacter`에서 벡터로 그립니다. 그림은 위치(`phase` 0..<1)와 단계만으로 정해지며, 한 바퀴(10장)가 끊김 없이 이어져야 하므로 `wave`·`flow`의 `turns`는 정수로 둡니다. 새 캐릭터는 case, 이름, 그리는 함수를 더하면 설정과 메뉴에 저절로 나옵니다.
- "이펙트에 색 입히기"를 켜면 템플릿 이미지가 아니므로, 그릴 때마다 `labelColor`로 메뉴 막대 밝기에 맞는 몸 색을 고릅니다(`cacheMode = .never`).
- 화면이 꺼지면 멈추고, 시스템의 "동작 줄이기"가 켜져 있으면 움직이지 않고 단계만 바꿉니다.
- 점검: `--plugin-check`가 켜고 꺼 보며 마법봉 자리 그림이 움직이고 되돌아오는지 확인합니다.

**배터리 (`Battery`, `BatteryCore`, `SMCRead`)**

- `IOPSCopyPowerSourcesInfo`와 `AppleSmartBattery` 속성(충전 횟수, 최대 용량, 전력), 온도는 SMC 키(`TB0T` 등)를 **읽기만** 합니다. 충전을 멈추거나 바꾸는 SMC 쓰기는 하지 않습니다(관리자 권한 도우미가 필요하고, 이 Mac 세대에는 해당 키도 없습니다).
- macOS 26.4+ 충전 한도는 `pmset -g battlimit`으로 읽어 보여 주고, "충전 한도 바꾸기…"는 시스템 설정의 배터리 화면을 엽니다. 배터리 일련번호는 읽어도 쓰지 않습니다.

**파일 변환 (`Convert`, `ConvertCore`)**

- 사진: ImageIO(`CGImageSourceCreateThumbnailAtIndex`로 방향 적용·크기 줄이기 → `CGImageDestination`). EXIF는 남기고 GPS는 기본으로 뺍니다. JPG는 투명한 부분을 흰색으로 채웁니다.
- 동영상: MP4는 `AVAssetExportSession`(H.264/AAC 프리셋, 해상도 선택), GIF는 `AVAssetImageGenerator`로 앞 30초에서 프레임을 뽑아 ImageIO로 씁니다.
- 파일 트레이 오른쪽 클릭 메뉴(`PluginFileActions`)와 끌어 놓는 창. 새 파일 이름은 겹치면 숫자를 붙입니다(`ConvertCore`).

**키보드 청소 (`KeyClean`)**

- 손쉬운 사용 권한으로 `CGEvent.tapCreate`(keyDown·keyUp·flagsChanged·시스템 정의 키)를 걸어 모든 키 이벤트를 버립니다. 화면을 덮는 창의 "누르고 있으면 끝냅니다" 버튼(트랙패드)이나 자동 끝내기, 최대 15분으로 끝납니다. 앱이 멈추면 macOS가 탭을 꺼서 키보드가 돌아옵니다.

**압축 플러그인 (`Compress`, `ArchiveCore`)**

- 압축: zip을 직접 씁니다(`ZipWriter`). 이름은 NFC로 합친 UTF-8(플래그 11)이고, Windows에서 쓸 수 없는 글자(`\/:*?"<>|`, 끝의 점·공백, 예약 이름)는 바꾸며, `.DS_Store`·`__MACOSX`·`._*`·`Icon\r`은 넣지 않습니다. 이미 압축된 형식(jpg, mp4, zip 등)은 저장만 합니다. 4GB가 넘는 파일과 6만 5천 개가 넘는 항목은 ZIP64로 씁니다. 설정에서 예전 Windows용 인코딩(CP949, Shift_JIS, GBK, Big5, CP437)을 고르면 그 인코딩으로 이름을 쓰고, 유니코드 경로(0x7075)도 함께 넣습니다.
- 압축 풀기: `/usr/bin/bsdtar`. zip은 중앙 디렉터리를 먼저 읽어(`ZipDirectory`) UTF-8 플래그와 유니코드 경로가 없으면 이름 바이트로 인코딩을 고르고(`ZipNameEncoding.detect`, Mac 언어 설정을 참고), `--options hdrcharset=<인코딩>`으로 풉니다. 암호가 걸린 zip은 암호를 묻습니다. 최상위 항목이 하나면 그대로, 여럿이면 압축 파일 이름의 폴더에 풉니다. 단일 gz·bz2는 `gunzip`·`bunzip2`, xz는 Compression 프레임워크로 풉니다.
- 깨진 이름 고치기: 압축 해제 유틸리티(ditto)는 UTF-8이 아닌 이름을 Mac Roman으로 읽어 "∫∏∞Ìº≠"처럼 만듭니다. 이름을 Mac Roman(그다음 CP437)으로 되돌린 바이트가 한국어·일본어·중국어·UTF-8로 자연스러우면 그 이름으로 바꿉니다. 자모가 풀린(NFD) 이름은 합칩니다.

**안전장치**

- 불러오는 중 앱이 죽으면(표식 `pluginLoadingMarker`가 남아 있으면) 다음 실행 때 그 플러그인을 끄고 노치에 알립니다.
- ⌥를 누른 채 실행하면 안전 모드: 플러그인을 하나도 불러오지 않습니다.
- 예전 매직(0.x의 앱 기능, 1.0~1.2의 매직 플러그인)을 쓰던 사용자는 1.3 첫 실행 때 켜 두었던 기능의 플러그인(작업 공간·iPhone 근접 감지·이벤트 사운드)을 한 번 자동으로 설치하고 매직을 지웁니다(`pluginMigration.magicSplit`). 설정 키는 그대로라 예전 설정이 이어집니다. 1.0~1.2는 0.x 사용자에게 매직 플러그인을 설치했습니다(`pluginMigration.magic`).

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
Plugins/                     플러그인 패키지 (WindowSnap, MenuBarTidy, Capture, Compress, Memo, KeepAwake, Stopwatch, SystemMonitor, Buddy, Battery, Convert, KeyClean, Magic)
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
