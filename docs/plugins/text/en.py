# 플러그인 안내 문서 문장 (English)
UI = dict(
    install_line="Install from the menu bar icon → **Plugin Store…** → **{name}** → **Install Extension**.",
    h_shots="Screenshots", h_how="How to use", h_keys="Shortcuts", th_key="Shortcut", th_action="Action",
    h_settings="Settings", settings_intro="Open **Settings → {name}**. Defaults are shown below.",
    th_setting="Setting", th_default="Default", on="On", off="Off",
    h_perms="Permissions", h_notes="Good to know",
    others="Other plugins", all_plugins="All plugins", back="Magic Notch README",
    th_plugin="Plugin", th_what="What it does",
    save_folder="Save folder", desktop="Desktop", clap_toggle="Turn clap detection on or off",
)

INDEX = dict(
    title="Magic Notch plugins",
    intro="Plugins add features to Magic Notch. Install only the ones you want from the Plugin Store, without updating the app. Each guide below explains what the plugin does, with screenshots, shortcuts and settings.",
    h_install="Installing a plugin",
    install=[
        "Click the magic wand icon in the menu bar and choose **Plugin Store…**.",
        "Pick a plugin, or search by name or by what you want to do (for example “zip” or “screenshot”). Each plugin has a description and screenshots.",
        "Click **Install Extension**. The plugin turns on right away. If it needs Accessibility or Screen Recording, a permissions window opens right after installing: click **Allow…** and macOS either asks you or opens the matching page in System Settings. Other permissions, like the microphone or camera, are asked by macOS the first time you use that feature.",
    ],
    manage="To turn a plugin off, open its settings or remove it, use the Plugin Store or **Settings → Plugins**. Plugin settings appear in the Settings sidebar under the plugin's name.",
    h_updates="Updates",
    updates="Magic Notch checks for plugin updates once a day and downloads them in the background (you can turn this off in Settings → Plugins). A downloaded update takes effect the next time Magic Notch opens. Plugins are signed by the Magic Notch developer and verified before they're installed.",
    h_trouble="If something goes wrong",
    trouble=[
        "Hold ⌥ (Option) while opening Magic Notch to start without any plugins. Then turn off or remove the plugin in Settings → Plugins.",
        "If Magic Notch quits while loading a plugin, that plugin is turned off automatically the next time it opens, and the notch tells you which one.",
        "Updating from 0.x? If you used the built-in Magic features, the Magic plugin is installed for you with your settings.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Snap windows to halves, quarters or thirds by dragging or with a shortcut.",
        steps=[
            "Allow **Accessibility** for Magic Notch when asked (or click **Request Permission** in Settings → Window Snap). Moving other apps' windows needs it.",
            "Drag a window by its title bar to an edge or corner of the screen. A preview shows where it will go. Release to snap it.",
            "Or press `⌃⌥` with an arrow or letter key (see the table below). The same layouts are in the menu bar icon → Window Snap.",
        ],
        keys_note="Letters are laid out like the screen: `U` `I` on top, `J` `K` below for quarters; `D` `F` `G` for thirds from left to right; `E` `R` `T` for two-thirds.",
        perms="**Accessibility**, to move and resize other apps' windows.",
        notes=[
            "Drag zones: the left or right edge makes a half, the top edge maximizes, a corner makes a quarter and the bottom edge makes a third.",
            "`⌃⌥⌫` puts the window back to the size it had before you snapped it.",
            "With more than one display, `⌃⌥⌘←` and `⌃⌥⌘→` move the window to the previous or next display.",
            "If Settings shows a shortcut failed to register, another app is already using it. Change it in that app or use dragging.",
        ],
    ),
    menubartidy=dict(
        one="Hide the menu bar icons you rarely use behind an arrow.",
        steps=[
            "After you install it, an arrow appears to the left of the magic wand in the menu bar. On macOS 26, a divider (|) appears too.",
            "Hold ⌘ and drag the icons you want to hide to the left of the arrow. On macOS 27 you can also turn them on in the **Apps to Hide** list in **Settings → Menu Bar**. On macOS 26, drag them to the left of the divider.",
            "Click the arrow to hide them. Click it again to show them.",
        ],
        perms="On macOS 27, **Accessibility** is used to read icon positions and which apps have menu bar icons. Not needed on macOS 26.",
        notes=[
            "On macOS 27, hidden icons leave the menu bar completely. An app you open while icons are hidden stays visible unless it's in your Apps to Hide list.",
            "When the menu bar is full, macOS puts the icons that don't fit inside its « button. If the arrow ends up in there too, click « and then the arrow, or use the Apps to Hide list in Settings.",
            "On macOS 27, Magic Notch must be in the Applications folder to hide icons.",
            "macOS's own items, such as the clock and Control Center, are never hidden. Items macOS shows for a while, such as the Game Mode indicator, may disappear too while icons are hidden.",
            "On macOS 26, keep the divider to the left of the arrow. Icons are hidden only when they sit left of the divider.",
            "After you show them, the icons hide again on their own after 10 seconds. If the pointer is on the menu bar, it waits a little longer. Change the time or turn it off in Settings.",
            "The notch doesn't open while you drag menu bar icons or windows. It opens only when you drag files or text.",
        ],
    ),
    capture=dict(
        one="Screenshots, markup and screen recording, in the style of CleanShot.",
        extra_shots=[("../../screenshots/{code}/capture.jpg", "The editor in your language: arrows, numbers, text, highlight, blur and redaction")],
        steps=[
            "The first time, turn on Magic Notch in **System Settings → Privacy & Security → Screen & System Audio Recording**, then reopen Magic Notch.",
            "Press `⌥⇧4` and drag to capture an area. `⌥⇧5` captures a window and `⌥⇧3` the whole screen.",
            "A quick preview appears in the corner. Copy, save, edit or pin it, or drag it straight into another app. Double-click it to edit.",
            "Press `⌥⇧7` to record the screen. To stop, click the red timer in the menu bar or press `⌥⇧7` again.",
        ],
        perms="**Screen & System Audio Recording** (required). **Microphone** and **Camera** only if you add them to recordings. **Accessibility** only for automatic scrolling and showing keystrokes.",
        notes=[
            "Editor: arrows, lines, rectangles, ellipses, text, numbers, highlighter, blur and redaction. **Background** adds padding, a gradient, rounded corners and a shadow. Hold Shift for straight lines, ⌘-drag to move, Delete to remove, ⌘Z to undo.",
            "Scrolling capture (`⌥⇧6`): select an area, then scroll down slowly inside the red frame. With Accessibility allowed it can scroll for you. Press `⌥⇧6` again to finish.",
            "Pinned captures float above other windows. Scroll to zoom, double-click to close, and turn on click-through to work underneath.",
            "After recording, trim the start and end or export a GIF from the quick preview. ⌥-click the red timer to discard a recording.",
            "`⌥⇧8` copies the text inside the area you select (OCR). `⌥⇧9` copies the color under the pointer as a hex code.",
            "Captures are saved as PNG on the Desktop. Choose another folder in Settings. With automatic saving off, only **Save** in the quick preview writes a file.",
        ],
    ),
    compress=dict(
        one="Zips that open cleanly on Windows, and Windows zips without garbled names.",
        steps=[
            "Click the menu bar icon → **Compress** → **Open Compress Window**.",
            "Drop files or folders on **Compress** to make a Windows-friendly zip, or on **Extract** to unpack an archive. Drop files with broken names on **Fix Garbled Names**.",
            "You can also right-click a file in the file tray, or right-click an archive in Finder → **Open With** → **Magic Notch**.",
        ],
        perms="None.",
        notes=[
            "Why names break: many Windows tools save file names in the local code page (CP949 for Korean, Shift_JIS for Japanese, GBK or Big5 for Chinese) without saying so, and macOS reads them as another encoding. Compress works out the encoding from the names themselves, using your Mac's languages as a hint. If it guesses wrong, pick the encoding in the Compress window.",
            "Mac to Windows: names are written in UTF-8 with Korean letters combined (NFC), characters Windows can't use (`\\ / : * ? \" < > |`) are replaced, and Mac-only files are left out. If the recipient uses an older Windows in another language, choose its encoding in Settings.",
            "Names already garbled by Archive Utility, like “∫∏∞Ìº≠”, are turned back into the original (“보고서”). Files and folders inside are fixed too.",
            "Password-protected zips ask for the password. If an archive has one item at the top, it's extracted as is; otherwise everything goes into a folder named after the archive.",
            "Making 7z, RAR or password-protected zips isn't supported yet. Those formats can only be extracted.",
        ],
    ),
    magic=dict(
        one="Arrange windows with a clap, your iPhone or a hand gesture, and play sounds for events.",
        steps=[
            "Open **Settings → Magic**. Event sounds and app window layout are both off until you turn them on.",
            "Under **Window Layout**, choose which app goes where on each display, then try it with **Test Now**.",
            "Choose what triggers the layout: clapping twice, your registered iPhone coming near, or bringing both hands together and apart in front of the camera.",
            "Under **Sounds**, pick a sound for events like plugging in the charger, low battery, connecting a Thunderbolt device or the screen going to sleep.",
        ],
        perms="Asked only for the features you turn on: **Microphone** (clap), **Bluetooth** (iPhone proximity), **Camera** (hand gesture), **Automation** and **Accessibility** (moving other apps' windows).",
        notes=[
            "Clap detection only measures how loud the sound is. Nothing is recorded or saved. Change the sensitivity if it misses claps or reacts to other noises.",
            "To use proximity, click **Scan for Nearby Devices** and choose your iPhone. It works over Bluetooth even while the display is asleep.",
            "The hand gesture keeps the camera on (green light) while it's turned on. Hand positions are analyzed only on this Mac.",
            "{chime} changes a macOS setting. Turn the option off again before you remove the plugin to get the chime back.",
            "Settings from Magic Notch 0.x and from the MacMagic app carry over.",
        ],
    ),
    memo=dict(
        one='Jot down quick notes from the memo button in the notch or with ⌃⌥N.',
        steps=[
            'Open the notch and click the memo button left of the pin in the top bar. You can also press `⌃⌥N` from anywhere.',
            "Type a note and press Return. It's saved at the top of the list. While you type, the notch stays open even if the pointer leaves it.",
            'Hover over a note to copy, edit or delete it. You can also double-click it or use the right-click menu to edit.',
        ],
        perms='None.',
        notes=[
            'Notes are stored only on this Mac, in `~/Library/Application Support/MagicNotch/Memo/memos.json`, and are never sent anywhere. Only your user account can read the file.',
            "After you delete a note, **Undo** appears at the bottom for a few seconds. **Settings → Memo → Delete All** can't be undone.",
            '**Settings → Memo → Export as Text File** saves all notes with their dates to a text file.',
            'What you were typing stays there when the notch closes. Press Esc to close the notch.',
            'Requires Magic Notch 1.2.0 or later. Update from the menu bar icon → **Check for Updates…**.',
        ],
    ),
)
