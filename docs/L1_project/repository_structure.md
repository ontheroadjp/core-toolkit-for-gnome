# リポジトリ構造

モノレポ構成ではない。機能ごとのディレクトリに、設定・スクリプト・`install.sh`・README をまとめて置く。

```
.
├── install-all.sh       # 一括インストール
├── applications/        # アプリごとの設定とインストーラ
├── gnome-extensions/    # GNOME Shell を操作するトリガースクリプト
├── scripts/             # デスクトップ設定、汎用ツール導入、常駐・補助スクリプト
├── tests/               # リポジトリ横断のインストーラテスト
└── docs/                # 設計ドキュメント（L0〜L3）と repo.profile.json
```

## `applications/`

| ディレクトリ | 責務 | `install-all.sh` |
|---|---|---|
| `alacritty/` | Alacritty の設定と配色テーマ | 対象 |
| `chrome/` | CDP を有効にした専用プロファイルの Chrome ラッパー | 対象 |
| `dolphin/` | Dolphin を XWayland で起動する desktop entry の生成 | 対象 |
| `espanso/` | テキスト展開の設定とトグルスクリプト | 対象 |
| `keyd/` | キーリマップと `fep-toggle` ヘルパー | 対象 |
| `mpv-player/` | 対話式の mpv ランチャーと mpv 設定 | 対象 |
| `youtube/` | CDP 経由の YouTube ランチャー | 個別実行 |
| `yt-dlp/` | yt-dlp の設定 | 対象 |

## `gnome-extensions/`

| ディレクトリ | 責務 | `install-all.sh` |
|---|---|---|
| `gnome-overview-toggle/` | Activities Overview のトグル | 個別実行（`install-all.sh:80-81` でコメントアウト） |
| `search-light/` | US 入力へ切り替えてから search-light をトグル | 個別実行 |

拡張機能の本体は `scripts/fep-switcher/` と `scripts/app-switch-us-input/` にある。

## `scripts/`

| ディレクトリ | 責務 | `install-all.sh` |
|---|---|---|
| `core-tools/` | 設定ファイルを持たない汎用ツールの導入 | 対象 |
| `core-gnome-settings/` | 機種を問わない GNOME・Mozc 設定、FEP トグルのキー登録と sudoers ルール | 手動手順として表示 |
| `core-t480s-settings/` | ThinkPad 固有の充電閾値設定 | 手動手順として表示 |
| `fep-switcher/` | 入力ソース切替の D-Bus サービス（GNOME 拡張） | 対象 |
| `app-switch-us-input/` | 端末へのフォーカス時に US へ切り替える GNOME 拡張 | 対象 |
| `tmux-switch-us-input/` | tmux の pane 切替時に US へ切り替えるヘルパー | 対象（`~/.tmux.conf` への追記は手動） |
| `vim-switch-us-input/` | Insert mode 終了時に US へ切り替える Vim plugin | 個別導入（vim-plug） |
| `battery-alert/` | バッテリー低下通知（systemd timer） | 個別実行 |
| `voice-input/` | whisper.cpp による音声入力 | 個別実行 |

根拠: `install-all.sh:40-117`。モジュール固有のテストは各ディレクトリの `tests/` に置く。
