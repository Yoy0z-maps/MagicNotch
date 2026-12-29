<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <b>简体中文</b> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone 接近检测

**已登记的 iPhone 靠近时唤醒休眠的屏幕，并打开工作区。**

> 右键点按菜单栏图标 → **插件商店…** → **iPhone 接近检测** → **安装扩展** 进行安装。

回到座位时，Mac 会先发现你。

- **登记 iPhone：**在设置中搜索附近设备，选择你的 iPhone
- **唤醒屏幕：**已登记的 iPhone 靠近时，唤醒休眠的屏幕
- **打开工作区：**装有“工作区”插件时，打开设定的 App；如果屏幕已锁定，会在解锁后打开
- **检测距离：**桌上、同一房间或门口，任选其一
- 开始时已在旁边的 iPhone 不会触发；运行一次后休息 10 分钟
- 只读取蓝牙信号强度，不保存也不发送设备信息或位置
- 需要蓝牙权限

## 截图

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="带着 iPhone 回来，屏幕先亮起"><br>
  <sub>带着 iPhone 回来，屏幕先亮起</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="登记 iPhone 并选择检测距离"><br>
  <sub>登记 iPhone 并选择检测距离</sub>
</p>

## 使用方法

1. 在 **设置 → iPhone 接近检测** 的 **扫描附近设备** 中点按 **开始扫描**。第一次时 macOS 会请求 **蓝牙** 权限。
2. 把 iPhone 放在 Mac 旁边，在列表中选择它，然后点按 **添加**。如果有多个没有名称的设备，请选信号最强（数值最接近 0）的那个。
3. 在 **靠近时** 中选择 **检测距离**，并打开或关闭要做的事（**唤醒休眠的屏幕**、**打开工作区**）。

## 设置

在 **设置 → iPhone 接近检测** 中更改。下表为默认值。

| 设置 | 默认值 |
|---|---|
| 靠近时 › 检测距离 | 同一房间 |
| 靠近时 › 唤醒休眠的屏幕 | 开 |
| 靠近时 › 打开工作区 | 开 |

## 权限

只使用 **蓝牙**，用来读取附近设备的信号强度。

## 小贴士

- 开始检测时已在旁边的 iPhone 不算“靠近”。离开（信号变弱约 1 分钟）再回来时才会触发。
- 触发一次后 10 分钟内不会再次触发，信号忽强忽弱也不会反复唤醒屏幕或重新打开 App。
- 屏幕锁定时只唤醒屏幕，解锁后（3 分钟内）再打开工作区。
- **打开工作区** 需要 [工作区](workspace.md) 插件。没有时只唤醒屏幕。
- iPhone 会不时更换蓝牙地址。取过名字的 iPhone 会按名字重新找到；如果一直显示“本次启动后尚未看到”，请重新添加。
- 只读取信号强度，不保存也不发送设备信息或位置。在旧版“魔法”插件中登记的 iPhone 会原样沿用。

---

其他插件：[窗口排列](windowsnap.md) · [菜单栏整理](menubartidy.md) · [截图](capture.md) · [压缩](compress.md) · [备忘录](memo.md) · [防睡眠](keepawake.md) · [秒表](stopwatch.md) · [系统监视器](systemmonitor.md) · [菜单栏伙伴](buddy.md) · [电池](battery.md) · [文件转换](convert.md) · [键盘清洁](keyclean.md) · [工作区](workspace.md) · [事件提示音](eventsounds.md)

[插件总览](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hans.md)
