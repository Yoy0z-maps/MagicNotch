# dmgbuild 설정: 배포용 DMG 창 모양 (dist.sh가 사용)
#   dmgbuild -s Resources/dmg/settings.py -D app=<앱 경로> -D background=<배경> -D icon=<볼륨 아이콘> "Magic Notch" <출력.dmg>
# 아이콘 위치는 Design/DMG/BackgroundGenerator.swift의 Layout과 맞춰야 한다.
import os.path

app = defines["app"]
app_name = os.path.basename(app)

format = "UDZO"
filesystem = "HFS+"
files = [app]
symlinks = {"Applications": "/Applications"}
# hide_extensions는 쓰지 않는다: 앱 번들에 Finder 정보(xattr)가 붙어 설치 후 엄격한 서명 검사에 걸린다.
# Finder는 앱 확장자를 기본으로 숨긴다.
icon = defines.get("icon")                       # 마운트된 볼륨 아이콘

background = defines["background"]               # Resources/dmg/background.tiff (Design/DMG에서 만든다)
window_rect = ((200, 140), (640, 420))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
include_icon_view_settings = True
arrange_by = None
icon_size = 112
text_size = 13
label_pos = "bottom"
icon_locations = {
    app_name: (160, 205),
    "Applications": (480, 205),
}
