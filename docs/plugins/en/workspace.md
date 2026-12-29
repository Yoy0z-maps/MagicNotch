<p align="center"><b>English</b> · <a href="../ko/workspace.md">한국어</a> · <a href="../ja/workspace.md">日本語</a> · <a href="../zh-Hans/workspace.md">简体中文</a> · <a href="../zh-Hant/workspace.md">繁體中文</a> · <a href="../es/workspace.md">Español</a> · <a href="../fr/workspace.md">Français</a> · <a href="../de/workspace.md">Deutsch</a> · <a href="../pt-BR/workspace.md">Português</a> · <a href="../ru/workspace.md">Русский</a></p>

# Workspace

**Open a set of apps at once and put each on its screen and spot, with a double clap, a hand gesture or the menu.**

> Install by right-clicking the menu bar icon → **Plugin Store…** → **Workspace** → **Install Extension**.

Open the apps you work with all at once and put each in its place.

- **App set:** choose the apps and where each goes (left half, full screen and more, on any display)
- **Double clap:** the microphone listens for two claps (adjustable sensitivity, ⌃⌥⌘M to turn listening on or off)
- **Hand gesture:** bring your hands together in front of the camera, then spread them (no video is saved)
- **Menu:** right-click the wand → Open Workspace Now
- **With iPhone Proximity:** it opens when your iPhone comes near
- Snapping a single window to a screen edge is what the Window Snap plugin does
- Asks for microphone, camera or Automation only for the features you turn on

## Screenshots

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/1-workspace.jpg" alt="Clap twice and your work apps open in place"><br>
  <sub>Clap twice and your work apps open in place</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/2-settings.jpg" alt="Choose the apps and where each one goes"><br>
  <sub>Choose the apps and where each one goes</sub>
</p>

## How to use

1. In **Settings → Workspace**, under **App Placement**, choose the apps to open and where each goes (display and position: left half, full screen and so on). Safari and Notes are there as an example to start with.
2. Click **Test Now** to check that the apps land in place. The first time, allow **Automation** and **Accessibility** when macOS asks.
3. Under **Triggers**, choose how to open it: clapping twice (microphone) or bringing both hands together and apart in front of the camera (camera). You can also right-click the wand in the menu bar → **Open Workspace Now**.
4. To open it when your iPhone comes near, also install the [iPhone Proximity](proximity.md) plugin.

## Shortcuts

| Shortcut | Action |
|---|---|
| `—` | Open Workspace Now |
| `⌃⌥⌘M` | Turn clap detection on or off |

`—` means there is no shortcut at first. Set, change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.

While clap detection is on, `⌃⌥⌘M` pauses and resumes it — handy during meetings or loud music.

## Settings

Open **Settings → Workspace**. Defaults are shown below.

| Setting | Default |
|---|---|
| Triggers › Open the workspace with a double clap | On |
| Triggers › Camera: open the workspace by bringing your hands together, then apart | Off |

## Permissions

It asks only for what the features you turn on need: **Microphone** (clap), **Camera** (hand gesture), **Automation** and **Accessibility** (opening apps and moving their windows).

## Good to know

- Snapping one window to a screen edge or resizing it with a shortcut is the [Window Snap](windowsnap.md) plugin. Workspace opens several apps at once and puts them in place.
- Clap detection only checks loudness. Nothing is recorded or saved. If it misses claps or reacts to other sounds, change the sensitivity.
- While the hand gesture is on, the camera stays on (green light). Hand positions are analyzed only on this Mac.
- App placement and clap settings from the old Magic plugin, Magic Notch 0.x and the MacMagic app carry over.

---

Other plugins: [Window Snap](windowsnap.md) · [Menu Bar Tidy](menubartidy.md) · [Capture](capture.md) · [Compress](compress.md) · [Memo](memo.md) · [Keep Awake](keepawake.md) · [Stopwatch](stopwatch.md) · [System Monitor](systemmonitor.md) · [Menu Bar Buddy](buddy.md) · [Battery](battery.md) · [File Convert](convert.md) · [Keyboard Clean](keyclean.md) · [iPhone Proximity](proximity.md) · [Event Sounds](eventsounds.md)

[All plugins](README.md) · [Magic Notch README](../../../README.md)
