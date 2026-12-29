<p align="center"><b>English</b> · <a href="../ko/memo.md">한국어</a> · <a href="../ja/memo.md">日本語</a> · <a href="../zh-Hans/memo.md">简体中文</a> · <a href="../zh-Hant/memo.md">繁體中文</a> · <a href="../es/memo.md">Español</a> · <a href="../fr/memo.md">Français</a> · <a href="../de/memo.md">Deutsch</a> · <a href="../pt-BR/memo.md">Português</a> · <a href="../ru/memo.md">Русский</a></p>

# Memo

**Jot down or dictate quick notes from the notch’s memo button or ⌃⌥N.**

> Install by right-clicking the menu bar icon → **Plugin Store…** → **Memo** → **Install Extension**.

Jot down a thought right in the notch — no switching apps, no windows to open.

- **Memo button left of the pin:** open the notch and click it to show your notes. Press **⌃⌥N** to open them from anywhere
- **Roomy writing pad:** Long notes wrap across lines on the left, and ⌥Return starts a new line. Choose right in the notch whether it closes after saving
- **Return to save:** type a short note and press Return; it goes to the top. While you type, the notch stays open even if the pointer leaves
- **Copy, edit, delete:** hover over a note to see the buttons. Double-click to edit, and undo a delete for a few seconds
- **Dictation:** click the microphone in the input field and speak — your words are typed for you. It runs on your Mac; the speech model for each language downloads once the first time
- **Export as text:** export all notes to a text file from Settings
- Notes are stored only on this Mac. Microphone and speech recognition permission are asked for only when you first use dictation
- Requires Magic Notch 1.3.0 or later

## Screenshots

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/1-notch.jpg" alt="A roomy writing pad next to your saved notes"><br>
  <sub>A roomy writing pad next to your saved notes</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Memo/Store/2-settings.jpg" alt="Shortcut, dictation language and export"><br>
  <sub>Shortcut, dictation language and export</sub>
</p>

## How to use

1. Open the notch and click the memo button left of the pin in the top bar. You can also press `⌃⌥N` from anywhere. Change the order of the top bar buttons in **Settings → Appearance → Top Bar Buttons**.
2. Type a note and press Return. It's saved at the top of the list. While you type, the notch stays open even if the pointer leaves it.
3. To speak instead, click the microphone in the input field and talk, then click the microphone again or press Return.
4. Hover over a note to copy, edit or delete it. You can also double-click it or use the right-click menu to edit.

## Shortcuts

| Shortcut | Action |
|---|---|
| `⌃⌥N` | Open Memo |

These are the default shortcuts. Change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.

## Settings

Open **Settings → Memo**. Defaults are shown below.

| Setting | Default |
|---|---|
| Open Memo with a Shortcut | On |
| Close the notch after saving | Off |
| Show dictation button | On |
| Dictation language | Follow Mac language settings |

## Permissions

**Microphone** and **Speech Recognition** are asked for only the first time you use dictation. Typing needs no permissions.

## Good to know

- Notes are stored only on this Mac, in `~/Library/Application Support/MagicNotch/Memo/memos.json`, and are never sent anywhere. Only your user account can read the file.
- Dictation uses Apple’s speech recognition on this Mac; the audio is never saved or sent. Each language downloads its speech model once, the first time. You can dictate up to 2 minutes at a time. Choose the language in **Settings → Memo → Dictation language**.
- After you delete a note, **Undo** appears at the bottom for a few seconds. **Settings → Memo → Delete All** can't be undone.
- **Settings → Memo → Export as Text File** saves all notes with their dates to a text file.
- What you were typing stays there when the notch closes. Press Esc to close the notch.
- Requires Magic Notch 1.3.0 or later. Update by right-clicking the menu bar icon → **Check for Updates…**.

---

Other plugins: [Window Snap](windowsnap.md) · [Menu Bar Tidy](menubartidy.md) · [Capture](capture.md) · [Compress](compress.md) · [Keep Awake](keepawake.md) · [Stopwatch](stopwatch.md) · [System Monitor](systemmonitor.md) · [Menu Bar Buddy](buddy.md) · [Battery](battery.md) · [File Convert](convert.md) · [Keyboard Clean](keyclean.md) · [Workspace](workspace.md) · [iPhone Proximity](proximity.md) · [Event Sounds](eventsounds.md)

[All plugins](README.md) · [Magic Notch README](../../../README.md)
