# 로드맵

기능 명세를 구현 단계별로 나눴습니다. ✅ 완료, ◻️ 예정.

## 1단계: 노치 뼈대 + 클립보드 ✅

- ✅ 디스플레이별 `NotchPanel`, 노치 없는 화면은 다이내믹 아일랜드
- ✅ 호버로 펼치기·접기, 피크(복사됨, 충전 시작), 열어 두기 핀
- ✅ 클립보드: 감지, 필터(숨김·임시·제외 앱·비밀 문자열), AES-256-GCM 파일 저장, 키체인 키
- ✅ 검색(본문·앱·태그·OCR), 고정·즐겨찾기·태그, 키보드 탐색, ⌘1–9, 서식 없이 붙여넣기
- ✅ 파일 트레이, 배터리, 설정 창, 로그인 시 실행, `⇧⌘V`

## 2단계: 노치 HUD (대부분 완료)

- ✅ 미디어: Music·Spotify. 곡 정보는 분산 알림으로, 앨범 아트·재생 위치·제어는 AppleScript로(자동화 권한). 홈 탭 미디어 카드, 접힌 노치 양옆 라이브 액티비티(앨범 아트 + 이퀄라이저).
- ✅ 볼륨·밝기 HUD: `CGEventTap`으로 미디어 키를 받아 CoreAudio·DisplayServices로 직접 바꾸고 노치에 막대로 표시. 권한이 없으면 CoreAudio 변화만 보고 따라 표시.
- ✅ 오디오 출력 장치 변경 표시, AirPods 등 블루투스 배터리(`system_profiler`).
- ✅ Wi‑Fi·유선·오프라인(`NWPathMonitor`), VPN(`utun`/`ipsec`/`ppp` 인터페이스 주소).
- ✅ 모양: 검정 / 리퀴드 글래스, 크기: Small · Medium · Max.
- ◻️ 다른 플레이어(브라우저 등): macOS 15.4부터 MediaRemote를 쓸 수 없어 방법을 찾아야 합니다.
- ◻️ 가사: 가사 API 연동 + Metal 셰이더.
- ◻️ 다운로드: `~/Downloads`를 FSEvents로 감시, `.download`/`.crdownload`로 진행 중 판단.
- ◻️ 알림 답장: 다른 앱의 알림을 읽는 공개 API가 없어 범위를 다시 정해야 합니다.

## 매직 (MacMagic 합침) ✅

`~/Development/MacMagic`(mac-magic 스크립트의 Swift 판) 코드를 `Sources/MagicNotch/Magic/`으로 옮겼습니다. 기존 MacMagic 설정(`com.macmagic.macos`)을 처음 실행할 때 가져옵니다. 기능은 기본으로 꺼져 있고 설정에서 켭니다. MacMagic은 더 이상 별도 앱으로 쓰지 않습니다.

옮기면서 고친 것: 마이크를 못 쓰는 상태에서 박수 감지를 껐다 켜면 오디오 탭이 두 번 걸려 앱이 죽던 문제, 앱을 켜자마자 블루투스 권한을 묻던 문제(근접 감지를 켤 때로 미룸), 블루투스 광고 패킷마다 타이머를 새로 만들고 기기 목록을 정렬하던 부담, 설정에서 박수 감지를 켜고 꺼도 바로 반영되지 않던 문제.

- ✅ 이벤트 사운드: 충전기 연결·해제, 배터리 20%/10%/완충, Thunderbolt/USB, 화면·시스템 잠자기, macOS 기본 충전음 끄기
- ✅ 앱 창 배치: 박수 2번(`⌃⌥⌘M`로 켜고 끄기), iPhone 근접(BLE), 메뉴 막대 "지금 앱 배치"
- ✅ 카메라 손 제스처: `gesture_watcher.py`(MediaPipe)를 Vision `VNDetectHumanHandPoseRequest`로 옮김. 양손을 모았다가 벌리면 배치.
- 배치가 시작되면 노치에 표시합니다.

## 3단계: 클립보드 확장

- ◻️ Copy Stack: 여러 개를 모아 두고 순서대로 붙여넣기
- ◻️ 다른 앱에서 가져오기: Maccy·Alfred·Clipy는 각자의 SQLite/Realm 파일을 읽습니다. Raycast는 DB가 암호화되어 있어 가져올 수 있는지 확인이 필요합니다.
- ◻️ 앱 전용 형식(커스텀 UTI) 보존, 이미지 미리보기 확대

## 4단계: Thunderstorm 런처

Spotlight를 대신하는 런처입니다. 명령, 타이머, 이모지, 노트, AI 채팅을 넣습니다. 별도의 `NSPanel`을 화면 가운데 띄우고, 검색 결과를 내는 공급자들을 플러그인 구조로 만듭니다.

## 5단계: 캡처

ScreenCaptureKit으로 스크린샷과 녹화를 하고, 편집기, Vision OCR, 색상 추출을 붙입니다(화면 녹화 권한 필요).

## 6단계: 생산성

할 일·캘린더(EventKit), 포모도로, 창 정렬(AX API), 번역(Translation 프레임워크), 음성 받아쓰기(Speech), 파일 변환

## 7단계: 연동

코딩 에이전트 상태·승인(훅 → 로컬 소켓), MCP 서버, iPhone 동기화(CloudKit), 클라우드 공유, 확장 기능(Droplet)

## 배포

- [x] 앱 아이콘 (`Design/AppIcon`, 노치 + 마법봉 + 무지개 빛)
- [x] Developer ID 서명 + 공증 + DMG (`dist.sh`)
- [x] 첫 공증 DMG (0.1.0, 앱·DMG 모두 공증·스테이플, Gatekeeper 통과)
- [x] GitHub Releases에 올리기 (v0.1.0, 절차는 `docs/RELEASING.md`)
- [x] 설치용 README 10개 언어 + 언어별 스크린샷
- [x] 앱 화면 10개 언어 지역화 (`Resources/*.xcstrings`)
- [x] 꾸민 DMG 창 (배경·아이콘 위치, `dmgbuild`)
- [x] 메뉴 막대 아이콘: 앱 아이콘과 같은 마법봉
- [x] MIT 라이선스
- [x] 자동 업데이트: Sparkle 2 (0.3.0, `docs/AUTO_UPDATE.md`)
- [x] 마우스 감시를 노치 근처로 좁히기 (마우스를 움직일 때 CPU 사용 거의 0)
- [ ] (선택) Homebrew 탭
- [ ] Data Protection 키체인: 프로비저닝 프로파일(keychain-access-groups)을 붙여 이 기기 전용 키체인 쓰기

## 렌더링 개선 (진행하면서)

- 지금은 SwiftUI 스프링 애니메이션으로 모양을 바꿉니다. 끊김이 보이면 모양 자르기를 `CAShapeLayer`로, 프레임 동기화를 `CADisplayLink`로 옮깁니다.
- 노치 콘텐츠 일부에 `NSGlassEffectView`를 쓰고, 가사 효과는 Metal 셰이더로 그립니다.
- 상황별 창 레벨(3 / 0 / -1) 적용: 화면 녹화 중이거나 전체 화면 영상을 볼 때 등
