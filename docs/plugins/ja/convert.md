<p align="center"><a href="../en/convert.md">English</a> · <a href="../ko/convert.md">한국어</a> · <b>日本語</b> · <a href="../zh-Hans/convert.md">简体中文</a> · <a href="../zh-Hant/convert.md">繁體中文</a> · <a href="../es/convert.md">Español</a> · <a href="../fr/convert.md">Français</a> · <a href="../de/convert.md">Deutsch</a> · <a href="../pt-BR/convert.md">Português</a> · <a href="../ru/convert.md">Русский</a></p>

# ファイル変換

**HEIC・WebP・MOV などの Mac の写真や動画を、どこでも開ける JPG・PNG・MP4・GIF に変換します。**

> メニューバーのアイコンを右クリック → **プラグインストア…** → **ファイル変換** → **拡張機能をインストール** でインストールします。

Mac で作った写真や動画を、どこでも開ける形式に変換します。Windows や Android に送るとき、Web サイトにアップロードするときに便利です。

- **写真 → JPG・PNG:** HEIC、WebP、AVIF、RAW など。写真の向きを直し、位置情報は標準で削除します
- **動画 → MP4・GIF:** iPhone や画面収録の MOV を H.264 の MP4 にして、Windows・Android でも再生できます。短いクリップは GIF にできます
- **まとめて変換:** 魔法の杖メニューから開く変換ウインドウにドロップするか、ファイルトレイで右クリックします
- **元のファイルはそのまま:** 新しいファイルは元のファイルの横か選んだフォルダに作り、同じ名前があっても上書きしません
- **サイズを小さく:** 写真の最大サイズと JPEG 品質、動画の解像度、GIF のフレームレートと幅を選べます
- 処理はすべて Mac の中で行います。権限は必要ありません
- Magic Notch 1.3.0 以降が必要です

## スクリーンショット

<p align="center">
  <img src="../../../Plugins/Bundles/Convert/Store/1-window.jpg" alt="ドロップするだけで変換"><br>
  <sub>ドロップするだけで変換</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Convert/Store/2-settings.jpg" alt="品質・サイズ・保存先"><br>
  <sub>品質・サイズ・保存先</sub>
</p>

## 使い方

1. ファイルトレイで写真や動画を右クリックし、**JPG に変換** などの項目を選びます。
2. または、メニューバーの魔法の杖を右クリック → **ファイル変換…** でウインドウを開き、ファイルをドロップします。写真と動画を何に変換するかはウインドウの上部で選びます。
3. 元のファイルはそのままにして、同じ名前の新しいファイルを作ります。名前が重なると番号を付けます。

## ショートカット

| ショートカット | 動作 |
|---|---|
| `—` | ファイル変換ウインドウを開く |

`—` は初期設定ではショートカットがないことを表します。**設定 → キーボードショートカット**で設定・変更・オフができ、macOS のショートカットと重なった場合はそこに表示されます。

## 設定

**設定 → ファイル変換** で変更できます。下の表は初期設定です。

| 設定 | 初期設定 |
|---|---|
| 写真 › JPG の画質 | 標準 (85%) |
| 写真 › サイズ | 元のサイズ |
| 写真 › 位置情報 (GPS) を削除 | オン |
| 動画 › MP4 の解像度 | 元のまま |
| 動画 › GIF のフレームレート | 12 fps |
| 動画 › GIF の幅 | 640 px |
| 保存 › 保存先 | 元のファイルと同じフォルダ |
| 保存 › 終わったらファイルトレイに入れる | オン |
| 保存 › 終わったら Finder で表示 | オフ |

## 権限

必要ありません。

## 知っておくと便利なこと

- 写真：HEIC、WebP、AVIF、JPEG XL、RAW などを JPG や PNG に変換します。写真の向きは画像に反映し、撮影日などの情報は残します。位置情報（GPS）は標準で削除します。JPG では透明な部分が白になります。
- 動画：iPhone の HEVC・ProRes の MOV を H.264/AAC の MP4 にして、Windows・Android・Web で再生できるようにします。GIF は最初の30秒だけを使います。
- 新しいファイルは元のファイルと同じフォルダに作り、終わるとファイルトレイに入れます。**保存先** は設定で変えられます。
- 処理はすべてこの Mac の中で行い、ファイルをどこにも送りません。

---

ほかのプラグイン：[ウインドウ整列](windowsnap.md) · [メニューバー整理](menubartidy.md) · [キャプチャ](capture.md) · [圧縮](compress.md) · [メモ](memo.md) · [スリープ防止](keepawake.md) · [ストップウォッチ](stopwatch.md) · [システムモニタ](systemmonitor.md) · [メニューバーの相棒](buddy.md) · [バッテリー](battery.md) · [キーボード掃除](keyclean.md) · [ワークスペース](workspace.md) · [iPhone 近接検知](proximity.md) · [イベントサウンド](eventsounds.md)

[プラグインの案内トップ](README.md) · [Magic Notch README](../../../docs/i18n/README.ja.md)
