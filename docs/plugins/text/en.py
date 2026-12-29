# 플러그인 안내 문서 문장 (English)
UI = dict(
    install_line="Install by right-clicking the menu bar icon → **Plugin Store…** → **{name}** → **Install Extension**.",
    h_shots="Screenshots", h_how="How to use", h_keys="Shortcuts", th_key="Shortcut", th_action="Action",
    h_settings="Settings", settings_intro="Open **Settings → {name}**. Defaults are shown below.",
    th_setting="Setting", th_default="Default", on="On", off="Off",
    h_perms="Permissions", h_notes="Good to know",
    others="Other plugins", all_plugins="All plugins", back="Magic Notch README",
    th_plugin="Plugin", th_what="What it does",
    save_folder="Save folder", desktop="Desktop", clap_toggle="Turn clap detection on or off",
    keys_change='These are the default shortcuts. Change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.',
    keys_set='`—` means there is no shortcut at first. Set, change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.',
)

INDEX = dict(
    title="Magic Notch plugins",
    intro="Plugins add features to Magic Notch. Install only the ones you want from the Plugin Store, without updating the app. Each guide below explains what the plugin does, with screenshots, shortcuts and settings.",
    h_install="Installing a plugin",
    install=[
        "Right-click the magic wand icon in the menu bar and choose **Plugin Store…**. (A regular click opens the notch.)",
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
        "Did you use the Magic plugin? From 1.3 it’s split into [Workspace](workspace.md), [iPhone Proximity](proximity.md) and [Event Sounds](eventsounds.md); when you update, the plugins for the features you used are installed for you with your settings.",
    ],
)

plugins = dict(
    windowsnap=dict(
        one="Snap windows to halves, quarters or thirds by dragging or with a shortcut.",
        steps=[
            "Allow **Accessibility** for Magic Notch when asked (or click **Request Permission** in Settings → Window Snap). Moving other apps' windows needs it.",
            "Drag a window by its title bar to an edge or corner of the screen. A preview shows where it will go. Release to snap it.",
            "Or press `⌃⌥` with an arrow or letter key (see the table below). The same layouts are in the menu when you right-click the menu bar icon → Window Snap.",
        ],
        keys_note="Letters are laid out like the screen: `U` `I` on top, `J` `K` below for quarters; `D` `F` `G` for thirds from left to right; `E` `R` `T` for two-thirds.",
        perms="**Accessibility**, to move and resize other apps' windows.",
        notes=[
            "Drag zones: the left or right edge makes a half, the top edge maximizes, a corner makes a quarter and the bottom edge makes a third.",
            "`⌃⌥⌫` puts the window back to the size it had before you snapped it.",
            "With more than one display, `⌃⌥⌘←` and `⌃⌥⌘→` move the window to the previous or next display.",
            "If a shortcut does nothing, another app may be using the same combination. Pick another one in **Settings → Keyboard Shortcuts**, or use dragging.",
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
        one="Take screenshots, mark them up and record your screen.",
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
            "Right-click the menu bar icon → **Compress** → **Open Compress Window**.",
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
    workspace=dict(
        one="Open a set of apps at once and put each on its screen and spot, with a double clap, a hand gesture or the menu.",
        steps=[
            "In **Settings → Workspace**, under **App Placement**, choose the apps to open and where each goes (display and position: left half, full screen and so on). Safari and Notes are there as an example to start with.",
            "Click **Test Now** to check that the apps land in place. The first time, allow **Automation** and **Accessibility** when macOS asks.",
            "Under **Triggers**, choose how to open it: clapping twice (microphone) or bringing both hands together and apart in front of the camera (camera). You can also right-click the wand in the menu bar → **Open Workspace Now**.",
            "To open it when your iPhone comes near, also install the [iPhone Proximity](proximity.md) plugin.",
        ],
        keys_note="While clap detection is on, `⌃⌥⌘M` pauses and resumes it — handy during meetings or loud music.",
        perms="It asks only for what the features you turn on need: **Microphone** (clap), **Camera** (hand gesture), **Automation** and **Accessibility** (opening apps and moving their windows).",
        notes=[
            "Snapping one window to a screen edge or resizing it with a shortcut is the [Window Snap](windowsnap.md) plugin. Workspace opens several apps at once and puts them in place.",
            "Clap detection only checks loudness. Nothing is recorded or saved. If it misses claps or reacts to other sounds, change the sensitivity.",
            "While the hand gesture is on, the camera stays on (green light). Hand positions are analyzed only on this Mac.",
            "App placement and clap settings from the old Magic plugin, Magic Notch 0.x and the MacMagic app carry over.",
        ],
    ),
    proximity=dict(
        one="When your registered iPhone comes near, the sleeping screen wakes and your workspace opens.",
        steps=[
            "In **Settings → iPhone Proximity**, under **Scan for Nearby Devices**, click **Start Scan**. The first time, macOS asks for **Bluetooth** permission.",
            "Put your iPhone next to the Mac, pick it in the list and click **Add**. If several devices have no name, pick the one with the strongest signal (the number closest to 0).",
            "Under **When it comes near**, choose the **Detection range** and turn the actions on or off (**Wake the sleeping screen**, **Open Workspace**).",
        ],
        perms="Only **Bluetooth**, to listen to the signal strength of nearby devices.",
        notes=[
            "An iPhone that’s already nearby when detection starts doesn’t count as arriving. It acts when you leave (the signal stays weak for about a minute) and come back.",
            "After it runs once, it won’t run again for 10 minutes, so a wavering signal doesn’t keep waking the screen or reopening apps.",
            "If the screen is locked, it only wakes the screen, then opens the workspace after you unlock (within 3 minutes).",
            "**Open Workspace** needs the [Workspace](workspace.md) plugin. Without it, only the screen wakes.",
            "iPhones change their Bluetooth address from time to time. An iPhone with its own name is found again by name, but if it keeps showing “Not seen since Magic Notch started”, add it again.",
            "It only listens to signal strength; no device info or location is saved or sent. An iPhone registered in the old Magic plugin carries over.",
        ],
    ),
    eventsounds=dict(
        one="Plays the sound you pick for the charger, battery, Thunderbolt/USB devices, sleep and more.",
        steps=[
            "It’s on as soon as it’s installed. In **Settings → Event Sounds**, turn each event on or off.",
            "Click **Choose…** to pick your own sound file and ▶ to hear it. **Default** goes back to the original sound.",
            "To hear only your sounds instead of the macOS charging chime, turn on {chime}.",
        ],
        perms="No permissions needed.",
        notes=[
            "{chime} applies only while this plugin is on. Turn the plugin off, remove it or quit Magic Notch and the chime comes back.",
            "Power, device and sleep events wake the plugin only when macOS reports them, so leaving it on uses almost no battery.",
            "Sounds and on/off settings from the old Magic plugin and Magic Notch 0.x carry over.",
        ],
    ),
    memo=dict(
        one="Jot down or dictate quick notes from the notch’s memo button or ⌃⌥N.",
        steps=[
            "Open the notch and click the memo button left of the pin in the top bar. You can also press `⌃⌥N` from anywhere. Change the order of the top bar buttons in **Settings → Appearance → Top Bar Buttons**.",
            "Type a note and press Return. It's saved at the top of the list. While you type, the notch stays open even if the pointer leaves it.",
            "To speak instead, click the microphone in the input field and talk, then click the microphone again or press Return.",
            "Hover over a note to copy, edit or delete it. You can also double-click it or use the right-click menu to edit.",
        ],
        perms="**Microphone** and **Speech Recognition** are asked for only the first time you use dictation. Typing needs no permissions.",
        notes=[
            "Notes are stored only on this Mac, in `~/Library/Application Support/MagicNotch/Memo/memos.json`, and are never sent anywhere. Only your user account can read the file.",
            "Dictation uses Apple’s speech recognition on this Mac; the audio is never saved or sent. Each language downloads its speech model once, the first time. You can dictate up to 2 minutes at a time. Choose the language in **Settings → Memo → Dictation language**.",
            "After you delete a note, **Undo** appears at the bottom for a few seconds. **Settings → Memo → Delete All** can't be undone.",
            "**Settings → Memo → Export as Text File** saves all notes with their dates to a text file.",
            "What you were typing stays there when the notch closes. Press Esc to close the notch.",
            "Requires Magic Notch 1.3.0 or later. Update by right-clicking the menu bar icon → **Check for Updates…**.",
        ],
    ),
    keepawake=dict(
        one="Keeps your Mac awake until you turn it off, for a set time, or while chosen apps are running.",
        steps=[
            "Open the notch and click the coffee cup button in the top bar. You can also turn it on from the menu when you right-click the magic wand in the menu bar.",
            "The big button turns it on for the default time, or off. Click ∞, 15 min, 30 min, 1 hr, 2 hr or 5 hr below to turn it on for that long.",
            "While it’s on, the time left shows beside the collapsed notch. When the time is up or you turn it off, your Mac sleeps as usual again.",
        ],
        perms="None.",
        notes=[
            "**App Triggers**: pick apps in Settings, and Keep Awake turns on by itself while they’re running (or only while they’re in front). Quit the app and your Mac sleeps as usual. For example, Keynote during a talk.",
            "On battery power, Keep Awake turns off when the level drops below the value you set (10% by default), and the notch lets you know. App triggers can also be limited to when you’re plugged in.",
            "With **Let the display sleep** on, the display turns off as usual and only the Mac stays awake — good for downloads or music.",
            "Closing the lid or choosing Sleep from the Apple menu still puts the Mac to sleep.",
        ],
    ),
    stopwatch=dict(
        one="A stopwatch, Pomodoro timer and countdown timer in the notch.",
        steps=[
            "Open the notch and click the stopwatch button in the top bar.",
            "Choose Stopwatch, Pomodoro or Timer and click ▶. It keeps running when you collapse the notch.",
            "When a Pomodoro step or the timer ends, the notch lets you know with a sound. Click the time beside the collapsed notch to open this screen again.",
        ],
        perms="None.",
        notes=[
            "Pomodoro alternates 25 minutes of focus with 5-minute short breaks, and takes a 15-minute long break after 4 focus sessions. Change the times, the rounds and whether the next step starts by itself in Settings.",
            "In Stopwatch, **Lap** records split times.",
            "Pick the timer length on the notch screen (10 minutes by default).",
        ],
    ),
    systemmonitor=dict(
        one="See CPU, GPU, memory, network and disk usage, plus the apps using the most CPU, in the notch.",
        steps=[
            "Open the notch and click the gauge button in the top bar.",
            "CPU, GPU, memory and network are shown with a graph of the last minute. Below are free disk space, read/write speed, swap and memory pressure.",
            "On the right are the five apps using the most CPU right now.",
        ],
        perms="None.",
        notes=[
            "It only measures while this screen is open in the notch, so it uses no resources otherwise.",
            "Pick CPU, memory or download speed in **Show beside the collapsed notch** to measure every 2 seconds and keep it on show beside the collapsed notch.",
            "Other users’ and some system processes may not appear in the app list.",
            "Nothing is saved or sent anywhere.",
        ],
    ),
    buddy=dict(
        one="A cute character or a sparkling wand in the menu bar that speeds up as your CPU gets busier.",
        steps=[
            "Right-click the wand in the menu bar and pick a character under **Menu Bar Buddy**. Keep the wand and the wand itself gets the effects.",
            "The busier the CPU, the faster the character moves, with bigger effects past 20%, 45% and 75%.",
            "To see both the wand and a character, choose **Next to the wand** under **Show** in the settings.",
        ],
        perms="None.",
        notes=[
            "It measures the CPU every 2 seconds, and stops measuring and moving while the display is asleep.",
            "With Reduce Motion on in System Settings, it stays still and only the effect level changes.",
            "Turn off or remove the plugin and the original wand comes back.",
        ],
    ),
    battery=dict(
        one="See your battery in detail, and get a heads-up when it reaches the charge you want.",
        steps=[
            "Open the notch and click the battery button in the top bar. You’ll see time left, adapter and system power, temperature, cycle count and maximum capacity.",
            "When the battery reaches your charge target (80% by default), the notch lets you know with a sound — a good time to unplug.",
            "It also warns you when the battery drops below a level you set (20% by default) or gets hotter than a set temperature (40 °C by default).",
        ],
        perms="None.",
        notes=[
            "This plugin never stops or changes charging itself. Starting with macOS 26.4 you can set a charge limit of 80–100% in **System Settings → Battery → ⓘ next to Charging**, and the plugin reads and shows that limit. **Change Limit…** opens that setting.",
            "While charging is paused at the limit, you’ll see something like “Charging paused at 85%”.",
            "By default, **Show beside the collapsed notch** shows the battery level only while charging. You can show it all the time or turn it off.",
            "Battery details are only read on this Mac; nothing is saved or sent.",
        ],
    ),
    convert=dict(
        one="Turns Mac photos and videos like HEIC, WebP and MOV into JPG, PNG, MP4 or GIF that open anywhere.",
        steps=[
            "Right-click a photo or video in the file tray and choose **Convert to JPG** or another option.",
            "Or right-click the magic wand in the menu bar → **File Convert…** to open the window, then drop files on it. Choose what photos and videos become at the top of the window.",
            "The original stays as it is, and a new file with the same name is created. If the name is taken, a number is added.",
        ],
        perms="None.",
        notes=[
            "Photos: converts HEIC, WebP, AVIF, JPEG XL, RAW and more to JPG or PNG. Rotation is applied to the image and details like the capture date are kept. Location (GPS) is removed by default. Transparent areas turn white in JPG.",
            "Videos: converts iPhone HEVC and ProRes MOV to H.264/AAC MP4 so they play on Windows, Android and the web. GIFs use the first 30 seconds.",
            "New files go into the same folder as the original and are added to the file tray when done. Change **Save to** in Settings.",
            "Everything happens on this Mac; no files are sent anywhere.",
        ],
    ),
    keyclean=dict(
        one="Blocks every key press while you wipe your keyboard, so nothing happens whatever you press.",
        steps=[
            "First allow Magic Notch’s **Accessibility** permission — from the window that appears right after installing, or with **Allow…** in Settings → Keyboard Clean.",
            "Open the notch, click the keyboard button in the top bar, then click **Start Cleaning**. You can also start it from the menu when you right-click the magic wand.",
            "When the screen dims, wipe the keyboard. When you’re done, press and hold the on-screen **Hold to finish** button with the trackpad.",
        ],
        perms="**Accessibility**: needed to block key presses.",
        notes=[
            "The keyboard can’t end it, so it won’t stop by accident while you wipe. Change how long to hold the button (1.5 seconds by default) in Settings.",
            "Set **Finish automatically** to 30 seconds–5 minutes to end on its own. Even with **Until you finish**, it ends after 15 minutes.",
            "If the app stops responding, macOS lifts the block and the keyboard works again.",
            "The power button and Touch ID can’t be blocked. The trackpad keeps working.",
        ],
    ),
)

# 1.3에서 나뉜 매직 플러그인의 안내 (docs/plugins/<언어>/magic.md)
MAGIC = dict(
    note="Since Magic Notch 1.3, this plugin is split into three plugins.",
    th_old="Old Magic", th_new="From 1.3",
    auto="When you update to 1.3, the plugins for the features you used are installed with your settings, and the Magic plugin is removed. If you had turned the Magic plugin off, it’s only removed — install what you need from the Plugin Store. Magic Notch 1.0–1.2 can keep using the Magic plugin.",
)
