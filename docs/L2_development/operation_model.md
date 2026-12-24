# 運用モデル

CI は存在しない。以下はすべてローカルで手動実行する。

## 前提

- Ubuntu（apt）と GNOME Shell。
- `sudo` を使うスクリプトは対話的に実行する。
- `~/.config/` などの配置先はこのリポジトリへのシンボリックリンクなので、
  作業ツリーの編集やブランチ切替が実機の設定に直接影響する。

## 1. 一括インストール

```bash
./install-all.sh
```

- `core-tools`、各アプリ、GNOME 拡張、tmux ヘルパーを順に処理し、結果を `SUCCESS` / `FAILED` で表示する。
- 途中で失敗しても残りを続け、1件でも失敗があれば終了コード 1 を返す（`install-all.sh:6-15,124`）。
- Wayland では、新しく導入した GNOME 拡張はログアウト・ログイン後に有効になる。

対象モジュールは [repository_structure.md](../L1_project/repository_structure.md) を参照。
各アプリの `install.sh` は個別にも実行できる。

### 既存設定がある場合

keyd、Alacritty、mpv、yt-dlp、espanso、GNOME 拡張は、配置先に別の設定があると上書きせず失敗する。
Dolphin は、生成後に編集された、または管理外の desktop entry を保護する。
内容を確認して退避してから再実行する。

## 2. 汎用ツール

```bash
./scripts/core-tools/install.sh
```

`sudo` とネットワーク接続が必要。`docker` を sudo なしで使うには、実行後に再ログインするか
`newgrp docker` を実行する（`scripts/core-tools/install.sh:77-80`）。

## 3. デスクトップ設定

```bash
./scripts/core-gnome-settings/apply-settings.sh    # 機種を問わない
./scripts/core-t480s-settings/apply-settings.sh    # ThinkPad 用。TLP が必要
```

- どちらも `sudo` を使う。
- FEP トグルを使うには、先に `applications/keyd/install.sh` を実行しておく。
- Mozc の初期モードは、IBus の再起動または再ログイン後に反映される。

## 4. 個別導入のモジュール

```bash
./applications/youtube/install.sh                      # applications/chrome の導入が前提
./gnome-extensions/search-light/install.sh             # fep-switcher と search-light 拡張が前提
./gnome-extensions/gnome-overview-toggle/install.sh
./scripts/voice-input/install.sh                       # 初回は whisper.cpp のビルドとモデル取得を行う
```

`gnome-overview-toggle/install.sh` は GNOME のカスタムショートカット枠 `custom0` を上書きし、
`custom-keybindings` の一覧には追加しない（`gnome-extensions/gnome-overview-toggle/install.sh:13-15`）。
実行前に `custom0` の使用状況を確認する。

### battery-alert

```bash
cp scripts/battery-alert/.env.example scripts/battery-alert/.env
./scripts/battery-alert/install.sh
systemctl --user daemon-reload
systemctl --user enable --now battery-alert.timer
```

`POLL_INTERVAL` は `install.sh` が timer に書き込む。変更したら `install.sh` を再実行する。

### vim-switch-us-input

`~/.vimrc` の `plug#begin()` と `plug#end()` の間に追加し、`:PlugInstall` を実行する。

```vim
Plug 'ontheroadjp/core-toolkit-for-gnome', { 'rtp': 'scripts/vim-switch-us-input' }
```

### tmux-switch-us-input

`~/.tmux.conf` に追加する。

```
set-hook -g after-select-pane 'run-shell "switch-input-to-us"'
```

## 5. 設定変更の反映

| 対象 | 反映方法 |
|---|---|
| `applications/keyd/default.conf` | `sudo keyd reload`。自動 reload には頼らない |
| `applications/alacritty/alacritty.toml` | 保存時に自動反映（`alacritty.toml:6`）。テーマは `import` 行を差し替える（`alacritty.toml:2-3`） |
| GNOME 拡張の `extension.js` | 再ログイン |
| `voice-input-whisper.service` | `systemctl --user daemon-reload` の後に再起動 |

テストの実行方法は [test.md](test.md) を参照。
