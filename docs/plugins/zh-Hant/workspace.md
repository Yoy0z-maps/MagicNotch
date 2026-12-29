<p align="center"><a href="../en/workspace.md">English</a> · <a href="../ko/workspace.md">한국어</a> · <a href="../ja/workspace.md">日本語</a> · <a href="../zh-Hans/workspace.md">简体中文</a> · <b>繁體中文</b> · <a href="../es/workspace.md">Español</a> · <a href="../fr/workspace.md">Français</a> · <a href="../de/workspace.md">Deutsch</a> · <a href="../pt-BR/workspace.md">Português</a> · <a href="../ru/workspace.md">Русский</a></p>

# 工作區

**拍兩下手、手勢或選單，一次打開設定的一組 App，並放到指定的螢幕和位置。**

> 右鍵按一下選單列圖像 → **外掛商店…** → **工作區** → **安裝延伸功能** 進行安裝。

一次打開工作要用的 App，並放到設定的位置。

- **App 組合：**設定要打開的 App，以及每個 App 放在哪個螢幕、哪個位置（左半邊、全螢幕等）
- **拍兩下手：**用麥克風辨識拍手後打開（可調靈敏度，⌃⌥⌘M 開關監聽）
- **手勢：**在相機前雙手合攏再張開即可打開（不儲存影片）
- **選單：**在魔杖上按右鍵 →「立即打開工作區」
- **搭配「iPhone 接近偵測」外掛：**iPhone 靠近時自動打開
- 把單一視窗貼到螢幕邊緣，請用「視窗排列」外掛
- 僅為你開啟的功能請求麥克風、相機或自動化權限

## 截圖

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/1-workspace.jpg" alt="拍兩下手，工作用的 App 各就各位"><br>
  <sub>拍兩下手，工作用的 App 各就各位</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Workspace/Store/2-settings.jpg" alt="設定要打開的 App 與位置"><br>
  <sub>設定要打開的 App 與位置</sub>
</p>

## 使用方式

1. 在 **設定 → 工作區** 的 **App 位置** 中，選擇要打開的 App 以及每個 App 放在哪個顯示器、哪個位置（左半邊、全螢幕等）。一開始有 Safari 和備忘錄作為範例。
2. 按一下 **立即測試**，看看 App 是否放到了位置上。第一次時，macOS 要求 **自動化** 和 **輔助使用** 權限，請允許。
3. 在 **觸發方式** 中選擇打開方式：拍兩下手（麥克風），或在相機前雙手合攏再張開（相機）。也可以在選單列的魔杖上按右鍵 → **立即打開工作區**。
4. 想在 iPhone 靠近時打開，請再安裝 [iPhone 接近偵測](proximity.md) 外掛。

## 快速鍵

| 快速鍵 | 動作 |
|---|---|
| `—` | 立即打開工作區 |
| `⌃⌥⌘M` | 開啟/關閉拍手偵測 |

`—` 表示預設沒有快速鍵。可在**設定 → 鍵盤快速鍵**中設定、更改或關閉；如果與 macOS 快速鍵衝突，也會在那裡提示。

拍手偵測開啟時，可以按 `⌃⌥⌘M` 暫停和恢復，適合開會或大聲放音樂時使用。

## 設定

在 **設定 → 工作區** 中更改。下表為預設值。

| 設定 | 預設值 |
|---|---|
| 觸發方式 › 拍兩下手打開工作區 | 開 |
| 觸發方式 › 相機：雙手合攏再張開即可打開工作區 | 關 |

## 權限

只要求你開啟的功能所需的權限：**麥克風**（拍手）、**相機**（手勢）、**自動化** 和 **輔助使用**（打開 App 並移動視窗）。

## 小提醒

- 把單一視窗貼到螢幕邊緣、用快速鍵調整大小，是 [視窗排列](windowsnap.md) 外掛的工作。工作區會一次打開多個 App 並放好位置。
- 拍手偵測只檢查音量，不錄音也不儲存。如果漏掉拍手或對其他聲音有反應，請調整靈敏度。
- 手勢開啟期間相機會一直開著（綠燈亮）。手的位置只在這台 Mac 上分析。
- 舊版「魔法」外掛、Magic Notch 0.x 和 MacMagic App 中設好的 App 位置和拍手設定會原樣沿用。

---

其他外掛：[視窗排列](windowsnap.md) · [選單列整理](menubartidy.md) · [擷取](capture.md) · [壓縮](compress.md) · [備忘錄](memo.md) · [防睡眠](keepawake.md) · [碼錶](stopwatch.md) · [系統監視器](systemmonitor.md) · [選單列夥伴](buddy.md) · [電池](battery.md) · [檔案轉換](convert.md) · [鍵盤清潔](keyclean.md) · [iPhone 接近偵測](proximity.md) · [事件提示音](eventsounds.md)

[外掛總覽](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hant.md)
