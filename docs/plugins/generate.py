# Magic Notch 플러그인 안내 문서를 언어별로 만든다.
#   python3 docs/plugins/generate.py
# docs/plugins/<언어>/README.md(플러그인 목록·설치·문제 해결)와 docs/plugins/<언어>/<플러그인 ID>.md를 다시 쓴다.
# 이름·한 줄 소개·스토어 소개·스크린샷 설명은 플러그인 번들(Plugins/Bundles/<이름>/)에서,
# 단축키·설정 이름은 플러그인 문구 카탈로그(Localizable.xcstrings)에서 가져온다. 사용법 같은 문장은 text/<언어>.py에 있다.
import json
import plistlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else HERE.parents[1]
sys.path.insert(0, str(HERE))
from plugindata import LANGS, PLUGINS, README_PATH, RETIRED, text, bundle  # noqa: E402

ON, OFF = True, False

# 단축키 (키, 카탈로그 키 또는 ("text", 이름))
KEYS = {
    "windowsnap": [
        ("⌃⌥←", "왼쪽 절반"), ("⌃⌥→", "오른쪽 절반"), ("⌃⌥↑", "위쪽 절반"), ("⌃⌥↓", "아래쪽 절반"),
        ("⌃⌥U", "왼쪽 위"), ("⌃⌥I", "오른쪽 위"), ("⌃⌥J", "왼쪽 아래"), ("⌃⌥K", "오른쪽 아래"),
        ("⌃⌥D", "왼쪽 3분의 1"), ("⌃⌥F", "가운데 3분의 1"), ("⌃⌥G", "오른쪽 3분의 1"),
        ("⌃⌥E", "왼쪽 3분의 2"), ("⌃⌥R", "가운데 3분의 2"), ("⌃⌥T", "오른쪽 3분의 2"),
        ("⌃⌥↩", "최대화"), ("⌃⌥C", "가운데로"), ("⌃⌥⌫", "원래대로"),
        ("⌃⌥⌘←", "이전 디스플레이"), ("⌃⌥⌘→", "다음 디스플레이"),
    ],
    "capture": [
        ("⌥⇧3", "전체 화면 캡처"), ("⌥⇧4", "영역 캡처"), ("⌥⇧5", "창 캡처"), ("⌥⇧6", "스크롤 캡처"),
        ("⌥⇧7", "화면 녹화"), ("⌥⇧8", "글자 인식 (OCR)"), ("⌥⇧9", "색상 추출"),
    ],
    "menubartidy": [(None, "숨긴 아이콘 보이기·숨기기")],
    "compress": [(None, "압축 창 열기")],
    "memo": [("⌃⌥N", "메모 열기")],
    "keepawake": [(None, "잠자기 방지 켜기·끄기")],
    "stopwatch": [(None, "스톱워치·타이머 열기"), (None, "포모도로 시작·일시정지")],
    "systemmonitor": [(None, "시스템 모니터 열기")],
    "battery": [(None, "배터리 상태 열기")],
    "convert": [(None, "파일 변환 창 열기")],
    "keyclean": [(None, "키보드 청소 시작")],
    "workspace": [(None, "지금 작업 공간 열기"), ("⌃⌥⌘M", ("text", "clap_toggle"))],
}

# 설정 → 단축키에서 바꾸는 플러그인 (1.3부터 단축키가 있는 플러그인 모두 앱에 맡긴다). 키가 None이면 처음에는 없음
APP_MANAGED_KEYS = set(KEYS)

# 소수 1.5를 쓸 때 쉼표를 쓰는 언어
DECIMAL_COMMA = {"es", "fr", "de", "pt-BR", "ru"}

# 설정 (이름, 기본값). 이름은 카탈로그 키, (구역, 키) 또는 ("text", 이름). 기본값은 켬/끔, ("cat", 키), ("lit", 글자), ("text", 이름), ("fmt", 키, 값)
SETTINGS = {
    "windowsnap": [("키보드 단축키로 창 정렬", ON), ("창을 화면 가장자리로 끌어 정렬", ON)],
    "menubartidy": [("자동으로 다시 숨기기", ("fmt", "%lld초 뒤", 10))],
    "capture": [
        ("키보드 단축키 사용", ON),
        (("캡처한 뒤", "클립보드에 복사"), ON),
        (("캡처한 뒤", "저장 폴더에 자동으로 저장"), ON),
        (("캡처한 뒤", ("text", "save_folder")), ("text", "desktop")),
        (("캡처한 뒤", "빠른 미리보기 띄우기"), ON),
        (("캡처한 뒤", "캡처하자마자 편집기 열기"), OFF),
        (("캡처한 뒤", "셔터 소리"), ON),
        (("캡처한 뒤", "이미지 형식"), ("lit", "PNG")),
        (("캡처한 뒤", "창 캡처에 그림자 넣기"), ON),
        (("화면 녹화", "형식"), ("lit", "MP4")),
        (("화면 녹화", "초당 프레임"), ("lit", "30")),
        (("화면 녹화", "시스템 소리 녹음"), ON),
        (("화면 녹화", "마이크 녹음"), OFF),
        (("화면 녹화", "웹캠 함께 녹화"), OFF),
        (("화면 녹화", "마우스 포인터 보이기"), ON),
        (("화면 녹화", "클릭 표시"), ON),
        (("화면 녹화", "키 입력 표시"), OFF),
        (("화면 녹화", "시작 전 3초 카운트다운"), ON),
    ],
    "compress": [
        (("압축하기", "파일 이름 인코딩"), ("cat", "UTF-8 (권장)")),
        (("압축하기", "Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일)"), ON),
        (("압축하기", "한글 자모 합치기 (NFC)"), ON),
        (("압축하기", "Windows에서 못 쓰는 글자 바꾸기 (: ? * 등)"), ON),
        (("압축하기", "사진·동영상처럼 이미 압축된 파일은 그대로 담기"), ON),
        (("압축 풀기", "이름 인코딩"), ("cat", "자동으로 알아내기")),
        (("압축 풀기", "Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일)"), ON),
        (("압축 풀기", "다 풀면 압축 파일을 휴지통으로"), OFF),
        (("저장 위치", "만든 파일 두기"), ("cat", "원래 파일 옆")),
        (("저장 위치", "끝나면 Finder에서 보기"), ON),
    ],
    "memo": [("단축키로 메모 열기", ON), ("저장하면 노치 닫기", OFF), ("받아쓰기 버튼 보이기", ON),
             ("받아쓰기 언어", ("cat", "Mac 언어 설정 따르기"))],
    "keepawake": [
        ("노치 버튼으로 켤 때", ("cat", "끌 때까지")),
        ("화면은 꺼져도 됨", OFF),
        ("앱 조건 사용", ON),
        ("앱 조건은 전원에 연결돼 있을 때만", OFF),
        ("배터리가 이만큼 남으면 끄기", ("lit", "10%")),
        ("접힌 노치 옆에 표시", ("cat", "켜져 있으면 항상")),
    ],
    "stopwatch": [
        ("집중", ("fmt", "%lld분", 25)),
        ("짧은 휴식", ("fmt", "%lld분", 5)),
        ("긴 휴식", ("fmt", "%lld분", 15)),
        ("긴 휴식 전 집중 횟수", ("lit", "4")),
        ("집중이 끝나면 휴식 바로 시작", ON),
        ("휴식이 끝나면 집중 바로 시작", OFF),
        ("끝나면 소리 내기", ON),
        ("흐르는 동안 접힌 노치 옆에 시간 표시", ON),
    ],
    "systemmonitor": [
        ("재는 간격", ("cat", "1초")),
        ("CPU를 많이 쓰는 앱 보이기", ON),
        ("접힌 노치 옆에 표시", ("cat", "표시 안 함")),
    ],
    "buddy": [
        ("캐릭터", ("cat", "마법봉")),
        ("보일 곳", ("cat", "마법봉 대신")),
        ("이펙트에 색 입히기", ON),
        ("사용량 숫자 함께 보이기", OFF),
    ],
    "battery": [
        ("충전 목표 알림", ("lit", "80%")),
        ("배터리 부족 알림", ("lit", "20%")),
        ("온도 알림", ("lit", "40 °C")),
        ("알림 소리", ON),
        ("접힌 노치 옆에 표시", ("cat", "충전 중일 때")),
    ],
    "convert": [
        (("사진", "JPG 품질"), ("fmt", "보통 (%lld%%)", 85)),
        (("사진", "크기"), ("cat", "원본 크기")),
        (("사진", "위치 정보(GPS) 빼기"), ON),
        (("동영상", "MP4 해상도"), ("cat", "원본")),
        (("동영상", "GIF 초당 프레임"), ("lit", "12 fps")),
        (("동영상", "GIF 가로 크기"), ("lit", "640 px")),
        (("저장", "저장할 곳"), ("cat", "원본과 같은 폴더")),
        (("저장", "끝나면 파일 트레이에 담기"), ON),
        (("저장", "끝나면 Finder에서 보기"), OFF),
    ],
    "keyclean": [
        ("자동으로 끝내기", ("cat", "직접 끝낼 때까지")),
        ("끝내기 버튼을 누르고 있는 시간", ("fmt", "%@초", 1.5)),
    ],
    "workspace": [
        (("트리거 설정", "박수 두 번으로 작업 공간 열기"), ON),
        (("트리거 설정", "카메라: 양손을 모았다가 벌리면 작업 공간 열기"), OFF),
    ],
    "proximity": [
        (("가까이 오면", "감지 거리"), ("cat", "같은 방")),
        (("가까이 오면", "잠든 화면 깨우기"), ON),
        (("가까이 오면", "작업 공간 열기"), ON),
    ],
    "eventsounds": [
        (("전원", "충전기 연결"), ON),
        (("전원", "충전기 해제"), ON),
        (("배터리", "배터리 20% 미만"), ON),
        (("배터리", "배터리 10% 미만"), ON),
        (("배터리", "배터리 100% 완충"), ON),
        ("Thunderbolt 기기 연결", ON),
        ("Thunderbolt 기기 해제", ON),
        (("디스플레이", "화면 켜짐"), ON),
        (("디스플레이", "화면 슬립"), ON),
        (("디스플레이", "시스템 슬립"), ON),
        ("macOS 기본 충전음 끄기 (이 앱 소리만 재생)", OFF),
    ],
}


COLON = {"ja": "：", "zh-Hans": "：", "zh-Hant": "："}

# 설정 이름을 문장 안에서 인용할 때 쓰는 따옴표
QUOTES = {"ja": ("「", "」"), "zh-Hant": ("「", "」"), "fr": ("« ", " »"), "ru": ("«", "»"), "de": ("„", "“")}

# 언어별 스크린샷(extra_shots)이 대신하는 스토어 이미지. 스토어 이미지는 영어 화면이라 같은 장면이면 언어별 것을 보여 준다.
# 설정 창 사이드바에 플러그인 이름 대신 보이는 이름 (Localizable.xcstrings 키)
PANE_TITLE = {"menubartidy": "메뉴 막대"}

REPLACED_SHOTS = {"capture": ("1-editor.jpg",)}


def langbar(code, filename):
    parts = []
    for other, name in LANGS:
        parts.append(f"<b>{name}</b>" if other == code else f'<a href="../{other}/{filename}">{name}</a>')
    return '<p align="center">' + " · ".join(parts) + "</p>"


def readme_link(code):
    # docs/plugins/<언어>/ 에서 그 언어의 README까지
    return "../../../" + README_PATH[code]


def figure(src, caption):
    return f'<p align="center">\n  <img src="{src}" alt="{caption}"><br>\n  <sub>{caption}</sub>\n</p>'


def build_plugin(code, pid):
    t, p, b = text(ROOT, code), text(ROOT, code)["plugins"][pid], bundle(ROOT, pid)
    name = b.name(code)

    def cat(key):
        return b.string(key, code) if not isinstance(key, tuple) else t["ui"][key[1]]

    def label(item):
        if isinstance(item, tuple) and len(item) == 2 and not (item[0] == "text"):
            return f"{cat(item[0])} › {cat(item[1])}"
        return cat(item)

    def default(value):
        if value is True: return t["ui"]["on"]
        if value is False: return t["ui"]["off"]
        kind = value[0]
        if kind == "cat": return b.string(value[1], code)
        if kind == "lit": return value[1]
        if kind == "text": return t["ui"][value[1]]
        if kind == "fmt":
            number = str(value[2]).replace(".", "," if code in DECIMAL_COMMA else ".")
            return b.string(value[1], code).replace("%lld", number).replace("%@", number).replace("%%", "%")
        raise ValueError(value)

    ui = t["ui"]
    open_q, close_q = QUOTES.get(code, ("“", "”"))
    chime = open_q + b.string("macOS 기본 충전음 끄기 (이 앱 소리만 재생)", code) + close_q if pid == "eventsounds" else ""
    p = {k: ([x.replace("{chime}", chime) for x in v] if isinstance(v, list) and k != "extra_shots" else
             v.replace("{chime}", chime) if isinstance(v, str) else v) for k, v in p.items()}
    lines = [langbar(code, f"{pid}.md"), "", f"# {name}", "", f"**{p['one']}**", "",
             "> " + ui["install_line"].format(name=name), "", b.description(code), ""]
    lines += [f"## {ui['h_shots']}", ""]
    for src, caption in p.get("extra_shots", []):
        lines += [figure(src.format(code=code), caption), ""]
    for file, caption in b.screenshots(code):
        if file in REPLACED_SHOTS.get(pid, ()):
            continue
        lines += [figure(f"../../../Plugins/Bundles/{b.folder}/Store/{file}", caption), ""]
    lines += [f"## {ui['h_how']}", ""] + [f"{i}. {s}" for i, s in enumerate(p["steps"], 1)] + [""]
    if pid in KEYS:
        lines += [f"## {ui['h_keys']}", "", f"| {ui['th_key']} | {ui['th_action']} |", "|---|---|"]
        lines += [f"| {f'`{k}`' if k else '`—`'} | {cat(a)} |" for k, a in KEYS[pid]] + [""]
        # 앱이 관리하는 단축키 (설정 → 단축키에서 바꾼다). 처음에는 없는 단축키가 있으면 그 뜻도 알린다
        if pid in APP_MANAGED_KEYS:
            lines += [ui["keys_set"] if any(k is None for k, _ in KEYS[pid]) else ui["keys_change"], ""]
        if p.get("keys_note"): lines += [p["keys_note"], ""]
    # 설정 창 사이드바의 이름 (플러그인 이름과 다를 때)
    pane = b.string(PANE_TITLE[pid], code) if pid in PANE_TITLE else name
    lines += [f"## {ui['h_settings']}", "", ui["settings_intro"].format(name=pane), "",
              f"| {ui['th_setting']} | {ui['th_default']} |", "|---|---|"]
    lines += [f"| {label(n)} | {default(v)} |" for n, v in SETTINGS[pid]] + [""]
    lines += [f"## {ui['h_perms']}", "", p["perms"], ""]
    lines += [f"## {ui['h_notes']}", ""] + [f"- {n}" for n in p["notes"]] + [""]
    others = [f"[{bundle(ROOT, o).name(code)}]({o}.md)" for o in PLUGINS if o != pid]
    lines += ["---", "", ui["others"] + COLON.get(code, ": ") + " · ".join(others), "",
              f"[{ui['all_plugins']}](README.md) · [{ui['back']}]({readme_link(code)})", ""]
    return "\n".join(lines)


def build_retired(code, pid):
    """나뉜 플러그인의 예전 안내 문서 자리: 어디로 옮겨 갔는지 알린다"""
    t, b = text(ROOT, code), bundle(ROOT, pid)
    ui, mg = t["ui"], t["magic"]
    lines = [langbar(code, f"{pid}.md"), "", f"# {b.name(code)}", "", f"**{mg['note']}**", "",
             f"| {mg['th_old']} | {mg['th_new']} |", "|---|---|"]
    for old, new in RETIRED[pid][1]:
        lines.append(f"| {b.string(old, code)} | [{bundle(ROOT, new).name(code)}]({new}.md) |")
    lines += ["", mg["auto"], "", "---", "",
              f"[{ui['all_plugins']}](README.md) · [{ui['back']}]({readme_link(code)})", ""]
    return "\n".join(lines)


def build_index(code):
    t = text(ROOT, code)
    ui, idx = t["ui"], t["index"]
    lines = [langbar(code, "README.md"), "", f"# {idx['title']}", "", idx["intro"], "",
             f"| {ui['th_plugin']} | {ui['th_what']} |", "|---|---|"]
    for pid in PLUGINS:
        lines.append(f"| [{bundle(ROOT, pid).name(code)}]({pid}.md) | {t['plugins'][pid]['one']} |")
    lines += ["", f"## {idx['h_install']}", ""] + [f"{i}. {s}" for i, s in enumerate(idx["install"], 1)]
    lines += ["", idx["manage"], "", f"## {idx['h_updates']}", "", idx["updates"], ""]
    lines += [f"## {idx['h_trouble']}", ""] + [f"- {s}" for s in idx["trouble"]]
    lines += ["", "---", "", f"[{ui['back']}]({readme_link(code)})", ""]
    return "\n".join(lines)


if __name__ == "__main__":
    for code, _ in LANGS:
        folder = ROOT / "docs/plugins" / code
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "README.md").write_text(build_index(code))
        for pid in PLUGINS:
            (folder / f"{pid}.md").write_text(build_plugin(code, pid))
        for pid in RETIRED:
            (folder / f"{pid}.md").write_text(build_retired(code, pid))
        print("wrote docs/plugins/" + code)
