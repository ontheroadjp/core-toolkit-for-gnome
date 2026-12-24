# 実装仕様サマリ

ファイルをまたぐ仕様と設計判断をまとめる。ファイル内で完結する設計理由は、各コードのコメントを参照。
データベースと API サーバーは存在しない。

## 1. インストーラ共通の設計

- **一括導入**: `install-all.sh` は各処理を `run_step` で包み、失敗しても後続を続ける。
  1件でも失敗すれば終了コード 1 を返す（`install-all.sh:6-15,118`）。
  個別インストーラが終了コードで示さない失敗は検出できない。
- **責務の分離**: 設定ファイルを持たない汎用ツールは `scripts/core-tools/install.sh`、
  アプリ固有のパッケージと設定は `applications/*/install.sh` が担う。
- **シンボリックリンク配置**: 設定ディレクトリ自体をリポジトリへリンクするため、編集が再インストールなしで反映される。
  リポジトリを移動するとリンクは切れる。
- **既存設定の保護**: リンク先が別の場所を指す場合や実ファイルの場合は、上書きせずエラーにする
  （例: `applications/alacritty/install.sh:7-12`、`install-all.sh:18-30`）。

## 2. 汎用ツールの導入（`scripts/core-tools/`）

`set -euo pipefail` により、最初の失敗で停止する（`scripts/core-tools/install.sh:2`）。

| 手段 | 対象 | 再実行時 |
|---|---|---|
| apt | 開発基盤、システムユーティリティ、監視ツール、GNOME Shell Extension Manager | apt の冪等性に任せる |
| Docker 公式 apt リポジトリ | Docker Engine。ユーザーを `docker` group に追加する | 同上 |
| 公式インストーラなど | mise、gh、ghq、Claude Code、Codex CLI | `command -v` で導入済みならスキップ |

- Codex CLI は mise が管理する Node.js 24 で導入するため、mise より後に処理する。
- `docker` group は root 相当の権限を持つため、実行時に警告を表示する（`scripts/core-tools/install.sh:78-80`）。

## 3. GNOME 設定（`scripts/core-gnome-settings/apply-settings.sh`）

| 処理 | 内容 | 根拠 |
|---|---|---|
| Mozc | 起動時の入力モードをひらがなにし、他の設定は保持する | `:4-25` |
| キーボード | リピートの遅延 180 ms、間隔 10 ms | `:38-40` |
| ウィンドウ・ワークスペース | Ctrl+Tab / Alt+Tab で切替、Ctrl+1〜4 で移動、Ctrl+ドラッグで操作 | `:53-69` |
| 表示 | アニメーション有効、ヒンティング `full`、アンチエイリアス `grayscale` | `:30,76-77` |
| FEP トグル | キー登録と sudoers ルール（次節） | `:89-164` |

キー登録と sudoers ルールは冪等で、設定済みなら変更しない。

## 4. FEP 入力ソース切替

入力ソースの切替と keyd の状態同期を D-Bus サービスに集約し、イベントごとの独立したクライアントから呼び出す。

```
Ctrl+Space ─ keyd ─ Scroll_Lock ─ GNOME shortcut ─ fep-toggle ─┐
端末へのフォーカス ─ app-switch-us-input ──────────────────────┤
tmux pane 切替 ─ switch-input-to-us ───────────────────────────┼─ FepSwitcher (D-Bus)
Vim InsertLeave ─ vim-switch-us-input ─────────────────────────┤     ├─ 入力ソースを切替
search-light 起動 ─ trigger-search-light ──────────────────────┘     └─ sudo -n fep-toggle --keyd-*
```

### 構成要素

| 要素 | 役割 | 根拠 |
|---|---|---|
| `scripts/fep-switcher/` | `SwitchToUs()` / `SwitchToJa()` を公開する。有効化時は US に切り替える | `scripts/fep-switcher/extension.js:16-40,79-91` |
| `applications/keyd/fep-toggle.sh` | 引数なしでは `ibus engine` を見て US と Mozc を切り替える。`--keyd-us` / `--keyd-mozc` では keyd の `k` バインドを変える | `applications/keyd/fep-toggle.sh` |
| `applications/keyd/default.conf` | Ctrl+Space を Scroll_Lock に変換する | `applications/keyd/default.conf:45` |
| `scripts/app-switch-us-input/` | 端末アプリへのフォーカスを検知する | `scripts/app-switch-us-input/extension.js:6-20,59-84` |
| `scripts/tmux-switch-us-input/` | tmux hook から呼ばれる。失敗しても表示しない | `scripts/tmux-switch-us-input/switch-input-to-us:4-8` |
| `scripts/vim-switch-us-input/` | Vim job で非同期に呼び出す。`+job` が必要 | `scripts/vim-switch-us-input/plugin/vim-switch-us-input.vim:15-33` |
| `gnome-extensions/search-light/` | US に切り替え、50 ms 待って search-light をトグルする | `gnome-extensions/search-light/trigger-search-light:4-15` |

### 設計判断

- **keyd 同期は FepSwitcher が担う**: Vim や tmux は `fep-toggle` を経由しないため、
  クライアント側で同期すると漏れが生じる。
- **`kj` による Escape は Mozc 時だけ有効**: `keyd bind` で動的に切り替え、US 入力中の誤発火を防ぐ。
  この状態は keyd の reload や再起動で失われ、次の切替時に同期される。
- **Ctrl+Space は Scroll_Lock に変換する**: Mozc の変換中は IBus が Ctrl+Space を先に受け取り、
  GNOME のショートカットに届かない。keyd は IBus より手前で動くため、この影響を受けない。
- **GNOME 標準の `switch-input-source` は使わない**: 切替は US と Mozc の2択になる。
  3つ以上の入力ソースを使う場合は、別の切替手段が必要になる。
- **NOPASSWD の対象は `/usr/local/bin/fep-toggle` だけに限る**: 拡張が `sudo -n` で keyd を操作するために必要
  （`scripts/core-gnome-settings/apply-settings.sh:137-161`）。
  リンク先はリポジトリ内のスクリプトなので、このファイルの変更は root で実行される内容の変更になる。

### 制限

- `SwitchToUs()` / `SwitchToJa()` は、対象の入力ソースが見つからなくても keyd の同期を行う。
- keyd の同期は完了を待たず、起動に失敗した場合もログにしか残らない。

## 5. ThinkPad の充電閾値（`scripts/core-t480s-settings/`）

`/etc/tlp.conf` の BAT0 の閾値を開始 70%、停止 85% に置き換え、他の設定は保持する。
TLP が設定を適用するため、再起動後も維持される（`scripts/core-t480s-settings/apply-settings.sh:19-32`）。

## 6. バッテリー低下通知（`scripts/battery-alert/`）

- systemd timer が oneshot の `battery_alert.py` を定期実行する。常駐プロセスはない。
- 放電中に `NOTIFY_THRESHOLDS`（既定 50）の未通知のしきい値を下回ると、最も低いものだけを通知する。
  充電中などの放電以外の状態になると、通知済みの記録を消す
  （`scripts/battery-alert/battery_alert.py:91-116`）。
- `POLL_INTERVAL`（既定 120 秒）は Python ではなく、`install.sh` が timer のテンプレートに埋め込む。

## 7. 音声入力（`scripts/voice-input/`）

```
Ctrl+Shift+= ─ voice-input.sh ─ arecord ─ whisper-server (127.0.0.1:8178) ─ wl-copy
```

- **モデルの常駐**: リクエストごとの読み込みを避けるため、systemd ユーザーサービスで
  `whisper-server` を常駐させる。その分、メモリを使い続ける。
- **トグル**: PID ファイルの録音プロセスが生きていれば停止して文字起こしし、なければ録音を始める
  （`scripts/voice-input/voice-input.sh:85-91`）。
- **責務の範囲**: クリップボードへのコピーまで行い、貼り付けは利用者に任せる。
- **失敗時**: サーバーに接続できない場合は通知して終了し、CLI では代替しない
  （`scripts/voice-input/voice-input.sh:62-72`）。
- **固定値**: ポートはサービス定義に固定しており、他のプロセスが使用中だと起動できない。

## 8. mpv ランチャー（`applications/mpv-player/`）

- `mpv-player music` は音声だけ、`mpv-player video` は映像も再生する。モードごとに対象の拡張子を分ける
  （`applications/mpv-player/mpv-player.py:12-49`）。
- カレントディレクトリを再帰検索し、fzf で選んだ結果を `<cwd>/playlist/mpv-player.m3u` に上書きする。
- `-d` / `--delete` は、確認後に選択したファイルを完全に削除する。既定は中止
  （`applications/mpv-player/mpv-player.py:256-284`）。

## 9. Chrome CDP と YouTube ランチャー

- `google-chrome-cdp` は通常の Chrome とプロファイルとデスクトップ ID を分け、ポート 9222 で CDP を公開する
  （`applications/chrome/google-chrome-cdp:5-12`）。
- `youtube` は CDP で既存の YouTube タブを探し、あれば遷移させて前面に出す。
  CDP に接続できない場合やタブがない場合は `google-chrome-cdp` を起動する
  （`applications/youtube/youtube:13-81`）。
- WebSocket は外部ライブラリを使わず、Python 標準ライブラリで実装している。
- desktop entry はシンボリックリンクで配置し、`Exec` の `sh -c` で起動時に `~/.local/bin` を解決する。
  GNOME セッションの PATH に `~/.local/bin` が含まれない場合があるため、コマンド名だけでは指定しない
  （`applications/chrome/google-chrome-cdp.desktop:6-7`、`applications/youtube/youtube.desktop:5-6`）。
- YouTube のアイコンは、`youtube-cdp` という名前でユーザーのアイコンテーマにリンクする
  （`applications/youtube/install.sh:14-15`）。

## 10. その他のアプリ設定

| 対象 | 仕様 | 根拠 |
|---|---|---|
| Alacritty | 配色は `import` したテーマに、本体の個別指定を重ねる | `applications/alacritty/alacritty.toml:2-3,54-78` |
| Alacritty | URL ヒントは、Ctrl+Shift+O を端末に渡すためマウス操作だけにする | `applications/alacritty/alacritty.toml:80-95` |
| Dolphin | システムの desktop entry から XWayland 用の entry を生成する。チェックサムで編集を検出し、想定外の `Exec` は拒否する。パッケージ更新後は再実行が必要 | `applications/dolphin/install.sh:14-48` |
| espanso | Wayland 用に `Inject` backend を使う。個人情報を含むトリガーは gitignore 対象の `match/private.yml` に置く | `applications/espanso/config/default.yml:1`、`.gitignore:5` |
| espanso | ショートカット登録は一覧の全枠を調べ、登録済みならキーを維持する。一覧から外れた登録は `custom100` まで探し、キーを保って一覧に戻す。なければ空き枠に登録する。設定を読めない場合は、既存の一覧を失わないよう中断する | `applications/espanso/set-gnome-shortcut-for-expanso.sh:23-65` |
| yt-dlp | 未導入なら取得し、導入済みなら再実行のたびに更新する | `applications/yt-dlp/install.sh:14-21` |
