<p align="center"><a href="../en/compress.md">English</a> · <b>한국어</b> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# 압축

**Windows에서도 이름이 깨지지 않는 zip을 만들고, Windows에서 만든 zip도 깨지지 않게 풉니다.**

> 메뉴 막대 아이콘을 오른쪽 클릭 → **플러그인 스토어…** → **압축** → **확장 프로그램 설치**로 설치합니다.

Mac에서 만든 zip이 Windows에서 깨지거나, Windows에서 받은 zip의 이름이 Mac에서 깨지는 문제를 해결합니다.

- **Windows 호환 압축:** 이름을 UTF-8로 쓰고 한글 자모를 합치며(NFC), Windows에서 쓸 수 없는 글자를 바꿉니다. .DS_Store, __MACOSX, ._파일은 넣지 않습니다
- **깨지지 않는 압축 풀기:** Windows에서 만든 한국어·일본어·중국어 이름의 zip을 인코딩을 알아내 제대로 풉니다
- **이미 깨진 이름 고치기:** 압축 해제 유틸리티가 "∫∏∞Ìº≠"처럼 풀어 놓은 이름을 "보고서"로 되돌립니다
- **여러 형식:** 7z, rar, tar, gz, bz2, xz, iso, cab, lzh도 풀고, 암호 걸린 zip도 풉니다
- 압축 창에 끌어다 놓거나, 파일 트레이에서 오른쪽 클릭하거나, Finder에서 **다음으로 열기 → Magic Notch**를 고르세요
- 권한이 필요 없습니다

## 스크린샷

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="끌어다 놓으면 압축하거나 풉니다"><br>
  <sub>끌어다 놓으면 압축하거나 풉니다</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Windows에서 온 zip의 깨진 이름을 원래대로"><br>
  <sub>Windows에서 온 zip의 깨진 이름을 원래대로</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="인코딩·Mac 전용 파일·저장 위치 설정"><br>
  <sub>인코딩·Mac 전용 파일·저장 위치 설정</sub>
</p>

## 사용법

1. 메뉴 막대 아이콘을 오른쪽 클릭 → **압축** → **압축 창 열기**를 누릅니다.
2. 파일이나 폴더를 **압축하기**에 놓으면 Windows 호환 zip을, **압축 풀기**에 놓으면 압축을 풉니다. 이름이 깨진 파일은 **깨진 이름 고치기**에 놓으세요.
3. 파일 트레이의 파일을 오른쪽 클릭하거나, Finder에서 압축 파일을 오른쪽 클릭 → **다음으로 열기** → **Magic Notch**를 골라도 됩니다.

## 단축키

| 단축키 | 동작 |
|---|---|
| `—` | 압축 창 열기 |

`—`는 처음에는 단축키가 없다는 뜻입니다. **설정 → 단축키**에서 정하거나 바꾸거나 끌 수 있고, macOS 단축키와 겹치면 그곳에서 알려 줍니다.

## 설정

**설정 → 압축**에서 바꿉니다. 아래는 기본값입니다.

| 설정 | 기본값 |
|---|---|
| 압축하기 › 파일 이름 인코딩 | UTF-8 (권장) |
| 압축하기 › Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일) | 켬 |
| 압축하기 › 한글 자모 합치기 (NFC) | 켬 |
| 압축하기 › Windows에서 못 쓰는 글자 바꾸기 (: ? * 등) | 켬 |
| 압축하기 › 사진·동영상처럼 이미 압축된 파일은 그대로 담기 | 켬 |
| 압축 풀기 › 이름 인코딩 | 자동으로 알아내기 |
| 압축 풀기 › Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일) | 켬 |
| 압축 풀기 › 다 풀면 압축 파일을 휴지통으로 | 끔 |
| 저장 위치 › 만든 파일 두기 | 원래 파일 옆 |
| 저장 위치 › 끝나면 Finder에서 보기 | 켬 |

## 권한

필요 없습니다.

## 알아 두면 좋은 점

- 이름이 깨지는 이유: Windows의 많은 압축 프로그램은 파일 이름을 그 나라 코드 페이지(한국어 CP949, 일본어 Shift_JIS, 중국어 GBK·Big5)로 쓰면서 그 사실을 적지 않고, macOS는 이를 다른 인코딩으로 읽습니다. 압축 플러그인은 Mac의 언어 설정을 참고해 이름 자체에서 인코딩을 알아냅니다. 잘못 고르면 압축 창에서 인코딩을 직접 고르세요.
- Mac에서 Windows로: 이름을 UTF-8로 쓰고 한글 자모를 합치며(NFC), Windows에서 쓸 수 없는 글자(`\ / : * ? " < > |`)는 바꾸고, Mac 전용 파일은 넣지 않습니다. 받는 사람이 다른 언어의 예전 Windows를 쓴다면 설정에서 그 인코딩을 고르세요.
- 압축 해제 유틸리티가 “∫∏∞Ìº≠”처럼 깨뜨린 이름을 원래 이름(“보고서”)으로 되돌립니다. 폴더 안의 파일과 폴더도 함께 고칩니다.
- 암호가 걸린 zip은 암호를 묻습니다. 압축 파일 맨 위에 항목이 하나면 그대로 풀고, 여럿이면 압축 파일 이름의 폴더에 풉니다.
- 7z·RAR이나 암호 걸린 zip을 만드는 기능은 아직 없습니다. 이 형식은 풀기만 됩니다.

---

다른 플러그인: [창 정렬](windowsnap.md) · [메뉴 막대 정리](menubartidy.md) · [캡처](capture.md) · [메모](memo.md) · [잠자기 방지](keepawake.md) · [스톱워치](stopwatch.md) · [시스템 모니터](systemmonitor.md) · [메뉴 막대 친구](buddy.md) · [배터리](battery.md) · [파일 변환](convert.md) · [키보드 청소](keyclean.md) · [작업 공간](workspace.md) · [iPhone 근접 감지](proximity.md) · [이벤트 사운드](eventsounds.md)

[플러그인 전체 안내](README.md) · [Magic Notch README](../../../docs/i18n/README.ko.md)
