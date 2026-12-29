<p align="center"><a href="../en/compress.md">English</a> · <a href="../ko/compress.md">한국어</a> · <b>日本語</b> · <a href="../zh-Hans/compress.md">简体中文</a> · <a href="../zh-Hant/compress.md">繁體中文</a> · <a href="../es/compress.md">Español</a> · <a href="../fr/compress.md">Français</a> · <a href="../de/compress.md">Deutsch</a> · <a href="../pt-BR/compress.md">Português</a> · <a href="../ru/compress.md">Русский</a></p>

# 圧縮

**Windows でも文字化けしない zip を作り、Windows で作った zip も文字化けせずに展開します。**

> メニューバーのアイコンを右クリック → **プラグインストア…** → **圧縮** → **拡張機能をインストール** でインストールします。

Mac で作った zip が Windows で文字化けする問題と、Windows から届いた zip の名前が Mac で文字化けする問題を解決します。

- **Windows 対応の圧縮:** 名前を UTF-8 で書き、分解された文字を結合(NFC)し、Windows で使えない文字を置き換えます。.DS_Store、__MACOSX、._ファイルは入れません
- **文字化けしない展開:** Windows で作られた日本語・中国語・韓国語の名前の zip もエンコーディングを判別して正しく展開します
- **文字化けした名前の修正:** アーカイブユーティリティが「é ê^.jpg」のように展開した名前を「写真.jpg」に戻します
- **多くの形式:** 7z、rar、tar、gz、bz2、xz、iso、cab、lzh、パスワード付き zip も展開できます
- 圧縮ウインドウにドロップするか、ファイルトレイで右クリック、または Finder で**このアプリケーションで開く → Magic Notch** を選びます
- 許可は不要です

## スクリーンショット

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/1-window.jpg" alt="ドロップするだけで圧縮・展開"><br>
  <sub>ドロップするだけで圧縮・展開</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/2-names.jpg" alt="Windows の zip の文字化けした名前を元どおりに"><br>
  <sub>Windows の zip の文字化けした名前を元どおりに</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Compress/Store/3-settings.jpg" alt="エンコーディング・Mac 専用ファイル・保存先の設定"><br>
  <sub>エンコーディング・Mac 専用ファイル・保存先の設定</sub>
</p>

## 使い方

1. メニューバーのアイコンを右クリック → **圧縮** → **圧縮ウインドウを開く** をクリックします。
2. ファイルやフォルダを **圧縮** に置くと Windows 互換の zip を作り、**展開** に置くと展開します。名前が化けたファイルは **文字化けした名前を修正** に置きます。
3. ファイルトレイのファイルを右クリックしたり、Finder で圧縮ファイルを右クリック → **このアプリケーションで開く** → **Magic Notch** を選んだりしてもかまいません。

## ショートカット

| ショートカット | 動作 |
|---|---|
| `—` | 圧縮ウインドウを開く |

`—` は初期設定ではショートカットがないことを表します。**設定 → キーボードショートカット**で設定・変更・オフができ、macOS のショートカットと重なった場合はそこに表示されます。

## 設定

**設定 → 圧縮** で変更できます。下の表は初期設定です。

| 設定 | 初期設定 |
|---|---|
| 圧縮 › ファイル名のエンコーディング | UTF-8 (推奨) |
| 圧縮 › Mac 専用ファイルを除く (.DS_Store、__MACOSX、._ファイル) | オン |
| 圧縮 › 分解された文字を結合 (NFC) | オン |
| 圧縮 › Windows で使えない文字を置き換える (: ? * など) | オン |
| 圧縮 › 写真・動画など圧縮済みのファイルはそのまま格納 | オン |
| 展開 › 名前のエンコーディング | 自動判別 |
| 展開 › Mac 専用ファイルを除く (.DS_Store、__MACOSX、._ファイル) | オン |
| 展開 › 展開後にアーカイブをゴミ箱へ | オフ |
| 保存先 › 作成したファイルの保存先 | 元のファイルと同じ場所 |
| 保存先 › 完了したら Finder で表示 | オン |

## 権限

不要です。

## 知っておくと便利なこと

- 文字化けの理由：Windows の多くの圧縮ツールはファイル名をその国のコードページ（日本語は Shift_JIS、韓国語は CP949、中国語は GBK・Big5）で書き、そのことを記録しません。macOS はそれを別の文字コードとして読んでしまいます。圧縮プラグインは Mac の言語設定を手がかりに、名前そのものから文字コードを判断します。外れた場合は圧縮ウインドウで文字コードを選んでください。
- Mac から Windows へ：名前を UTF-8 で書き、濁点などの分かれた文字を結合し（NFC）、Windows で使えない文字（`\ / : * ? " < > |`）を置き換え、Mac 専用ファイルは入れません。相手がほかの言語の古い Windows を使っている場合は、設定でその文字コードを選んでください。
- アーカイブユーティリティが「∫∏∞Ìº≠」のように化けさせた名前を元の名前（「보고서」）に戻します。フォルダの中のファイルやフォルダもまとめて直します。
- パスワード付き zip はパスワードを尋ねます。圧縮ファイルの最上位に項目が 1 つならそのまま、複数なら圧縮ファイル名のフォルダに展開します。
- 7z・RAR やパスワード付き zip の作成にはまだ対応していません。これらの形式は展開のみです。

---

ほかのプラグイン：[ウインドウ整列](windowsnap.md) · [メニューバー整理](menubartidy.md) · [キャプチャ](capture.md) · [メモ](memo.md) · [スリープ防止](keepawake.md) · [ストップウォッチ](stopwatch.md) · [システムモニタ](systemmonitor.md) · [メニューバーの相棒](buddy.md) · [バッテリー](battery.md) · [ファイル変換](convert.md) · [キーボード掃除](keyclean.md) · [ワークスペース](workspace.md) · [iPhone 近接検知](proximity.md) · [イベントサウンド](eventsounds.md)

[プラグインの案内トップ](README.md) · [Magic Notch README](../../../docs/i18n/README.ja.md)
