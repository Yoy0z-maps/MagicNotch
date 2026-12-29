# 플러그인 안내 문서와 README가 함께 쓰는 자료: 언어 목록, 플러그인 순서, 번들 문구, 언어별 문장
import json
import plistlib
import runpy
from functools import cache
from pathlib import Path

LANGS = [("en", "English"), ("ko", "한국어"), ("ja", "日本語"), ("zh-Hans", "简体中文"), ("zh-Hant", "繁體中文"),
         ("es", "Español"), ("fr", "Français"), ("de", "Deutsch"), ("pt-BR", "Português"), ("ru", "Русский")]
README_PATH = {code: ("README.md" if code == "en" else f"docs/i18n/README.{code}.md") for code, _ in LANGS}
# 플러그인 ID → 번들 폴더 (스토어 목록과 같은 순서)
PLUGINS = {"windowsnap": "WindowSnap", "menubartidy": "MenuBarTidy", "capture": "Capture", "compress": "Compress",
           "memo": "Memo", "keepawake": "KeepAwake", "stopwatch": "Stopwatch", "systemmonitor": "SystemMonitor",
           "buddy": "Buddy",
           "battery": "Battery", "convert": "Convert", "keyclean": "KeyClean", "workspace": "Workspace",
           "proximity": "Proximity", "eventsounds": "EventSounds"}
# 1.3에서 나뉘어 스토어에서 빠진 플러그인 → 대신하는 플러그인 (예전 안내 문서 자리에 옮겨 간 곳을 알린다)
RETIRED = {"magic": ("Magic", [("앱 배치", "workspace"), ("근접 감지", "proximity"), ("사운드", "eventsounds")])}


@cache
def text(root, code):
    """docs/plugins/text/<언어>.py 의 ui, index, plugins"""
    data = runpy.run_path(str(Path(root) / "docs/plugins/text" / f"{code}.py"))
    assert set(data["plugins"]) == set(PLUGINS), (code, set(data["plugins"]) ^ set(PLUGINS))
    return {"ui": data["UI"], "index": data["INDEX"], "plugins": data["plugins"], "magic": data["MAGIC"]}


class Bundle:
    def __init__(self, root, pid):
        self.folder = PLUGINS[pid] if pid in PLUGINS else RETIRED[pid][0]
        base = Path(root) / "Plugins/Bundles" / self.folder
        self.info = plistlib.loads((base / "Info.plist").read_bytes())
        assert self.info["MNPluginID"] == pid
        self.infostrings = json.loads((base / "InfoPlist.xcstrings").read_text())["strings"]
        self.strings = json.loads((base / "Localizable.xcstrings").read_text())["strings"]
        store = base / "Store/store.json"
        self.store = json.loads(store.read_text()) if store.exists() else {}

    @staticmethod
    def _pick(localizations, code, key):
        unit = localizations.get(code, {}).get("stringUnit")
        if unit is None:
            raise KeyError(f"번역 없음: {key!r} ({code})")
        return unit["value"]

    def name(self, code):
        return self._pick(self.infostrings["CFBundleDisplayName"]["localizations"], code, "CFBundleDisplayName")

    def summary(self, code):
        return self._pick(self.infostrings["MNPluginSummary"]["localizations"], code, "MNPluginSummary")

    def string(self, key, code):
        """플러그인 화면 문구 (한국어 원문 키). 원문 언어는 키 그대로."""
        if key not in self.strings:
            raise KeyError(f"{self.folder} 카탈로그에 없는 키: {key!r}")
        if code == "ko":
            return self.strings[key].get("localizations", {}).get("ko", {}).get("stringUnit", {}).get("value", key)
        return self._pick(self.strings[key].get("localizations", {}), code, key)

    def description(self, code):
        return self.store["description"][code]

    def screenshots(self, code):
        return [(s["file"], s["caption"][code]) for s in self.store.get("screenshots", [])]


@cache
def bundle(root, pid):
    return Bundle(root, pid)
