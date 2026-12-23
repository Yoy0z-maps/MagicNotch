<p align="center"><a href="../en/battery.md">English</a> · <b>한국어</b> · <a href="../ja/battery.md">日本語</a> · <a href="../zh-Hans/battery.md">简体中文</a> · <a href="../zh-Hant/battery.md">繁體中文</a> · <a href="../es/battery.md">Español</a> · <a href="../fr/battery.md">Français</a> · <a href="../de/battery.md">Deutsch</a> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# 배터리

**배터리 상태를 자세히 보고, 정한 충전량에 닿으면 알려 줍니다.**

> 메뉴 막대 아이콘을 오른쪽 클릭 → **플러그인 스토어…** → **배터리** → **확장 프로그램 설치**로 설치합니다.

배터리 상태를 자세히 보고, 정한 충전량에 닿으면 알려 줍니다.

- **자세한 상태:** 남은 시간, 충전기와 시스템 전력, 온도, 충전 횟수, 최대 용량
- **충전 알림:** 정한 충전량(기본 80%)에 닿으면 노치에 알리고 소리를 냅니다. 배터리가 낮거나 뜨거울 때도 알립니다
- **macOS 충전 한도:** macOS에 정해 둔 충전 한도를 보여 주고, 바꾸는 설정 화면을 바로 엽니다
- **접힌 노치 옆 표시:** 충전 중일 때나 늘 배터리 잔량을 띄울 수 있습니다
- 이 플러그인은 충전을 직접 멈추거나 바꾸지 않습니다. 충전 한도는 macOS 설정에서 정합니다
- 권한이 필요 없습니다
- Magic Notch 1.3.0 이상이 필요합니다

## 스크린샷

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="충전 상태와 배터리 정보를 자세히"><br>
  <sub>충전 상태와 배터리 정보를 자세히</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="충전 알림과 macOS 충전 한도"><br>
  <sub>충전 알림과 macOS 충전 한도</sub>
</p>

## 사용법

1. 노치를 펼치고 위쪽 막대의 배터리 버튼을 누릅니다. 남은 시간, 충전기와 시스템 전력, 온도, 충전 횟수, 최대 용량이 보입니다.
2. 충전 목표(기본 80%)에 닿으면 노치가 알리고 소리를 냅니다. 그때 충전기를 빼면 됩니다.
3. 배터리가 정한 값(기본 20%) 아래로 내려가거나 온도가 정한 값(기본 40 °C)을 넘어도 알립니다.

## 설정

**설정 → 배터리**에서 바꿉니다. 아래는 기본값입니다.

| 설정 | 기본값 |
|---|---|
| 충전 목표 알림 | 80% |
| 배터리 부족 알림 | 20% |
| 온도 알림 | 40 °C |
| 알림 소리 | 켬 |
| 접힌 노치 옆에 표시 | 충전 중일 때 |

## 권한

필요 없습니다.

## 알아 두면 좋은 점

- 이 플러그인은 충전을 직접 멈추거나 바꾸지 않습니다. macOS 26.4부터 **시스템 설정 → 배터리 → 충전 옆 ⓘ**에서 충전 한도를 80~100%로 정할 수 있고, 플러그인은 그 한도를 읽어 보여 줍니다. **충전 한도 바꾸기…**를 누르면 그 설정이 열립니다.
- 충전 한도에 닿아 충전이 멈춘 동안에는 “85%에서 충전 멈춤”처럼 보입니다.
- **접힌 노치 옆에 표시**는 기본으로 충전 중일 때만 배터리 잔량을 보여 줍니다. 늘 보이게 하거나 끌 수 있습니다.
- 배터리 정보는 이 Mac에서 읽기만 하고, 저장하거나 보내지 않습니다.

---

다른 플러그인: [창 정렬](windowsnap.md) · [메뉴 막대 정리](menubartidy.md) · [캡처](capture.md) · [압축](compress.md) · [메모](memo.md) · [잠자기 방지](keepawake.md) · [스톱워치](stopwatch.md) · [시스템 모니터](systemmonitor.md) · [파일 변환](convert.md) · [키보드 청소](keyclean.md) · [작업 공간](workspace.md) · [iPhone 근접 감지](proximity.md) · [이벤트 사운드](eventsounds.md)

[플러그인 전체 안내](README.md) · [Magic Notch README](../../../docs/i18n/README.ko.md)
