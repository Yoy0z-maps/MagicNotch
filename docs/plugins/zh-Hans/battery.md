<p align="center"><a href="../en/battery.md">English</a> · <a href="../ko/battery.md">한국어</a> · <a href="../ja/battery.md">日本語</a> · <b>简体中文</b> · <a href="../zh-Hant/battery.md">繁體中文</a> · <a href="../es/battery.md">Español</a> · <a href="../fr/battery.md">Français</a> · <a href="../de/battery.md">Deutsch</a> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# 电池

**详细查看电池状态，充到设定电量时提醒你。**

> 右键点按菜单栏图标 → **插件商店…** → **电池** → **安装扩展** 进行安装。

详细查看电池状态，充到设定电量时提醒你。

- **详细状态：**剩余时间、电源适配器与系统功率、温度、循环次数和最大容量
- **在刘海中设置：**直接在刘海里更改充电目标提醒和低电量提醒的阈值
- **充电提醒：**达到设定电量（默认 80%）时，刘海会提醒并发出声音。电量低或电池过热时也会提醒
- **macOS 充电上限：**显示在 macOS 中设定的充电上限，并可直接打开更改它的设置
- **在收起的刘海旁显示：**可在充电时或一直显示电量
- 此插件不会自行停止或更改充电。充电上限在 macOS 设置中设定
- 无需任何权限
- 需要 Magic Notch 1.3.0 或更高版本

## 截图

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="在刘海中查看电池详情并设置提醒"><br>
  <sub>在刘海中查看电池详情并设置提醒</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="充电提醒与 macOS 充电上限"><br>
  <sub>充电提醒与 macOS 充电上限</sub>
</p>

## 使用方法

1. 展开刘海，点按顶部栏的电池按钮。可以看到剩余时间、电源适配器与系统功率、温度、循环次数和最大容量。
2. 达到充电目标（默认 80%）时，刘海会提醒并发出声音，这时拔下电源即可。
3. 电量低于设定值（默认 20%）或温度超过设定值（默认 40 °C）时也会提醒。

## 快捷键

| 快捷键 | 操作 |
|---|---|
| `—` | 打开电池状态 |

`—` 表示默认没有快捷键。可在**设置 → 键盘快捷键**中设定、更改或关闭；如果与 macOS 快捷键冲突，也会在那里提示。

## 设置

在 **设置 → 电池** 中更改。下表为默认值。

| 设置 | 默认值 |
|---|---|
| 充电目标提醒 | 80% |
| 低电量提醒 | 20% |
| 温度提醒 | 40 °C |
| 提醒声音 | 开 |
| 在收起的刘海旁显示 | 充电时 |

## 权限

不需要。

## 小贴士

- 此插件不会自行停止或更改充电。从 macOS 26.4 起，可在 **系统设置 → 电池 → 充电旁的 ⓘ** 中把充电上限设为 80–100%，插件会读取并显示该上限。点按 **更改上限…** 即可打开该设置。
- 因达到充电上限而暂停充电时，会显示“在 85% 暂停充电”之类的提示。
- **在收起的刘海旁显示** 默认只在充电时显示电量，也可以设为一直显示或关闭。
- 电池信息只在这台 Mac 上读取，不会保存或发送。

---

其他插件：[窗口排列](windowsnap.md) · [菜单栏整理](menubartidy.md) · [截图](capture.md) · [压缩](compress.md) · [备忘录](memo.md) · [防睡眠](keepawake.md) · [秒表](stopwatch.md) · [系统监视器](systemmonitor.md) · [菜单栏伙伴](buddy.md) · [文件转换](convert.md) · [键盘清洁](keyclean.md) · [工作区](workspace.md) · [iPhone 接近检测](proximity.md) · [事件提示音](eventsounds.md)

[插件总览](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hans.md)
