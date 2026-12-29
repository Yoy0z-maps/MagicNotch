<p align="center"><b>English</b> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone Proximity

**When your registered iPhone comes near, the sleeping screen wakes and your workspace opens.**

> Install by right-clicking the menu bar icon → **Plugin Store…** → **iPhone Proximity** → **Install Extension**.

Your Mac notices when you’re back.

- **Register your iPhone:** find nearby devices in Settings and pick yours
- **Wake the screen:** when your registered iPhone comes near, the sleeping screen wakes
- **Open your workspace:** with the Workspace plugin your chosen apps open — after you unlock, if the screen was locked
- **Range:** on the desk, same room or by the door
- Ignores an iPhone that’s already nearby when it starts, and rests for 10 minutes after running
- Listens only to Bluetooth signal strength; no device info or location is saved or sent
- Asks for Bluetooth permission

## Screenshots

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="Come back with your iPhone and the screen wakes first"><br>
  <sub>Come back with your iPhone and the screen wakes first</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="Register your iPhone and pick the range"><br>
  <sub>Register your iPhone and pick the range</sub>
</p>

## How to use

1. In **Settings → iPhone Proximity**, under **Scan for Nearby Devices**, click **Start Scan**. The first time, macOS asks for **Bluetooth** permission.
2. Put your iPhone next to the Mac, pick it in the list and click **Add**. If several devices have no name, pick the one with the strongest signal (the number closest to 0).
3. Under **When it comes near**, choose the **Detection range** and turn the actions on or off (**Wake the sleeping screen**, **Open Workspace**).

## Settings

Open **Settings → iPhone Proximity**. Defaults are shown below.

| Setting | Default |
|---|---|
| When it comes near › Detection range | Same room |
| When it comes near › Wake the sleeping screen | On |
| When it comes near › Open Workspace | On |

## Permissions

Only **Bluetooth**, to listen to the signal strength of nearby devices.

## Good to know

- An iPhone that’s already nearby when detection starts doesn’t count as arriving. It acts when you leave (the signal stays weak for about a minute) and come back.
- After it runs once, it won’t run again for 10 minutes, so a wavering signal doesn’t keep waking the screen or reopening apps.
- If the screen is locked, it only wakes the screen, then opens the workspace after you unlock (within 3 minutes).
- **Open Workspace** needs the [Workspace](workspace.md) plugin. Without it, only the screen wakes.
- iPhones change their Bluetooth address from time to time. An iPhone with its own name is found again by name, but if it keeps showing “Not seen since Magic Notch started”, add it again.
- It only listens to signal strength; no device info or location is saved or sent. An iPhone registered in the old Magic plugin carries over.

---

Other plugins: [Window Snap](windowsnap.md) · [Menu Bar Tidy](menubartidy.md) · [Capture](capture.md) · [Compress](compress.md) · [Memo](memo.md) · [Keep Awake](keepawake.md) · [Stopwatch](stopwatch.md) · [System Monitor](systemmonitor.md) · [Menu Bar Buddy](buddy.md) · [Battery](battery.md) · [File Convert](convert.md) · [Keyboard Clean](keyclean.md) · [Workspace](workspace.md) · [Event Sounds](eventsounds.md)

[All plugins](README.md) · [Magic Notch README](../../../README.md)
