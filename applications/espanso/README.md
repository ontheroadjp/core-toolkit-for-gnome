# espanso

espanso（テキスト展開ツール）のトグルスクリプトと GNOME キーバインド登録ユーティリティ。
テキスト展開ルールは [`match/`](match/)、espanso 本体の設定は [`config/`](config/) で管理する。

## 仕組み

`espanso-toggle` が `espanso status` で動作状態を確認し、起動中なら停止・停止中なら起動する。
操作結果は `notify-send` でデスクトップ通知として表示される。

```
ショートカットキー（新規登録時は Ctrl+Alt+E）
    ↓
espanso-toggle
    ↓ 起動中なら
espanso stop  → 通知「stopped」
    ↓ 停止中なら
espanso start → 通知「started」
```

## ファイル構成

| ファイル | 役割 |
|---|---|
| `espanso-toggle` | espanso を起動/停止するトグルスクリプト |
| `install.sh` | espanso 本体を導入し（未導入の場合）、`espanso-toggle` を `~/.local/bin/` に、設定を `~/.config/espanso` にシンボリックリンク |
| `set-gnome-shortcut-for-expanso.sh` | GNOME カスタムショートカットに `espanso-toggle` を登録 |

## インストール

```bash
# espanso 本体・設定・トグルスクリプトを導入（本体の導入には sudo が必要）
./applications/espanso/install.sh

# GNOME ショートカットを登録
./applications/espanso/set-gnome-shortcut-for-expanso.sh
```

ショートカットの登録は、他のカスタムショートカットを変更しない。
`espanso-toggle` が登録済みなら、現在のキーを維持する。

> espanso サービスの初回登録は別途手動で行う:
> ```bash
> espanso service register
> espanso service start
> ```
