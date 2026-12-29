<p align="center"><b>English</b> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# Compress

**Zips that open cleanly on Windows, and Windows zips without garbled names.**

> Install by right-clicking the menu bar icon → **Plugin Store…** → **Compress** → **Install Extension**.

Fixes zips from your Mac that look garbled on Windows, and zips from Windows whose names break on your Mac.

- **Windows-friendly zips:** names are written in UTF-8 and normalized (NFC), characters Windows can’t use are replaced, and .DS_Store, __MACOSX and ._ files are left out
- **Clean extraction:** zips made on Windows with Korean, Japanese or Chinese names are detected and extracted correctly
- **Repair broken names:** turns names Archive Utility left as "∫∏∞Ìº≠" back into the originals
- **Many formats:** also extracts 7z, rar, tar, gz, bz2, xz, iso, cab, lzh and password-protected zips
- Drop files on the Compress window, right-click them in the File Tray, or choose **Open With → Magic Notch** in Finder
- No permissions needed

## Screenshots

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="Drop files to compress or extract"><br>
  <sub>Drop files to compress or extract</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Garbled names from Windows zips, fixed"><br>
  <sub>Garbled names from Windows zips, fixed</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="Encoding, Mac-only files and save location"><br>
  <sub>Encoding, Mac-only files and save location</sub>
</p>

## How to use

1. Right-click the menu bar icon → **Compress** → **Open Compress Window**.
2. Drop files or folders on **Compress** to make a Windows-friendly zip, or on **Extract** to unpack an archive. Drop files with broken names on **Fix Garbled Names**.
3. You can also right-click a file in the file tray, or right-click an archive in Finder → **Open With** → **Magic Notch**.

## Shortcuts

| Shortcut | Action |
|---|---|
| `—` | Open Compress Window |

`—` means there is no shortcut at first. Set, change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.

## Settings

Open **Settings → Compress**. Defaults are shown below.

| Setting | Default |
|---|---|
| Compress › File Name Encoding | UTF-8 (Recommended) |
| Compress › Leave out Mac-only files (.DS_Store, __MACOSX, ._ files) | On |
| Compress › Compose split letters (NFC, fixes Korean and accented names) | On |
| Compress › Replace characters Windows can’t use (: ? * etc.) | On |
| Compress › Store already-compressed files (photos, videos) as is | On |
| Extract › Name Encoding | Detect Automatically |
| Extract › Leave out Mac-only files (.DS_Store, __MACOSX, ._ files) | On |
| Extract › Move the archive to the Trash after extracting | Off |
| Location › Save results | Next to the original |
| Location › Show in Finder when done | On |

## Permissions

None.

## Good to know

- Why names break: many Windows tools save file names in the local code page (CP949 for Korean, Shift_JIS for Japanese, GBK or Big5 for Chinese) without saying so, and macOS reads them as another encoding. Compress works out the encoding from the names themselves, using your Mac's languages as a hint. If it guesses wrong, pick the encoding in the Compress window.
- Mac to Windows: names are written in UTF-8 with Korean letters combined (NFC), characters Windows can't use (`\ / : * ? " < > |`) are replaced, and Mac-only files are left out. If the recipient uses an older Windows in another language, choose its encoding in Settings.
- Names already garbled by Archive Utility, like “∫∏∞Ìº≠”, are turned back into the original (“보고서”). Files and folders inside are fixed too.
- Password-protected zips ask for the password. If an archive has one item at the top, it's extracted as is; otherwise everything goes into a folder named after the archive.
- Making 7z, RAR or password-protected zips isn't supported yet. Those formats can only be extracted.

---

Other plugins: [Window Snap](windowsnap.md) · [Menu Bar Tidy](menubartidy.md) · [Capture](capture.md) · [Memo](memo.md) · [Keep Awake](keepawake.md) · [Stopwatch](stopwatch.md) · [System Monitor](systemmonitor.md) · [Menu Bar Buddy](buddy.md) · [Battery](battery.md) · [File Convert](convert.md) · [Keyboard Clean](keyclean.md) · [Workspace](workspace.md) · [iPhone Proximity](proximity.md) · [Event Sounds](eventsounds.md)

[All plugins](README.md) · [Magic Notch README](../../../README.md)
