<p align="center">
  <img src="Design/AppIcon/AppIcon.png" width="128" height="128" alt="Magic Notch">
</p>

<h1 align="center">Magic Notch</h1>

<p align="center">Turn your MacBook's notch into a workspace: what's playing, clipboard history, a file tray and system HUDs, right where you already look.</p>

<p align="center">
  <a href="https://github.com/Yoy0z-maps/MagicNotch/releases/latest/download/MagicNotch.dmg"><img src="https://img.shields.io/badge/Download-MagicNotch.dmg-7C3AED?style=for-the-badge&logo=apple&logoColor=white" alt="Download MagicNotch.dmg"></a>
</p>

<p align="center"><sub>macOS 26 Tahoe or later · Apple silicon · Notarized by Apple</sub></p>

<p align="center"><b>English</b> · <a href="docs/i18n/README.ko.md">한국어</a> · <a href="docs/i18n/README.ja.md">日本語</a> · <a href="docs/i18n/README.zh-Hans.md">简体中文</a> · <a href="docs/i18n/README.zh-Hant.md">繁體中文</a> · <a href="docs/i18n/README.es.md">Español</a> · <a href="docs/i18n/README.fr.md">Français</a> · <a href="docs/i18n/README.de.md">Deutsch</a> · <a href="docs/i18n/README.pt-BR.md">Português (Brasil)</a> · <a href="docs/i18n/README.ru.md">Русский</a></p>

<p align="center">
  <img src="docs/screenshots/en/home.jpg" alt="Home: now playing, status and recent copies"><br>
  <sub>Home: now playing, status and recent copies</sub>
</p>

## Features

- **Now playing** — Album art, progress and playback controls for Music and Spotify. While a song plays, the collapsed notch shows the artwork and a live equalizer.
- **Clipboard history** — Search everything you copy, including text inside images (OCR). Pin, favorite and tag items, then paste with ↩ or ⌘1–⌘9.
- **Private by default** — History is encrypted on your Mac. Passwords, concealed items, API keys and private keys are never saved.
- **File tray** — Drop files on the notch to keep them close, then drag them into any app.
- **System HUDs** — Volume and brightness appear in the notch instead of the large system overlay. AirPods battery, output device changes, Wi‑Fi and VPN show up briefly beside it.
- **Your look** — Black to match the hardware notch, or Liquid Glass. Choose Small, Medium or Max, with a music-only home at the Small size.
- **Works without a notch** — External displays get a Dynamic Island–style pill you can move and resize.
- **Plugins** — Add only what you need: window snapping, a tidy menu bar, screen capture and recording, Windows-friendly compression and Magic. Browse them in the Plugin Store, with descriptions and screenshots, and install without updating the app.

## Screenshots

Screenshots use sample data.

<p align="center">
  <img src="docs/screenshots/en/clipboard.jpg" alt="Clipboard history with search, filters, pins and tags"><br>
  <sub>Clipboard history with search, filters, pins and tags</sub>
</p>

<p align="center">
  <img src="docs/screenshots/en/activities.jpg" alt="Beside the collapsed notch: now playing, volume, copied, AirPods battery"><br>
  <sub>Beside the collapsed notch: now playing, volume, copied, AirPods battery</sub>
</p>

<p align="center">
  <img src="docs/screenshots/en/music-only.jpg" alt="Music-only home at the Small size"><br>
  <sub>Music-only home at the Small size</sub>
</p>

<p align="center">
  <img src="docs/screenshots/en/island-tray.jpg" alt="Dynamic Island on a display without a notch, showing the file tray"><br>
  <sub>Dynamic Island on a display without a notch, showing the file tray</sub>
</p>

## Plugins

Open **Plugin Store…** from the menu bar icon to search plugins, read about them and see screenshots, then click **Install Extension**. You can also install them in **Settings → Plugins** or during setup. They come from this project's releases, are signed by the Magic Notch developer, and update on their own without an app update.

| Plugin | What it does | Shortcuts |
|---|---|---|
| **Window Snap** | Drag a window to a screen edge or corner, or use a shortcut, to snap it to halves, quarters or thirds, maximize it, center it or move it to another display. | `⌃⌥` + arrows, `U` `I` `J` `K`, `D` `F` `G`, `E` `R` `T`, `↩`, `C`, `⌫` · `⌃⌥⌘` `←` `→` |
| **Menu Bar Tidy** | Hides menu bar icons behind an arrow. ⌘-drag icons to the left of the divider, then click the arrow to hide or show them. The notch stays closed while you drag icons. | — |
| **Capture** | Area, window, full-screen and scrolling captures; pin a capture on top of other windows; arrows, numbers, text, highlight, blur and redaction; padding, shadow and background; screen recording with system audio, microphone, webcam, clicks and keystrokes; MP4 or GIF with trimming; text (OCR) and color picker. Captures save automatically to a folder you choose. | `⌥⇧3` full screen · `⌥⇧4` area · `⌥⇧5` window · `⌥⇧6` scrolling · `⌥⇧7` record · `⌥⇧8` text · `⌥⇧9` color |
| **Compress** | Makes zips that open cleanly on Windows (UTF-8 names, no .DS_Store or __MACOSX), extracts Windows zips with Korean, Japanese or Chinese names without garbled text, and fixes names that Archive Utility already garbled. Also extracts 7z, rar, tar, gz, bz2, xz, iso, cab, lzh and password-protected zips. Drop files on its window, right-click them in the file tray, or use Finder’s Open With. | — |
| **Magic** | Sounds for events like plugging in a charger, automatic app-window layouts when you clap twice, bring your iPhone close or make a hand gesture, and a switch to mute the charging chime. | `⌃⌥⌘M` clap detection on/off |

<p align="center">
  <img src="docs/screenshots/en/capture.jpg" alt="Capture editor: arrows, numbers, text, highlight, blur and redaction"><br>
  <sub>Capture editor: arrows, numbers, text, highlight, blur and redaction</sub>
</p>

Updating from 0.x? If you used the built-in Magic features, the Magic plugin is installed for you. If a plugin causes trouble, hold ⌥ while opening Magic Notch to start without plugins.

## Install

1. Download **[MagicNotch.dmg](https://github.com/Yoy0z-maps/MagicNotch/releases/latest/download/MagicNotch.dmg)** from the [latest release](https://github.com/Yoy0z-maps/MagicNotch/releases/latest).
2. Open the DMG and drag **Magic Notch** into **Applications**.
3. Open Magic Notch from Applications. It lives in the menu bar (the magic wand icon), not the Dock.
4. Hover over the notch or click it to open. Press **⇧⌘V** anywhere for clipboard history.

> Magic Notch is signed with a Developer ID and notarized by Apple, so macOS opens it without a security warning.

### Updating

Magic Notch checks for a new version once a day and asks before installing it. You can also choose **Check for Updates…** from the menu bar icon. Automatic updates start with 0.3.0: if you use 0.1.0 or 0.2.0, download the new DMG from [Releases](https://github.com/Yoy0z-maps/MagicNotch/releases/latest) once, quit Magic Notch and replace the app in Applications. Your settings and history are kept. Plugins update separately, in the background.

## Requirements

- macOS 26 Tahoe or later
- A Mac with Apple silicon. It's made for MacBooks with a notch; other displays get the Dynamic Island style.
- Available in English, Korean, Japanese, Simplified and Traditional Chinese, Spanish, French, German, Portuguese (Brazil) and Russian. It follows your Mac’s language.

## Permissions

macOS asks for each permission the first time you use a feature that needs it. Only plugins you install ask for Screen Recording, Microphone, Camera or Bluetooth.

| Permission | Used for |
|---|---|
| Accessibility | Pasting into the front app, showing volume and brightness in the notch, Window Snap, auto-scroll and keystroke display in Capture |
| Automation | Reading the current track and artwork from Music and Spotify, window layouts in Magic |
| Screen Recording | Capture |
| Microphone | Microphone in screen recordings (Capture), clap detection (Magic) |
| Camera | Webcam in screen recordings (Capture), hand gesture (Magic) |
| Bluetooth | iPhone proximity (Magic) |

Without Accessibility, choosing a clipboard item copies it so you can paste it yourself.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| `⇧⌘V` | Open clipboard history |
| `↑` `↓` | Move through items |
| `↩` | Paste |
| `⇧↩` | Paste without formatting |
| `⌘1` – `⌘9` | Quick paste one of the first nine items |
| `esc` | Close |

Plugin shortcuts are listed under [Plugins](#plugins).

## Privacy

- No account and no analytics. Everything stays on your Mac.
- Clipboard history is encrypted with AES-256-GCM in `~/Library/Application Support/MagicNotch/`, and the key is kept in your Keychain.
- You can exclude apps in Settings and pause history from the menu bar.
- Network requests: Spotify album artwork, a once-a-day check of the update list and the plugin list on GitHub, and plugins you choose to download. You can turn off update checks in Settings → About and plugin updates in Settings → Plugins.

## Uninstall

1. Quit from the menu bar icon (**Quit Magic Notch**).
2. Move **Magic Notch** from Applications to the Trash.
3. To delete your data too, remove `~/Library/Application Support/MagicNotch`, run `defaults delete app.magicnotch.MagicNotch` in Terminal, and delete the **Magic Notch Clipboard Encryption Key** item in Keychain Access.

## Build from source

See [DEVELOPMENT.md](DEVELOPMENT.md) (Korean).

## License

Magic Notch is open source under the [MIT License](LICENSE).
