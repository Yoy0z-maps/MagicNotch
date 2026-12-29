# Magic Notch 설치용 README를 언어별로 만든다.
#   python3 docs/i18n/generate.py
# README.md(영어)와 docs/i18n/README.<언어>.md를 모두 다시 쓴다. 내용을 바꿀 때는 이 파일의 문장을 고친다.
import sys
from pathlib import Path
from urllib.parse import quote

ROOT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2]
# 플러그인 이름·한 줄 소개는 플러그인 안내 문서(docs/plugins)와 같은 자료에서 가져온다
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "plugins"))
from plugindata import PLUGINS as PLUGIN_IDS, bundle as plugin_bundle, text as plugin_text  # noqa: E402
REPO = "https://github.com/Yoy0z-maps/MagicNotch"
DL = f"{REPO}/releases/latest/download/MagicNotch.dmg"
REL = f"{REPO}/releases/latest"

LANGS = [  # (코드, 이름, 파일 경로)
    ("en", "English", "README.md"),
    ("ko", "한국어", "docs/i18n/README.ko.md"),
    ("ja", "日本語", "docs/i18n/README.ja.md"),
    ("zh-Hans", "简体中文", "docs/i18n/README.zh-Hans.md"),
    ("zh-Hant", "繁體中文", "docs/i18n/README.zh-Hant.md"),
    ("es", "Español", "docs/i18n/README.es.md"),
    ("fr", "Français", "docs/i18n/README.fr.md"),
    ("de", "Deutsch", "docs/i18n/README.de.md"),
    ("pt-BR", "Português (Brasil)", "docs/i18n/README.pt-BR.md"),
    ("ru", "Русский", "docs/i18n/README.ru.md"),
]

KEYS = ["`⇧⌘V`", "`↑` `↓`", "`↩`", "`⇧↩`", "`⌘1` – `⌘9`", "`esc`"]

T = {}

T["en"] = dict(
    tagline="Turn your MacBook's notch into a workspace: what's playing, clipboard history, a file tray and system HUDs, right where you already look.",
    download="Download",
    req_line="macOS 26 Tahoe or later · Apple silicon · Notarized by Apple",
    cap_home="Home: now playing, status and recent copies",
    h_features="Features",
    features=[
        ("Now playing", "Album art, progress and playback controls for anything in macOS Now Playing: Music, Spotify, browsers (YouTube and more) and other apps. While something plays, the collapsed notch shows the artwork and a live equalizer."),
        ("Clipboard history", "Search everything you copy, including text inside images (OCR). Pin, favorite and tag items, then paste with ↩ or ⌘1–⌘9. Screenshots you take with ⌘⇧3 or ⌘⇧4 can be added too."),
        ("Private by default", "History is encrypted on your Mac. Passwords, concealed items, API keys and private keys are never saved."),
        ("File tray", "Drop files on the notch to keep them close, then drag them into any app."),
        ("System HUDs", "Volume and brightness appear in the notch instead of the large system overlay. AirPods battery, output device changes, Wi‑Fi and VPN show up briefly beside it."),
        ("Your look", "Black to match the hardware notch, or Liquid Glass. Choose Small, Medium or Max, with a music-only home at the Small size. Pick which plugin buttons and apps sit in the notch’s top bar, and their order, in Settings."),
        ("Works without a notch", "External displays get a Dynamic Island–style pill you can move and resize."),
        ('Plugins', 'Add only what you need: window snapping, a tidy menu bar, screen capture and recording, Windows-friendly compression, memos with dictation, Keep Awake, a stopwatch and Pomodoro timer, a system monitor, battery details, file conversion, keyboard cleaning, a workspace that opens your apps with a clap, iPhone proximity and event sounds. Browse them in the Plugin Store, with descriptions and screenshots, and install without updating the app.'),
    ],
    h_screens="Screenshots",
    shots_note="Screenshots use sample data.",
    cap_clipboard="Clipboard history with search, filters, pins and tags",
    cap_activities="Beside the collapsed notch: now playing, volume, copied, AirPods battery",
    cap_music="Music-only home at the Small size",
    cap_island="Dynamic Island on a display without a notch, showing the file tray",
    h_install="Install",
    install=[
        "Download **[MagicNotch.dmg]({dl})** from the [latest release]({rel}).",
        "Open the DMG and drag **Magic Notch** into **Applications**.",
        "Open Magic Notch from Applications. It lives in the menu bar (the magic wand icon), not the Dock. Click the wand to open the notch; right-click it for Settings and the menu.",
        "Hover over the notch or click it to open. Press **⇧⌘V** anywhere for clipboard history.",
    ],
    note="Magic Notch is signed with a Developer ID and notarized by Apple, so macOS opens it without a security warning.",
    h_update="Updating",
    update="Magic Notch checks for a new version once a day and asks before installing it. You can also choose **Check for Updates…** by right-clicking the menu bar icon. Automatic updates start with 0.3.0: if you use 0.1.0 or 0.2.0, download the new DMG from [Releases]({rel}) once, quit Magic Notch and replace the app in Applications. Your settings and history are kept.",
    h_req="Requirements",
    req=[
        "macOS 26 Tahoe or later",
        "A Mac with Apple silicon. It's made for MacBooks with a notch; other displays get the Dynamic Island style.",
        "Available in English, Korean, Japanese, Simplified and Traditional Chinese, Spanish, French, German, Portuguese (Brazil) and Russian. It follows your Mac’s language, or you can pick one in Settings → General.",
    ],
    h_perm="Permissions",
    perm_intro='macOS asks for each permission the first time you use a feature that needs it. Only plugins you install ask for Screen Recording, Microphone, Camera or Bluetooth.',
    th_perm="Permission", th_use="Used for",
    perms=[
        ('Accessibility', 'Pasting into the front app, showing volume and brightness in the notch, Window Snap, auto-scroll and keystroke display in Capture, Keyboard Clean, placing windows in Workspace'),
        ('Automation', 'Opening apps and placing windows in Workspace. Music and Spotify only when macOS Now Playing can’t be read'),
        ('Screen Recording', 'Capture'),
        ('Microphone', 'Microphone in screen recordings (Capture), clap detection (Workspace), dictation (Memo)'),
        ('Speech Recognition', 'Dictation (Memo)'),
        ('Camera', 'Webcam in screen recordings (Capture), hand gesture (Workspace)'),
        ('Bluetooth', 'iPhone Proximity'),
    ],
    perm_note="Without Accessibility, choosing a clipboard item copies it so you can paste it yourself.",
    h_shortcuts="Keyboard shortcuts", th_key="Shortcut", th_action="Action",
    keys=['Open clipboard history', 'Move through items', 'Paste', 'Paste without formatting', 'Quick paste one of the first nine items', 'Close'],
    h_privacy="Privacy",
    privacy=[
        "No account and no analytics. Everything stays on your Mac.",
        "Clipboard history is encrypted with AES-256-GCM in `~/Library/Application Support/MagicNotch/`, and the key is kept in your Keychain.",
        "Notes from the Memo plugin are saved as plain text in `~/Library/Application Support/MagicNotch/Memo/`, a file only your user account can read. They aren’t encrypted, so don’t keep passwords there.",
        "Memo dictation uses Apple’s speech recognition on this Mac; the audio is never saved or sent. The first time you dictate in a language, macOS downloads its speech model from Apple. The Battery and System Monitor plugins only read and show information; nothing is saved.",
        "If you turn on macOS screenshots in Settings → Clipboard, Magic Notch watches your screenshot folder (usually the Desktop) and adds new screenshots to the encrypted history; macOS may ask for access to that folder. The iPhone Proximity plugin only listens to Bluetooth signal strength and saves no device info or location.",
        "You can exclude apps in Settings and pause history from the menu bar.",
        'Network requests: Spotify album artwork (only when macOS Now Playing can’t be read), a once-a-day check of the update list and the plugin list on GitHub, and plugins you choose to download. You can turn off update checks in Settings → About and plugin updates in Settings → Plugins.',
    ],
    h_uninstall="Uninstall",
    uninstall=[
        "Quit by right-clicking the menu bar icon (**Quit Magic Notch**).",
        "Move **Magic Notch** from Applications to the Trash. This removes only the app: your clipboard history, plugins and settings stay on your Mac, so a reinstall picks up where you left off.",
        "To remove Magic Notch completely (clipboard history, plugins, settings, caches, the encryption key in your keychain and permission records), run the commands below in Terminal.{script}",
        "If you turned on **Open at Login** and Magic Notch is still listed in System Settings → General → Login Items & Extensions, remove it there.",
        "After that, a fresh install starts from the welcome screen again.",
    ],
    h_dev="Build from source",
    dev="See [DEVELOPMENT.md]({dev}) (Korean).",
    h_plugins='Plugins',
    plugins_intro="Open **Plugin Store…** by right-clicking the menu bar icon to search plugins, read about them and see screenshots, then click **Install Extension**. You can also install them in **Settings → Plugins** or during setup. They come from this project's releases, are signed by the Magic Notch developer, and update on their own without an app update.",
    th_plugin='Plugin',
    th_what='What it does',
    keys_note="You can change these and add shortcuts for opening the notch, the file tray, pausing clipboard history and Settings in **Settings → Keyboard Shortcuts**. If one conflicts with a macOS shortcut, Magic Notch shows which one and opens the macOS setting for you. Plugin shortcuts show up in the same place once a plugin is on, so you can set, change or turn them off there too. Their defaults are in each plugin's guide (see [Plugins](#plugins)).",
    plugins_more='Each plugin’s shortcuts can be set or changed in **Settings → Keyboard Shortcuts**, and its settings page shows them too. Most plugins need Magic Notch 1.3 or later; if one doesn’t appear in the store, update the app first. Each guide explains how to use the plugin, with screenshots, shortcuts, settings and permissions. Installing, updates and troubleshooting: [All plugins]({plugins_index}).',
    update_plugins='Plugins update separately, in the background.',
)

T["ko"] = dict(
    tagline="맥북 노치를 작업 공간으로 바꿔 줍니다. 재생 중인 음악, 클립보드 기록, 파일 트레이, 시스템 HUD를 늘 보던 자리에서 바로 씁니다.",
    download="다운로드",
    req_line="macOS 26 Tahoe 이상 · Apple Silicon · Apple 공증 완료",
    cap_home="홈: 재생 중인 음악, 상태, 최근 복사",
    h_features="기능",
    features=[
        ("재생 중인 음악", "Music, Spotify, 브라우저(YouTube 등)처럼 macOS의 '지금 재생 중'에 나오는 앱의 앨범 아트, 진행 막대, 재생 버튼을 보여 줍니다. 재생 중에는 접힌 노치 양옆에 앨범 아트와 이퀄라이저가 보입니다."),
        ("클립보드 기록", "복사한 것을 모두 검색합니다. 이미지 속 글자(OCR)도 찾습니다. 고정, 즐겨찾기, 태그를 달고 ↩ 또는 ⌘1–⌘9로 붙여넣습니다. ⌘⇧3·⌘⇧4로 찍은 스크린샷도 넣을 수 있습니다."),
        ("기본부터 안전하게", "기록은 Mac 안에 암호화해 저장합니다. 비밀번호, 숨김 항목, API 키, 개인 키는 저장하지 않습니다."),
        ("파일 트레이", "파일을 노치에 끌어다 놓아 두었다가, 필요한 앱으로 끌어 옮깁니다."),
        ("시스템 HUD", "볼륨과 밝기를 커다란 시스템 표시 대신 노치에 보여 줍니다. AirPods 배터리, 출력 장치 변경, Wi‑Fi, VPN도 노치 옆에 잠깐 띄웁니다."),
        ("원하는 모양", "하드웨어 노치와 같은 검정 또는 리퀴드 글래스. 크기는 Small, Medium, Max 중에 고르고, Small에서는 음악만 크게 보여 줍니다. 노치 위쪽 막대에 둘 플러그인 버튼과 앱은 설정에서 고르고 순서를 바꿉니다."),
        ("노치가 없어도", "외장 모니터에서는 위치와 크기를 조절할 수 있는 다이내믹 아일랜드 모양으로 나옵니다."),
        ('플러그인', '창 정렬, 메뉴 막대 정리, 화면 캡처·녹화, Windows 호환 압축, 메모·받아쓰기, 잠자기 방지, 스톱워치·포모도로, 시스템 모니터, 배터리, 파일 변환, 키보드 청소, 박수로 앱을 여는 작업 공간, iPhone 근접 감지, 이벤트 사운드 중 필요한 것만 설치합니다. 플러그인 스토어에서 소개와 스크린샷을 보고, 앱 업데이트 없이 설치합니다.'),
    ],
    h_screens="스크린샷",
    shots_note="스크린샷은 예시 데이터로 그렸습니다.",
    cap_clipboard="검색, 필터, 고정, 태그가 있는 클립보드 기록",
    cap_activities="접힌 노치 양옆: 재생 중, 볼륨, 복사됨, AirPods 배터리",
    cap_music="Small 크기의 음악만 보기",
    cap_island="노치 없는 화면의 다이내믹 아일랜드 (파일 트레이)",
    h_install="설치",
    install=[
        "[최신 릴리스]({rel})에서 **[MagicNotch.dmg]({dl})** 를 내려받습니다.",
        "DMG를 열고 **Magic Notch**를 **응용 프로그램** 폴더로 끌어 놓습니다.",
        "응용 프로그램에서 Magic Notch를 엽니다. Dock이 아니라 메뉴 막대(마법봉 아이콘)에서 실행됩니다. 마법봉을 누르면 노치가 열리고, 오른쪽 클릭하면 설정과 메뉴가 나옵니다.",
        "노치에 마우스를 올리거나 클릭하면 펼쳐집니다. 어디서든 **⇧⌘V**를 누르면 클립보드 기록이 열립니다.",
    ],
    note="Magic Notch는 Developer ID로 서명하고 Apple 공증을 받아서, 보안 경고 없이 바로 열립니다.",
    h_update="업데이트",
    update="Magic Notch는 하루에 한 번 새 버전을 확인하고, 설치하기 전에 물어봅니다. 메뉴 막대 아이콘을 오른쪽 클릭해 **업데이트 확인…**으로 바로 확인할 수도 있습니다. 자동 업데이트는 0.3.0부터 됩니다. 0.1.0이나 0.2.0을 쓰고 있다면 [릴리스]({rel})에서 새 DMG를 한 번 내려받아, Magic Notch를 종료한 뒤 응용 프로그램의 앱을 바꿔 넣으세요. 설정과 기록은 그대로 남습니다.",
    h_req="요구 사항",
    req=[
        "macOS 26 Tahoe 이상",
        "Apple Silicon Mac. 노치가 있는 맥북에 맞춰 만들었고, 다른 화면에서는 다이내믹 아일랜드 모양으로 나옵니다.",
        "영어, 한국어, 일본어, 중국어(간체·번체), 스페인어, 프랑스어, 독일어, 포르투갈어(브라질), 러시아어를 지원하며, Mac의 언어 설정을 따릅니다. 설정 → 일반에서 따로 고를 수도 있습니다.",
    ],
    h_perm="권한",
    perm_intro='각 권한은 그 권한이 필요한 기능을 처음 쓸 때 macOS가 묻습니다. 화면 기록, 마이크, 카메라, 블루투스는 설치한 플러그인만 요청합니다.',
    th_perm="권한", th_use="쓰는 곳",
    perms=[
        ('손쉬운 사용', '맨 앞 앱에 붙여넣기, 볼륨·밝기 노치 표시, 창 정렬, 캡처의 자동 스크롤·키 입력 표시, 키보드 청소, 작업 공간의 창 배치'),
        ('자동화', '작업 공간의 앱 열기·창 배치. macOS의 지금 재생 중을 읽지 못할 때만 Music·Spotify 재생 정보 읽기'),
        ('화면 기록', '캡처'),
        ('마이크', '화면 녹화의 마이크 소리 (캡처), 박수 감지 (작업 공간), 받아쓰기 (메모)'),
        ('음성 인식', '받아쓰기 (메모)'),
        ('카메라', '화면 녹화의 웹캠 (캡처), 손 제스처 (작업 공간)'),
        ('블루투스', 'iPhone 근접 감지'),
    ],
    perm_note="손쉬운 사용 권한이 없으면 클립보드 항목을 고를 때 붙여넣지 않고 복사만 합니다. 직접 ⌘V로 붙여넣으면 됩니다.",
    h_shortcuts="단축키", th_key="단축키", th_action="동작",
    keys=['클립보드 기록 열기', '항목 이동', '붙여넣기', '서식 없이 붙여넣기', '앞의 9개 항목 중 하나를 바로 붙여넣기', '닫기'],
    h_privacy="개인정보",
    privacy=[
        "계정도, 사용 통계 수집도 없습니다. 모든 데이터는 Mac 안에만 있습니다.",
        "클립보드 기록은 `~/Library/Application Support/MagicNotch/`에 AES-256-GCM으로 암호화해 저장하고, 키는 키체인에 둡니다.",
        "메모 플러그인의 메모는 `~/Library/Application Support/MagicNotch/Memo/`에 본인 계정만 읽을 수 있는 파일로 저장합니다. 암호화하지 않으므로 비밀번호는 적어 두지 마세요.",
        "메모 받아쓰기는 Apple 음성 인식으로 이 Mac 안에서 처리하고, 소리를 저장하거나 보내지 않습니다. 언어마다 처음 한 번 macOS가 Apple에서 음성 모델을 내려받습니다. 배터리와 시스템 모니터 플러그인은 정보를 읽어 보여 주기만 하고 저장하지 않습니다.",
        "설정 → 클립보드에서 macOS 스크린샷 넣기를 켜면, 스크린샷 저장 폴더(보통 데스크탑)를 지켜보다가 새 스크린샷을 암호화한 기록에 넣습니다. 이때 macOS가 그 폴더에 접근해도 되는지 물을 수 있습니다. iPhone 근접 감지 플러그인은 블루투스 신호 세기만 듣고, 기기 정보나 위치를 저장하지 않습니다.",
        "설정에서 특정 앱을 제외하거나, 메뉴 막대에서 기록을 일시정지할 수 있습니다.",
        '네트워크 요청은 Spotify 앨범 아트 내려받기(macOS의 지금 재생 중을 읽지 못할 때만), 하루 한 번 GitHub에서 업데이트 목록과 플러그인 목록 확인, 직접 고른 플러그인 내려받기뿐입니다. 업데이트 확인은 설정 → 정보에서, 플러그인 업데이트는 설정 → 플러그인에서 끌 수 있습니다.',
    ],
    h_uninstall="삭제",
    uninstall=[
        "메뉴 막대 아이콘을 오른쪽 클릭하고 **Magic Notch 종료**를 누릅니다.",
        "응용 프로그램에서 **Magic Notch**를 휴지통으로 옮깁니다. 이것만으로는 앱만 지워집니다. 클립보드 기록·플러그인·설정은 Mac에 남아 있어서 다시 설치하면 그대로 이어집니다.",
        "Magic Notch를 완전히 지우려면(클립보드 기록, 플러그인, 설정, 캐시, 키체인의 암호화 키, 권한 기록) 터미널에서 아래 명령을 실행합니다.{script}",
        "**로그인 시 실행**을 켜 두었다면, 시스템 설정 → 일반 → 로그인 항목 및 확장 프로그램에 Magic Notch가 남아 있는지 보고 지웁니다.",
        "이렇게 지운 뒤 다시 설치하면 처음처럼 환영 화면부터 시작합니다.",
    ],
    h_dev="직접 빌드하기",
    dev="[DEVELOPMENT.md]({dev})를 보세요.",
    h_plugins='플러그인',
    plugins_intro='메뉴 막대 아이콘을 오른쪽 클릭해 **플러그인 스토어…**에서 플러그인을 검색하고, 소개와 스크린샷을 본 뒤 **확장 프로그램 설치**를 누르세요. **설정 → 플러그인**이나 처음 실행할 때의 안내에서도 설치할 수 있습니다. 이 저장소의 릴리스에서 내려받고, Magic Notch 개발자가 서명한 것만 설치되며, 앱 업데이트 없이 따로 업데이트됩니다.',
    th_plugin='플러그인',
    th_what='하는 일',
    keys_note='**설정 → 단축키**에서 이 단축키를 바꾸고, 노치·파일 트레이 열기, 클립보드 기록 일시정지, 설정 열기 단축키도 정할 수 있습니다. macOS 단축키와 겹치면 어느 단축키인지 알려 주고 macOS 설정을 바로 열어 줍니다. 플러그인을 켜면 그 플러그인의 단축키도 같은 곳에 나타나, 정하거나 바꾸거나 끌 수 있습니다. 처음 단축키는 플러그인별 안내에 있습니다([플러그인](#플러그인) 참고).',
    plugins_more='플러그인마다 단축키를 **설정 → 단축키**에서 정하거나 바꿀 수 있고, 각 플러그인 설정 화면 아래에도 보입니다. 대부분의 플러그인은 Magic Notch 1.3 이상이 필요합니다. 스토어에 보이지 않으면 앱을 먼저 업데이트하세요. 안내마다 사용법을 스크린샷, 단축키, 설정, 권한과 함께 자세히 설명합니다. 설치·업데이트·문제 해결은 [플러그인 전체 안내]({plugins_index})를 보세요.',
    update_plugins='플러그인은 앱과 따로 백그라운드에서 업데이트됩니다.',
)

T["ja"] = dict(
    tagline="MacBook のノッチを作業スペースに。再生中の曲、クリップボード履歴、ファイルトレイ、システム HUD を、いつも目にする場所で使えます。",
    download="ダウンロード",
    req_line="macOS 26 Tahoe 以降 · Apple シリコン · Apple の公証済み",
    cap_home="ホーム:再生中の曲、ステータス、最近のコピー",
    h_features="機能",
    features=[
        ("再生中の曲", "ミュージック、Spotify、ブラウザ（YouTube など）のように macOS の「再生中」に表示されるもののアートワーク、再生位置、再生コントロールを表示します。再生中は、閉じたノッチの両側にアートワークとイコライザが表示されます。"),
        ("クリップボード履歴", "コピーしたものをすべて検索できます。画像内の文字(OCR)も検索対象です。固定・お気に入り・タグを付けて、↩ または ⌘1〜⌘9 でペーストします。⌘⇧3・⌘⇧4 で撮ったスクリーンショットも入れられます。"),
        ("プライバシー重視", "履歴は Mac 上で暗号化して保存します。パスワード、非表示項目、API キー、秘密鍵は保存しません。"),
        ("ファイルトレイ", "ファイルをノッチにドロップして置いておき、あとで好きなアプリへドラッグできます。"),
        ("システム HUD", "音量と明るさを、大きなシステム表示の代わりにノッチに表示します。AirPods のバッテリー、出力デバイスの変更、Wi‑Fi、VPN もノッチの横に短く表示します。"),
        ("見た目を選べる", "ハードウェアのノッチと同じブラック、または Liquid Glass。サイズは Small・Medium・Max から選べ、Small では音楽だけを大きく表示します。ノッチ上部バーに置くプラグインのボタンや App とその順番は設定で選べます。"),
        ("ノッチがなくても", "外部ディスプレイでは、位置とサイズを調整できる Dynamic Island 風の表示になります。"),
        ('プラグイン', 'ウインドウ整列、メニューバー整理、画面キャプチャと録画、Windows 対応の圧縮、メモと音声入力、スリープ防止、ストップウォッチ・ポモドーロ、システムモニタ、バッテリー、ファイル変換、キーボード掃除、拍手でアプリを開くワークスペース、iPhone 近接検知、イベントサウンドから必要なものだけをインストール。プラグインストアで紹介とスクリーンショットを見て、App をアップデートせずにインストールできます。'),
    ],
    h_screens="スクリーンショット",
    shots_note="スクリーンショットはサンプルデータで作成しています。",
    cap_clipboard="検索、フィルタ、固定、タグに対応したクリップボード履歴",
    cap_activities="閉じたノッチの横:再生中、音量、コピー完了、AirPods のバッテリー",
    cap_music="Small サイズの音楽のみのホーム",
    cap_island="ノッチのないディスプレイの Dynamic Island(ファイルトレイ)",
    h_install="インストール",
    install=[
        "[最新リリース]({rel})から **[MagicNotch.dmg]({dl})** をダウンロードします。",
        "DMG を開き、**Magic Notch** を **アプリケーション** フォルダにドラッグします。",
        "アプリケーションから Magic Notch を開きます。Dock ではなくメニューバー（魔法の杖のアイコン）で動作します。杖をクリックするとノッチが開き、右クリックすると設定とメニューが表示されます。",
        "ノッチにポインタを合わせるかクリックすると開きます。どこからでも **⇧⌘V** でクリップボード履歴を開けます。",
    ],
    note="Magic Notch は Developer ID で署名され、Apple の公証を受けているため、警告なしで開けます。",
    h_update="アップデート",
    update="Magic Notch は1日に1回新しいバージョンを確認し、インストールする前に確認します。メニューバーのアイコンを右クリックして **アップデートを確認…** を選んですぐに確認することもできます。自動アップデートは 0.3.0 からです。0.1.0 または 0.2.0 を使っている場合は、[リリース]({rel})から新しい DMG を一度ダウンロードし、Magic Notch を終了してからアプリケーションフォルダのアプリを置き換えてください。設定と履歴はそのまま残ります。",
    h_req="動作環境",
    req=[
        "macOS 26 Tahoe 以降",
        "Apple シリコン搭載の Mac。ノッチのある MacBook 向けに作られていますが、ほかのディスプレイでは Dynamic Island 風に表示されます。",
        "英語、韓国語、日本語、中国語（簡体字・繁体字）、スペイン語、フランス語、ドイツ語、ポルトガル語（ブラジル）、ロシア語に対応し、Mac の言語設定に従います。設定 → 一般で選ぶこともできます。",
    ],
    h_perm="アクセス権",
    perm_intro='各許可は、それが必要な機能を初めて使うときに macOS が確認します。画面収録・マイク・カメラ・Bluetooth は、インストールしたプラグインだけが要求します。',
    th_perm="アクセス権", th_use="用途",
    perms=[
        ('アクセシビリティ', '最前面の App へのペースト、音量・明るさのノッチ表示、ウインドウ整列、キャプチャの自動スクロール・キー入力表示、キーボード掃除、ワークスペースのウインドウ配置'),
        ('オートメーション', 'ワークスペースでのアプリ起動とウインドウ配置。macOS の「再生中」を読み取れないときだけ Music・Spotify の再生情報を取得'),
        ('画面収録', 'キャプチャ'),
        ('マイク', '画面収録のマイク音声 (キャプチャ)、拍手検出 (ワークスペース)、音声入力 (メモ)'),
        ('音声認識', '音声入力 (メモ)'),
        ('カメラ', '画面収録の Web カメラ (キャプチャ)、手のジェスチャー (ワークスペース)'),
        ('Bluetooth', 'iPhone 近接検知'),
    ],
    perm_note="アクセシビリティのアクセス権がない場合、クリップボードの項目を選ぶとペーストせずにコピーだけ行います。",
    h_shortcuts="キーボードショートカット", th_key="ショートカット", th_action="操作",
    keys=['クリップボード履歴を開く', '項目を移動', 'ペースト', '書式なしでペースト', '最初の 9 項目のいずれかをすぐにペースト', '閉じる'],
    h_privacy="プライバシー",
    privacy=[
        "アカウント登録も利用状況の収集もありません。データはすべて Mac の中にとどまります。",
        "クリップボード履歴は `~/Library/Application Support/MagicNotch/` に AES-256-GCM で暗号化して保存し、鍵はキーチェーンに保管します。",
        "メモプラグインのメモは `~/Library/Application Support/MagicNotch/Memo/` に、あなたのアカウントだけが読めるファイルとして保存します。暗号化はしないので、パスワードは書かないでください。",
        "メモの音声入力は Apple の音声認識でこの Mac の中だけで処理し、音声を保存も送信もしません。言語ごとに初回だけ macOS が Apple から音声モデルをダウンロードします。バッテリーとシステムモニタのプラグインは情報を読み取って表示するだけで、保存しません。",
        "設定 → クリップボード で macOS のスクリーンショットを入れる設定をオンにすると、スクリーンショットの保存先フォルダ（通常はデスクトップ）を見守り、新しいスクリーンショットを暗号化した履歴に入れます。このとき macOS がそのフォルダへのアクセスを確認することがあります。iPhone 近接検知プラグインは Bluetooth の信号の強さだけを聞き、デバイス情報や位置は保存しません。",
        "設定で特定のアプリを除外したり、メニューバーから履歴の記録を一時停止したりできます。",
        'ネットワーク通信は、Spotify のアートワーク取得（macOS の「再生中」を読み取れないときだけ）、1日1回 GitHub のアップデート一覧とプラグイン一覧の確認、自分で選んだプラグインのダウンロードだけです。アップデートの確認は設定 → 情報で、プラグインのアップデートは設定 → プラグインでオフにできます。',
    ],
    h_uninstall="アンインストール",
    uninstall=[
        "メニューバーのアイコンを右クリックして **Magic Notch を終了** を選びます。",
        "アプリケーションから **Magic Notch** をゴミ箱に入れます。これで削除されるのはアプリだけです。クリップボード履歴、プラグイン、設定は Mac に残るので、再インストールするとそのまま続きから使えます。",
        "Magic Notch を完全に削除するには（クリップボード履歴、プラグイン、設定、キャッシュ、キーチェーンの暗号化キー、権限の記録）、ターミナルで下のコマンドを実行します。{script}",
        "**ログイン時に開く** をオンにしていた場合は、システム設定 → 一般 → ログイン項目と機能拡張 に Magic Notch が残っていないか確認し、残っていれば削除します。",
        "そのあと再インストールすると、初めてのときと同じくようこそ画面から始まります。",
    ],
    h_dev="ソースからビルド",
    dev="[DEVELOPMENT.md]({dev})(韓国語)を参照してください。",
    h_plugins='プラグイン',
    plugins_intro='メニューバーアイコンを右クリックして **プラグインストア…** でプラグインを検索し、紹介とスクリーンショットを見てから **拡張機能をインストール** をクリックします。**設定 → プラグイン** や初回起動時のガイドからもインストールできます。このリポジトリのリリースから配布され、Magic Notch の開発元が署名したものだけがインストールされ、App とは別に自動でアップデートされます。',
    th_plugin='プラグイン',
    th_what='できること',
    keys_note='**設定 → キーボードショートカット**で、これらを変更したり、ノッチやファイルトレイを開く、クリップボード履歴を一時停止する、設定を開くショートカットを追加したりできます。macOS のショートカットと重なった場合は、どのショートカットかを表示し、macOS の設定をすぐに開きます。プラグインをオンにすると、そのショートカットも同じ場所に表示され、設定・変更・オフができます。初期設定のショートカットは各プラグインの案内にあります（[プラグイン](#プラグイン)を参照）。',
    plugins_more='プラグインごとのショートカットは**設定 → キーボードショートカット**で設定・変更でき、各プラグインの設定画面の下にも表示されます。ほとんどのプラグインには Magic Notch 1.3 以降が必要です。ストアに表示されない場合は、先に App をアップデートしてください。 各案内では、使い方をスクリーンショット・ショートカット・設定・権限とあわせて詳しく説明しています。インストール、アップデート、トラブルの対処は[プラグインの案内トップ]({plugins_index})をご覧ください。',
    update_plugins='プラグインは App とは別に、バックグラウンドでアップデートされます。',
)

T["zh-Hans"] = dict(
    tagline="把 MacBook 的刘海变成工作区：正在播放的音乐、剪贴板历史、文件托盘和系统提示，都在你一直看着的地方。",
    download="下载",
    req_line="macOS 26 Tahoe 或更高版本 · Apple 芯片 · 已通过 Apple 公证",
    cap_home="主页：正在播放、状态和最近复制",
    h_features="功能",
    features=[
        ("正在播放", "为“音乐”、Spotify、浏览器（YouTube 等）等出现在 macOS“正在播放”中的内容显示专辑封面、播放进度和播放控制。播放时，收起的刘海两侧会显示封面和动态均衡器。"),
        ("剪贴板历史", "搜索你复制过的所有内容，包括图片中的文字（OCR）。可以置顶、收藏和添加标签，再用 ↩ 或 ⌘1–⌘9 粘贴。用 ⌘⇧3、⌘⇧4 拍的截屏也能加入。"),
        ("默认保护隐私", "历史记录在 Mac 上加密保存。密码、隐藏项目、API 密钥和私钥不会被保存。"),
        ("文件托盘", "把文件拖到刘海上暂存，需要时再拖到任意应用。"),
        ("系统提示", "音量和亮度显示在刘海中，取代系统的大型提示框。AirPods 电量、输出设备切换、Wi‑Fi 和 VPN 状态也会在刘海旁短暂显示。"),
        ("自选外观", "与硬件刘海一致的黑色，或 Liquid Glass。尺寸可选 Small、Medium、Max，Small 尺寸下主页只显示音乐。刘海顶部栏放哪些插件按钮和 App、按什么顺序，都可以在设置中选择。"),
        ("没有刘海也能用", "在外接显示器上显示为可移动、可调整大小的灵动岛样式。"),
        ('插件', '窗口排列、菜单栏整理、截图与录屏、兼容 Windows 的压缩、备忘录与听写、防止睡眠、秒表与番茄钟、系统监视器、电池、文件转换、键盘清洁、拍手打开 App 的工作区、iPhone 接近检测和事件提示音，只装你需要的。在插件商店查看介绍和截图，无需更新 App 即可安装。'),
    ],
    h_screens="截图",
    shots_note="截图使用示例数据。",
    cap_clipboard="支持搜索、筛选、置顶和标签的剪贴板历史",
    cap_activities="收起的刘海两侧：正在播放、音量、已复制、AirPods 电量",
    cap_music="Small 尺寸下的仅音乐主页",
    cap_island="无刘海显示器上的灵动岛（文件托盘）",
    h_install="安装",
    install=[
        "从[最新版本]({rel})下载 **[MagicNotch.dmg]({dl})**。",
        "打开 DMG，把 **Magic Notch** 拖到 **应用程序** 文件夹。",
        "从“应用程序”打开 Magic Notch。它在菜单栏（魔杖图标）中运行，不会出现在程序坞里。点按魔杖会打开刘海，右键点按则显示设置和菜单。",
        "将指针移到刘海上或点按刘海即可展开。在任何地方按 **⇧⌘V** 打开剪贴板历史。",
    ],
    note="Magic Notch 使用 Developer ID 签名并经过 Apple 公证，打开时不会出现安全警告。",
    h_update="更新",
    update="Magic Notch 每天检查一次新版本，安装前会先征求你的同意。也可以右键点按菜单栏图标并选择 **检查更新…** 立即检查。自动更新从 0.3.0 开始：如果你在用 0.1.0 或 0.2.0，请从 [Releases]({rel}) 下载一次新的 DMG，退出 Magic Notch 后替换“应用程序”中的 App。设置和历史记录都会保留。",
    h_req="系统要求",
    req=[
        "macOS 26 Tahoe 或更高版本",
        "搭载 Apple 芯片的 Mac。专为带刘海的 MacBook 设计，其他显示器上会显示为灵动岛样式。",
        "支持英语、韩语、日语、简体中文、繁体中文、西班牙语、法语、德语、葡萄牙语（巴西）和俄语，跟随 Mac 的语言设置，也可在设置 → 通用中选择。",
    ],
    h_perm="权限",
    perm_intro='第一次使用需要某项权限的功能时，macOS 会询问。屏幕录制、麦克风、摄像头和蓝牙只会由你安装的插件请求。',
    th_perm="权限", th_use="用途",
    perms=[
        ('辅助功能', '粘贴到最前面的 App、在刘海中显示音量和亮度、窗口排列、截图的自动滚动和按键显示、键盘清洁、工作区的窗口摆放'),
        ('自动化', '工作区打开 App 和摆放窗口。仅在无法读取 macOS“正在播放”时读取 Music 和 Spotify 的播放信息'),
        ('屏幕录制', '截图'),
        ('麦克风', '屏幕录制中的麦克风（截图）、拍手检测（工作区）、听写（备忘录）'),
        ('语音识别', '听写（备忘录）'),
        ('摄像头', '屏幕录制中的摄像头（截图）、手势（工作区）'),
        ('蓝牙', 'iPhone 接近检测'),
    ],
    perm_note="没有辅助功能权限时，选择剪贴板项目只会复制，不会自动粘贴。",
    h_shortcuts="键盘快捷键", th_key="快捷键", th_action="操作",
    keys=['打开剪贴板历史', '在项目间移动', '粘贴', '粘贴为纯文本', '快速粘贴前九项之一', '关闭'],
    h_privacy="隐私",
    privacy=[
        "无需账户，不收集使用数据。所有数据都留在你的 Mac 上。",
        "剪贴板历史以 AES-256-GCM 加密保存在 `~/Library/Application Support/MagicNotch/`，密钥保存在钥匙串中。",
        "备忘录插件的备忘保存在 `~/Library/Application Support/MagicNotch/Memo/`，只有你的账户能读取该文件。备忘不加密，请不要在其中记录密码。",
        "备忘录听写使用 Apple 的语音识别，只在这台 Mac 上处理，声音不会保存或发送。每种语言首次听写时，macOS 会从 Apple 下载一次语音模型。电池和系统监视器插件只读取并显示信息，不会保存。",
        "如果在 设置 → 剪贴板 中打开加入 macOS 截屏，Magic Notch 会留意截屏存储文件夹（通常为桌面），把新截屏加入加密的历史记录；macOS 可能会询问是否允许访问该文件夹。“iPhone 接近检测”插件只读取蓝牙信号强度，不保存设备信息或位置。",
        "可以在设置中排除特定应用，也可以在菜单栏中暂停记录。",
        '网络请求仅包括：下载 Spotify 专辑封面（仅在无法读取 macOS“正在播放”时）、每天一次在 GitHub 上检查更新列表和插件列表，以及下载你选择的插件。可在“设置”→“关于”中关闭更新检查，在“设置”→“插件”中关闭插件更新。',
    ],
    h_uninstall="卸载",
    uninstall=[
        "右键点按菜单栏图标并选择 **退出 Magic Notch**。",
        "将“应用程序”中的 **Magic Notch** 移到废纸篓。这样只会删除应用本身，剪贴板历史、插件和设置仍留在 Mac 上，重新安装后会接着使用。",
        "如需彻底删除 Magic Notch（剪贴板历史、插件、设置、缓存、钥匙串中的加密密钥和权限记录），请在终端运行下面的命令。{script}",
        "如果你打开过 **登录时打开**，请到“系统设置”→“通用”→“登录项与扩展”中查看，若仍有 Magic Notch 就将其移除。",
        "之后重新安装，会像第一次一样从欢迎页面开始。",
    ],
    h_dev="从源码构建",
    dev="请参阅 [DEVELOPMENT.md]({dev})（韩语）。",
    h_plugins='插件',
    plugins_intro='右键点按菜单栏图标打开 **插件商店…**，搜索插件、查看介绍和截图，然后点按 **安装扩展**。也可以在 **设置 → 插件** 或首次启动的引导中安装。插件来自本项目的发布页面，只会安装由 Magic Notch 开发者签名的插件，并且无需更新 App 即可自动更新。',
    th_plugin='插件',
    th_what='功能',
    keys_note='在**设置 → 键盘快捷键**中，可以更改这些快捷键，也可以为打开刘海和文件托盘、暂停剪贴板历史、打开设置添加快捷键。如果与 macOS 快捷键冲突，Magic Notch 会显示是哪一个，并直接打开 macOS 设置。开启插件后，它的快捷键也会显示在这里，可以设定、更改或关闭。默认快捷键见各插件的说明（[插件](#插件)）。',
    plugins_more='每个插件的快捷键都可以在**设置 → 键盘快捷键**中设定或更改，也会显示在各插件设置页面的底部。大多数插件需要 Magic Notch 1.3 或更高版本；如果商店中没有显示，请先更新 App。 每篇说明都详细介绍用法，并附有截图、快捷键、设置和权限。安装、更新和故障排除请见[插件总览]({plugins_index})。',
    update_plugins='插件会在后台单独更新。',
)

T["zh-Hant"] = dict(
    tagline="把 MacBook 的瀏海變成工作區：正在播放的音樂、剪貼簿記錄、檔案托盤和系統提示，都在你一直看著的地方。",
    download="下載",
    req_line="macOS 26 Tahoe 或以上版本 · Apple 晶片 · 已通過 Apple 公證",
    cap_home="主畫面：正在播放、狀態和最近拷貝",
    h_features="功能",
    features=[
        ("正在播放", "為「音樂」、Spotify、瀏覽器（YouTube 等）等出現在 macOS「正在播放」中的內容顯示專輯封面、播放進度和播放控制。播放時，收合的瀏海兩側會顯示封面和動態等化器。"),
        ("剪貼簿記錄", "搜尋你拷貝過的所有內容，包括圖片中的文字（OCR）。可以釘選、加入最愛和加上標籤，再用 ↩ 或 ⌘1–⌘9 貼上。用 ⌘⇧3、⌘⇧4 拍的截圖也能加入。"),
        ("預設保護隱私", "記錄在 Mac 上加密儲存。密碼、隱藏項目、API 金鑰和私密金鑰不會被儲存。"),
        ("檔案托盤", "把檔案拖到瀏海上暫放，需要時再拖到任何 App。"),
        ("系統提示", "音量和亮度顯示在瀏海中，取代系統的大型提示框。AirPods 電量、輸出裝置切換、Wi‑Fi 和 VPN 狀態也會在瀏海旁短暫顯示。"),
        ("自選外觀", "與硬體瀏海一致的黑色，或 Liquid Glass。尺寸可選 Small、Medium、Max，Small 尺寸的主畫面只顯示音樂。瀏海頂部列放哪些外掛按鈕和 App、按什麼順序，都可以在設定中選擇。"),
        ("沒有瀏海也能用", "在外接顯示器上顯示為可移動、可調整大小的動態島樣式。"),
        ('外掛', '視窗排列、選單列整理、截圖與錄影、相容 Windows 的壓縮、備忘錄與聽寫、防止睡眠、碼錶與番茄鐘、系統監視器、電池、檔案轉換、鍵盤清潔、拍手打開 App 的工作區、iPhone 接近偵測和事件提示音，只裝你需要的。在外掛商店查看介紹和截圖，無須更新 App 即可安裝。'),
    ],
    h_screens="截圖",
    shots_note="截圖使用範例資料。",
    cap_clipboard="支援搜尋、篩選、釘選和標籤的剪貼簿記錄",
    cap_activities="收合的瀏海兩側：正在播放、音量、已拷貝、AirPods 電量",
    cap_music="Small 尺寸的僅音樂主畫面",
    cap_island="無瀏海顯示器上的動態島（檔案托盤）",
    h_install="安裝",
    install=[
        "從[最新版本]({rel})下載 **[MagicNotch.dmg]({dl})**。",
        "打開 DMG，把 **Magic Notch** 拖到 **應用程式** 檔案夾。",
        "從「應用程式」打開 Magic Notch。它在選單列（魔杖圖像）中執行，不會出現在 Dock 裡。按一下魔杖會打開瀏海，右鍵按一下則顯示設定和選單。",
        "將指標移到瀏海上或按一下瀏海即可展開。在任何地方按 **⇧⌘V** 打開剪貼簿記錄。",
    ],
    note="Magic Notch 使用 Developer ID 簽署並經過 Apple 公證，打開時不會出現安全性警告。",
    h_update="更新",
    update="Magic Notch 每天檢查一次新版本，安裝前會先詢問你。也可以右鍵按一下選單列圖示並選擇 **檢查更新項目…** 立即檢查。自動更新從 0.3.0 開始：如果你在用 0.1.0 或 0.2.0，請從 [Releases]({rel}) 下載一次新的 DMG，結束 Magic Notch 後取代「應用程式」中的 App。設定和記錄都會保留。",
    h_req="系統需求",
    req=[
        "macOS 26 Tahoe 或以上版本",
        "搭載 Apple 晶片的 Mac。專為有瀏海的 MacBook 設計，其他顯示器上會顯示為動態島樣式。",
        "支援英文、韓文、日文、簡體中文、繁體中文、西班牙文、法文、德文、葡萄牙文（巴西）和俄文，依循 Mac 的語言設定，也可在設定 → 一般中選擇。",
    ],
    h_perm="權限",
    perm_intro='第一次使用需要某項權限的功能時，macOS 會詢問。螢幕錄影、麥克風、相機和藍牙只會由你安裝的外掛要求。',
    th_perm="權限", th_use="用途",
    perms=[
        ('輔助使用', '貼到最前面的 App、在瀏海中顯示音量和亮度、視窗排列、擷取的自動捲動和按鍵顯示、鍵盤清潔、工作區的視窗擺放'),
        ('自動化', '工作區打開 App 和擺放視窗。僅在無法讀取 macOS「正在播放」時讀取 Music 和 Spotify 的播放資訊'),
        ('螢幕錄影', '擷取'),
        ('麥克風', '螢幕錄影中的麥克風（擷取）、拍手偵測（工作區）、聽寫（備忘錄）'),
        ('語音辨識', '聽寫（備忘錄）'),
        ('相機', '螢幕錄影中的網路攝影機（擷取）、手勢（工作區）'),
        ('藍牙', 'iPhone 接近偵測'),
    ],
    perm_note="沒有輔助使用權限時，選擇剪貼簿項目只會拷貝，不會自動貼上。",
    h_shortcuts="鍵盤快速鍵", th_key="快速鍵", th_action="動作",
    keys=['打開剪貼簿記錄', '在項目間移動', '貼上', '貼上為純文字', '快速貼上前九項之一', '關閉'],
    h_privacy="隱私權",
    privacy=[
        "不需要帳號，也不收集使用資料。所有資料都留在你的 Mac 上。",
        "剪貼簿記錄以 AES-256-GCM 加密儲存在 `~/Library/Application Support/MagicNotch/`，金鑰存放在鑰匙圈中。",
        "備忘錄外掛的備忘儲存在 `~/Library/Application Support/MagicNotch/Memo/`，只有你的帳號能讀取該檔案。備忘不加密，請不要在其中記錄密碼。",
        "備忘錄聽寫使用 Apple 的語音辨識，只在這台 Mac 上處理，聲音不會儲存或傳送。每種語言首次聽寫時，macOS 會從 Apple 下載一次語音模型。電池和系統監視器外掛只讀取並顯示資訊，不會儲存。",
        "如果在 設定 → 剪貼簿 中開啟加入 macOS 截圖，Magic Notch 會留意截圖儲存檔案夾（通常為桌面），把新截圖加入加密的歷史記錄；macOS 可能會詢問是否允許取用該檔案夾。「iPhone 接近偵測」外掛只讀取藍牙訊號強度，不儲存裝置資訊或位置。",
        "可以在設定中排除特定 App，也可以在選單列中暫停記錄。",
        '網路請求僅包括：下載 Spotify 專輯封面（僅在無法讀取 macOS「正在播放」時）、每天一次在 GitHub 上檢查更新列表和外掛列表，以及下載你選擇的外掛。可在「設定」→「關於」中關閉更新檢查，在「設定」→「外掛」中關閉外掛更新。',
    ],
    h_uninstall="解除安裝",
    uninstall=[
        "右鍵按一下選單列圖像並選擇 **結束 Magic Notch**。",
        "將「應用程式」中的 **Magic Notch** 移到垃圾桶。這樣只會刪除 App 本身，剪貼板記錄、外掛和設定仍留在 Mac 上，重新安裝後會接著使用。",
        "若要徹底刪除 Magic Notch（剪貼板記錄、外掛、設定、快取、鑰匙圈中的加密金鑰和權限記錄），請在終端機執行下面的指令。{script}",
        "如果你打開過 **登入時打開**，請到「系統設定」→「一般」→「登入項目與延伸功能」中查看，若仍有 Magic Notch 就將其移除。",
        "之後重新安裝，會像第一次一樣從歡迎畫面開始。",
    ],
    h_dev="從原始碼建置",
    dev="請參閱 [DEVELOPMENT.md]({dev})（韓文）。",
    h_plugins='外掛',
    plugins_intro='右鍵按一下選單列圖示打開 **外掛商店…**，搜尋外掛、查看介紹和截圖，然後點一下 **安裝延伸功能**。也可以在 **設定 → 外掛** 或首次啟動的引導中安裝。外掛來自本專案的發佈頁面，只會安裝由 Magic Notch 開發者簽署的外掛，並且無須更新 App 即可自動更新。',
    th_plugin='外掛',
    th_what='功能',
    keys_note='在**設定 → 鍵盤快速鍵**中，可以更改這些快速鍵，也可以為打開瀏海和檔案托盤、暫停剪貼簿記錄、打開設定加入快速鍵。如果與 macOS 快速鍵衝突，Magic Notch 會顯示是哪一個，並直接打開 macOS 設定。開啟外掛後，它的快速鍵也會顯示在這裡，可以設定、更改或關閉。預設快速鍵請見各外掛的說明（[外掛](#外掛)）。',
    plugins_more='每個外掛的快速鍵都可以在**設定 → 鍵盤快速鍵**中設定或更改，也會顯示在各外掛設定頁面的底部。大多數外掛需要 Magic Notch 1.3 或以上版本；如果商店中沒有顯示，請先更新 App。 每篇說明都詳細介紹用法，並附有截圖、快速鍵、設定和權限。安裝、更新和疑難排解請見[外掛總覽]({plugins_index})。',
    update_plugins='外掛會在背景單獨更新。',
)

T["es"] = dict(
    tagline="Convierte el notch de tu MacBook en un espacio de trabajo: lo que suena, el historial del portapapeles, una bandeja de archivos y los indicadores del sistema, justo donde ya miras.",
    download="Descargar",
    req_line="macOS 26 Tahoe o posterior · Apple silicon · Notarizada por Apple",
    cap_home="Inicio: lo que suena, el estado y lo último copiado",
    h_features="Funciones",
    features=[
        ("Reproduciendo ahora", "Carátula, progreso y controles para todo lo que aparece en «Ahora suena» de macOS: Música, Spotify, navegadores (YouTube y más) y otras apps. Mientras algo suena, el notch cerrado muestra la carátula y un ecualizador en vivo."),
        ("Historial del portapapeles", "Busca todo lo que copias, incluso el texto dentro de imágenes (OCR). Fija, marca como favorito y etiqueta elementos, y pégalos con ↩ o ⌘1–⌘9. También puede añadir las capturas hechas con ⌘⇧3 o ⌘⇧4."),
        ("Privado por defecto", "El historial se cifra en tu Mac. Las contraseñas, los elementos ocultos, las claves de API y las claves privadas nunca se guardan."),
        ("Bandeja de archivos", "Suelta archivos en el notch para tenerlos a mano y luego arrástralos a cualquier app."),
        ("Indicadores del sistema", "El volumen y el brillo aparecen en el notch en lugar del indicador grande del sistema. La batería de los AirPods, los cambios de salida de audio, la Wi‑Fi y la VPN se muestran un momento a su lado."),
        ("A tu estilo", "Negro, igual que el notch físico, o Liquid Glass. Elige el tamaño Small, Medium o Max; en Small, el inicio muestra solo la música. Elige en Ajustes qué botones de plugins y apps van en la barra superior del notch, y en qué orden."),
        ("Funciona sin notch", "En pantallas externas aparece una píldora estilo Dynamic Island que puedes mover y redimensionar."),
        ('Plugins', 'Añade solo lo que necesites: ajuste de ventanas, barra de menús ordenada, capturas y grabación de pantalla, compresión compatible con Windows, notas con dictado, mantener despierto, cronómetro y Pomodoro, monitor del sistema, batería, conversión de archivos, limpieza del teclado, un espacio de trabajo que abre tus apps con una palmada, proximidad del iPhone y sonidos de eventos. Explóralos en la tienda de plugins, con descripción y capturas, e instálalos sin actualizar la app.'),
    ],
    h_screens="Capturas de pantalla",
    shots_note="Las capturas usan datos de ejemplo.",
    cap_clipboard="Historial del portapapeles con búsqueda, filtros, fijados y etiquetas",
    cap_activities="Junto al notch cerrado: reproduciendo, volumen, copiado y batería de los AirPods",
    cap_music="Inicio solo con música en el tamaño Small",
    cap_island="Dynamic Island en una pantalla sin notch, con la bandeja de archivos",
    h_install="Instalación",
    install=[
        "Descarga **[MagicNotch.dmg]({dl})** de la [última versión]({rel}).",
        "Abre el DMG y arrastra **Magic Notch** a **Aplicaciones**.",
        "Abre Magic Notch desde Aplicaciones. Funciona en la barra de menús (el icono de la varita mágica), no en el Dock. Haz clic en la varita para abrir el notch, o clic derecho para los ajustes y el menú.",
        "Pasa el puntero sobre el notch o haz clic para abrirlo. Pulsa **⇧⌘V** en cualquier lugar para ver el historial del portapapeles.",
    ],
    note="Magic Notch está firmada con un Developer ID y notarizada por Apple, así que macOS la abre sin avisos de seguridad.",
    h_update="Actualizar",
    update="Magic Notch busca una nueva versión una vez al día y te pregunta antes de instalarla. También puedes elegir **Buscar actualizaciones…** con clic derecho en el icono de la barra de menús. Las actualizaciones automáticas empiezan en la 0.3.0: si usas la 0.1.0 o la 0.2.0, descarga una vez el nuevo DMG desde [Releases]({rel}), sal de Magic Notch y reemplaza la app en Aplicaciones. Tus ajustes y tu historial se conservan.",
    h_req="Requisitos",
    req=[
        "macOS 26 Tahoe o posterior",
        "Un Mac con Apple silicon. Está pensada para MacBook con notch; en otras pantallas se usa el estilo Dynamic Island.",
        "Disponible en inglés, coreano, japonés, chino simplificado y tradicional, español, francés, alemán, portugués (Brasil) y ruso; usa el idioma de tu Mac, o elige otro en Ajustes → General.",
    ],
    h_perm="Permisos",
    perm_intro='macOS pide cada permiso la primera vez que usas una función que lo necesita. Solo los plugins que instales piden Grabación de pantalla, Micrófono, Cámara o Bluetooth.',
    th_perm="Permiso", th_use="Para qué se usa",
    perms=[
        ('Accesibilidad', 'Pegar en la app activa, mostrar volumen y brillo en el notch, Ajuste de ventanas, desplazamiento automático y teclas en Captura, Limpiar teclado, colocar ventanas en Espacio de trabajo'),
        ('Automatización', 'Abrir apps y colocar ventanas en Espacio de trabajo. Música y Spotify solo si no se puede leer «Ahora suena» de macOS'),
        ('Grabación de pantalla', 'Captura'),
        ('Micrófono', 'Micrófono en grabaciones de pantalla (Captura), detección de palmadas (Espacio de trabajo), dictado (Notas)'),
        ('Reconocimiento de voz', 'Dictado (Notas)'),
        ('Cámara', 'Cámara web en grabaciones de pantalla (Captura), gesto de la mano (Espacio de trabajo)'),
        ('Bluetooth', 'Proximidad del iPhone'),
    ],
    perm_note="Sin Accesibilidad, al elegir un elemento del portapapeles solo se copia, y lo pegas tú.",
    h_shortcuts="Atajos de teclado", th_key="Atajo", th_action="Acción",
    keys=['Abrir el historial del portapapeles', 'Moverse entre elementos', 'Pegar', 'Pegar sin formato', 'Pegar uno de los nueve primeros elementos', 'Cerrar'],
    h_privacy="Privacidad",
    privacy=[
        "Sin cuenta ni analíticas. Todo se queda en tu Mac.",
        "El historial del portapapeles se guarda cifrado con AES-256-GCM en `~/Library/Application Support/MagicNotch/`, y la clave se guarda en tu llavero.",
        "Las notas del plugin Notas se guardan como texto en `~/Library/Application Support/MagicNotch/Memo/`, en un archivo que solo tu cuenta puede leer. No se cifran, así que no guardes contraseñas en ellas.",
        "El dictado de Notas usa el reconocimiento de voz de Apple en este Mac; el audio nunca se guarda ni se envía. La primera vez que dictas en un idioma, macOS descarga su modelo de voz desde Apple. Los plugins Batería y Monitor del sistema solo leen y muestran información; no guardan nada.",
        "Si activas las capturas de macOS en Ajustes → Portapapeles, Magic Notch vigila la carpeta de capturas (normalmente el escritorio) y añade las nuevas al historial cifrado; macOS puede pedir acceso a esa carpeta. El plugin Proximidad del iPhone solo escucha la intensidad de la señal Bluetooth y no guarda información del dispositivo ni ubicación.",
        "Puedes excluir apps en los ajustes y pausar el historial desde la barra de menús.",
        'Peticiones de red: carátulas de Spotify (solo si no se puede leer «Ahora suena» de macOS), una comprobación diaria de la lista de actualizaciones y de plugins en GitHub, y los plugins que decidas descargar. Puedes desactivar la comprobación en Ajustes → Acerca de y las actualizaciones de plugins en Ajustes → Plugins.',
    ],
    h_uninstall="Desinstalar",
    uninstall=[
        "Sal con clic derecho en el icono de la barra de menús (**Salir de Magic Notch**).",
        "Mueve **Magic Notch** de Aplicaciones a la Papelera. Así solo se borra la app: el historial del portapapeles, los plugins y los ajustes se quedan en el Mac, y una reinstalación continúa donde lo dejaste.",
        "Para eliminar Magic Notch por completo (historial del portapapeles, plugins, ajustes, cachés, la clave de cifrado del llavero y los registros de permisos), ejecuta los comandos de abajo en Terminal.{script}",
        "Si activaste **Abrir al iniciar sesión** y Magic Notch sigue en Ajustes del Sistema → General → Ítems de inicio y extensiones, quítalo de ahí.",
        "Después, una instalación nueva vuelve a empezar desde la pantalla de bienvenida.",
    ],
    h_dev="Compilar desde el código fuente",
    dev="Consulta [DEVELOPMENT.md]({dev}) (en coreano).",
    h_plugins='Plugins',
    plugins_intro='Abre **Tienda de plugins…** con clic derecho en el icono de la barra de menús para buscar plugins, leer su descripción y ver capturas, y pulsa **Instalar extensión**. También puedes instalarlos en **Ajustes → Plugins** o durante la configuración inicial. Se descargan de las versiones de este proyecto, están firmados por el desarrollador de Magic Notch y se actualizan solos, sin actualizar la app.',
    th_plugin='Plugin',
    th_what='Qué hace',
    keys_note='En **Ajustes → Atajos de teclado** puedes cambiarlos y añadir atajos para abrir el notch y la bandeja de archivos, pausar el historial del portapapeles y abrir Ajustes. Si uno coincide con una función rápida de macOS, Magic Notch te dice cuál es y abre el ajuste de macOS. Cuando activas un plugin, sus atajos aparecen en el mismo lugar y puedes asignarlos, cambiarlos o desactivarlos allí. Los atajos predeterminados están en la guía de cada plugin (ver [Plugins](#plugins)).',
    plugins_more='Los atajos de cada plugin se asignan o cambian en **Ajustes → Atajos de teclado**, y también aparecen al pie de la página de ajustes del plugin. La mayoría de los plugins necesitan Magic Notch 1.3 o posterior; si uno no aparece en la tienda, actualiza primero la app. Cada guía explica cómo usar el plugin, con capturas, atajos, ajustes y permisos. Instalación, actualizaciones y solución de problemas: [Todos los plugins]({plugins_index}).',
    update_plugins='Los plugins se actualizan por separado, en segundo plano.',
)

T["fr"] = dict(
    tagline="Transformez l’encoche de votre MacBook en espace de travail : la musique en cours, l’historique du presse-papiers, un plateau de fichiers et les indicateurs système, là où votre regard se pose déjà.",
    download="Télécharger",
    req_line="macOS 26 Tahoe ou ultérieur · puce Apple · notarisée par Apple",
    cap_home="Accueil : lecture en cours, état et dernières copies",
    h_features="Fonctionnalités",
    features=[
        ("Lecture en cours", "Pochette, progression et commandes pour tout ce qui apparaît dans « À l’écoute » de macOS : Musique, Spotify, navigateurs (YouTube, etc.) et autres apps. Pendant la lecture, l’encoche repliée affiche la pochette et un égaliseur animé."),
        ("Historique du presse-papiers", "Retrouvez tout ce que vous copiez, y compris le texte dans les images (OCR). Épinglez, ajoutez aux favoris et étiquetez, puis collez avec ↩ ou ⌘1–⌘9. Les captures prises avec ⌘⇧3 ou ⌘⇧4 peuvent aussi y être ajoutées."),
        ("Confidentielle par défaut", "L’historique est chiffré sur votre Mac. Les mots de passe, les éléments masqués, les clés d’API et les clés privées ne sont jamais enregistrés."),
        ("Plateau de fichiers", "Déposez des fichiers sur l’encoche pour les garder sous la main, puis faites-les glisser vers n’importe quelle app."),
        ("Indicateurs système", "Le volume et la luminosité s’affichent dans l’encoche au lieu du grand indicateur système. La batterie des AirPods, les changements de sortie audio, le Wi‑Fi et le VPN apparaissent brièvement à côté."),
        ("À votre goût", "Noir, comme l’encoche matérielle, ou Liquid Glass. Taille Small, Medium ou Max, avec un accueil limité à la musique en taille Small. Choisissez dans les réglages les boutons de plug-ins et les apps de la barre du haut de l’encoche, et leur ordre."),
        ("Même sans encoche", "Sur les écrans externes, une pastille de style Dynamic Island que vous pouvez déplacer et redimensionner."),
        ('Plug-ins', 'N’ajoutez que l’essentiel : placement des fenêtres, barre des menus rangée, capture et enregistrement de l’écran, compression compatible Windows, mémos avec dictée, maintien en éveil, chronomètre et Pomodoro, moniteur système, batterie, conversion de fichiers, nettoyage du clavier, un espace de travail qui ouvre vos apps d’un clap, la proximité de l’iPhone et des sons d’événements. Parcourez-les dans la boutique de plug-ins, avec présentation et captures, et installez-les sans mettre à jour l’app.'),
    ],
    h_screens="Captures d’écran",
    shots_note="Les captures utilisent des données d’exemple.",
    cap_clipboard="Historique du presse-papiers avec recherche, filtres, épingles et étiquettes",
    cap_activities="À côté de l’encoche repliée : lecture en cours, volume, copié, batterie des AirPods",
    cap_music="Accueil musique seule en taille Small",
    cap_island="Dynamic Island sur un écran sans encoche, avec le plateau de fichiers",
    h_install="Installation",
    install=[
        "Téléchargez **[MagicNotch.dmg]({dl})** depuis la [dernière version]({rel}).",
        "Ouvrez le DMG et faites glisser **Magic Notch** dans **Applications**.",
        "Ouvrez Magic Notch depuis Applications. L’app vit dans la barre des menus (l’icône de baguette magique), pas dans le Dock. Cliquez sur la baguette pour ouvrir l’encoche ; cliquez droit pour les réglages et le menu.",
        "Survolez l’encoche ou cliquez dessus pour l’ouvrir. Appuyez sur **⇧⌘V** n’importe où pour l’historique du presse-papiers.",
    ],
    note="Magic Notch est signée avec un Developer ID et notarisée par Apple : macOS l’ouvre sans avertissement de sécurité.",
    h_update="Mise à jour",
    update="Magic Notch recherche une nouvelle version une fois par jour et vous demande avant de l’installer. Vous pouvez aussi choisir **Rechercher des mises à jour…** d’un clic droit sur l’icône de la barre des menus. Les mises à jour automatiques commencent avec la 0.3.0 : si vous utilisez la 0.1.0 ou la 0.2.0, téléchargez une fois le nouveau DMG depuis [Releases]({rel}), quittez Magic Notch et remplacez l’app dans Applications. Vos réglages et votre historique sont conservés.",
    h_req="Configuration requise",
    req=[
        "macOS 26 Tahoe ou ultérieur",
        "Un Mac avec puce Apple. Conçue pour les MacBook à encoche ; sur les autres écrans, elle prend le style Dynamic Island.",
        "Disponible en anglais, coréen, japonais, chinois simplifié et traditionnel, espagnol, français, allemand, portugais (Brésil) et russe ; l’app suit la langue de votre Mac, ou celle choisie dans Réglages → Général.",
    ],
    h_perm="Autorisations",
    perm_intro='macOS demande chaque autorisation la première fois que vous utilisez une fonction qui en a besoin. Seuls les plug-ins installés demandent l’Enregistrement de l’écran, le Micro, la Caméra ou le Bluetooth.',
    th_perm="Autorisation", th_use="Utilisée pour",
    perms=[
        ('Accessibilité', 'Coller dans l’app au premier plan, volume et luminosité dans l’encoche, Ajustement des fenêtres, défilement automatique et affichage des touches dans Capture, Nettoyage du clavier, placement des fenêtres dans Espace de travail'),
        ('Automatisation', 'Ouvrir les apps et placer les fenêtres dans Espace de travail. Musique et Spotify seulement si « À l’écoute » de macOS est illisible'),
        ('Enregistrement de l’écran', 'Capture'),
        ('Micro', 'Micro dans les enregistrements d’écran (Capture), détection des claps (Espace de travail), dictée (Mémo)'),
        ('Reconnaissance vocale', 'Dictée (Mémo)'),
        ('Caméra', 'Webcam dans les enregistrements d’écran (Capture), geste de la main (Espace de travail)'),
        ('Bluetooth', 'Proximité de l’iPhone'),
    ],
    perm_note="Sans Accessibilité, choisir un élément du presse-papiers le copie seulement ; il vous reste à le coller.",
    h_shortcuts="Raccourcis clavier", th_key="Raccourci", th_action="Action",
    keys=['Ouvrir l’historique du presse-papiers', 'Parcourir les éléments', 'Coller', 'Coller sans mise en forme', 'Coller l’un des neuf premiers éléments', 'Fermer'],
    h_privacy="Confidentialité",
    privacy=[
        "Pas de compte, pas de statistiques d’usage. Tout reste sur votre Mac.",
        "L’historique du presse-papiers est chiffré en AES-256-GCM dans `~/Library/Application Support/MagicNotch/`, et la clé est conservée dans votre trousseau.",
        "Les mémos du plug-in Mémo sont enregistrés en texte dans `~/Library/Application Support/MagicNotch/Memo/`, dans un fichier lisible uniquement par votre compte. Ils ne sont pas chiffrés : n’y notez pas de mots de passe.",
        "La dictée de Mémo utilise la reconnaissance vocale d’Apple sur ce Mac ; l’audio n’est jamais enregistré ni envoyé. À la première dictée dans une langue, macOS télécharge son modèle vocal depuis Apple. Les plug-ins Batterie et Moniteur système ne font que lire et afficher des informations ; rien n’est enregistré.",
        "Si vous activez les captures macOS dans Réglages → Presse-papiers, Magic Notch surveille le dossier des captures (en général le Bureau) et ajoute les nouvelles à l’historique chiffré ; macOS peut demander l’accès à ce dossier. Le plug-in Proximité de l’iPhone n’écoute que la force du signal Bluetooth et n’enregistre ni info d’appareil ni position.",
        "Vous pouvez exclure des apps dans les réglages et mettre l’historique en pause depuis la barre des menus.",
        'Requêtes réseau : pochettes Spotify (seulement si « À l’écoute » de macOS est illisible), une vérification quotidienne de la liste des mises à jour et de la liste des plug-ins sur GitHub, et les plug-ins que vous choisissez de télécharger. Désactivez la vérification dans Réglages → À propos et les mises à jour des plug-ins dans Réglages → Plug-ins.',
    ],
    h_uninstall="Désinstallation",
    uninstall=[
        "Quittez d’un clic droit sur l’icône de la barre des menus (**Quitter Magic Notch**).",
        "Placez **Magic Notch** d’Applications dans la Corbeille. Seule l’app est supprimée : l’historique du presse-papiers, les plug-ins et les réglages restent sur le Mac, et une réinstallation reprend là où vous en étiez.",
        "Pour supprimer complètement Magic Notch (historique du presse-papiers, plug-ins, réglages, caches, clé de chiffrement du trousseau et autorisations), exécutez les commandes ci-dessous dans Terminal.{script}",
        "Si vous aviez activé **Ouvrir à la connexion** et que Magic Notch figure encore dans Réglages Système → Général → Ouverture et extensions, retirez-le.",
        "Ensuite, une nouvelle installation repart de l’écran de bienvenue.",
    ],
    h_dev="Compiler depuis les sources",
    dev="Voir [DEVELOPMENT.md]({dev}) (en coréen).",
    h_plugins='Plug-ins',
    plugins_intro='Ouvrez **Boutique de plug-ins…** d’un clic droit sur l’icône de la barre des menus pour chercher des plug-ins, lire leur présentation et voir des captures, puis cliquez sur **Installer l’extension**. Vous pouvez aussi les installer dans **Réglages → Plug-ins** ou pendant la configuration. Ils proviennent des versions de ce projet, sont signés par le développeur de Magic Notch et se mettent à jour seuls, sans mise à jour de l’app.',
    th_plugin='Plug-in',
    th_what='Fonction',
    keys_note='Dans **Réglages → Raccourcis clavier**, vous pouvez les modifier et ajouter des raccourcis pour ouvrir l’encoche et le plateau de fichiers, suspendre l’historique du presse-papiers et ouvrir les Réglages. Si l’un d’eux entre en conflit avec un raccourci macOS, Magic Notch indique lequel et ouvre le réglage macOS. Quand un plug-in est activé, ses raccourcis apparaissent au même endroit : vous pouvez les définir, les modifier ou les désactiver. Les raccourcis par défaut figurent dans le guide de chaque plug-in (voir [Plug-ins](#plug-ins)).',
    plugins_more='Les raccourcis de chaque plug-in se définissent ou se modifient dans **Réglages → Raccourcis clavier**, et apparaissent aussi en bas de sa page de réglages. La plupart des plug-ins nécessitent Magic Notch 1.3 ou ultérieur ; si l’un n’apparaît pas dans la boutique, mettez d’abord l’app à jour. Chaque guide explique comment utiliser le plug-in, avec captures, raccourcis, réglages et autorisations. Installation, mises à jour et dépannage : [Tous les plug-ins]({plugins_index}).',
    update_plugins='Les plug-ins se mettent à jour séparément, en arrière-plan.',
)

T["de"] = dict(
    tagline="Macht die Notch deines MacBook zum Arbeitsbereich: was gerade läuft, Zwischenablage-Verlauf, eine Dateiablage und System-Anzeigen – genau dort, wo du ohnehin hinschaust.",
    download="Herunterladen",
    req_line="macOS 26 Tahoe oder neuer · Apple Chip · von Apple notarisiert",
    cap_home="Start: aktuelle Wiedergabe, Status und zuletzt Kopiertes",
    h_features="Funktionen",
    features=[
        ("Aktuelle Wiedergabe", "Cover, Fortschritt und Steuerung für alles, was macOS unter „Aktuelle Wiedergabe“ führt: Musik, Spotify, Browser (YouTube usw.) und andere Apps. Während etwas läuft, zeigt die eingeklappte Notch das Cover und einen Live-Equalizer."),
        ("Zwischenablage-Verlauf", "Durchsuche alles, was du kopierst, auch Text in Bildern (OCR). Einträge anheften, favorisieren und taggen, dann mit ↩ oder ⌘1–⌘9 einsetzen. Auch mit ⌘⇧3 oder ⌘⇧4 aufgenommene Bildschirmfotos lassen sich aufnehmen."),
        ("Standardmäßig privat", "Der Verlauf wird auf deinem Mac verschlüsselt. Passwörter, verborgene Einträge, API-Schlüssel und private Schlüssel werden nie gespeichert."),
        ("Dateiablage", "Lege Dateien auf der Notch ab und ziehe sie später in jede beliebige App."),
        ("System-Anzeigen", "Lautstärke und Helligkeit erscheinen in der Notch statt der großen Systemeinblendung. AirPods-Akku, Wechsel des Audioausgangs, WLAN und VPN werden kurz daneben angezeigt."),
        ("Dein Look", "Schwarz wie die echte Notch oder Liquid Glass. Größe Small, Medium oder Max, mit einer reinen Musikansicht bei Small. Welche Plug-in-Tasten und Apps in der oberen Leiste der Notch stehen und in welcher Reihenfolge, legst du in den Einstellungen fest."),
        ("Auch ohne Notch", "Externe Displays bekommen eine Pille im Dynamic-Island-Stil, die du verschieben und skalieren kannst."),
        ('Plug-ins', 'Installiere nur, was du brauchst: Fenster anordnen, aufgeräumte Menüleiste, Bildschirmfotos und -aufnahmen, Windows-kompatibles Komprimieren, Notizen mit Diktat, Wachhalten, Stoppuhr und Pomodoro, Systemmonitor, Batterie, Dateien umwandeln, Tastatur reinigen, einen Arbeitsbereich, der deine Apps per Klatschen öffnet, iPhone-Nähe und Ereignistöne. Stöbere im Plug-in-Store mit Beschreibungen und Bildschirmfotos und installiere ohne App-Update.'),
    ],
    h_screens="Bildschirmfotos",
    shots_note="Die Bildschirmfotos zeigen Beispieldaten.",
    cap_clipboard="Zwischenablage-Verlauf mit Suche, Filtern, Anheften und Tags",
    cap_activities="Neben der eingeklappten Notch: aktuelle Wiedergabe, Lautstärke, kopiert, AirPods-Akku",
    cap_music="Reine Musikansicht in der Größe Small",
    cap_island="Dynamic Island auf einem Display ohne Notch, mit der Dateiablage",
    h_install="Installation",
    install=[
        "Lade **[MagicNotch.dmg]({dl})** aus dem [neuesten Release]({rel}) herunter.",
        "Öffne die DMG und ziehe **Magic Notch** in den Ordner **Programme**.",
        "Öffne Magic Notch aus dem Ordner Programme. Die App läuft in der Menüleiste (Zauberstab-Symbol), nicht im Dock. Ein Klick auf den Zauberstab öffnet die Notch, ein Rechtsklick die Einstellungen und das Menü.",
        "Bewege den Zeiger über die Notch oder klicke darauf, um sie zu öffnen. Drücke überall **⇧⌘V** für den Zwischenablage-Verlauf.",
    ],
    note="Magic Notch ist mit einer Developer ID signiert und von Apple notarisiert, daher öffnet macOS sie ohne Sicherheitswarnung.",
    h_update="Aktualisieren",
    update="Magic Notch sucht einmal täglich nach einer neuen Version und fragt vor der Installation nach. Du kannst auch per Rechtsklick auf das Menüleistensymbol **Nach Updates suchen …** wählen. Automatische Updates gibt es ab 0.3.0: Wenn du 0.1.0 oder 0.2.0 verwendest, lade das neue DMG einmal unter [Releases]({rel}) herunter, beende Magic Notch und ersetze die App im Ordner „Programme“. Einstellungen und Verlauf bleiben erhalten.",
    h_req="Voraussetzungen",
    req=[
        "macOS 26 Tahoe oder neuer",
        "Ein Mac mit Apple Chip. Gemacht für MacBooks mit Notch; auf anderen Displays erscheint der Dynamic-Island-Stil.",
        "Verfügbar auf Englisch, Koreanisch, Japanisch, vereinfachtem und traditionellem Chinesisch, Spanisch, Französisch, Deutsch, Portugiesisch (Brasilien) und Russisch – passend zur Sprache deines Mac oder wählbar unter Einstellungen → Allgemein.",
    ],
    h_perm="Berechtigungen",
    perm_intro='macOS fragt nach jeder Berechtigung, sobald du eine Funktion zum ersten Mal nutzt, die sie braucht. Bildschirmaufnahme, Mikrofon, Kamera und Bluetooth fragen nur installierte Plug-ins an.',
    th_perm="Berechtigung", th_use="Wofür",
    perms=[
        ('Bedienungshilfen', 'Einsetzen in die aktive App, Lautstärke und Helligkeit in der Notch, Fensteranordnung, automatisches Scrollen und Tastenanzeige in Aufnahme, Tastatur reinigen, Fenster platzieren in Arbeitsbereich'),
        ('Automation', 'Apps öffnen und Fenster platzieren in Arbeitsbereich. Musik und Spotify nur, wenn „Aktuelle Wiedergabe“ von macOS nicht lesbar ist'),
        ('Bildschirmaufnahme', 'Aufnahme'),
        ('Mikrofon', 'Mikrofon in Bildschirmaufnahmen (Aufnahme), Klatscherkennung (Arbeitsbereich), Diktat (Notizen)'),
        ('Spracherkennung', 'Diktat (Notizen)'),
        ('Kamera', 'Webcam in Bildschirmaufnahmen (Aufnahme), Handgeste (Arbeitsbereich)'),
        ('Bluetooth', 'iPhone-Nähe'),
    ],
    perm_note="Ohne Bedienungshilfen wird ein gewählter Eintrag nur kopiert, und du setzt ihn selbst ein.",
    h_shortcuts="Tastaturkurzbefehle", th_key="Kurzbefehl", th_action="Aktion",
    keys=['Zwischenablage-Verlauf öffnen', 'Durch Einträge bewegen', 'Einsetzen', 'Ohne Formatierung einsetzen', 'Einen der ersten neun Einträge direkt einsetzen', 'Schließen'],
    h_privacy="Datenschutz",
    privacy=[
        "Kein Konto, keine Analysen. Alles bleibt auf deinem Mac.",
        "Der Zwischenablage-Verlauf wird mit AES-256-GCM verschlüsselt in `~/Library/Application Support/MagicNotch/` gespeichert, der Schlüssel liegt in deinem Schlüsselbund.",
        "Notizen des Notizen-Plug-ins werden als Text in `~/Library/Application Support/MagicNotch/Memo/` gespeichert, in einer Datei, die nur dein Benutzerkonto lesen kann. Sie sind nicht verschlüsselt – notiere dort keine Passwörter.",
        "Das Diktat in Notizen nutzt die Spracherkennung von Apple auf diesem Mac; der Ton wird nie gespeichert oder gesendet. Beim ersten Diktat in einer Sprache lädt macOS das Sprachmodell von Apple. Die Plug-ins Batterie und Systemmonitor lesen und zeigen nur Informationen an und speichern nichts.",
        "Wenn du unter Einstellungen → Zwischenablage macOS-Bildschirmfotos einschaltest, beobachtet Magic Notch den Ordner für Bildschirmfotos (meist den Schreibtisch) und fügt neue dem verschlüsselten Verlauf hinzu; macOS fragt eventuell nach Zugriff auf den Ordner. Das Plug-in iPhone-Nähe hört nur die Bluetooth-Signalstärke und speichert weder Geräteinfos noch Standorte.",
        "Du kannst in den Einstellungen Apps ausschließen und den Verlauf über die Menüleiste pausieren.",
        'Netzwerkanfragen: Spotify-Cover (nur, wenn „Aktuelle Wiedergabe“ von macOS nicht lesbar ist), eine tägliche Prüfung der Update-Liste und der Plug-in-Liste auf GitHub sowie Plug-ins, die du herunterlädst. Die Update-Prüfung lässt sich unter Einstellungen → Info, Plug-in-Updates unter Einstellungen → Plug-ins ausschalten.',
    ],
    h_uninstall="Deinstallieren",
    uninstall=[
        "Beende die App per Rechtsklick auf das Menüleistensymbol (**Magic Notch beenden**).",
        "Bewege **Magic Notch** aus dem Ordner Programme in den Papierkorb. Damit wird nur die App entfernt: Zwischenablage-Verlauf, Plug-ins und Einstellungen bleiben auf dem Mac, und eine Neuinstallation macht dort weiter.",
        "Um Magic Notch vollständig zu entfernen (Zwischenablage-Verlauf, Plug-ins, Einstellungen, Caches, den Schlüssel im Schlüsselbund und die Berechtigungen), führe die Befehle unten im Terminal aus.{script}",
        "Wenn du **Beim Anmelden öffnen** aktiviert hattest und Magic Notch noch unter Systemeinstellungen → Allgemein → Anmeldeobjekte & Erweiterungen steht, entferne es dort.",
        "Danach beginnt eine neue Installation wieder mit dem Willkommensbildschirm.",
    ],
    h_dev="Aus dem Quellcode bauen",
    dev="Siehe [DEVELOPMENT.md]({dev}) (auf Koreanisch).",
    h_plugins='Plug-ins',
    plugins_intro='Öffne **Plug-in-Store …** per Rechtsklick auf das Menüleistensymbol, um Plug-ins zu suchen, Beschreibungen und Bildschirmfotos anzusehen, und klicke auf **Erweiterung installieren**. Du kannst sie auch unter **Einstellungen → Plug-ins** oder bei der Einrichtung installieren. Sie stammen aus den Releases dieses Projekts, sind vom Entwickler von Magic Notch signiert und aktualisieren sich ohne App-Update selbst.',
    th_plugin='Plug-in',
    th_what='Funktion',
    keys_note='Unter **Einstellungen → Tastaturkurzbefehle** kannst du diese ändern und Kurzbefehle zum Öffnen der Notch und der Dateiablage, zum Pausieren des Zwischenablage-Verlaufs und zum Öffnen der Einstellungen hinzufügen. Kollidiert einer mit einem macOS-Kurzbefehl, zeigt Magic Notch an, mit welchem, und öffnet die macOS-Einstellung. Ist ein Plug-in eingeschaltet, erscheinen seine Kurzbefehle an derselben Stelle – dort kannst du sie festlegen, ändern oder ausschalten. Die Standardkurzbefehle stehen in der jeweiligen Anleitung (siehe [Plug-ins](#plug-ins)).',
    plugins_more='Die Kurzbefehle jedes Plug-ins legst du unter **Einstellungen → Tastaturkurzbefehle** fest oder änderst sie dort; sie stehen auch unten auf seiner Einstellungsseite. Die meisten Plug-ins brauchen Magic Notch 1.3 oder neuer – erscheint eines nicht im Store, aktualisiere zuerst die App. Jede Anleitung erklärt die Bedienung mit Bildschirmfotos, Tastenkürzeln, Einstellungen und Berechtigungen. Installation, Updates und Fehlerbehebung: [Alle Plug-ins]({plugins_index}).',
    update_plugins='Plug-ins werden separat im Hintergrund aktualisiert.',
)

T["pt-BR"] = dict(
    tagline="Transforme o notch do seu MacBook em um espaço de trabalho: o que está tocando, o histórico da área de transferência, uma bandeja de arquivos e os indicadores do sistema, bem onde você já olha.",
    download="Baixar",
    req_line="macOS 26 Tahoe ou posterior · Apple silicon · Notarizado pela Apple",
    cap_home="Início: tocando agora, status e cópias recentes",
    h_features="Recursos",
    features=[
        ("Tocando agora", "Capa, progresso e controles para tudo o que aparece em “Reproduzindo” no macOS: Música, Spotify, navegadores (YouTube e outros) e outros apps. Enquanto algo toca, o notch recolhido mostra a capa e um equalizador animado."),
        ("Histórico da área de transferência", "Pesquise tudo o que você copia, inclusive o texto dentro de imagens (OCR). Fixe, favorite e marque itens com tags, depois cole com ↩ ou ⌘1–⌘9. Capturas feitas com ⌘⇧3 ou ⌘⇧4 também podem entrar."),
        ("Privado por padrão", "O histórico é criptografado no seu Mac. Senhas, itens ocultos, chaves de API e chaves privadas nunca são salvos."),
        ("Bandeja de arquivos", "Solte arquivos no notch para deixá-los à mão e depois arraste-os para qualquer app."),
        ("Indicadores do sistema", "Volume e brilho aparecem no notch em vez do indicador grande do sistema. Bateria dos AirPods, mudanças de saída de áudio, Wi‑Fi e VPN aparecem rapidamente ao lado."),
        ("Do seu jeito", "Preto, igual ao notch físico, ou Liquid Glass. Tamanho Small, Medium ou Max, com um início só de música no tamanho Small. Escolha nos Ajustes quais botões de plugins e apps ficam na barra superior do notch, e em que ordem."),
        ("Funciona sem notch", "Telas externas ganham uma pílula no estilo Dynamic Island que você pode mover e redimensionar."),
        ('Plugins', 'Adicione só o que precisa: organização de janelas, barra de menus arrumada, captura e gravação de tela, compactação compatível com Windows, notas com ditado, manter acordado, cronômetro e Pomodoro, monitor do sistema, bateria, conversão de arquivos, limpeza do teclado, um espaço de trabalho que abre seus apps com uma palma, proximidade do iPhone e sons de eventos. Explore-os na loja de plugins, com descrição e capturas, e instale sem atualizar o app.'),
    ],
    h_screens="Capturas de tela",
    shots_note="As capturas usam dados de exemplo.",
    cap_clipboard="Histórico da área de transferência com busca, filtros, fixados e tags",
    cap_activities="Ao lado do notch recolhido: tocando agora, volume, copiado, bateria dos AirPods",
    cap_music="Início só de música no tamanho Small",
    cap_island="Dynamic Island em uma tela sem notch, com a bandeja de arquivos",
    h_install="Instalação",
    install=[
        "Baixe **[MagicNotch.dmg]({dl})** da [versão mais recente]({rel}).",
        "Abra o DMG e arraste o **Magic Notch** para **Aplicativos**.",
        "Abra o Magic Notch em Aplicativos. Ele fica na barra de menus (ícone de varinha mágica), não no Dock. Clique na varinha para abrir o notch, ou com o botão direito para os ajustes e o menu.",
        "Passe o ponteiro sobre o notch ou clique nele para abrir. Pressione **⇧⌘V** em qualquer lugar para ver o histórico da área de transferência.",
    ],
    note="O Magic Notch é assinado com um Developer ID e notarizado pela Apple, então o macOS o abre sem aviso de segurança.",
    h_update="Atualização",
    update="O Magic Notch procura uma nova versão uma vez por dia e pergunta antes de instalar. Você também pode escolher **Buscar Atualizações…** clicando com o botão direito no ícone da barra de menus. As atualizações automáticas começam na 0.3.0: se você usa a 0.1.0 ou a 0.2.0, baixe uma vez o novo DMG em [Releases]({rel}), encerre o Magic Notch e substitua o app em Aplicativos. Seus ajustes e seu histórico são mantidos.",
    h_req="Requisitos",
    req=[
        "macOS 26 Tahoe ou posterior",
        "Um Mac com Apple silicon. Feito para MacBooks com notch; em outras telas, aparece no estilo Dynamic Island.",
        "Disponível em inglês, coreano, japonês, chinês simplificado e tradicional, espanhol, francês, alemão, português (Brasil) e russo; segue o idioma do seu Mac, ou escolha outro em Ajustes → Geral.",
    ],
    h_perm="Permissões",
    perm_intro='O macOS pede cada permissão na primeira vez que você usa um recurso que precisa dela. Só os plugins instalados pedem Gravação de tela, Microfone, Câmera ou Bluetooth.',
    th_perm="Permissão", th_use="Para que serve",
    perms=[
        ('Acessibilidade', 'Colar no app em primeiro plano, volume e brilho no notch, Ajuste de janelas, rolagem automática e exibição de teclas na Captura, Limpeza do teclado, posicionar janelas no Espaço de trabalho'),
        ('Automação', 'Abrir apps e posicionar janelas no Espaço de trabalho. Música e Spotify só quando o “Reproduzindo” do macOS não pode ser lido'),
        ('Gravação de tela', 'Captura'),
        ('Microfone', 'Microfone em gravações de tela (Captura), detecção de palmas (Espaço de trabalho), ditado (Notas)'),
        ('Reconhecimento de fala', 'Ditado (Notas)'),
        ('Câmera', 'Webcam em gravações de tela (Captura), gesto com a mão (Espaço de trabalho)'),
        ('Bluetooth', 'Proximidade do iPhone'),
    ],
    perm_note="Sem Acessibilidade, escolher um item da área de transferência apenas o copia; aí é só colar.",
    h_shortcuts="Atalhos de teclado", th_key="Atalho", th_action="Ação",
    keys=['Abrir o histórico da área de transferência', 'Navegar pelos itens', 'Colar', 'Colar sem formatação', 'Colar um dos nove primeiros itens', 'Fechar'],
    h_privacy="Privacidade",
    privacy=[
        "Sem conta e sem coleta de dados de uso. Tudo fica no seu Mac.",
        "O histórico da área de transferência é salvo criptografado com AES-256-GCM em `~/Library/Application Support/MagicNotch/`, e a chave fica nas suas Chaves.",
        "As notas do plugin Notas ficam salvas como texto em `~/Library/Application Support/MagicNotch/Memo/`, num arquivo que só a sua conta pode ler. Elas não são criptografadas, então não guarde senhas nelas.",
        "O ditado de Notas usa o reconhecimento de fala da Apple neste Mac; o áudio nunca é salvo nem enviado. Na primeira vez que você dita em um idioma, o macOS baixa o modelo de voz da Apple. Os plugins Bateria e Monitor do sistema só leem e mostram informações; nada é salvo.",
        "Se você ativar as capturas do macOS em Ajustes → Área de transferência, o Magic Notch observa a pasta das capturas (geralmente a Mesa) e adiciona as novas ao histórico criptografado; o macOS pode pedir acesso a essa pasta. O plugin Proximidade do iPhone só escuta a intensidade do sinal Bluetooth e não salva informações do dispositivo nem localização.",
        "Você pode excluir apps nos ajustes e pausar o histórico pela barra de menus.",
        'Solicitações de rede: capas do Spotify (só se não for possível ler o “Reproduzindo” do macOS), uma verificação diária da lista de atualizações e da lista de plugins no GitHub, e os plugins que você escolher baixar. Desative a verificação em Ajustes → Sobre e as atualizações de plugins em Ajustes → Plugins.',
    ],
    h_uninstall="Desinstalação",
    uninstall=[
        "Encerre clicando com o botão direito no ícone da barra de menus (**Encerrar Magic Notch**).",
        "Mova o **Magic Notch** de Aplicativos para o Lixo. Isso remove só o app: o histórico da área de transferência, os plugins e os ajustes continuam no Mac, e uma reinstalação continua de onde você parou.",
        "Para remover o Magic Notch por completo (histórico da área de transferência, plugins, ajustes, caches, a chave de criptografia nas Chaves e os registros de permissões), execute os comandos abaixo no Terminal.{script}",
        "Se você ativou **Abrir ao iniciar sessão** e o Magic Notch ainda aparece em Ajustes do Sistema → Geral → Itens de Início e Extensões, remova-o de lá.",
        "Depois disso, uma nova instalação começa de novo pela tela de boas-vindas.",
    ],
    h_dev="Compilar a partir do código-fonte",
    dev="Veja [DEVELOPMENT.md]({dev}) (em coreano).",
    h_plugins='Plugins',
    plugins_intro='Abra **Loja de plugins…** clicando com o botão direito no ícone da barra de menus para buscar plugins, ler a descrição e ver capturas, e clique em **Instalar extensão**. Também é possível instalar em **Ajustes → Plugins** ou durante a configuração. Eles vêm das versões deste projeto, são assinados pelo desenvolvedor do Magic Notch e se atualizam sozinhos, sem atualizar o app.',
    th_plugin='Plugin',
    th_what='O que faz',
    keys_note='Em **Ajustes → Atalhos de teclado**, você pode alterá-los e adicionar atalhos para abrir o notch e a bandeja de arquivos, pausar o histórico da área de transferência e abrir os Ajustes. Se algum conflitar com um atalho do macOS, o Magic Notch mostra qual é e abre o ajuste do macOS. Quando um plugin está ativado, os atalhos dele aparecem no mesmo lugar, onde você pode defini-los, alterá-los ou desativá-los. Os atalhos padrão estão no guia de cada plugin (veja [Plugins](#plugins)).',
    plugins_more='Os atalhos de cada plugin podem ser definidos ou alterados em **Ajustes → Atalhos de teclado** e também aparecem no rodapé da página de ajustes do plugin. A maioria dos plugins precisa do Magic Notch 1.3 ou posterior; se algum não aparecer na loja, atualize o app primeiro. Cada guia explica como usar o plugin, com capturas, atalhos, ajustes e permissões. Instalação, atualizações e solução de problemas: [Todos os plugins]({plugins_index}).',
    update_plugins='Os plugins se atualizam separadamente, em segundo plano.',
)

T["ru"] = dict(
    tagline="Превращает вырез MacBook в рабочее пространство: что сейчас играет, история буфера обмена, лоток для файлов и системные индикаторы — прямо там, куда вы и так смотрите.",
    download="Скачать",
    req_line="macOS 26 Tahoe или новее · Apple silicon · заверено Apple",
    cap_home="Главная: что играет, состояние и последние копии",
    h_features="Возможности",
    features=[
        ("Сейчас играет", "Обложка, прогресс и управление для всего, что macOS выводит в «Исполняется»: «Музыки», Spotify, браузеров (YouTube и других) и других приложений. Пока что-то играет, на свёрнутом вырезе видны обложка и живой эквалайзер."),
        ("История буфера обмена", "Поиск по всему скопированному, включая текст на изображениях (OCR). Закрепляйте, добавляйте в избранное и помечайте тегами, а затем вставляйте через ↩ или ⌘1–⌘9. Можно добавлять и снимки, сделанные ⌘⇧3 или ⌘⇧4."),
        ("Приватно по умолчанию", "История шифруется на вашем Mac. Пароли, скрытые элементы, API-ключи и закрытые ключи не сохраняются."),
        ("Лоток для файлов", "Перетащите файлы на вырез, чтобы держать их под рукой, а потом перенесите в любое приложение."),
        ("Системные индикаторы", "Громкость и яркость отображаются в вырезе вместо крупного системного индикатора. Заряд AirPods, смена аудиовыхода, Wi‑Fi и VPN ненадолго появляются рядом."),
        ("Ваш стиль", "Чёрный, как аппаратный вырез, или Liquid Glass. Размер Small, Medium или Max; в размере Small на главной только музыка. Какие кнопки плагинов и приложения стоят на верхней панели выреза и в каком порядке, выбирается в настройках."),
        ("Работает и без выреза", "На внешних мониторах появляется «пилюля» в стиле Dynamic Island, которую можно перемещать и менять в размере."),
        ('Плагины', 'Устанавливайте только нужное: расстановку окон, порядок в строке меню, снимки и запись экрана, архивы для Windows, заметки с диктовкой, режим без сна, секундомер и помодоро, системный монитор, аккумулятор, конвертер файлов, очистку клавиатуры, рабочее пространство, которое открывает приложения хлопком, близость iPhone и звуки событий. Смотрите описания и снимки экрана в магазине плагинов и устанавливайте без обновления приложения.'),
    ],
    h_screens="Снимки экрана",
    shots_note="На снимках — примерные данные.",
    cap_clipboard="История буфера обмена с поиском, фильтрами, закреплением и тегами",
    cap_activities="Рядом со свёрнутым вырезом: что играет, громкость, «скопировано», заряд AirPods",
    cap_music="Главная только с музыкой в размере Small",
    cap_island="Dynamic Island на мониторе без выреза, с лотком для файлов",
    h_install="Установка",
    install=[
        "Скачайте **[MagicNotch.dmg]({dl})** из [последнего релиза]({rel}).",
        "Откройте DMG и перетащите **Magic Notch** в папку **Программы**.",
        "Откройте Magic Notch из папки «Программы». Приложение работает в строке меню (значок волшебной палочки), а не в Dock. Щелчок по палочке открывает вырез, правый щелчок — настройки и меню.",
        "Наведите указатель на вырез или нажмите на него, чтобы открыть. Нажмите **⇧⌘V** где угодно, чтобы открыть историю буфера обмена.",
    ],
    note="Magic Notch подписано Developer ID и заверено Apple, поэтому macOS открывает его без предупреждений безопасности.",
    h_update="Обновление",
    update="Magic Notch раз в день проверяет наличие новой версии и спрашивает перед установкой. Можно также выбрать **Проверить обновления…**, щёлкнув правой кнопкой по значку в строке меню. Автообновление работает начиная с 0.3.0: если у вас 0.1.0 или 0.2.0, один раз скачайте новый DMG со страницы [Releases]({rel}), завершите Magic Notch и замените приложение в папке «Программы». Настройки и история сохранятся.",
    h_req="Системные требования",
    req=[
        "macOS 26 Tahoe или новее",
        "Mac с Apple silicon. Создано для MacBook с вырезом; на других мониторах используется стиль Dynamic Island.",
        "Доступно на английском, корейском, японском, упрощённом и традиционном китайском, испанском, французском, немецком, португальском (Бразилия) и русском — язык выбирается по настройкам Mac или в разделе «Настройки» → «Основные».",
    ],
    h_perm="Разрешения",
    perm_intro='macOS запрашивает каждое разрешение, когда вы впервые используете функцию, которой оно нужно. Запись экрана, микрофон, камеру и Bluetooth запрашивают только установленные плагины.',
    th_perm="Разрешение", th_use="Для чего",
    perms=[
        ('Универсальный доступ', 'Вставка в активное приложение, громкость и яркость в вырезе, упорядочивание окон, автопрокрутка и показ нажатий в «Снимках», «Очистка клавиатуры», расстановка окон в «Рабочем пространстве»'),
        ('Автоматизация', 'Открытие приложений и расстановка окон в «Рабочем пространстве». «Музыка» и Spotify — только если не удаётся прочитать «Исполняется» macOS'),
        ('Запись экрана', '«Снимки»'),
        ('Микрофон', 'Микрофон в записи экрана («Снимки»), распознавание хлопков («Рабочее пространство»), диктовка («Заметки»)'),
        ('Распознавание речи', 'Диктовка («Заметки»)'),
        ('Камера', 'Веб-камера в записи экрана («Снимки»), жест руки («Рабочее пространство»)'),
        ('Bluetooth', '«Близость iPhone»'),
    ],
    perm_note="Без универсального доступа выбранный элемент только копируется в буфер обмена, и вставить его нужно самостоятельно.",
    h_shortcuts="Сочетания клавиш", th_key="Сочетание", th_action="Действие",
    keys=['Открыть историю буфера обмена', 'Перемещаться по записям', 'Вставить', 'Вставить без форматирования', 'Сразу вставить одну из первых девяти записей', 'Закрыть'],
    h_privacy="Конфиденциальность",
    privacy=[
        "Без учётной записи и без сбора статистики. Всё остаётся на вашем Mac.",
        "История буфера обмена хранится в `~/Library/Application Support/MagicNotch/` в зашифрованном виде (AES-256-GCM), а ключ — в связке ключей.",
        "Заметки плагина «Заметки» хранятся текстом в `~/Library/Application Support/MagicNotch/Memo/`, в файле, который может читать только ваша учётная запись. Они не шифруются, поэтому не храните в них пароли.",
        "Диктовка в «Заметках» использует распознавание речи Apple на этом Mac; звук не сохраняется и не отправляется. При первой диктовке на языке macOS скачивает речевую модель с серверов Apple. Плагины «Аккумулятор» и «Системный монитор» только считывают и показывают данные и ничего не сохраняют.",
        "Если включить снимки экрана macOS в разделе «Настройки» → «Буфер обмена», Magic Notch следит за папкой снимков (обычно Рабочий стол) и добавляет новые в зашифрованную историю; macOS может запросить доступ к этой папке. Плагин «Близость iPhone» слушает только уровень Bluetooth-сигнала и не сохраняет данные устройств и местоположение.",
        "В настройках можно исключить приложения, а запись истории — приостановить из строки меню.",
        'Сетевые запросы: обложки Spotify (только если не удаётся прочитать «Исполняется» macOS), ежедневная проверка списка обновлений и списка плагинов на GitHub и загрузка плагинов, которые вы выбрали. Проверку обновлений можно выключить в Настройках → О программе, обновления плагинов — в Настройках → Плагины.',
    ],
    h_uninstall="Удаление",
    uninstall=[
        "Завершите приложение правым щелчком по значку в строке меню (**Завершить Magic Notch**).",
        "Переместите **Magic Notch** из папки «Программы» в Корзину. Так удаляется только само приложение: история буфера обмена, плагины и настройки остаются на Mac, и после переустановки всё продолжится как было.",
        "Чтобы удалить Magic Notch полностью (историю буфера обмена, плагины, настройки, кэши, ключ шифрования в связке ключей и записи о разрешениях), выполните команды ниже в Терминале.{script}",
        "Если вы включали **Открывать при входе** и Magic Notch всё ещё есть в Системных настройках → Основные → Объекты входа и расширения, удалите его там.",
        "После этого новая установка снова начнётся с экрана приветствия.",
    ],
    h_dev="Сборка из исходного кода",
    dev="См. [DEVELOPMENT.md]({dev}) (на корейском).",
    h_plugins='Плагины',
    plugins_intro='Откройте **Магазин плагинов…** правым щелчком по значку в строке меню, найдите плагин, прочитайте описание, посмотрите снимки экрана и нажмите **Установить расширение**. Установить их можно и в **Настройках → Плагины** или при первой настройке. Они берутся из релизов этого проекта, подписаны разработчиком Magic Notch и обновляются сами, без обновления приложения.',
    th_plugin='Плагин',
    th_what='Что делает',
    keys_note='В разделе **Настройки → Сочетания клавиш** их можно изменить и добавить сочетания для открытия выреза и лотка файлов, паузы истории буфера обмена и открытия настроек. Если сочетание совпадает с сочетанием macOS, Magic Notch покажет, с каким именно, и сразу откроет настройку macOS. Когда плагин включён, его сочетания появляются там же — их можно задать, изменить или отключить. Сочетания по умолчанию — в руководстве к каждому плагину (см. [Плагины](#плагины)).',
    plugins_more='Сочетания каждого плагина задаются и меняются в разделе **Настройки → Сочетания клавиш**, а также видны внизу страницы его настроек. Большинству плагинов нужен Magic Notch 1.3 или новее: если плагина нет в магазине, сначала обновите приложение. В каждом руководстве — как пользоваться плагином, снимки экрана, сочетания клавиш, настройки и разрешения. Установка, обновления и решение проблем: [Все плагины]({plugins_index}).',
    update_plugins='Плагины обновляются отдельно, в фоне.',
)


def shields_text(text):
    return quote(text.replace("-", "--").replace("_", "__"), safe="")


# 다운로드 수 배지의 이름. 숫자는 모든 버전의 MagicNotch.dmg(README 다운로드 버튼이 받는 파일)를 받은 횟수의 합이다.
# 앱 안의 자동 업데이트(MagicNotch-<버전>.dmg)와 업데이트·플러그인 목록 확인(appcast.xml, catalog.json)은 세지 않는다.
DOWNLOADS_LABEL = {
    "en": "downloads", "ko": "다운로드", "ja": "ダウンロード", "zh-Hans": "下载量", "zh-Hant": "下載次數",
    "es": "descargas", "fr": "téléchargements", "de": "Downloads", "pt-BR": "downloads", "ru": "загрузки",
}


# 라이선스 항목 (제목, 문장)
LICENSE_TEXT = {
    "en": ("License", "Magic Notch is open source under the [MIT License]({license})."),
    "ko": ("라이선스", "Magic Notch는 [MIT 라이선스]({license})로 공개된 오픈 소스입니다."),
    "ja": ("ライセンス", "Magic Notch は [MIT ライセンス]({license}) のオープンソースです。"),
    "zh-Hans": ("许可证", "Magic Notch 是采用 [MIT 许可证]({license}) 的开源软件。"),
    "zh-Hant": ("授權", "Magic Notch 是採用 [MIT 授權]({license}) 的開源軟體。"),
    "es": ("Licencia", "Magic Notch es de código abierto bajo la [licencia MIT]({license})."),
    "fr": ("Licence", "Magic Notch est un logiciel libre sous [licence MIT]({license})."),
    "de": ("Lizenz", "Magic Notch ist Open Source unter der [MIT-Lizenz]({license})."),
    "pt-BR": ("Licença", "O Magic Notch é de código aberto sob a [licença MIT]({license})."),
    "ru": ("Лицензия", "Magic Notch — проект с открытым исходным кодом под [лицензией MIT]({license})."),
}


# 완전 삭제 명령 (데이터·플러그인·설정·캐시·키체인 키·권한)
UNINSTALL_SCRIPT = [
    "```bash",
    # zsh는 일치하는 파일이 없는 *를 오류로 멈추므로 이름을 하나씩 적는다
    "rm -rf ~/Library/Application\\ Support/MagicNotch ~/Library/Caches/app.magicnotch.MagicNotch \\",
    "       ~/Library/WebKit/app.magicnotch.MagicNotch ~/Library/HTTPStorages/app.magicnotch.MagicNotch \\",
    "       ~/Library/HTTPStorages/app.magicnotch.MagicNotch.binarycookies",
    "defaults delete app.magicnotch.MagicNotch",
    "security delete-generic-password -s app.magicnotch.clipboard >/dev/null",
    "tccutil reset All app.magicnotch.MagicNotch",
    "```",
]


def build(code, path):
    t = T[code]
    depth = path.count("/")
    up = "../" * depth
    icon = f"{up}Design/AppIcon/AppIcon.png"
    shots = f"{up}docs/screenshots/{code}"   # 스크린샷도 언어별 (scripts/screenshots.sh)
    dev = f"{up}DEVELOPMENT.md"
    fmt = dict(dl=DL, rel=REL, dev=dev, license=f"{up}LICENSE")

    links = []
    for other, name, other_path in LANGS:
        if other == code:
            links.append(f"<b>{name}</b>")
        else:
            rel_path = up + other_path
            links.append(f'<a href="{rel_path}">{name}</a>')
    langbar = " · ".join(links)

    downloads_badge = ("https://img.shields.io/github/downloads/Yoy0z-maps/MagicNotch/MagicNotch.dmg"
                       f"?label={quote(DOWNLOADS_LABEL[code], safe='')}&color=7C3AED&logo=github")
    badge = f"https://img.shields.io/badge/{shields_text(t['download'])}-MagicNotch.dmg-7C3AED?style=for-the-badge&logo=apple&logoColor=white"

    def figure(name, caption):
        return f'<p align="center">\n  <img src="{shots}/{name}.jpg" alt="{caption}"><br>\n  <sub>{caption}</sub>\n</p>'

    lines = [
        '<p align="center">',
        f'  <img src="{icon}" width="128" height="128" alt="Magic Notch">',
        "</p>",
        "",
        '<h1 align="center">Magic Notch</h1>',
        "",
        f'<p align="center">{t["tagline"]}</p>',
        "",
        '<p align="center">',
        f'  <a href="{DL}"><img src="{badge}" alt="{t["download"]} MagicNotch.dmg"></a>',
        "</p>",
        "",
        '<p align="center">',
        f'  <a href="{REL}"><img src="{downloads_badge}" alt="{DOWNLOADS_LABEL[code]}"></a>',
        "</p>",
        "",
        f'<p align="center"><sub>{t["req_line"]}</sub></p>',
        "",
        f'<p align="center">{langbar}</p>',
        "",
        figure("home", t["cap_home"]),
        "",
        f"## {t['h_features']}",
        "",
    ]
    lines += [f"- **{title}** — {desc}" for title, desc in t["features"]]
    lines += ["", f"## {t['h_screens']}", "", t["shots_note"], ""]
    for name, key in [("clipboard", "cap_clipboard"), ("activities", "cap_activities"),
                      ("music-only", "cap_music"), ("island-tray", "cap_island")]:
        lines += [figure(name, t[key]), ""]
    guides = f"{up}docs/plugins/{code}"
    lines += [f"## {t['h_plugins']}", "", t["plugins_intro"], "",
              f"| {t['th_plugin']} | {t['th_what']} |", "|---|---|"]
    for pid in PLUGIN_IDS:
        name = plugin_bundle(ROOT, pid).name(code)
        lines.append(f"| [**{name}**]({guides}/{pid}.md) | {plugin_text(ROOT, code)['plugins'][pid]['one']} |")
    lines += ["", t["plugins_more"].format(plugins_index=f"{guides}/README.md"), ""]
    lines += [f"## {t['h_install']}", ""]
    lines += [f"{i}. {step.format(**fmt)}" for i, step in enumerate(t["install"], 1)]
    lines += ["", f"> {t['note']}", "", f"### {t['h_update']}", "", t["update"].format(**fmt) + " " + t["update_plugins"], ""]
    lines += [f"## {t['h_req']}", ""] + [f"- {r}" for r in t["req"]] + [""]
    lines += [f"## {t['h_perm']}", "", t["perm_intro"], "",
              f"| {t['th_perm']} | {t['th_use']} |", "|---|---|"]
    lines += [f"| {name} | {use} |" for name, use in t["perms"]]
    lines += ["", t["perm_note"], ""]
    lines += [f"## {t['h_shortcuts']}", "", f"| {t['th_key']} | {t['th_action']} |", "|---|---|"]
    lines += [f"| {key} | {action} |" for key, action in zip(KEYS, t["keys"])]
    lines += ["", t["keys_note"]]
    lines += ["", f"## {t['h_privacy']}", ""] + [f"- {p}" for p in t["privacy"]]
    lines += ["", f"## {t['h_uninstall']}", ""]
    for i, u in enumerate(t["uninstall"], 1):
        if "{script}" in u:
            # 목록 안의 코드 블록은 세 칸 들여 써야 같은 항목으로 보인다
            lines += [f"{i}. {u.replace('{script}', '')}", ""] + ["   " + x for x in UNINSTALL_SCRIPT] + [""]
        else:
            lines.append(f"{i}. {u}")
    lines += ["", f"## {t['h_dev']}", "", t["dev"].format(**fmt), ""]
    h_license, license_text = LICENSE_TEXT[code]
    lines += [f"## {h_license}", "", license_text.format(**fmt), ""]
    return "\n".join(line for line in lines if line is not None)


for code, _, path in LANGS:
    assert len(T[code]["features"]) == 8 and len(T[code]["keys"]) == 6 and len(T[code]["perms"]) == 7, code
    out = ROOT / path
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(build(code, path))
    print("wrote", path)
