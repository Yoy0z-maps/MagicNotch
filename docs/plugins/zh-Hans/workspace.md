<p align="center"><a href="../en/workspace.md">English</a> · <a href="../ko/workspace.md">한국어</a> · <a href="../ja/workspace.md">日本語</a> · <b>简体中文</b> · <a href="../zh-Hant/workspace.md">繁體中文</a> · <a href="../es/workspace.md">Español</a> · <a href="../fr/workspace.md">Français</a> · <a href="../de/workspace.md">Deutsch</a> · <a href="../pt-BR/workspace.md">Português</a> · <a href="../ru/workspace.md">Русский</a></p>

# 工作区

**拍两下手、手势或菜单，一次打开设定的一组 App，并放到指定的屏幕和位置。**

> 右键点按菜单栏图标 → **插件商店…** → **工作区** → **安装扩展** 进行安装。

一次打开工作要用的 App，并放到设定的位置。

- **App 组合：**设定要打开的 App，以及每个 App 放在哪个屏幕、哪个位置（左半边、全屏等）
- **拍两下手：**用麦克风识别拍手后打开（可调灵敏度，⌃⌥⌘M 开关监听）
- **手势：**在摄像头前双手合拢再张开即可打开（不保存视频）
- **菜单：**右键点按魔杖 →“立即打开工作区”
- **搭配“iPhone 接近检测”插件：**iPhone 靠近时自动打开
- 把单个窗口贴到屏幕边缘，请用“窗口排列”插件
- 仅为你打开的功能请求麦克风、摄像头或自动化权限

## 截图

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/1-workspace.jpg" alt="拍两下手，工作用的 App 各就各位"><br>
  <sub>拍两下手，工作用的 App 各就各位</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/2-settings.jpg" alt="设定要打开的 App 与位置"><br>
  <sub>设定要打开的 App 与位置</sub>
</p>

## 使用方法

1. 在 **设置 → 工作区** 的 **应用位置** 中，选择要打开的 App 以及每个 App 放在哪个显示器、哪个位置（左半边、全屏等）。一开始有 Safari 和备忘录作为示例。
2. 点按 **立即测试**，看看 App 是否放到了位置上。第一次时，macOS 请求 **自动化** 和 **辅助功能** 权限，请允许。
3. 在 **触发方式** 中选择打开方式：拍两下手（麦克风），或在摄像头前双手合拢再张开（摄像头）。也可以右键点按菜单栏的魔杖 → **立即打开工作区**。
4. 想在 iPhone 靠近时打开，请再安装 [iPhone 接近检测](proximity.md) 插件。

## 快捷键

| 快捷键 | 操作 |
|---|---|
| `—` | 立即打开工作区 |
| `⌃⌥⌘M` | 开启/关闭拍手检测 |

`—` 表示默认没有快捷键。可在**设置 → 键盘快捷键**中设定、更改或关闭；如果与 macOS 快捷键冲突，也会在那里提示。

拍手检测开启时，可以按 `⌃⌥⌘M` 暂停和恢复，适合开会或大声放音乐时使用。

## 设置

在 **设置 → 工作区** 中更改。下表为默认值。

| 设置 | 默认值 |
|---|---|
| 触发方式 › 拍两下手打开工作区 | 开 |
| 触发方式 › 摄像头：双手合拢再张开即可打开工作区 | 关 |

## 权限

只请求你打开的功能所需的权限：**麦克风**（拍手）、**摄像头**（手势）、**自动化** 和 **辅助功能**（打开 App 并移动窗口）。

## 小贴士

- 把单个窗口贴到屏幕边缘、用快捷键调整大小，是 [窗口排列](windowsnap.md) 插件的工作。工作区会一次打开多个 App 并放好位置。
- 拍手检测只检查音量，不录音也不保存。如果漏掉拍手或对其他声音有反应，请调整灵敏度。
- 手势开启期间摄像头会一直开着（绿灯亮）。手的位置只在这台 Mac 上分析。
- 旧版“魔法”插件、Magic Notch 0.x 和 MacMagic App 中设好的 App 位置和拍手设置会原样沿用。

---

其他插件：[窗口排列](windowsnap.md) · [菜单栏整理](menubartidy.md) · [截图](capture.md) · [压缩](compress.md) · [备忘录](memo.md) · [防睡眠](keepawake.md) · [秒表](stopwatch.md) · [系统监视器](systemmonitor.md) · [菜单栏伙伴](buddy.md) · [电池](battery.md) · [文件转换](convert.md) · [键盘清洁](keyclean.md) · [iPhone 接近检测](proximity.md) · [事件提示音](eventsounds.md)

[插件总览](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hans.md)
