<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <a href="../ja/compress.md">日本語</a> · <a href="../zh-Hans/compress.md">简体中文</a> · <b>繁體中文</b> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# 壓縮

**製作在 Windows 上不亂碼的 zip，也能正確解壓縮 Windows 製作的 zip。**

> 右鍵按一下選單列圖像 → **外掛商店…** → **壓縮** → **安裝延伸功能** 進行安裝。

解決 Mac 上製作的 zip 在 Windows 上亂碼，以及 Windows 上的 zip 在 Mac 上名稱亂碼的問題。

- **相容 Windows 的壓縮：**名稱以 UTF-8 寫入並正規化（NFC），替換 Windows 無法使用的字元，不放入 .DS_Store、__MACOSX 和 ._ 檔案
- **不亂碼的解壓縮：**自動辨識編碼，正確解壓縮在 Windows 上製作、含中文、日文或韓文名稱的 zip
- **修正已亂碼的名稱：**把「封存工具程式」解壓縮出的亂碼名稱恢復原樣
- **多種格式：**還能解壓縮 7z、rar、tar、gz、bz2、xz、iso、cab、lzh 以及有密碼的 zip
- 拖到壓縮視窗、在檔案托盤中按右鍵，或在 Finder 中選擇**打開檔案的應用程式 → Magic Notch**
- 不需要任何權限

## 截圖

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="拖放即可壓縮或解壓縮"><br>
  <sub>拖放即可壓縮或解壓縮</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="把 Windows zip 的亂碼名稱恢復原樣"><br>
  <sub>把 Windows zip 的亂碼名稱恢復原樣</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="編碼、Mac 專用檔案和儲存位置設定"><br>
  <sub>編碼、Mac 專用檔案和儲存位置設定</sub>
</p>

## 使用方式

1. 右鍵按一下選單列圖像 → **壓縮** → **打開壓縮視窗**。
2. 把檔案或檔案夾放到 **壓縮** 上會產生與 Windows 相容的 zip，放到 **解壓縮** 上會解壓縮。名稱亂碼的檔案請放到 **修正亂碼名稱** 上。
3. 也可以在檔案托盤中按右鍵點檔案，或在 Finder 中按右鍵點壓縮檔 → **打開檔案的應用程式** → **Magic Notch**。

## 快速鍵

| 快速鍵 | 動作 |
|---|---|
| `—` | 打開壓縮視窗 |

`—` 表示預設沒有快速鍵。可在**設定 → 鍵盤快速鍵**中設定、更改或關閉；如果與 macOS 快速鍵衝突，也會在那裡提示。

## 設定

在 **設定 → 壓縮** 中更改。下表為預設值。

| 設定 | 預設值 |
|---|---|
| 壓縮 › 檔名編碼 | UTF-8（建議） |
| 壓縮 › 排除 Mac 專用檔案（.DS_Store、__MACOSX、._ 檔案） | 開 |
| 壓縮 › 合併分解的字元（NFC） | 開 |
| 壓縮 › 替換 Windows 無法使用的字元（: ? * 等） | 開 |
| 壓縮 › 照片、影片等已壓縮檔案按原樣儲存 | 開 |
| 解壓縮 › 名稱編碼 | 自動偵測 |
| 解壓縮 › 排除 Mac 專用檔案（.DS_Store、__MACOSX、._ 檔案） | 開 |
| 解壓縮 › 解壓縮後將壓縮檔移到垃圾桶 | 關 |
| 儲存位置 › 儲存結果 | 原檔案旁邊 |
| 儲存位置 › 完成後在 Finder 中顯示 | 開 |

## 權限

不需要。

## 小提醒

- 亂碼的原因：很多 Windows 壓縮工具會用當地的字碼頁（中文為 Big5 或 GBK，日文為 Shift_JIS，韓文為 CP949）寫入檔名，卻不加註明，macOS 會把它當成別的編碼來讀。壓縮外掛會參考 Mac 的語言設定，依名稱本身判斷編碼。如果判斷錯誤，請在壓縮視窗中手動選擇編碼。
- 從 Mac 到 Windows：名稱以 UTF-8 寫入並合併分開的字元（NFC），替換 Windows 不能使用的字元（`\ / : * ? " < > |`），並且不放入 Mac 專用檔案。如果對方使用其他語言的舊版 Windows，請在設定中選擇那個編碼。
- 能把「封存工具程式」弄成「∫∏∞Ìº≠」這類亂碼的名稱還原為原本的名稱（「보고서」），檔案夾裡的檔案和檔案夾也會一起修正。
- 有密碼的 zip 會詢問密碼。壓縮檔最上層只有一個項目時直接解壓縮，有多個時則解壓縮到以壓縮檔命名的檔案夾中。
- 目前還不支援製作 7z、RAR 或有密碼的 zip，這些格式只能解壓縮。

---

其他外掛：[視窗排列](windowsnap.md) · [選單列整理](menubartidy.md) · [擷取](capture.md) · [備忘錄](memo.md) · [防睡眠](keepawake.md) · [碼錶](stopwatch.md) · [系統監視器](systemmonitor.md) · [選單列夥伴](buddy.md) · [電池](battery.md) · [檔案轉換](convert.md) · [鍵盤清潔](keyclean.md) · [工作區](workspace.md) · [iPhone 接近偵測](proximity.md) · [事件提示音](eventsounds.md)

[外掛總覽](README.md) · [Magic Notch README](../../../docs/i18n/README.zh-Hant.md)
