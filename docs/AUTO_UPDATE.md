# 자동 업데이트

0.3.0부터 [Sparkle 2](https://sparkle-project.org)(2.11.0)로 자동 업데이트를 합니다. 릴리스 전체 순서는 [RELEASING.md](RELEASING.md)를 보세요.

## 동작 구조

```
앱(Sparkle) ──하루 한 번──▶ appcast.xml  (GitHub 최신 릴리스에 올린 파일)
                              │   버전 목록: 빌드 번호, DMG 주소·크기, EdDSA 서명
                              └─ 새 버전 ▶ 버전이 붙은 DMG 내려받기 ▶ 서명 확인 ▶ 교체 ▶ 다시 실행
```

| 항목 | 값 |
|---|---|
| 목록 주소 (`SUFeedURL`) | `https://github.com/Yoy0z-maps/MagicNotch/releases/latest/download/appcast.xml` |
| 공개 키 (`SUPublicEDKey`) | `Resources/Info.plist`에 있음. 개인 키는 릴리스하는 Mac의 로그인 키체인에만 있음 |
| 확인 주기 | 하루 (`SUScheduledCheckInterval` 86400), 처음부터 켜짐 (`SUEnableAutomaticChecks`) |
| 업데이트 파일 | 릴리스의 `MagicNotch-<버전>.dmg` (공증·스테이플 완료) |

- **목록을 릴리스 파일로 두는 이유:** 릴리스를 올리는 순간 목록도 함께 바뀝니다. 저장소에 커밋하는 방식처럼 DMG보다 목록이 먼저 공개되는 일이 없습니다. 저장소의 `appcast.xml`은 기록용 원본입니다.
- **새 버전 판단:** 목록의 `sparkle:version`(= `CFBundleVersion`)이 지금 앱보다 크면 새 버전입니다.

## 앱 쪽

| 위치 | 내용 |
|---|---|
| `Sources/MagicNotch/App/UpdateController.swift` | Sparkle 시작, 확인, "부드러운 알림" |
| 메뉴 막대 메뉴 | **업데이트 확인…** (새 버전을 찾아 두었으면 **새 버전 0.3.1 설치…**로 바뀜) |
| 설정 → 정보 → 업데이트 | 자동 확인, 자동으로 내려받아 설치, 마지막 확인 시각, 지금 확인 |

- **부드러운 알림:** 메뉴 막대 앱이라, 하루 한 번의 확인에서 새 버전을 찾아도 Sparkle 창을 갑자기 띄우지 않습니다. 노치 옆에 "새 버전 0.3.1"을 잠깐 띄우고 메뉴 항목 제목을 바꿉니다. 사용자가 메뉴를 누르면 그때 창이 뜹니다. 앱을 막 켰을 때처럼 사용자가 이 앱을 보고 있는 때에는 바로 창을 띄웁니다.
- **기본은 묻고 설치:** "자동으로 내려받아 설치"를 켜면 조용히 내려받아 두었다가 앱을 종료할 때 설치합니다.
- **번들:** `build.sh`가 `Sparkle.framework`를 `Contents/Frameworks`에 넣고, 안쪽(Autoupdate, Updater.app)부터 서명합니다. 샌드박스를 쓰지 않으므로 샌드박스용 XPC 서비스는 뺍니다. 앱이 약 2.6MB 커집니다.

## 서명 키

업데이트 파일은 EdDSA 키로 서명합니다. 앱은 `SUPublicEDKey`로 확인하므로, 누군가 GitHub의 파일을 바꿔치기해도 설치되지 않습니다. 업데이트된 앱의 코드 서명(팀 ID)도 지금 앱과 같아야 설치됩니다.

```bash
SPARKLE_BIN=.build/artifacts/sparkle/Sparkle/bin            # swift package resolve 뒤에 생긴다
$SPARKLE_BIN/generate_keys -p                                # 공개 키 보기 (키체인에 키가 있는지 확인)
$SPARKLE_BIN/generate_keys -x ~/Desktop/sparkle-private-key.txt   # 백업용으로 내보내기
$SPARKLE_BIN/generate_keys -f <백업 파일>                      # 다른 Mac에서 가져오기
```

- **개인 키는 로그인 키체인에만 있습니다.** 잃어버리면 이미 설치된 앱에 업데이트를 보낼 수 없습니다. 그때는 새 키를 넣은 버전을 사용자가 직접 한 번 받아야 합니다. 내보낸 파일은 비밀번호 관리자 같은 안전한 곳에 보관하고 바로 지웁니다.
- **절대 커밋하지 않습니다.** 저장소에는 공개 키(`SUPublicEDKey`)만 있습니다.
- 다른 Mac에서 릴리스하려면 그 Mac에 개인 키를 가져와야 합니다.

## 릴리스할 때 (요약)

`./dist.sh`가 공증을 마친 뒤 `scripts/update-appcast.sh`를 불러 다음을 합니다.

1. `MagicNotch-<버전>.dmg`를 개인 키로 서명 (`sign_update`)
2. 저장소의 `appcast.xml` 맨 위에 항목 추가 (같은 빌드 번호면 교체)
3. 릴리스에 올릴 사본 `dist/appcast.xml` 만들기

그다음 `appcast.xml`을 커밋하고, GitHub 릴리스에 `dist/appcast.xml`을 **꼭 함께 올립니다**. 빠뜨리면 목록 주소가 404가 되어 업데이트 확인이 실패합니다. 사용자에게는 직접 확인할 때만 오류가 보입니다.

### 릴리스 노트

업데이트 창의 릴리스 노트는 **사용자 언어로** 보입니다. 버전마다 `docs/release-notes/<버전>/`에 언어별 HTML을 두고 폴더를 줍니다.

```bash
RELEASE_NOTES_DIR=docs/release-notes/1.2.0 ./dist.sh
```

- **파일 이름:** 앱이 지원하는 언어 코드 그대로입니다: `en.html`, `ko.html`, `ja.html`, `zh-Hans.html`, `zh-Hant.html`, `es.html`, `fr.html`, `de.html`, `pt-BR.html`, `ru.html`.
- **내용:** `<h3>제목</h3>`과 `<ul><li>…</li></ul>` 정도의 짧은 HTML입니다. 용어(플러그인 이름, 메뉴 이름)는 앱 번역과 같게 씁니다.
- **고르는 방식:** 언어마다 `<description xml:lang="..">`가 들어가고, Sparkle이 사용자의 언어 설정 순서대로 맞는 것을 고릅니다. `ko-KR`, `fr-CA`, `zh-HK`, `pt-PT`처럼 지역이 붙은 설정도 가까운 언어로 갑니다. 맞는 언어가 없으면(예: 이탈리아어) 영어가 보입니다. 앱의 기본 언어(`CFBundleDevelopmentRegion`)가 `en`이라서이니, 이 값은 바꾸지 마세요.
- **빠진 언어:** `en.html`이 없으면 멈춥니다. 다른 언어가 빠지면 경고만 하고, 그 언어 사용자에게는 영어로 보입니다.
- **예전 방식:** 한 언어만 넣으려면 `RELEASE_NOTES_HTML=<파일>`. 둘 다 없으면 GitHub 릴리스 페이지를 보여 줍니다.
- 1.2.0 때 Sparkle 2.11의 목록 해석기로 언어 14가지를 넣어 시험했습니다.

## 시험하는 법

0.3.0을 만들 때 실제로 시험한 방법입니다. 시험용 스크립트는 커밋하지 않았습니다.

1. 같은 빌드를 두 벌 만들어 버전만 다르게 합니다 (예: 0.3.0/3과 0.3.1/4). 두 벌 모두 `SUFeedURL`을 `http://127.0.0.1:8765/appcast.xml`로 바꾸고 `NSAppTransportSecurity` → `NSAllowsLocalNetworking`을 켠 뒤, 같은 인증서로 다시 서명합니다.
2. 새 버전으로 DMG를 만들고 목록을 만듭니다: `INFO_PLIST=<새 앱의 Info.plist> scripts/update-appcast.sh <dmg> <폴더>/appcast.xml http://127.0.0.1:8765`
3. 그 폴더를 `python3 -m http.server 8765 --bind 127.0.0.1`로 띄웁니다.
4. 옛 버전을 실행해 메뉴 **업데이트 확인…** → **Install Update** → **Install and Relaunch**를 누르고, 다시 실행된 앱의 버전을 확인합니다.
5. 끝나면 `defaults delete app.magicnotch.MagicNotch SULastCheckTime`으로 시험 기록을 지웁니다.

결과: 확인부터 내려받기, 설치, 다시 실행까지 5초 안에 끝났고, 설치된 앱의 서명도 유효했습니다.

## 주의할 점

- **0.1.0·0.2.0 사용자:** Sparkle이 없는 버전이라 0.3.0은 직접 한 번 내려받아야 합니다. 그 뒤로는 자동입니다.
- **같은 서명:** 업데이트도 같은 Developer ID와 번들 ID로 서명해야 합니다. 다르면 Sparkle이 설치를 거부합니다.
- **DMG 창 설정:** DMG에서 앱 확장자 숨기기(`hide_extensions`)를 쓰면 앱 번들에 Finder 정보가 붙어, 업데이트 뒤 `codesign --verify --strict`가 실패합니다. 그래서 쓰지 않습니다.
- **DMG에서 바로 실행:** 응용 프로그램 폴더로 옮기지 않고 DMG 안에서 실행하면 업데이트할 수 없습니다.
- **빌드 번호:** 릴리스마다 `CFBundleVersion`을 반드시 올립니다.
- **시스템 정보 보내기**(`SUEnableSystemProfiling`)는 켜지 않습니다.

## 함께 고려했던 것

- **새 버전 알림만:** GitHub API로 최신 태그만 비교하고 설치는 사용자가 하는 방식입니다. 서명 키 관리가 필요 없지만 "알아서 업데이트"는 되지 않아 고르지 않았습니다.
- **Homebrew Cask:** 원하면 자체 탭(`Yoy0z-maps/homebrew-tap`)으로 추가할 수 있습니다. Cask에 `auto_updates true`를 적으면 업데이트는 Sparkle에 맡깁니다.
