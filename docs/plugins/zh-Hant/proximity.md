<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <a href="../ja/proximity.md">日本語</a> · <a href="../zh-Hans/proximity.md">简体中文</a> · <b>繁體中文</b> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone 接近偵測

**已登記的 iPhone 靠近時喚醒休眠的螢幕，並打開工作區。**

> 右鍵按一下選單列圖像 → **外掛商店…** → **iPhone 接近偵測** → **安裝延伸功能** 進行安裝。

回到座位時，Mac 會先發現你。

- **登記 iPhone：**在設定中搜尋附近裝置，選擇你的 iPhone
- **喚醒螢幕：**已登記的 iPhone 靠近時，喚醒休眠的螢幕
- **打開工作區：**裝有「工作區」外掛時，打開設定的 App；如果螢幕已鎖定，會在解鎖後打開
- **偵測距離：**桌上、同一房間或門口，任選其一
- 開始時已在旁邊的 iPhone 不會觸發；執行一次後休息 10 分鐘
- 只讀取藍牙訊號強度，不儲存也不傳送裝置資訊或位置
- 需要藍牙權限

## 截圖

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="帶著 iPhone 回來，螢幕先亮起"><br>
  <sub>帶著 iPhone 回來，螢幕先亮起</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="登記 iPhone 並選擇偵測距離"><br>
  <sub>登記 iPhone 並選擇偵測距離</sub>
</p>

## 使用方式

1. 在 **設定 → iPhone 接近偵測** 的 **掃描附近裝置** 中按一下 **開始掃描**。第一次時 macOS 會要求 **藍牙** 權限。
2. 把 iPhone 放在 Mac 旁邊，在列表中選擇它，然後按一下 **加入**。如果有多個沒有名稱的裝置，請選訊號最強（數值最接近 0）的那個。
3. 在 **靠近時** 中選擇 **偵測距離**，並開啟或關閉要做的事（**喚醒休眠的螢幕**、**打開工作區**）。

## 設定

在 **設定 → iPhone 接近偵測** 中更改。下表為預設值。

| 設定 | 預設值 |
|---|---|
| 靠近時 › 偵測距離 | 同一房間 |
| 靠近時 › 喚醒休眠的螢幕 | 開 |
| 靠近時 › 打開工作區 | 開 |

## 權限

只使用 **藍牙**，用來讀取附近裝置的訊號強度。

## 小提醒

- 開始偵測時已在旁邊的 iPhone 不算「靠近」。離開（訊號變弱約 1 分鐘）再回來時才會觸發。
- 觸發一次後 10 分鐘內不會再次觸發，訊號忽強忽弱也不會反覆喚醒螢幕或重新打開 App。
- 螢幕鎖定時只喚醒螢幕，解鎖後（3 分鐘內）再打開工作區。
- **打開工作區** 需要 [工作區](workspace.md) 外掛。沒有時只喚醒螢幕。
- iPhone 會不時更換藍牙位址。取過名字的 iPhone 會按名字重新找到；如果一直顯示「本次啟動後尚未看到」，請重新加入。
- 只讀取訊號強度，不儲存也不傳送裝置資訊或位置。在舊版「魔法」外掛中登記的 iPhone 會原樣沿用。

---

其他外掛：[視窗排列](windowsnap.md) · [選單列整理](menubartidy.md) · [擷取](capture.md) · [壓縮](compress.md) · [備忘錄](memo.md) · [防睡眠](keepawake.md) · [碼錶](stopwatch.md) · [系統監視器](systemmonitor.md) · [選單列夥伴](buddy.md) · [電池](battery.md) · [檔案轉換](convert.md) · [鍵盤清潔](keyclean.md) · [工作區](workspace.md) · [事件提示音](eventsounds.md)

[外掛總覽](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hant.md)
