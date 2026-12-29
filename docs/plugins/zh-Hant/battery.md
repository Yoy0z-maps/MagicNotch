<p align="center"><a href="../en/battery.md">English</a> · <a href="../ko/battery.md">한국어</a> · <a href="../ja/battery.md">日本語</a> · <a href="../zh-Hans/battery.md">简体中文</a> · <b>繁體中文</b> · <a href="../es/battery.md">Español</a> · <a href="../fr/battery.md">Français</a> · <a href="../de/battery.md">Deutsch</a> · <a href="../pt-BR/battery.md">Português</a> · <a href="../ru/battery.md">Русский</a></p>

# 電池

**詳細查看電池狀態，充到設定電量時提醒你。**

> 右鍵按一下選單列圖像 → **外掛商店…** → **電池** → **安裝延伸功能** 進行安裝。

詳細查看電池狀態，充到設定電量時提醒你。

- **詳細狀態：**剩餘時間、電源轉接器與系統功率、溫度、循環次數和最大容量
- **在瀏海中設定：**直接在瀏海裡更改充電目標提醒和低電量提醒的門檻
- **充電提醒：**達到設定電量（預設 80%）時，瀏海會提醒並發出聲音。電量低或電池過熱時也會提醒
- **macOS 充電上限：**顯示在 macOS 中設定的充電上限，並可直接打開更改它的設定
- **在收起的瀏海旁顯示：**可在充電時或一直顯示電量
- 此外掛不會自行停止或更改充電。充電上限在 macOS 設定中設定
- 無需任何權限
- 需要 Magic Notch 1.3.0 或以上版本

## 截圖

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/1-notch.jpg" alt="在瀏海中查看電池詳情並設定提醒"><br>
  <sub>在瀏海中查看電池詳情並設定提醒</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Battery/Store/2-settings.jpg" alt="充電提醒與 macOS 充電上限"><br>
  <sub>充電提醒與 macOS 充電上限</sub>
</p>

## 使用方式

1. 展開瀏海，按一下頂部列的電池按鈕。可以看到剩餘時間、電源轉接器與系統功率、溫度、循環次數和最大容量。
2. 達到充電目標（預設 80%）時，瀏海會提醒並發出聲音，這時拔下電源即可。
3. 電量低於設定值（預設 20%）或溫度超過設定值（預設 40 °C）時也會提醒。

## 快速鍵

| 快速鍵 | 動作 |
|---|---|
| `—` | 打開電池狀態 |

`—` 表示預設沒有快速鍵。可在**設定 → 鍵盤快速鍵**中設定、更改或關閉；如果與 macOS 快速鍵衝突，也會在那裡提示。

## 設定

在 **設定 → 電池** 中更改。下表為預設值。

| 設定 | 預設值 |
|---|---|
| 充電目標提醒 | 80% |
| 低電量提醒 | 20% |
| 溫度提醒 | 40 °C |
| 提醒聲音 | 開 |
| 在收起的瀏海旁顯示 | 充電時 |

## 權限

不需要。

## 小提醒

- 此外掛不會自行停止或更改充電。從 macOS 26.4 起，可在 **系統設定 → 電池 → 充電旁的 ⓘ** 中把充電上限設為 80–100%，外掛會讀取並顯示該上限。按一下 **更改上限…** 即可打開該設定。
- 因達到充電上限而暫停充電時，會顯示「在 85% 暫停充電」之類的提示。
- **在收起的瀏海旁顯示** 預設只在充電時顯示電量，也可以設為一直顯示或關閉。
- 電池資訊只在這台 Mac 上讀取，不會儲存或傳送。

---

其他外掛：[視窗排列](windowsnap.md) · [選單列整理](menubartidy.md) · [擷取](capture.md) · [壓縮](compress.md) · [備忘錄](memo.md) · [防睡眠](keepawake.md) · [碼錶](stopwatch.md) · [系統監視器](systemmonitor.md) · [選單列夥伴](buddy.md) · [檔案轉換](convert.md) · [鍵盤清潔](keyclean.md) · [工作區](workspace.md) · [iPhone 接近偵測](proximity.md) · [事件提示音](eventsounds.md)

[外掛總覽](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hant.md)
