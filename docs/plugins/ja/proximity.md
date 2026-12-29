<p align="center"><a href="../en/proximity.md">English</a> · <a href="../ko/proximity.md">한국어</a> · <b>日本語</b> · <a href="../zh-Hans/proximity.md">简体中文</a> · <a href="../zh-Hant/proximity.md">繁體中文</a> · <a href="../es/proximity.md">Español</a> · <a href="../fr/proximity.md">Français</a> · <a href="../de/proximity.md">Deutsch</a> · <a href="../pt-BR/proximity.md">Português</a> · <a href="../ru/proximity.md">Русский</a></p>

# iPhone 近接検知

**登録した iPhone が近づくとスリープ中の画面を起こし、ワークスペースを開きます。**

> メニューバーのアイコンを右クリック → **プラグインストア…** → **iPhone 近接検知** → **拡張機能をインストール** でインストールします。

席に戻ると Mac が先に気づきます。

- **iPhone を登録:** 設定で周りのデバイスを探して自分の iPhone を選びます
- **画面を起こす:** 登録した iPhone が近づくと、スリープ中の画面を起こします
- **ワークスペースを開く:** ワークスペースプラグインがあれば決めたアプリを開きます。画面がロック中ならロック解除後に開きます
- **検知距離:** 机の上・同じ部屋・ドアのそばから選べます
- 開始時にすでに近くにある iPhone には反応せず、一度実行したあと 10 分は休みます
- Bluetooth の信号の強さだけを聞き、デバイス情報や位置は保存も送信もしません
- Bluetooth の許可を確認します

## スクリーンショット

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/1-proximity.jpg" alt="iPhone を持って戻ると、画面が先に点きます"><br>
  <sub>iPhone を持って戻ると、画面が先に点きます</sub>
</p>

<p align="center">
  <img src="../../../Plugins/Bundles/Proximity/Store/2-settings.jpg" alt="自分の iPhone を登録して検知距離を選ぶ"><br>
  <sub>自分の iPhone を登録して検知距離を選ぶ</sub>
</p>

## 使い方

1. **設定 → iPhone 近接検知** の **周辺デバイスをスキャン** で **スキャン開始** を押します。初回に macOS が **Bluetooth** の許可を求めます。
2. iPhone を Mac のそばに置き、一覧から選んで **登録** を押します。名前のないデバイスが複数あるときは、信号が最も強い（数値が 0 に近い）ものを選んでください。
3. **近づいたら** で **検知距離** を選び、することを（**スリープ中の画面を起こす**、**ワークスペースを開く**）オン・オフします。

## 設定

**設定 → iPhone 近接検知** で変更できます。下の表は初期設定です。

| 設定 | 初期設定 |
|---|---|
| 近づいたら › 検知距離 | 同じ部屋 |
| 近づいたら › スリープ中の画面を起こす | オン |
| 近づいたら › ワークスペースを開く | オン |

## 権限

**Bluetooth** だけを使います。周りのデバイスの信号の強さを聞くためです。

## 知っておくと便利なこと

- 検知を始めたときにすでに近くにある iPhone は「近づいた」とみなしません。席を離れて（約 1 分間信号が弱くなって）戻ったときに動作します。
- 一度動作したあと 10 分間は再び動作しません。信号が揺れても、画面が何度も点いたりアプリが開き直したりしません。
- 画面がロックされているときは画面だけを起こし、ロック解除後（3 分以内）にワークスペースを開きます。
- **ワークスペースを開く** には [ワークスペース](workspace.md) プラグインが必要です。ないときは画面だけを起こします。
- iPhone はときどき Bluetooth アドレスを変えます。名前を付けた iPhone は名前で見つけ直しますが、「今回の起動ではまだ検知していません」が続くときは登録し直してください。
- 信号の強さだけを聞き、デバイス情報や位置は保存も送信もしません。以前のマジックプラグインで登録した iPhone はそのまま引き継がれます。

---

ほかのプラグイン：[ウインドウ整列](windowsnap.md) · [メニューバー整理](menubartidy.md) · [キャプチャ](capture.md) · [圧縮](compress.md) · [メモ](memo.md) · [スリープ防止](keepawake.md) · [ストップウォッチ](stopwatch.md) · [システムモニタ](systemmonitor.md) · [メニューバーの相棒](buddy.md) · [バッテリー](battery.md) · [ファイル変換](convert.md) · [キーボード掃除](keyclean.md) · [ワークスペース](workspace.md) · [イベントサウンド](eventsounds.md)

[プラグインの案内トップ](README.md) · [Magic Notch README](../../../docs/i18n/README.ja.md)
