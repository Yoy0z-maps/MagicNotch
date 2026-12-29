<p align="center"><a href="../en/systemmonitor.md">English</a> · <a href="../ko/systemmonitor.md">한국어</a> · <b>日本語</b> · <a href="../zh-Hans/systemmonitor.md">简体中文</a> · <a href="../zh-Hant/systemmonitor.md">繁體中文</a> · <a href="../es/systemmonitor.md">Español</a> · <a href="../fr/systemmonitor.md">Français</a> · <a href="../de/systemmonitor.md">Deutsch</a> · <a href="../pt-BR/systemmonitor.md">Português</a> · <a href="../ru/systemmonitor.md">Русский</a></p>

# システムモニタ

**CPU・GPU・メモリ・ネットワーク・ディスクの使用状況と、CPU を多く使うアプリをノッチで確認します。**

> メニューバーのアイコンを右クリック → **プラグインストア…** → **システムモニタ** → **拡張機能をインストール** でインストールします。

Mac がいまどれだけ忙しいか、ノッチでひと目でわかります。

- **CPU・GPU・メモリ・ネットワーク:** 直近1分のグラフと一緒に表示します
- **ピンで固定:** 値の枠にポインタを置いてピンを押すと、その値（CPU・メモリ・ダウンロード速度）が閉じたノッチの横に表示されます
- **ディスクとメモリの状態:** ディスクの空き容量、読み書きの速度、スワップ、メモリプレッシャー
- **CPU を多く使うアプリ:** いま CPU を最も多く使っているアプリ5つ
- **閉じたノッチの横に表示:** CPU、メモリ、ダウンロード速度のどれかを常に表示できます
- **軽量:** ノッチでこの画面を見ている間だけ計測します。計測値は保存も送信もしません
- 権限は必要ありません
- Magic Notch 1.3.0 以降が必要です

## スクリーンショット

<p align="center">
  <img src="../../../Plugins/Bundles/SystemMonitor/Store/1-notch.jpg" alt="CPU・GPU・メモリ・ネットワークをひと目で"><br>
  <sub>CPU・GPU・メモリ・ネットワークをひと目で</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/SystemMonitor/Store/2-settings.jpg" alt="計測間隔と閉じたノッチ横の表示"><br>
  <sub>計測間隔と閉じたノッチ横の表示</sub>
</p>

## 使い方

1. ノッチを開いて上部バーのメーターボタンを押します。
2. CPU・GPU・メモリ・ネットワークが直近1分のグラフと一緒に表示されます。下にはディスクの空き容量、読み書きの速度、スワップ、メモリプレッシャーがあります。
3. 右側には、いま CPU を最も多く使っているアプリ5つが表示されます。

## ショートカット

| ショートカット | 動作 |
|---|---|
| `—` | システムモニタを開く |

`—` は初期設定ではショートカットがないことを表します。**設定 → キーボードショートカット**で設定・変更・オフができ、macOS のショートカットと重なった場合はそこに表示されます。

## 設定

**設定 → システムモニタ** で変更できます。下の表は初期設定です。

| 設定 | 初期設定 |
|---|---|
| 計測間隔 | 1 秒 |
| CPU を多く使うアプリを表示 | オン |
| 閉じたノッチの横に表示 | 表示しない |

## 権限

必要ありません。

## 知っておくと便利なこと

- ノッチでこの画面を見ている間だけ計測するので、見ていないときはリソースを使いません。
- **閉じたノッチの横に表示** で CPU、メモリ、ダウンロード速度のどれかを選ぶと、2秒ごとに計測して閉じたノッチの横に常に表示します。
- ほかのユーザやシステムのプロセスの一部は、アプリの一覧に出ないことがあります。
- 計測値は保存も送信もしません。

---

ほかのプラグイン：[ウインドウ整列](windowsnap.md) · [メニューバー整理](menubartidy.md) · [キャプチャ](capture.md) · [圧縮](compress.md) · [メモ](memo.md) · [スリープ防止](keepawake.md) · [ストップウォッチ](stopwatch.md) · [メニューバーの相棒](buddy.md) · [バッテリー](battery.md) · [ファイル変換](convert.md) · [キーボード掃除](keyclean.md) · [ワークスペース](workspace.md) · [iPhone 近接検知](proximity.md) · [イベントサウンド](eventsounds.md)

[プラグインの案内トップ](README.md) · [Magic Notch README](../../../docs/i18n/README.ja.md)
