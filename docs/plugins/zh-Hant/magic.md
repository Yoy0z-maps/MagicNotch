<p align="center"><a href="../en/magic.md">English</a> · <a href="../ko/magic.md">한국어</a> · <a href="../ja/magic.md">日本語</a> · <a href="../zh-Hans/magic.md">简体中文</a> · <b>繁體中文</b> · <a href="../es/magic.md">Español</a> · <a href="../fr/magic.md">Français</a> · <a href="../de/magic.md">Deutsch</a> · <a href="../pt-BR/magic.md">Português</a> · <a href="../ru/magic.md">Русский</a></p>

# 魔法

**用拍手、iPhone 或手勢排列視窗，並在發生事件時播放聲音。**

> 從選單列圖像 → **外掛商店…** → **魔法** → **安裝延伸功能** 進行安裝。

拍兩下手、靠近的 iPhone、揮揮手，就能操控 Mac。

- **App 佈局：**拍兩下手，把指定 App 的視窗放到指定位置
- **靠近偵測：**登錄的 iPhone 靠近時喚醒螢幕並排列 App
- **手勢：**在相機前揮手即可排列（不儲存影片）
- **聲音：**充電、電量不足、裝置連接和睡眠時播放你選的聲音
- 只會為你開啟的功能請求麥克風、藍牙、相機或輔助使用權限

## 截圖

<p align="center">
  <img src="../../../Plugins/Bundles/Magic/Store/1-clap.jpg" alt="拍兩下手或 iPhone 靠近即可排列 App 視窗"><br>
  <sub>拍兩下手或 iPhone 靠近即可排列 App 視窗</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Magic/Store/2-sounds.jpg" alt="為充電、電池和裝置連接選擇聲音"><br>
  <sub>為充電、電池和裝置連接選擇聲音</sub>
</p>

## 使用方式

1. 打開 **設定 → 魔法**。事件聲音和視窗佈局在你開啟之前都是關閉的。
2. 在 **視窗佈局** 中為每台顯示器設定哪個 App 放在哪裡，然後用 **立即測試** 試試看。
3. 選擇觸發佈局的方式：拍手兩次、已登錄的 iPhone 靠近，或在相機前雙手合攏再張開。
4. 在 **聲音** 中，為接上充電器、電量不足、連接 Thunderbolt 裝置、螢幕睡眠等事件選擇聲音。

## 快速鍵

| 快速鍵 | 動作 |
|---|---|
| `⌃⌥⌘M` | 開啟/關閉拍手偵測 |

## 設定

在 **設定 → 魔法** 中更改。下表為預設值。

| 設定 | 預設值 |
|---|---|
| 聲音 › 使用事件聲音 | 關 |
| 聲音 › 關閉 macOS 預設充電提示音（僅播放此 App 的聲音） | 關 |
| 視窗佈局 › 使用視窗佈局 | 關 |
| 視窗佈局 › 拍手兩次即佈局視窗 | 開 |
| 視窗佈局 › 相機：雙手合攏再張開即佈局視窗 | 關 |
| 接近偵測 › 已加入的裝置靠近時喚醒螢幕並佈局視窗 | 關 |

## 權限

只要求你開啟的功能所需的權限：**麥克風**（拍手）、**藍牙**（iPhone 接近）、**相機**（手勢）、**自動化** 和 **輔助使用**（移動其他 App 的視窗）。

## 小提醒

- 拍手偵測只判斷聲音大小，不會錄音或儲存。如果漏掉拍手或對其他聲音有反應，請調整靈敏度。
- 要使用接近偵測，請按一下 **掃描附近裝置** 並選擇你的 iPhone。即使顯示器在睡眠，也會透過藍牙偵測。
- 開啟手勢期間相機會一直開著（綠燈）。手的位置只在這台 Mac 上分析。
- 「關閉 macOS 預設充電提示音（僅播放此 App 的聲音）」會更改 macOS 設定。要恢復充電提示音，請在移除外掛前把這個選項關掉。
- Magic Notch 0.x 和 MacMagic App 中的設定會沿用。

---

其他外掛：[視窗排列](windowsnap.md) · [選單列整理](menubartidy.md) · [擷取](capture.md) · [壓縮](compress.md) · [備忘錄](memo.md)

[外掛總覽](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hant.md)
