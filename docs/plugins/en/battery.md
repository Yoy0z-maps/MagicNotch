<p align="center"><b>English</b> · <a href="../ko/battery.md">한국어</a> · <a href="../ja/battery.md">日本語</a> · <a href="../zh-Hans/battery.md">简体中文</a> · <a href="../zh-Hant/battery.md">繁體中文</a> · <a href="../es/battery.md">Español</a> · <a href="../fr/battery.md">Français</a> · <a href="../de/battery.md">Deutsch</a> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# Battery

**See your battery in detail, and get a heads-up when it reaches the charge you want.**

> Install by right-clicking the menu bar icon → **Plugin Store…** → **Battery** → **Install Extension**.

See your battery in detail, and get a heads-up when it reaches the charge you want.

- **Full details:** Time left, adapter and system power, temperature, cycle count and maximum capacity
- **Set it up in the notch:** Change the charge target and low battery alert levels right in the notch
- **Charge alerts:** The notch lets you know with a sound when the battery reaches your target (80% by default). It also warns when the battery is low or hot
- **macOS charge limit:** Shows the charge limit set in macOS and opens the setting to change it
- **Beside the collapsed notch:** Show the battery level while charging, or all the time
- This plugin never stops or changes charging itself. You set the charge limit in macOS Settings
- No permissions needed
- Requires Magic Notch 1.3.0 or later

## Screenshots

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="Battery details and alerts in the notch"><br>
  <sub>Battery details and alerts in the notch</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="Charge alerts and the macOS charge limit"><br>
  <sub>Charge alerts and the macOS charge limit</sub>
</p>

## How to use

1. Open the notch and click the battery button in the top bar. You’ll see time left, adapter and system power, temperature, cycle count and maximum capacity.
2. When the battery reaches your charge target (80% by default), the notch lets you know with a sound — a good time to unplug.
3. It also warns you when the battery drops below a level you set (20% by default) or gets hotter than a set temperature (40 °C by default).

## Shortcuts

| Shortcut | Action |
|---|---|
| `—` | Open Battery Status |

`—` means there is no shortcut at first. Set, change or turn them off in **Settings → Keyboard Shortcuts**, which also tells you if one conflicts with a macOS shortcut.

## Settings

Open **Settings → Battery**. Defaults are shown below.

| Setting | Default |
|---|---|
| Charge target alert | 80% |
| Low battery alert | 20% |
| Temperature alert | 40 °C |
| Alert sound | On |
| Show beside the collapsed notch | While charging |

## Permissions

None.

## Good to know

- This plugin never stops or changes charging itself. Starting with macOS 26.4 you can set a charge limit of 80–100% in **System Settings → Battery → ⓘ next to Charging**, and the plugin reads and shows that limit. **Change Limit…** opens that setting.
- While charging is paused at the limit, you’ll see something like “Charging paused at 85%”.
- By default, **Show beside the collapsed notch** shows the battery level only while charging. You can show it all the time or turn it off.
- Battery details are only read on this Mac; nothing is saved or sent.

---

Other plugins: [Window Snap](windowsnap.md) · [Menu Bar Tidy](menubartidy.md) · [Capture](capture.md) · [Compress](compress.md) · [Memo](memo.md) · [Keep Awake](keepawake.md) · [Stopwatch](stopwatch.md) · [System Monitor](systemmonitor.md) · [Menu Bar Buddy](buddy.md) · [File Convert](convert.md) · [Keyboard Clean](keyclean.md) · [Workspace](workspace.md) · [iPhone Proximity](proximity.md) · [Event Sounds](eventsounds.md)

[All plugins](README.md) · [Magic Notch README](../../../README.md)
