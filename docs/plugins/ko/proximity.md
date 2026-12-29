<p align="center"><a href="../en/proximity.md">English</a> · <b>한국어</b> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone 근접 감지

**등록한 iPhone이 가까이 오면 잠든 화면을 깨우고, 작업 공간을 엽니다.**

> 메뉴 막대 아이콘을 오른쪽 클릭 → **플러그인 스토어…** → **iPhone 근접 감지** → **확장 프로그램 설치**로 설치합니다.

자리에 돌아오면 Mac이 먼저 알아봅니다.

- **iPhone 등록:** 설정에서 주변 기기를 찾아 내 iPhone을 고릅니다
- **화면 깨우기:** 등록한 iPhone이 가까이 오면 잠든 화면을 깨웁니다
- **작업 공간 열기:** 작업 공간 플러그인이 있으면 정해 둔 앱을 엽니다. 화면이 잠겨 있으면 잠금을 푼 뒤에 엽니다
- **감지 거리:** 책상 위·같은 방·문 근처 중에서 고릅니다
- 켤 때 이미 옆에 있던 iPhone에는 반응하지 않고, 한 번 실행한 뒤 10분은 쉽니다
- 블루투스 신호 세기만 듣고, 기기 정보나 위치를 저장하거나 보내지 않습니다
- 블루투스 권한을 묻습니다

## 스크린샷

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="iPhone을 들고 돌아오면 화면이 먼저 켜집니다"><br>
  <sub>iPhone을 들고 돌아오면 화면이 먼저 켜집니다</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="내 iPhone을 등록하고 감지 거리를 고릅니다"><br>
  <sub>내 iPhone을 등록하고 감지 거리를 고릅니다</sub>
</p>

## 사용법

1. **설정 → iPhone 근접 감지**의 **주변 기기 스캔**에서 **스캔 시작**을 누릅니다. 처음에 macOS가 **블루투스** 권한을 묻습니다.
2. iPhone을 Mac 옆에 두고 목록에서 고른 뒤 **등록**을 누릅니다. 이름 없는 기기가 여럿이면 신호가 가장 센(숫자가 0에 가까운) 것을 고르세요.
3. **가까이 오면**에서 **감지 거리**를 고르고, 할 일(**잠든 화면 깨우기**, **작업 공간 열기**)을 켜거나 끕니다.

## 설정

**설정 → iPhone 근접 감지**에서 바꿉니다. 아래는 기본값입니다.

| 설정 | 기본값 |
|---|---|
| 가까이 오면 › 감지 거리 | 같은 방 |
| 가까이 오면 › 잠든 화면 깨우기 | 켬 |
| 가까이 오면 › 작업 공간 열기 | 켬 |

## 권한

**블루투스**만 씁니다. 주변 기기의 신호 세기를 듣기 위해서입니다.

## 알아 두면 좋은 점

- 감지를 켤 때 이미 옆에 있던 iPhone은 '가까이 왔다'로 보지 않습니다. 자리를 떴다가(약 1분 동안 신호가 약해지면) 돌아올 때 동작합니다.
- 한 번 동작한 뒤 10분 동안은 다시 동작하지 않습니다. 신호가 오락가락해도 화면이 계속 켜지거나 앱이 다시 열리지 않습니다.
- 화면이 잠겨 있으면 화면만 깨우고, 잠금을 푼 뒤(3분 안) 작업 공간을 엽니다.
- **작업 공간 열기**는 [작업 공간](workspace.md) 플러그인이 있어야 합니다. 없으면 화면만 깨웁니다.
- iPhone은 블루투스 주소를 가끔 바꿉니다. 이름을 따로 정해 둔 iPhone은 이름으로 다시 찾지만, 계속 '아직 보지 못했습니다'로 나오면 다시 등록하세요.
- 신호 세기만 듣고, 기기 정보나 위치를 저장하거나 보내지 않습니다. 예전 매직 플러그인에서 등록한 iPhone은 그대로 이어집니다.

---

다른 플러그인: [창 정렬](windowsnap.md) · [메뉴 막대 정리](menubartidy.md) · [캡처](capture.md) · [압축](compress.md) · [메모](memo.md) · [잠자기 방지](keepawake.md) · [스톱워치](stopwatch.md) · [시스템 모니터](systemmonitor.md) · [메뉴 막대 친구](buddy.md) · [배터리](battery.md) · [파일 변환](convert.md) · [키보드 청소](keyclean.md) · [작업 공간](workspace.md) · [이벤트 사운드](eventsounds.md)

[플러그인 전체 안내](README.md) · [Magic Notch README](../../../docs/i18n/README.ko.md)
