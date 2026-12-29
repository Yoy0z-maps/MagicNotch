<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <b>简体中文</b> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# 压缩

**制作在 Windows 上不乱码的 zip，也能正确解压 Windows 制作的 zip。**

> 右键点按菜单栏图标 → **插件商店…** → **压缩** → **安装扩展** 进行安装。

解决 Mac 上创建的 zip 在 Windows 上乱码，以及 Windows 上的 zip 在 Mac 上名称乱码的问题。

- **兼容 Windows 的压缩：**名称以 UTF-8 写入并规范化（NFC），替换 Windows 不能使用的字符，不放入 .DS_Store、__MACOSX 和 ._ 文件
- **不乱码的解压：**自动识别编码，正确解压在 Windows 上创建、含中文、日文或韩文名称的 zip
- **修正已乱码的名称：**把归档实用工具解压出的乱码名称恢复原样
- **多种格式：**还能解压 7z、rar、tar、gz、bz2、xz、iso、cab、lzh 以及有密码的 zip
- 拖到压缩窗口、在文件托盘中右键点按，或在访达中选择**打开方式 → Magic Notch**
- 无需任何权限

## 截图

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="拖放即可压缩或解压"><br>
  <sub>拖放即可压缩或解压</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="把 Windows zip 的乱码名称恢复原样"><br>
  <sub>把 Windows zip 的乱码名称恢复原样</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="编码、Mac 专用文件和存储位置设置"><br>
  <sub>编码、Mac 专用文件和存储位置设置</sub>
</p>

## 使用方法

1. 右键点按菜单栏图标 → **压缩** → **打开压缩窗口**。
2. 把文件或文件夹放到 **压缩** 上会生成兼容 Windows 的 zip，放到 **解压** 上会解压。名称乱码的文件请放到 **修正乱码名称** 上。
3. 也可以在文件托盘中右键点按文件，或在访达中右键点按压缩文件 → **打开方式** → **Magic Notch**。

## 快捷键

| 快捷键 | 操作 |
|---|---|
| `—` | 打开压缩窗口 |

`—` 表示默认没有快捷键。可在**设置 → 键盘快捷键**中设定、更改或关闭；如果与 macOS 快捷键冲突，也会在那里提示。

## 设置

在 **设置 → 压缩** 中更改。下表为默认值。

| 设置 | 默认值 |
|---|---|
| 压缩 › 文件名编码 | UTF-8（推荐） |
| 压缩 › 排除 Mac 专用文件（.DS_Store、__MACOSX、._ 文件） | 开 |
| 压缩 › 合并分解的字符（NFC） | 开 |
| 压缩 › 替换 Windows 不能使用的字符（: ? * 等） | 开 |
| 压缩 › 照片、视频等已压缩文件按原样存储 | 开 |
| 解压 › 名称编码 | 自动检测 |
| 解压 › 排除 Mac 专用文件（.DS_Store、__MACOSX、._ 文件） | 开 |
| 解压 › 解压后将压缩文件移到废纸篓 | 关 |
| 存储位置 › 保存结果 | 原文件旁边 |
| 存储位置 › 完成后在访达中显示 | 开 |

## 权限

不需要。

## 小贴士

- 乱码的原因：很多 Windows 压缩工具会用当地的代码页（中文为 GBK 或 Big5，日文为 Shift_JIS，韩文为 CP949）写入文件名，却不加说明，macOS 会把它当成别的编码来读。压缩插件会参考 Mac 的语言设置，根据名称本身判断编码。如果判断错了，请在压缩窗口中手动选择编码。
- 从 Mac 到 Windows：名称以 UTF-8 写入并合并分开的字符（NFC），替换 Windows 不能使用的字符（`\ / : * ? " < > |`），并且不放入 Mac 专用文件。如果对方使用其他语言的旧版 Windows，请在设置中选择那个编码。
- 能把“归档实用工具”弄成“∫∏∞Ìº≠”这样的乱码名称还原为原来的名称（“보고서”），文件夹中的文件和文件夹也会一起修正。
- 带密码的 zip 会询问密码。如果压缩文件顶层只有一个项目就直接解压，有多个则解压到以压缩文件命名的文件夹中。
- 暂不支持制作 7z、RAR 或带密码的 zip，这些格式只能解压。

---

其他插件：[窗口排列](windowsnap.md) · [菜单栏整理](menubartidy.md) · [截图](capture.md) · [备忘录](memo.md) · [防睡眠](keepawake.md) · [秒表](stopwatch.md) · [系统监视器](systemmonitor.md) · [菜单栏伙伴](buddy.md) · [电池](battery.md) · [文件转换](convert.md) · [键盘清洁](keyclean.md) · [工作区](workspace.md) · [iPhone 接近检测](proximity.md) · [事件提示音](eventsounds.md)

[插件总览](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hans.md)
